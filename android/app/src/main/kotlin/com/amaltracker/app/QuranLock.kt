package com.amaltracker.app

import android.app.Activity
import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Typeface
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

/*
 * Daily Quran Journey, J0: lock-screen prototype (docs/notes/quran-journey-j0.md).
 *
 * The app writes a snapshot (today's ayahs, the theme's colours, the words in
 * the app's language) through the `iam/quran_lock` channel. Two readers show
 * it over the lock screen without unlocking the phone:
 *   - QuranLockSessionActivity: native views, starts in milliseconds;
 *   - QuranLockFlutterActivity: a small Flutter engine of its own (no
 *     plugins, no database), to compare.
 * Both run in their own task (taskAffinity "") and show only the snapshot:
 * nothing of the account. "Open in the app" asks to unlock first.
 *
 * What they record (position, reading seconds, listen, closed) is kept one
 * JSON per line in prefs until the app reads it (drainEvents).
 *
 * No foreground service, no overlay, nothing on every screen-on: the readers
 * open only from the developer page, the journey notification or its
 * full-screen intent (where Android allows that).
 */

internal object QuranLockStore {
    const val PREFS = "iam_quran_lock"
    private const val KEY_SNAPSHOT = "snapshot"
    private const val KEY_EVENTS = "events"
    private const val KEY_PENDING_LISTEN = "pending_listen"
    private const val KEY_POSITION = "position"
    private const val KEY_PENDING_OPEN = "pending_open"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun snapshotJson(context: Context): String? = prefs(context).getString(KEY_SNAPSHOT, null)

    fun snapshot(context: Context): QuranLockSnapshot? =
        QuranLockPolicy.parseSnapshot(snapshotJson(context))

    fun setSnapshot(context: Context, json: String) {
        // A new snapshot starts at its own start: the old reader position
        // belonged to the old one.
        prefs(context).edit().putString(KEY_SNAPSHOT, json).remove(KEY_POSITION).apply()
    }

    /** Index into the snapshot's ayahs where the reader was left; -1 = none. */
    fun position(context: Context): Int = prefs(context).getInt(KEY_POSITION, -1)

    fun setPosition(context: Context, index: Int) {
        prefs(context).edit().putInt(KEY_POSITION, index).apply()
    }

    fun appendEvent(context: Context, event: JSONObject) {
        val snap = snapshot(context)
        if (!event.has("at")) event.put("at", System.currentTimeMillis())
        if (snap != null) {
            if (!event.has("day")) event.put("day", snap.dayKey)
            if (!event.has("owner")) event.put("owner", snap.ownerId)
        }
        val p = prefs(context)
        synchronized(this) {
            val existing = p.getString(KEY_EVENTS, "") ?: ""
            p.edit().putString(KEY_EVENTS, QuranLockPolicy.appendLine(existing, event.toString()))
                .apply()
        }
    }

    fun drainEvents(context: Context): String {
        val p = prefs(context)
        synchronized(this) {
            val raw = p.getString(KEY_EVENTS, "") ?: ""
            p.edit().remove(KEY_EVENTS).apply()
            return raw
        }
    }

    fun setPendingListen(context: Context, args: JSONObject?) {
        val e = prefs(context).edit()
        if (args == null) e.remove(KEY_PENDING_LISTEN) else e.putString(KEY_PENDING_LISTEN, args.toString())
        e.apply()
    }

    fun takePendingListen(context: Context): JSONObject? {
        val p = prefs(context)
        val raw = p.getString(KEY_PENDING_LISTEN, null) ?: return null
        p.edit().remove(KEY_PENDING_LISTEN).apply()
        return try {
            val o = JSONObject(raw)
            // A press older than two minutes is not what the listener wants now.
            if (System.currentTimeMillis() - o.optLong("at", 0) > 120_000L) null else o
        } catch (_: Throwable) {
            null
        }
    }

    /** "Open in the app" at an ayah, kept until the app's Dart side reads it. */
    fun setPendingOpen(context: Context, surah: Int, ayah: Int) {
        val o = JSONObject()
        o.put("s", surah)
        o.put("a", ayah)
        o.put("at", System.currentTimeMillis())
        prefs(context).edit().putString(KEY_PENDING_OPEN, o.toString()).apply()
    }

    fun takePendingOpen(context: Context): JSONObject? {
        val p = prefs(context)
        val raw = p.getString(KEY_PENDING_OPEN, null) ?: return null
        p.edit().remove(KEY_PENDING_OPEN).apply()
        return try {
            val o = JSONObject(raw)
            if (System.currentTimeMillis() - o.optLong("at", 0) > 120_000L) null else o
        } catch (_: Throwable) {
            null
        }
    }

    fun clear(context: Context) {
        prefs(context).edit().clear().apply()
    }
}

/** One ayah of the snapshot. */
internal data class QuranLockAyah(
    val surah: Int,
    val ayah: Int,
    val arabic: String,
    val translation: String?,
    val label: String,
)

internal data class QuranLockPalette(
    val background: Int,
    val surface: Int,
    val text: Int,
    val muted: Int,
    val accent: Int,
    val onAccent: Int,
    val border: Int,
    val dark: Boolean,
)

internal data class QuranLockSnapshot(
    val ownerId: String,
    val dayKey: String,
    val ayahs: List<QuranLockAyah>,
    val startIndex: Int,
    val targetSeconds: Int,
    val doneSeconds: Int,
    val fontAsset: String?,
    val arabicSize: Float,
    val translationSize: Float,
    val palette: QuranLockPalette,
    val labels: Map<String, String>,
    val bangla: Boolean,
) {
    fun label(key: String, fallback: String): String = labels[key]?.takeIf { it.isNotEmpty() } ?: fallback
    val digits: String get() = label("digits", "0123456789").takeIf { it.length == 10 } ?: "0123456789"
}

/** The parts with no Android in them (unit tested: QuranLockPolicyTest). */
internal object QuranLockPolicy {
    const val SNAPSHOT_VERSION = 1
    const val MAX_EVENTS = 500

    fun parseSnapshot(raw: String?): QuranLockSnapshot? {
        if (raw.isNullOrEmpty()) return null
        return try {
            val o = JSONObject(raw)
            if (o.optInt("v", -1) != SNAPSHOT_VERSION) return null
            val list = o.optJSONArray("ayahs") ?: return null
            val ayahs = ArrayList<QuranLockAyah>(list.length())
            for (i in 0 until list.length()) {
                val a = list.optJSONObject(i) ?: continue
                val ar = a.optString("ar", "")
                if (!a.has("s") || !a.has("a") || ar.isEmpty()) continue
                val tr = a.optString("tr", "")
                ayahs.add(
                    QuranLockAyah(
                        surah = a.optInt("s"),
                        ayah = a.optInt("a"),
                        arabic = ar,
                        translation = tr.ifEmpty { null },
                        label = a.optString("l", "${a.optInt("s")}:${a.optInt("a")}"),
                    ),
                )
            }
            if (ayahs.isEmpty()) return null
            val p = o.optJSONObject("palette") ?: return null
            val keys = listOf("bg", "surface", "text", "muted", "accent", "onAccent", "border")
            if (keys.any { !p.has(it) }) return null
            val palette = QuranLockPalette(
                background = p.getLong("bg").toInt(),
                surface = p.getLong("surface").toInt(),
                text = p.getLong("text").toInt(),
                muted = p.getLong("muted").toInt(),
                accent = p.getLong("accent").toInt(),
                onAccent = p.getLong("onAccent").toInt(),
                border = p.getLong("border").toInt(),
                dark = p.optBoolean("dark", true),
            )
            val labels = HashMap<String, String>()
            o.optJSONObject("labels")?.let { l ->
                val it = l.keys()
                while (it.hasNext()) {
                    val k = it.next()
                    labels[k] = l.optString(k, "")
                }
            }
            QuranLockSnapshot(
                ownerId = o.optString("owner", ""),
                dayKey = o.optString("day", ""),
                ayahs = ayahs,
                startIndex = o.optInt("start", 0).coerceIn(0, ayahs.size - 1),
                targetSeconds = o.optInt("targetSeconds", 0),
                doneSeconds = o.optInt("doneSeconds", 0),
                fontAsset = o.optString("fontAsset", "").ifEmpty { null },
                arabicSize = o.optDouble("arabicSize", 30.0).toFloat(),
                translationSize = o.optDouble("translationSize", 17.0).toFloat(),
                palette = palette,
                labels = labels,
                bangla = o.optBoolean("bn", false),
            )
        } catch (_: Throwable) {
            null
        }
    }

    /** [existing] lines plus [line], keeping the newest [max]. */
    fun appendLine(existing: String, line: String, max: Int = MAX_EVENTS): String {
        val lines = existing.split('\n').filter { it.isNotBlank() }.toMutableList()
        lines.add(line)
        val kept = if (lines.size > max) lines.subList(lines.size - max, lines.size) else lines
        return kept.joinToString("\n")
    }

    /** Where the reader starts: a saved position inside the list, else the start. */
    fun startIndex(snapshot: QuranLockSnapshot, saved: Int): Int =
        if (saved in snapshot.ayahs.indices) saved else snapshot.startIndex

    /** Whole minutes left of today's target (rounded up), 0 when reached. */
    fun minutesLeft(targetSeconds: Int, doneSeconds: Int, activeSeconds: Long): Int {
        val left = targetSeconds - doneSeconds - activeSeconds
        if (left <= 0) return 0
        return ((left + 59) / 60).toInt()
    }

    fun targetReached(targetSeconds: Int, doneSeconds: Int, activeSeconds: Long): Boolean =
        targetSeconds > 0 && doneSeconds + activeSeconds >= targetSeconds

    fun localize(value: Int, digits: String): String {
        if (digits.length != 10) return value.toString()
        val sb = StringBuilder()
        for (ch in value.toString()) {
            val d = ch - '0'
            sb.append(if (d in 0..9) digits[d] else ch)
        }
        return sb.toString()
    }

    /** Seconds as m:ss in the app's digits ("২:০৫"). */
    fun clock(seconds: Long, digits: String): String {
        val safe = if (seconds < 0) 0L else seconds
        val m = (safe / 60).toInt()
        val sec = (safe % 60).toInt()
        val ss = if (sec < 10) localize(0, digits) + localize(sec, digits) else localize(sec, digits)
        return localize(m, digits) + ":" + ss
    }

    /** The listen request for an ayah: from it to the snapshot's last ayah. */
    fun listenArgs(snapshot: QuranLockSnapshot?, surah: Int, ayah: Int, source: String): JSONObject {
        val o = JSONObject()
        o.put("s", surah)
        o.put("a", ayah)
        o.put("source", source)
        o.put("at", System.currentTimeMillis())
        if (snapshot != null) {
            val last = snapshot.ayahs.last()
            o.put("es", last.surah)
            o.put("ea", last.ayah)
            o.put("bn", snapshot.bangla)
        }
        return o
    }

    fun event(kind: String, vararg pairs: Pair<String, Any?>): JSONObject {
        val o = JSONObject()
        o.put("kind", kind)
        for ((k, v) in pairs) if (v != null) o.put(k, v)
        return o
    }
}

/** The `iam/quran_lock` channel; registered on every engine of the app. */
internal object QuranLockChannel {
    const val NAME = "iam/quran_lock"
    private const val TAG = "IamQuranLock"

    private var channel: MethodChannel? = null
    private var messenger: BinaryMessenger? = null

    /** The app's Dart side answers "listen" on [channel]. */
    @Volatile
    private var attached = false

    /**
     * What the app's one shared player does with a recitation the lock screen
     * started (the app reports it): active (still ours), playing, and the
     * ayah. The open reader shows it and follows the ayah.
     */
    @Volatile
    var audioActive = false
        private set

    @Volatile
    var audioPlaying = false
        private set

    @Volatile
    var audioSurah = 0
        private set

    @Volatile
    var audioAyah = 0
        private set

    /** The open reader, told on the main thread when [audioPlaying] or the ayah changes. */
    var audioListener: (() -> Unit)? = null

    fun register(context: Context, binaryMessenger: BinaryMessenger) {
        val app = context.applicationContext
        if (messenger !== binaryMessenger) {
            // A new engine: its Dart side has not attached yet.
            attached = false
            messenger = binaryMessenger
        }
        val ch = MethodChannel(binaryMessenger, NAME)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "setSnapshot" -> {
                        val json = call.argument<String>("json")
                        if (json == null || QuranLockPolicy.parseSnapshot(json) == null) {
                            result.success(false)
                        } else {
                            QuranLockStore.setSnapshot(app, json)
                            result.success(true)
                        }
                    }
                    "clear" -> {
                        QuranLockStore.clear(app)
                        QuranLockNotifier.cancel(app)
                        result.success(null)
                    }
                    "openReader" -> {
                        val variant = call.argument<String>("variant") ?: "native"
                        result.success(openReader(app, variant, source = "devpage"))
                    }
                    "postNotification" -> {
                        val delay = (call.argument<Number>("delayMillis") ?: 0).toLong()
                        val full = call.argument<Boolean>("fullScreen") ?: false
                        if (delay <= 0) {
                            result.success(QuranLockNotifier.post(app, full))
                        } else {
                            QuranLockNotifier.schedule(app, delay, full)
                            result.success(true)
                        }
                    }
                    "cancelNotification" -> {
                        QuranLockNotifier.cancel(app)
                        result.success(null)
                    }
                    "status" -> result.success(status(app))
                    "drainEvents" -> result.success(QuranLockStore.drainEvents(app))
                    "openFullScreenSettings" -> result.success(openFullScreenSettings(app))
                    "openNotificationSettings" -> result.success(openNotificationSettings(app))
                    "attach" -> {
                        attached = true
                        val pending = QuranLockStore.takePendingListen(app)
                        result.success(pending?.let { jsonToMap(it) })
                    }
                    "takePendingOpen" -> {
                        val pending = QuranLockStore.takePendingOpen(app)
                        result.success(pending?.let { jsonToMap(it) })
                    }
                    "audioState" -> {
                        audioActive = call.argument<Boolean>("active") ?: false
                        audioPlaying = call.argument<Boolean>("playing") ?: false
                        audioSurah = call.argument<Int>("s") ?: 0
                        audioAyah = call.argument<Int>("a") ?: 0
                        audioListener?.invoke()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (error: Throwable) {
                Log.w(TAG, "${call.method} failed", error)
                result.error("quran_lock", error.message, null)
            }
        }
    }

    /**
     * Plays from the ayah on the app's one shared player. When the app's Dart
     * side is not running, the press is kept and the app's engine is started
     * the way audio_service starts it for a headset button; the app plays it
     * once it attaches (within two minutes).
     */
    fun requestListen(context: Context, args: JSONObject) {
        val app = context.applicationContext
        val ch = channel
        if (ch != null && attached) {
            Handler(Looper.getMainLooper()).post {
                ch.invokeMethod("listen", jsonToMap(args))
            }
            return
        }
        QuranLockStore.setPendingListen(app, args)
        Handler(Looper.getMainLooper()).post {
            try {
                val engine = AudioServicePlugin.getFlutterEngine(app)
                register(app, engine.dartExecutor.binaryMessenger)
            } catch (error: Throwable) {
                Log.w(TAG, "engine start for listen failed", error)
            }
        }
    }

    /** Pause or play the lock screen's recitation on the shared player. */
    fun requestToggle() {
        val ch = channel ?: return
        if (!attached) return
        Handler(Looper.getMainLooper()).post {
            ch.invokeMethod("audioToggle", null)
        }
    }

    /**
     * "Open in the app" at an ayah: told to the running app now, else kept
     * until the app starts and asks (takePendingOpen).
     */
    fun requestOpen(context: Context, surah: Int, ayah: Int) {
        val ch = channel
        if (ch != null && attached) {
            val args = mapOf("s" to surah, "a" to ayah)
            Handler(Looper.getMainLooper()).post {
                ch.invokeMethod("open", args)
            }
            return
        }
        QuranLockStore.setPendingOpen(context.applicationContext, surah, ayah)
    }

    fun openReader(context: Context, variant: String, source: String): Boolean {
        val cls = if (variant == "flutter") QuranLockFlutterActivity::class.java else QuranLockSessionActivity::class.java
        val intent = Intent(context, cls)
            .putExtra(QuranLockSessionActivity.EXTRA_SOURCE, source)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return try {
            context.startActivity(intent)
            true
        } catch (error: Throwable) {
            Log.w(TAG, "open reader failed", error)
            false
        }
    }

    private fun status(context: Context): Map<String, Any?> {
        val nm = NotificationManagerCompat.from(context)
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        fun secureInt(name: String): Int = try {
            Settings.Secure.getInt(context.contentResolver, name)
        } catch (_: Throwable) {
            -1
        }
        val channelEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .getNotificationChannel(QuranLockNotifier.CHANNEL_ID)
            ch == null || ch.importance != NotificationManager.IMPORTANCE_NONE
        } else {
            true
        }
        return mapOf(
            "sdk" to Build.VERSION.SDK_INT,
            "manufacturer" to (Build.MANUFACTURER ?: ""),
            "notificationsEnabled" to nm.areNotificationsEnabled(),
            "channelEnabled" to channelEnabled,
            "canUseFullScreenIntent" to QuranLockNotifier.canUseFullScreenIntent(context),
            "keyguardSecure" to km.isKeyguardSecure,
            "keyguardLocked" to km.isKeyguardLocked,
            "lockScreenNotifications" to secureInt("lock_screen_show_notifications"),
            "lockScreenPrivate" to secureInt("lock_screen_allow_private_notifications"),
            "exactAlarms" to (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()),
            "engineAttached" to attached,
            "hasSnapshot" to (QuranLockStore.snapshot(context) != null),
        )
    }

    private fun openFullScreenSettings(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < 34) return false
        return try {
            context.startActivity(
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
                    .setData(android.net.Uri.parse("package:${context.packageName}"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun openNotificationSettings(context: Context): Boolean = try {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                .putExtra(Settings.EXTRA_CHANNEL_ID, QuranLockNotifier.CHANNEL_ID)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(android.net.Uri.parse("package:${context.packageName}"))
        }
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (_: Throwable) {
        false
    }

    fun jsonToMap(o: JSONObject): Map<String, Any?> {
        val map = HashMap<String, Any?>()
        val it = o.keys()
        while (it.hasNext()) {
            val k = it.next()
            map[k] = o.opt(k)
        }
        return map
    }
}

/** The journey notification (prototype B) and its full-screen variant (D). */
internal object QuranLockNotifier {
    const val CHANNEL_ID = "iam_quran_journey_v1"

    /**
     * Full-screen intents open only from a high-importance channel, so the
     * full-screen post has a channel of its own (J0 test 12).
     */
    const val CHANNEL_FULL_SCREEN_ID = "iam_quran_journey_fs_v1"
    const val NOTIFICATION_ID = 76200
    private const val REQ_READ = 76201
    private const val REQ_LISTEN = 76202
    private const val REQ_LATER = 76203
    private const val REQ_POST = 76204
    const val SNOOZE_MILLIS = 10 * 60 * 1000L

    fun canUseFullScreenIntent(context: Context): Boolean =
        if (Build.VERSION.SDK_INT >= 34) {
            (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .canUseFullScreenIntent()
        } else {
            true
        }

    private fun ensureChannel(context: Context, bangla: Boolean, fullScreen: Boolean) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val id = if (fullScreen) CHANNEL_FULL_SCREEN_ID else CHANNEL_ID
        if (nm.getNotificationChannel(id) != null) return
        val name = if (fullScreen) {
            if (bangla) "দৈনিক কুরআন জার্নি (পুরো পর্দা)" else "Daily Quran Journey (full screen)"
        } else {
            if (bangla) "দৈনিক কুরআন জার্নি" else "Daily Quran Journey"
        }
        val ch = NotificationChannel(
            id,
            name,
            if (fullScreen) NotificationManager.IMPORTANCE_HIGH else NotificationManager.IMPORTANCE_DEFAULT,
        )
        ch.setShowBadge(false)
        // Quran text is nothing private: shown on the lock screen in full
        // unless the phone hides all notification content.
        ch.lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
        nm.createNotificationChannel(ch)
    }

    private fun flags(): Int = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

    fun post(context: Context, fullScreen: Boolean): Boolean {
        val snap = QuranLockStore.snapshot(context) ?: return false
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) return false
        val asFullScreen = fullScreen && canUseFullScreenIntent(context)
        ensureChannel(context, snap.bangla, asFullScreen)
        val channelId = if (asFullScreen) CHANNEL_FULL_SCREEN_ID else CHANNEL_ID
        val current = snap.ayahs[QuranLockPolicy.startIndex(snap, QuranLockStore.position(context))]
        // A tap on the card opens the reader over the lock screen (no unlock):
        // the system lets a content tap show a show-when-locked activity. A
        // button that opens an activity always asks to unlock, so "read" is
        // the card itself, not a button (J0 test 4).
        val read = PendingIntent.getActivity(
            context,
            REQ_READ,
            Intent(context, QuranLockSessionActivity::class.java)
                .putExtra(QuranLockSessionActivity.EXTRA_SOURCE, if (fullScreen) "fullscreen" else "notification")
                .putExtra(QuranLockSessionActivity.EXTRA_WAKE, fullScreen)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            flags(),
        )
        val listen = PendingIntent.getBroadcast(
            context,
            REQ_LISTEN,
            Intent(context, QuranLockActionReceiver::class.java).setAction(QuranLockActionReceiver.ACTION_LISTEN),
            flags(),
        )
        val later = PendingIntent.getBroadcast(
            context,
            REQ_LATER,
            Intent(context, QuranLockActionReceiver::class.java).setAction(QuranLockActionReceiver.ACTION_SNOOZE),
            flags(),
        )
        val minutes = QuranLockPolicy.minutesLeft(snap.targetSeconds, snap.doneSeconds, 0)
        val title = snap.label("title", "Today's Quran") +
            if (minutes > 0) " · " + snap.label("minutesLeft", "{m} min left")
                .replace("{m}", QuranLockPolicy.localize(minutes, snap.digits)) else ""
        val tap = snap.label("tapToRead", if (snap.bangla) "পড়তে কার্ডে চাপুন" else "Tap to read")
        val body = current.label + (current.translation?.let { "\n" + it } ?: "") + "\n" + tap
        val listenLabel = snap.label("listen", "Listen")
        val laterLabel = snap.label("later", if (snap.bangla) "১০ মিনিট পরে" else "In 10 min")
        val notification = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Android 12+: buttons say outright that they need no unlock
            // (a broadcast, nothing shown), where the phone honours it.
            val icon = android.graphics.drawable.Icon.createWithResource(context, R.drawable.ic_stat_notification)
            val b = android.app.Notification.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_stat_notification)
                .setContentTitle(title)
                .setContentText(current.label)
                .setStyle(android.app.Notification.BigTextStyle().bigText(body))
                .setCategory(android.app.Notification.CATEGORY_REMINDER)
                .setVisibility(android.app.Notification.VISIBILITY_PUBLIC)
                .setContentIntent(read)
                .setAutoCancel(true)
                .addAction(
                    android.app.Notification.Action.Builder(icon, listenLabel, listen)
                        .setAuthenticationRequired(false)
                        .build(),
                )
                .addAction(
                    android.app.Notification.Action.Builder(icon, laterLabel, later)
                        .setAuthenticationRequired(false)
                        .build(),
                )
            if (asFullScreen) b.setFullScreenIntent(read, true)
            b.build()
        } else {
            val b = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.drawable.ic_stat_notification)
                .setContentTitle(title)
                .setContentText(current.label)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setContentIntent(read)
                .setAutoCancel(true)
                .addAction(0, listenLabel, listen)
                .addAction(0, laterLabel, later)
            if (asFullScreen) {
                b.setFullScreenIntent(read, true)
                b.setPriority(NotificationCompat.PRIORITY_HIGH)
            }
            b.build()
        }
        return try {
            NotificationManagerCompat.from(context).notify(NOTIFICATION_ID, notification)
            true
        } catch (error: SecurityException) {
            Log.w("IamQuranLock", "notify refused", error)
            false
        }
    }

    fun schedule(context: Context, delayMillis: Long, fullScreen: Boolean) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = PendingIntent.getBroadcast(
            context,
            REQ_POST,
            Intent(context, QuranLockActionReceiver::class.java)
                .setAction(QuranLockActionReceiver.ACTION_POST)
                .putExtra(QuranLockActionReceiver.EXTRA_FULL_SCREEN, fullScreen),
            flags(),
        )
        val at = System.currentTimeMillis() + delayMillis
        // Exact only when the app already may (reminders); never asks for it.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    fun cancel(context: Context) {
        NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
    }
}

class QuranLockActionReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_POST = "com.amaltracker.app.QURAN_LOCK_POST"
        const val ACTION_LISTEN = "com.amaltracker.app.QURAN_LOCK_LISTEN"
        const val ACTION_SNOOZE = "com.amaltracker.app.QURAN_LOCK_SNOOZE"
        const val EXTRA_FULL_SCREEN = "full_screen"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        when (intent.action) {
            ACTION_POST -> QuranLockNotifier.post(app, intent.getBooleanExtra(EXTRA_FULL_SCREEN, false))
            ACTION_LISTEN -> {
                QuranLockNotifier.cancel(app)
                val snap = QuranLockStore.snapshot(app) ?: return
                val ayah = snap.ayahs[QuranLockPolicy.startIndex(snap, QuranLockStore.position(app))]
                QuranLockStore.appendEvent(
                    app,
                    QuranLockPolicy.event("listen", "s" to ayah.surah, "a" to ayah.ayah, "source" to "notification"),
                )
                QuranLockChannel.requestListen(app, QuranLockPolicy.listenArgs(snap, ayah.surah, ayah.ayah, "notification"))
            }
            ACTION_SNOOZE -> {
                QuranLockNotifier.cancel(app)
                QuranLockStore.appendEvent(app, QuranLockPolicy.event("snoozed", "source" to "notification"))
                QuranLockNotifier.schedule(app, QuranLockNotifier.SNOOZE_MILLIS, fullScreen = false)
            }
        }
    }
}

/** Prototype A, native: the reader over the lock screen. */
class QuranLockSessionActivity : Activity() {
    companion object {
        const val EXTRA_SOURCE = "source"
        const val EXTRA_WAKE = "wake"
    }

    private val handler = Handler(Looper.getMainLooper())
    private val audioCallback: () -> Unit = { runOnUiThread { onAudio() } }
    private var snapshot: QuranLockSnapshot? = null
    private var index = 0
    private var running = false
    private var activeMillis = 0L
    private var runningSince = 0L
    private var flushedSeconds = 0L
    private var createdAt = 0L
    private var firstFrameSent = false

    /**
     * The reader follows the recited ayah until the reader pages away on its
     * own; "listen" then starts from the ayah on screen (the owner,
     * 2026-12-24), and following starts again.
     */
    private var following = true

    private lateinit var surahView: TextView
    private lateinit var leftView: TextView
    private lateinit var arabicView: TextView
    private lateinit var translationView: TextView
    private lateinit var reachedView: TextView
    private lateinit var startButton: Button
    private lateinit var listenButton: Button
    private lateinit var prevButton: Button
    private lateinit var nextButton: Button
    private lateinit var scroll: ScrollView

    private val screenOff = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            // Screen off: the reading time stops and the reader closes, so the
            // next opening starts fresh (and never lingers behind the lock).
            close(reason = "screen_off")
        }
    }

    private val tick = object : Runnable {
        override fun run() {
            updateHeader()
            if (running) handler.postDelayed(this, 1000)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        createdAt = SystemClock.elapsedRealtime()
        super.onCreate(savedInstanceState)
        val wake = intent?.getBooleanExtra(EXTRA_WAKE, false) ?: false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(wake)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    if (wake) WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON else 0,
            )
        }
        val snap = QuranLockStore.snapshot(this)
        snapshot = snap
        if (snap == null) {
            // No snapshot yet: the app has to be opened once (English and
            // Bangla, since there is no snapshot to say which).
            setContentView(messageView("Open the app once, then try again.\nঅ্যাপটি একবার খুলুন, তারপর আবার চেষ্টা করুন।"))
            return
        }
        index = QuranLockPolicy.startIndex(snap, QuranLockStore.position(this))
        window.setBackgroundDrawable(ColorDrawable(snap.palette.background))
        setContentView(buildViews(snap))
        applyInsets(snap)
        showAyah()
        // The recitation this screen started plays on the app's one player;
        // the app tells us what it does, and the reader follows the ayah.
        QuranLockChannel.audioListener = audioCallback
        updateListenButton()
        window.decorView.post {
            if (!firstFrameSent) {
                firstFrameSent = true
                QuranLockStore.appendEvent(
                    this,
                    QuranLockPolicy.event(
                        "opened",
                        "variant" to "native",
                        "millis" to (SystemClock.elapsedRealtime() - createdAt),
                        "source" to (intent?.getStringExtra(EXTRA_SOURCE) ?: "unknown"),
                    ),
                )
            }
        }
        val filter = IntentFilter(Intent.ACTION_SCREEN_OFF)
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(screenOff, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(screenOff, filter)
        }
    }

    private fun dp(v: Float): Int =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, resources.displayMetrics).toInt()

    private fun messageView(text: String): View {
        val t = TextView(this)
        t.text = text
        t.gravity = Gravity.CENTER
        t.setPadding(dp(24f), dp(24f), dp(24f), dp(24f))
        t.setOnClickListener { finish() }
        return t
    }

    private fun arabicTypeface(snap: QuranLockSnapshot): Typeface? {
        val asset = snap.fontAsset ?: return null
        return try {
            // Flutter keeps the app's assets under flutter_assets/ in the APK.
            Typeface.createFromAsset(assets, "flutter_assets/$asset")
        } catch (error: Throwable) {
            Log.w("IamQuranLock", "font $asset not loaded", error)
            null
        }
    }

    private fun buildViews(snap: QuranLockSnapshot): View {
        val p = snap.palette
        val root = LinearLayout(this)
        root.orientation = LinearLayout.VERTICAL
        root.setBackgroundColor(p.background)

        // Header: title, surah · ayah, minutes left, close.
        val header = LinearLayout(this)
        header.orientation = LinearLayout.HORIZONTAL
        header.gravity = Gravity.CENTER_VERTICAL
        header.setPadding(dp(20f), dp(12f), dp(8f), dp(4f))
        val titles = LinearLayout(this)
        titles.orientation = LinearLayout.VERTICAL
        val title = TextView(this)
        title.text = snap.label("title", "Today's Quran")
        title.setTextColor(p.muted)
        title.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
        surahView = TextView(this)
        surahView.setTextColor(p.text)
        surahView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
        surahView.setTypeface(surahView.typeface, Typeface.BOLD)
        titles.addView(title)
        titles.addView(surahView)
        header.addView(titles, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        leftView = TextView(this)
        leftView.setTextColor(p.accent)
        leftView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
        header.addView(leftView)
        val close = Button(this)
        close.text = "✕"
        close.contentDescription = snap.label("close", "Close")
        close.setTextColor(p.muted)
        close.background = null
        close.minWidth = dp(48f)
        close.setOnClickListener { close(reason = "close") }
        header.addView(close, LinearLayout.LayoutParams(dp(48f), dp(48f)))
        root.addView(header)

        // The ayah.
        scroll = ScrollView(this)
        val body = LinearLayout(this)
        body.orientation = LinearLayout.VERTICAL
        body.setPadding(dp(24f), dp(16f), dp(24f), dp(24f))
        arabicView = TextView(this)
        arabicView.setTextColor(p.text)
        arabicView.setTextSize(TypedValue.COMPLEX_UNIT_SP, snap.arabicSize)
        arabicView.gravity = Gravity.CENTER
        arabicView.textDirection = View.TEXT_DIRECTION_RTL
        arabicView.setLineSpacing(0f, 1.6f)
        arabicTypeface(snap)?.let { arabicView.typeface = it }
        translationView = TextView(this)
        translationView.setTextColor(p.muted)
        translationView.setTextSize(TypedValue.COMPLEX_UNIT_SP, snap.translationSize)
        translationView.gravity = Gravity.CENTER
        translationView.setLineSpacing(0f, 1.4f)
        translationView.setPadding(0, dp(20f), 0, 0)
        reachedView = TextView(this)
        reachedView.setTextColor(p.accent)
        reachedView.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
        reachedView.gravity = Gravity.CENTER
        reachedView.setPadding(0, dp(20f), 0, 0)
        reachedView.text = snap.label("targetReached", "Today's goal is reached.")
        reachedView.visibility = View.GONE
        body.addView(arabicView)
        body.addView(translationView)
        body.addView(reachedView)
        scroll.addView(body)
        root.addView(scroll, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))

        // Controls: previous, start/pause, listen, next; "open in the app".
        val bar = LinearLayout(this)
        bar.orientation = LinearLayout.HORIZONTAL
        bar.gravity = Gravity.CENTER_VERTICAL
        bar.setPadding(dp(12f), dp(8f), dp(12f), dp(4f))
        val line = View(this)
        line.setBackgroundColor(p.border)
        root.addView(line, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(1f)))
        prevButton = textButton("‹", snap.label("previous", "Previous"), p.text) { go(-1) }
        nextButton = textButton("›", snap.label("next", "Next"), p.text) { go(1) }
        startButton = Button(this)
        startButton.setTextColor(p.onAccent)
        startButton.isAllCaps = false
        startButton.background = rounded(p.accent, p.accent)
        startButton.setOnClickListener { if (running) pause() else start() }
        val listen = Button(this)
        listenButton = listen
        listen.text = snap.label("listen", "Listen")
        listen.isAllCaps = false
        listen.setTextColor(p.text)
        listen.background = rounded(0, p.border)
        listen.setOnClickListener {
            if (QuranLockChannel.audioActive && onRecitedAyah()) {
                QuranLockChannel.requestToggle()
            } else {
                // Nothing of ours plays, or the reader is on another ayah:
                // recite from the ayah on screen.
                following = true
                listen()
            }
        }
        bar.addView(prevButton, LinearLayout.LayoutParams(dp(48f), dp(48f)))
        bar.addView(startButton, LinearLayout.LayoutParams(0, dp(48f), 1f))
        val gap = View(this)
        bar.addView(gap, LinearLayout.LayoutParams(dp(8f), 1))
        bar.addView(listen, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dp(48f)))
        bar.addView(nextButton, LinearLayout.LayoutParams(dp(48f), dp(48f)))
        root.addView(bar)
        // "Later" and "open in the app", side by side.
        val links = LinearLayout(this)
        links.orientation = LinearLayout.HORIZONTAL
        val later = Button(this)
        later.text = snap.label("later", if (snap.bangla) "১০ মিনিট পরে" else "In 10 min")
        later.isAllCaps = false
        later.setTextColor(p.muted)
        later.background = null
        later.setOnClickListener { later() }
        val open = Button(this)
        open.text = snap.label("openApp", "Open in the app")
        open.isAllCaps = false
        open.setTextColor(p.muted)
        open.background = null
        open.setOnClickListener { openApp() }
        links.addView(later, LinearLayout.LayoutParams(0, dp(48f), 1f))
        links.addView(open, LinearLayout.LayoutParams(0, dp(48f), 1f))
        root.addView(links, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(48f)))
        return root
    }

    private fun rounded(fill: Int, stroke: Int): GradientDrawable {
        val d = GradientDrawable()
        d.cornerRadius = dp(24f).toFloat()
        d.setColor(fill)
        d.setStroke(dp(1f), stroke)
        return d
    }

    private fun textButton(text: String, description: String, color: Int, onClick: () -> Unit): Button {
        val b = Button(this)
        b.text = text
        b.contentDescription = description
        b.setTextColor(color)
        b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
        b.background = null
        b.setOnClickListener { onClick() }
        return b
    }

    private fun applyInsets(snap: QuranLockSnapshot) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            val content = window.decorView.findViewById<View>(android.R.id.content) ?: return
            content.setOnApplyWindowInsetsListener { view, insets ->
                try {
                    val bars = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
                    view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
                } catch (_: Throwable) {
                }
                insets
            }
            content.requestApplyInsets()
        } else {
            @Suppress("DEPRECATION")
            window.statusBarColor = snap.palette.background
            @Suppress("DEPRECATION")
            window.navigationBarColor = snap.palette.background
        }
    }

    private fun activeSeconds(): Long {
        val extra = if (running) SystemClock.elapsedRealtime() - runningSince else 0L
        return (activeMillis + extra) / 1000
    }

    private fun showAyah() {
        val snap = snapshot ?: return
        val a = snap.ayahs[index]
        surahView.text = a.label
        arabicView.text = a.arabic
        translationView.text = a.translation ?: ""
        translationView.visibility = if (a.translation == null) View.GONE else View.VISIBLE
        prevButton.isEnabled = index > 0
        nextButton.isEnabled = index < snap.ayahs.size - 1
        prevButton.alpha = if (prevButton.isEnabled) 1f else 0.35f
        nextButton.alpha = if (nextButton.isEnabled) 1f else 0.35f
        scroll.scrollTo(0, 0)
        updateHeader()
        if (::listenButton.isInitialized) updateListenButton()
    }

    private fun updateHeader() {
        val snap = snapshot ?: return
        val active = activeSeconds()
        val reached = QuranLockPolicy.targetReached(snap.targetSeconds, snap.doneSeconds, active)
        val minutes = QuranLockPolicy.minutesLeft(snap.targetSeconds, snap.doneSeconds, active)
        val left = if (reached) "✓" else snap.label("minutesLeft", "{m} min left")
            .replace("{m}", QuranLockPolicy.localize(minutes, snap.digits))
        // While reading (or after), this opening's own time, so a tap on
        // "start" is seen at once (J0 test 2).
        leftView.text = if (running || activeMillis > 0) {
            QuranLockPolicy.clock(active, snap.digits) + " · " + left
        } else {
            left
        }
        reachedView.visibility = if (reached) View.VISIBLE else View.GONE
        startButton.text = when {
            running -> snap.label("pause", "Pause")
            activeMillis > 0 -> snap.label("resume", "Resume")
            else -> snap.label("start", "Start")
        }
    }

    private fun start() {
        if (running) return
        running = true
        runningSince = SystemClock.elapsedRealtime()
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        handler.post(tick)
    }

    private fun pause() {
        if (!running) return
        activeMillis += SystemClock.elapsedRealtime() - runningSince
        running = false
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        flushTime()
        updateHeader()
    }

    private fun flushTime() {
        val snap = snapshot ?: return
        val seconds = activeMillis / 1000 - flushedSeconds
        if (seconds <= 0) return
        flushedSeconds += seconds
        val a = snap.ayahs[index]
        QuranLockStore.appendEvent(
            this,
            QuranLockPolicy.event("readSeconds", "seconds" to seconds, "s" to a.surah, "a" to a.ayah, "variant" to "native"),
        )
    }

    private fun go(step: Int) {
        val snap = snapshot ?: return
        val next = (index + step).coerceIn(0, snap.ayahs.size - 1)
        if (next == index) return
        index = next
        // Paging by hand while something plays: stay on the reader's ayah.
        if (QuranLockChannel.audioActive) following = false
        QuranLockStore.setPosition(this, index)
        val a = snap.ayahs[index]
        QuranLockStore.appendEvent(this, QuranLockPolicy.event("position", "s" to a.surah, "a" to a.ayah, "variant" to "native"))
        showAyah()
    }

    private fun listen() {
        val snap = snapshot ?: return
        val a = snap.ayahs[index]
        QuranLockStore.appendEvent(this, QuranLockPolicy.event("listen", "s" to a.surah, "a" to a.ayah, "source" to "reader"))
        QuranLockChannel.requestListen(this, QuranLockPolicy.listenArgs(snap, a.surah, a.ayah, "reader"))
    }

    /** The ayah on screen is the one the recitation is at. */
    private fun onRecitedAyah(): Boolean {
        val a = snapshot?.ayahs?.getOrNull(index) ?: return false
        return a.surah == QuranLockChannel.audioSurah && a.ayah == QuranLockChannel.audioAyah
    }

    private fun updateListenButton() {
        val snap = snapshot ?: return
        if (!::listenButton.isInitialized) return
        listenButton.text = when {
            QuranLockChannel.audioActive && !onRecitedAyah() -> snap.label("listen", "Listen")
            QuranLockChannel.audioActive && QuranLockChannel.audioPlaying ->
                snap.label("pauseListening", if (snap.bangla) "শোনা থামান" else "Pause")
            QuranLockChannel.audioActive ->
                snap.label("resumeListening", if (snap.bangla) "আবার শুনুন" else "Resume")
            else -> snap.label("listen", "Listen")
        }
    }

    private fun onAudio() {
        updateListenButton()
        val snap = snapshot ?: return
        if (!QuranLockChannel.audioActive || !following) return
        val at = snap.ayahs.indexOfFirst {
            it.surah == QuranLockChannel.audioSurah && it.ayah == QuranLockChannel.audioAyah
        }
        if (at >= 0 && at != index) {
            index = at
            QuranLockStore.setPosition(this, index)
            showAyah()
        }
    }

    private fun later() {
        QuranLockStore.appendEvent(this, QuranLockPolicy.event("snoozed", "source" to "reader"))
        QuranLockNotifier.schedule(this, QuranLockNotifier.SNOOZE_MILLIS, fullScreen = false)
        close(reason = "later")
    }

    private fun openApp() {
        pause()
        val snap = snapshot
        val current = snap?.ayahs?.getOrNull(index)
        val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val launch = Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && km.isKeyguardLocked) {
            // The app opens only after the phone's own unlock.
            km.requestDismissKeyguard(
                this,
                object : KeyguardManager.KeyguardDismissCallback() {
                    override fun onDismissSucceeded() {
                        // The app opens the reader at this ayah (J0 test 9).
                        if (current != null) {
                            QuranLockChannel.requestOpen(this@QuranLockSessionActivity, current.surah, current.ayah)
                        }
                        startActivity(launch)
                        close(reason = "open_app")
                    }
                },
            )
        } else {
            if (current != null) QuranLockChannel.requestOpen(this, current.surah, current.ayah)
            startActivity(launch)
            close(reason = "open_app")
        }
    }

    private var closed = false

    private fun close(reason: String) {
        if (closed) return
        closed = true
        pause()
        QuranLockStore.appendEvent(this, QuranLockPolicy.event("closed", "source" to reason, "variant" to "native"))
        finish()
    }

    override fun onPause() {
        super.onPause()
        // Another window on top or the screen going off: time stops.
        pause()
    }

    override fun onDestroy() {
        if (QuranLockChannel.audioListener === audioCallback) QuranLockChannel.audioListener = null
        handler.removeCallbacksAndMessages(null)
        try {
            unregisterReceiver(screenOff)
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }
}

/** Prototype A, Flutter: the same reader drawn by a small Flutter engine. */
class QuranLockFlutterActivity : FlutterActivity() {
    private var createdAt = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        createdAt = SystemClock.elapsedRealtime()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED)
        }
        super.onCreate(savedInstanceState)
    }

    // A new engine of its own that runs only `quranLockMain` (main.dart).
    override fun getDartEntrypointFunctionName(): String = "quranLockMain"

    override fun getCachedEngineId(): String? = null

    override fun provideFlutterEngine(context: Context): FlutterEngine? = null

    override fun shouldDestroyEngineWithHost(): Boolean = true

    // No plugins: this engine reads only the snapshot (not super, which would
    // register every plugin of the app on it).
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        val app = applicationContext
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "iam/quran_lock_ui")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getSnapshot" -> result.success(QuranLockStore.snapshotJson(app))
                    "firstFrame" -> {
                        QuranLockStore.appendEvent(
                            app,
                            QuranLockPolicy.event(
                                "opened",
                                "variant" to "flutter",
                                "millis" to (SystemClock.elapsedRealtime() - createdAt),
                                "source" to (intent?.getStringExtra(QuranLockSessionActivity.EXTRA_SOURCE) ?: "unknown"),
                            ),
                        )
                        result.success(null)
                    }
                    "record" -> {
                        val json = call.argument<String>("json")
                        if (json != null) {
                            try {
                                val event = JSONObject(json)
                                QuranLockStore.appendEvent(app, event)
                                if (event.optString("kind") == "position") {
                                    val snap = QuranLockStore.snapshot(app)
                                    val at = snap?.ayahs?.indexOfFirst {
                                        it.surah == event.optInt("s") && it.ayah == event.optInt("a")
                                    } ?: -1
                                    if (at >= 0) QuranLockStore.setPosition(app, at)
                                }
                            } catch (_: Throwable) {
                            }
                        }
                        result.success(null)
                    }
                    "listen" -> {
                        val s = call.argument<Int>("s")
                        val a = call.argument<Int>("a")
                        if (s != null && a != null) {
                            val snap = QuranLockStore.snapshot(app)
                            QuranLockStore.appendEvent(app, QuranLockPolicy.event("listen", "s" to s, "a" to a, "source" to "reader"))
                            QuranLockChannel.requestListen(app, QuranLockPolicy.listenArgs(snap, s, a, "reader"))
                        }
                        result.success(null)
                    }
                    "close" -> {
                        QuranLockStore.appendEvent(app, QuranLockPolicy.event("closed", "source" to "close", "variant" to "flutter"))
                        result.success(null)
                        finish()
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
