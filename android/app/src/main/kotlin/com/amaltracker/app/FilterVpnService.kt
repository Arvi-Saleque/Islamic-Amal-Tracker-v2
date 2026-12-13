package com.amaltracker.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.DnsResolver
import android.net.Network
import android.net.NetworkCapabilities
import android.net.VpnService
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.Settings
import android.system.OsConstants
import android.util.Log
import android.widget.Toast
import androidx.core.app.NotificationCompat
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.util.concurrent.CountDownLatch
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.ThreadPoolExecutor
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicInteger

/**
 * The content filter's local VPN. Only DNS goes through it: the tunnel has
 * one route, to the filter's own DNS address, so every other byte goes
 * straight out as before (no slowdown, almost no battery). Each DNS question
 * is checked by [DnsFilterPolicy] (SafeSearch, encrypted DNS closed) and then
 * asked of a family resolver: Cloudflare for Families (1.1.1.3), with
 * CleanBrowsing Family as the fallback. Nothing is logged or sent elsewhere;
 * only a count of blocked names per day is kept.
 */
class FilterVpnService : VpnService() {
    @Volatile private var tunnel: ParcelFileDescriptor? = null
    @Volatile private var running = false
    private var reader: Thread? = null
    private var workers: ExecutorService? = null
    private val pendingBlocked = AtomicInteger(0)
    @Volatile private var lastFlushAt = 0L
    private val cache = DnsCache(512)
    private val queries = AtomicInteger(0)
    private val failures = AtomicInteger(0)
    @Volatile private var privateDnsHost: String? = null
    @Volatile private var privateDnsReadAt = 0L
    @Volatile private var startGeneration = 0
    @Volatile private var udpSkipUntil = 0L
    @Volatile private var protectWarned = false
    private val dohAnswers = AtomicInteger(0)
    private val udpFailStreak = AtomicInteger(0)
    private val doh by lazy {
        DohClient(DOH_HOST, DOH_PATH, DOH_IPS) {
            // A new Socket has no file descriptor until it is bound, and
            // protect() needs one: bind first, then protect, then connect.
            java.net.Socket().also {
                it.bind(null)
                if (!protect(it) && !protectWarned) {
                    protectWarned = true
                    Log.w(TAG, "protect() refused the HTTPS socket")
                }
            }
        }
    }
    private val answered = AtomicInteger(0)

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopFilter()
            stopSelf()
            return START_NOT_STICKY
        }
        val config = ContentFilterStore.config(this)
        // Started with startForegroundService: go foreground first, always.
        startInForeground(config)
        if (!config.dnsOn) {
            stopFilter()
            stopSelf()
            return START_NOT_STICKY
        }
        if (!running) startFilter()
        return START_STICKY
    }

    private fun startInForeground(config: ContentFilterConfig) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    config.label("channelName", "Content filter"),
                    NotificationManager.IMPORTANCE_MIN
                ).apply { setShowBadge(false) }
            )
        }
        val open = PendingIntent.getActivity(
            this, 7501,
            Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(config.label("notificationTitle", "Content filter is on"))
            .setContentText(config.label("notificationBody", "Adult sites are blocked and SafeSearch is on."))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setContentIntent(open)
            .build()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            Log.w(TAG, "startForeground failed", e)
        }
    }

    private fun startFilter() {
        val label = ContentFilterStore.config(this).label("sessionName", "Amal Tracker filter")
        val pfd = try {
            Builder()
                .setSession(label)
                .addAddress(TUNNEL_ADDRESS, 32)
                .addDnsServer(DNS_ADDRESS)
                .addRoute(DNS_ADDRESS, 32)
                .setMtu(1500)
                .setBlocking(true)
                .also { b ->
                    // Without this Android blocks every IPv6 connection of
                    // every app while the VPN is up (no IPv6 route here), and
                    // on IPv6 networks pages then never load.
                    try {
                        b.allowFamily(OsConstants.AF_INET)
                        b.allowFamily(OsConstants.AF_INET6)
                    } catch (_: Exception) {}
                    // This app stays inside the VPN, so the start check
                    // below can ask a name through the tunnel like any app.
                    // Upstream sockets are protect()ed, so they go outside.
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) b.setMetered(false)
                }
                .establish()
        } catch (e: Exception) {
            Log.w(TAG, "Could not start the filter", e)
            null
        }
        if (pfd == null) {
            // Not allowed (the user has not agreed in the system dialog yet).
            stopSelf()
            return
        }
        tunnel = pfd
        privateDnsHost = readPrivateDnsHost()
        privateDnsReadAt = System.currentTimeMillis()
        queries.set(0)
        failures.set(0)
        running = true
        isRunning = true
        ContentFilterStore.clearRevoked(this)
        workers = ThreadPoolExecutor(
            4, 4, 30, TimeUnit.SECONDS, LinkedBlockingQueue(256),
            ThreadPoolExecutor.DiscardOldestPolicy()
        ).apply { allowCoreThreadTimeOut(true) }
        reader = Thread({ readLoop(pfd) }, "iam-filter-dns").apply { start() }
        Log.i(TAG, "Content filter started (private dns: ${privateDnsHost ?: "-"})")
        val generation = ++startGeneration
        Thread({ startCheck(generation) }, "iam-filter-check").start()
    }

    private fun readLoop(pfd: ParcelFileDescriptor) {
        val input = FileInputStream(pfd.fileDescriptor)
        val output = FileOutputStream(pfd.fileDescriptor)
        val buffer = ByteArray(32767)
        while (running) {
            val length = try {
                input.read(buffer)
            } catch (e: Exception) {
                if (running) Log.w(TAG, "Tunnel read failed", e)
                break
            }
            if (length <= 0) continue
            val udp = IpPacket.parseUdp(buffer, length) ?: continue
            if (udp.destPort != 53) continue
            try {
                workers?.execute { answer(udp, output) }
            } catch (_: Exception) {}
        }
    }

    private fun answer(udp: IpPacket.Udp, output: FileOutputStream) {
        val query = udp.payload
        val q = DnsMessage.parseQuestion(query) ?: return
        val config = ContentFilterStore.config(this)
        val n = queries.incrementAndGet()
        val now = System.currentTimeMillis()
        if (now - privateDnsReadAt > 30_000L) {
            privateDnsReadAt = now
            privateDnsHost = readPrivateDnsHost()
        }
        val name = q.name.lowercase().trimEnd('.')
        // The host set as Android's Private DNS must always resolve: in
        // "strict" mode Android looks it up here first, and if that fails
        // no name on the phone resolves any more.
        val decision = if (name == privateDnsHost) DnsFilterPolicy.Decision.Forward
        else DnsFilterPolicy.decide(q.name, config.safeSearch, config.youtube)
        if (n <= 20) Log.d(TAG, "query #$n type=${q.type} -> ${decision.javaClass.simpleName}")
        val reply = when (val d = decision) {
            DnsFilterPolicy.Decision.Block -> {
                countBlocked()
                DnsMessage.blockedReply(query, q)
            }
            DnsFilterPolicy.Decision.NoSuchName -> DnsMessage.emptyReply(query, q, DnsMessage.RCODE_NXDOMAIN)
            is DnsFilterPolicy.Decision.Rewrite -> rewrite(query, q, d.target)
            DnsFilterPolicy.Decision.Forward -> forward(query, q)
        } ?: DnsMessage.emptyReply(query, q, DnsMessage.RCODE_SERVFAIL)
        val packet = IpPacket.buildUdpReply(udp, reply)
        // The tunnel may have closed while the answer was on its way.
        if (!running) return
        synchronized(output) {
            if (!running) return
            try {
                output.write(packet)
                answered.incrementAndGet()
            } catch (e: Exception) {
                if (running) Log.w(TAG, "Tunnel write failed: ${e.message}")
            }
        }
    }

    /** Upstream answer, from the cache when fresh. */
    private fun forward(query: ByteArray, q: DnsMessage.Question): ByteArray? {
        val key = "${q.name}/${q.type}"
        cache.get(key)?.let { return DnsMessage.withId(it, q.id) }
        val response = ask(query) ?: askNetworkDns(query) ?: return null
        if (DnsMessage.isBlockedAnswer(response)) countBlocked()
        val rcode = DnsMessage.responseCode(response)
        if (rcode == DnsMessage.RCODE_NOERROR || rcode == DnsMessage.RCODE_NXDOMAIN) cache.put(key, response)
        return response
    }

    /** The asked name answered with the addresses of [target] (SafeSearch). */
    private fun rewrite(query: ByteArray, q: DnsMessage.Question, target: String): ByteArray? {
        if (q.type != DnsMessage.TYPE_A && q.type != DnsMessage.TYPE_AAAA) {
            return DnsMessage.emptyReply(query, q, DnsMessage.RCODE_NOERROR)
        }
        val key = "$target/${q.type}"
        val cached = cache.get(key)
        val targetQuery = DnsMessage.buildQuery(q.id, target, q.type)
        val response = cached ?: (ask(targetQuery) ?: askNetworkDns(targetQuery))?.also { cache.put(key, it) }
            ?: return null
        return DnsMessage.addressReply(query, q, DnsMessage.answerAddresses(response), ttl = 300)
    }

    /** Asks the family resolvers in order; null when none answers. */
    private fun ask(query: ByteArray): ByteArray? {
        val now = System.currentTimeMillis()
        // Some networks block plain DNS to outside servers. After it fails,
        // the family resolver is asked over HTTPS (port 443) for a while.
        if (now >= udpSkipUntil) {
            for (server in UDP_UPSTREAMS) {
                val answer = askOne(InetAddress.getByName(server), query, timeoutMs = 1500)
                if (answer != null) {
                    udpFailStreak.set(0)
                    return answer
                }
            }
            if (udpFailStreak.incrementAndGet() >= 2) {
                udpSkipUntil = now + 10 * 60_000L
                Log.w(TAG, "plain DNS to the family resolvers is blocked here; using DNS over HTTPS")
            }
        }
        val answer = doh.ask(query, timeoutMs = 4000)
        if (answer != null) {
            val d = dohAnswers.incrementAndGet()
            if (d == 1 || d % 100 == 0) Log.i(TAG, "answered over HTTPS by the family resolver ($d)")
            return DnsMessage.withId(answer, DnsMessage.u16(query, 0))
        }
        if (now < udpSkipUntil) udpSkipUntil = 0L // HTTPS failed too: try plain DNS again next time
        val f = failures.incrementAndGet()
        if (f <= 5 || f % 50 == 0) Log.w(TAG, "family resolvers did not answer ($f times)")
        return null
    }

    /**
     * Last resort when no family resolver answers (some networks block DNS
     * to outside servers): the network's own DNS, so pages still load.
     * SafeSearch and the encrypted-DNS block still apply.
     */
    private fun askNetworkDns(query: ByteArray): ByteArray? {
        val network = underlyingNetwork() ?: return null
        val servers = try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            cm.getLinkProperties(network)?.dnsServers.orEmpty()
                .filter { it.hostAddress != DNS_ADDRESS }
        } catch (_: Exception) {
            emptyList()
        }
        for (server in servers) {
            val answer = askOne(server, query, timeoutMs = 2000, network = network)
            if (answer != null) {
                Log.w(TAG, "answered by the network's DNS (family resolvers unreachable)")
                return answer
            }
        }
        return null
    }

    /** The phone's real network (Wi-Fi or mobile), not this VPN. */
    private fun underlyingNetwork(): Network? = try {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        @Suppress("DEPRECATION")
        cm.allNetworks.firstOrNull { n ->
            val caps = cm.getNetworkCapabilities(n) ?: return@firstOrNull false
            !caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        }
    } catch (_: Exception) {
        null
    }

    private fun askOne(address: InetAddress, query: ByteArray, timeoutMs: Int, network: Network? = null): ByteArray? {
        var socket: DatagramSocket? = null
        return try {
            socket = DatagramSocket()
            if (!protect(socket)) Log.w(TAG, "protect() refused the socket")
            network?.let { try { it.bindSocket(socket) } catch (_: Exception) {} }
            socket.soTimeout = timeoutMs
            socket.send(DatagramPacket(query, query.size, address, 53))
            val buffer = ByteArray(4096)
            val packet = DatagramPacket(buffer, buffer.size)
            socket.receive(packet)
            buffer.copyOf(packet.length)
        } catch (e: Exception) {
            Log.d(TAG, "no answer from ${address.hostAddress}: ${e.javaClass.simpleName}")
            null
        } finally {
            try { socket?.close() } catch (_: Exception) {}
        }
    }

    /**
     * Start check: asks one name through the tunnel, like any app would.
     * When no answer comes (twice), the filter stops itself and says so,
     * so turning it on never leaves the phone without internet.
     */
    private fun startCheck(generation: Int) {
        for (attempt in 1..3) {
            try { Thread.sleep(attempt * 2000L) } catch (_: InterruptedException) { return }
            if (!running || generation != startGeneration) return
            val seenBefore = queries.get()
            val failedBefore = failures.get()
            val answeredBefore = answered.get()
            val ok = lookupThroughTunnel(CHECK_NAME)
            val seen = queries.get() - seenBefore
            val upstreamFailed = failures.get() - failedBefore
            // Any answer written back meanwhile also shows the path works.
            val wrote = answered.get() - answeredBefore
            Log.i(TAG, "start check #$attempt: ok=$ok seen=$seen wrote=$wrote upstreamFailed=$upstreamFailed")
            if (ok || wrote > 0) return
            if (attempt == 3) {
                val reason = when {
                    seen == 0 -> "no_query"
                    upstreamFailed > 0 -> "upstream"
                    else -> "no_answer"
                }
                selfStop(reason)
            }
        }
    }

    private fun lookupThroughTunnel(name: String): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val latch = CountDownLatch(1)
            var ok = false
            val cancel = CancellationSignal()
            try {
                DnsResolver.getInstance().rawQuery(
                    null, name, DnsResolver.CLASS_IN, DnsResolver.TYPE_A,
                    DnsResolver.FLAG_NO_CACHE_LOOKUP, { it.run() }, cancel,
                    object : DnsResolver.Callback<ByteArray> {
                        override fun onAnswer(answer: ByteArray, rcode: Int) {
                            ok = true
                            latch.countDown()
                        }

                        override fun onError(error: DnsResolver.DnsException) {
                            Log.w(TAG, "start check error: ${error.code}")
                            latch.countDown()
                        }
                    }
                )
                if (!latch.await(10, TimeUnit.SECONDS)) cancel.cancel()
            } catch (e: Exception) {
                Log.w(TAG, "start check failed", e)
            }
            return ok
        }
        var ok = false
        val t = Thread {
            ok = try { InetAddress.getAllByName(name).isNotEmpty() } catch (_: Exception) { false }
        }
        t.start()
        t.join(10_000)
        return ok
    }

    private fun selfStop(reason: String) {
        Log.w(TAG, "Start check failed ($reason): the filter stops so the internet keeps working")
        ContentFilterStore.markSelfTestFailed(this, reason)
        val text = ContentFilterStore.config(this).label(
            "selfTestFailed",
            "The content filter stopped: the internet did not work with it on this phone."
        )
        Handler(Looper.getMainLooper()).post {
            try { Toast.makeText(applicationContext, text, Toast.LENGTH_LONG).show() } catch (_: Exception) {}
            stopFilter()
            stopSelf()
        }
    }

    /** The Private DNS host the user set ("strict" mode), or null. */
    private fun readPrivateDnsHost(): String? = try {
        val mode = Settings.Global.getString(contentResolver, "private_dns_mode")
        val host = Settings.Global.getString(contentResolver, "private_dns_specifier")
        if (mode == "hostname" && !host.isNullOrBlank()) host.lowercase().trim().trimEnd('.') else null
    } catch (_: Exception) {
        null
    }

    private fun countBlocked() {
        pendingBlocked.incrementAndGet()
        val now = System.currentTimeMillis()
        if (now - lastFlushAt > 30_000L) flushCounts(now)
    }

    private fun flushCounts(now: Long = System.currentTimeMillis()) {
        lastFlushAt = now
        ContentFilterStore.addBlocked(this, pendingBlocked.getAndSet(0))
    }

    private fun stopFilter() {
        running = false
        isRunning = false
        flushCounts()
        try { tunnel?.close() } catch (_: Exception) {}
        tunnel = null
        reader?.interrupt()
        reader = null
        workers?.shutdownNow()
        workers = null
        cache.clear()
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) stopForeground(STOP_FOREGROUND_REMOVE)
            else @Suppress("DEPRECATION") stopForeground(true)
        } catch (_: Exception) {}
    }

    /** Android took the VPN away: another VPN started, or the user turned it off. */
    override fun onRevoke() {
        Log.i(TAG, "Content filter revoked")
        ContentFilterStore.markRevoked(this, System.currentTimeMillis())
        stopFilter()
        stopSelf()
        super.onRevoke()
    }

    override fun onDestroy() {
        stopFilter()
        super.onDestroy()
    }

    /** A small LRU cache of upstream answers, 2 minutes each. */
    private class DnsCache(private val max: Int) {
        private val map = object : LinkedHashMap<String, Pair<Long, ByteArray>>(64, 0.75f, true) {
            override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, Pair<Long, ByteArray>>?) = size > max
        }

        @Synchronized fun get(key: String): ByteArray? {
            val e = map[key] ?: return null
            if (System.currentTimeMillis() > e.first) {
                map.remove(key)
                return null
            }
            return e.second
        }

        @Synchronized fun put(key: String, value: ByteArray) {
            map[key] = (System.currentTimeMillis() + TTL_MS) to value
        }

        @Synchronized fun clear() = map.clear()

        companion object {
            const val TTL_MS = 120_000L
        }
    }

    companion object {
        private const val TAG = "IamFilter"
        private const val CHANNEL_ID = "iam_content_filter_v1"
        private const val NOTIFICATION_ID = 7502
        const val ACTION_STOP = "com.amaltracker.app.FILTER_STOP"
        const val TUNNEL_ADDRESS = "10.111.222.2"
        const val DNS_ADDRESS = "10.111.222.1"
        private const val CHECK_NAME = "connectivitycheck.gstatic.com"

        /** Cloudflare for Families (malware + adult), then CleanBrowsing Family. */
        val UDP_UPSTREAMS = listOf("1.1.1.3", "185.228.168.168")

        /** Cloudflare for Families over HTTPS, for networks that block plain DNS. */
        private const val DOH_HOST = "family.cloudflare-dns.com"
        private const val DOH_PATH = "/dns-query"
        private val DOH_IPS = listOf("1.1.1.3", "1.0.0.3")

        @Volatile var isRunning = false
            private set

        /** The user has agreed to the VPN in Android's dialog. */
        fun isPrepared(context: Context): Boolean = try {
            VpnService.prepare(context) == null
        } catch (_: Exception) {
            false
        }

        /** Starts or stops the filter to match the saved plan. */
        fun sync(context: Context) {
            val config = ContentFilterStore.config(context)
            // After a failed start check only the user's retry (or a changed
            // plan) starts it again, so a phone without working DNS through
            // the filter does not lose internet on every app start.
            val checkFailed = ContentFilterStore.selfTestFailedAt(context) > 0L
            if (config.dnsOn && isPrepared(context) && !checkFailed) {
                val intent = Intent(context, FilterVpnService::class.java)
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) context.startForegroundService(intent)
                    else context.startService(intent)
                } catch (e: Exception) {
                    Log.w(TAG, "Could not start the filter service", e)
                }
            } else if (isRunning && !(config.dnsOn && checkFailed)) {
                try {
                    context.startService(Intent(context, FilterVpnService::class.java).setAction(ACTION_STOP))
                } catch (e: Exception) {
                    Log.w(TAG, "Could not stop the filter service", e)
                }
            }
        }
    }
}
