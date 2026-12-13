package com.amaltracker.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import android.provider.Settings
import android.system.OsConstants
import android.util.Log
import androidx.core.app.NotificationCompat
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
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
                    // The app's own traffic never needs the tunnel.
                    try { b.addDisallowedApplication(packageName) } catch (_: Exception) {}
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
            1, 4, 30, TimeUnit.SECONDS, LinkedBlockingQueue(256),
            ThreadPoolExecutor.DiscardOldestPolicy()
        )
        reader = Thread({ readLoop(pfd) }, "iam-filter-dns").apply { start() }
        Log.i(TAG, "Content filter started (private dns: ${privateDnsHost ?: "-"})")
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
        synchronized(output) {
            try { output.write(packet) } catch (_: Exception) {}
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
        for (server in UPSTREAMS) {
            val answer = askOne(InetAddress.getByName(server), query, timeoutMs = 2000)
            if (answer != null) return answer
        }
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
        val servers = try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            val network = cm.activeNetwork ?: return null
            cm.getLinkProperties(network)?.dnsServers.orEmpty()
                .filter { it.hostAddress != DNS_ADDRESS }
        } catch (_: Exception) {
            emptyList()
        }
        for (server in servers) {
            val answer = askOne(server, query, timeoutMs = 2000)
            if (answer != null) {
                Log.w(TAG, "answered by the network's DNS (family resolvers unreachable)")
                return answer
            }
        }
        return null
    }

    private fun askOne(address: InetAddress, query: ByteArray, timeoutMs: Int): ByteArray? {
        var socket: DatagramSocket? = null
        return try {
            socket = DatagramSocket()
            if (!protect(socket)) Log.w(TAG, "protect() refused the socket")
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

        /** Cloudflare for Families (malware + adult), then CleanBrowsing Family. */
        val UPSTREAMS = listOf("1.1.1.3", "1.0.0.3", "185.228.168.168", "185.228.169.168")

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
            if (config.dnsOn && isPrepared(context)) {
                val intent = Intent(context, FilterVpnService::class.java)
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) context.startForegroundService(intent)
                    else context.startService(intent)
                } catch (e: Exception) {
                    Log.w(TAG, "Could not start the filter service", e)
                }
            } else if (isRunning) {
                try {
                    context.startService(Intent(context, FilterVpnService::class.java).setAction(ACTION_STOP))
                } catch (e: Exception) {
                    Log.w(TAG, "Could not stop the filter service", e)
                }
            }
        }
    }
}
