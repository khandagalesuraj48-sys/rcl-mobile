package si.sketchline.lion

import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/* (3.256.0 – his order of 26-12-2026: "Smart Attendance Reminder … Rapido Captain sarkhe popup, sound, vibration … shift chya 30 minute adhi pasun cutoff paryant dar 10 minitani … Mark Attendance ani
 * Ignore … app closed / screen locked"; his pictures Attendance_Reminder_1: "yess hech banaw") THE ATTENDANCE REMINDER, MADE BY THE PHONE ITSELF (lib/core/attend_remind.dart, channel "sl/remind").
 *   set {plan}  the whole plan of the coming days (JSON – the times, the words in his language). Only the next two moments are given to Android's alarm clock; each one that comes gives the next.
 *               Kept on the phone: after a restart, an update of the app or a change of the clock it is set again. '' = none (IN / OUT marked, the reminder OFF, signed out).
 *   At a moment: the screen off or locked → the full screen over the lock (RemindActivity); another app in use → the same as a card over it, where "Display over other apps" is allowed; else –
 *               and whenever Android does not let the screen come – Android's own loud notification with the same two buttons. Sound and vibration for 40 seconds, then a quiet notification stays.
 *   Mark Attendance → the app, on the marking page. Ignore → this one ends; the next planned one comes. A new plan without this moment (he marked it) takes everything away.
 *   test        the same at once, marked TEST (the page "Attendance alerts"); a test sent by HR (Firebase, RemindPush) – the phone answers HR how it was shown (rcl-portal api/att-ack).
 *   health      what Android lets the app read of what it needs; open – Android's own page of one setting.
 * Nothing of it can stop IN / OUT: every step is on its own, a fault = no reminder, never more. A force-stopped app gets no alarm (Android's own rule) until it is opened. */
object RemindKit {
    private const val PREF = "sl_remind"
    const val CH = "sl_attend_1"      // loud: its own sound, high importance
    const val CH_QUIET = "sl_attend_q"
    private const val ID = 7301
    private const val ID_QUIET = 7302
    const val RING_MS = 40000L
    private val IST: TimeZone = TimeZone.getTimeZone("Asia/Kolkata")
    /** what MainActivity was opened with by "Mark Attendance": kind, test – taken once by the app */
    @Volatile var opened: Map<String, Any>? = null
    @Volatile var onOpen: (() -> Unit)? = null

    private fun pref(ctx: Context) = ctx.applicationContext.getSharedPreferences(PREF, Context.MODE_PRIVATE)
    fun hm(ms: Long): String = SimpleDateFormat("hh:mm a", Locale.ENGLISH).apply { timeZone = IST }.format(Date(ms))

    /* ---------------- the plan ---------------- */
    fun set(ctx: Context, plan: String): Boolean {
        pref(ctx).edit().putString("plan", plan).apply()
        schedule(ctx)
        // what is on the screen or in the shade for a moment that is not in the plan any more (he marked it): away
        val on = pref(ctx).getString("on", "") ?: ""
        if (on.isNotEmpty() && find(ctx, on.substringAfter('|').toLongOrNull() ?: 0L) == null) { clear(ctx); RemindActivity.close() }
        return true
    }
    private fun sessions(ctx: Context): List<JSONObject> = try {
        val a = JSONObject(pref(ctx).getString("plan", "") ?: "").optJSONArray("s") ?: JSONArray()
        (0 until a.length()).map { a.getJSONObject(it) }
    } catch (e: Throwable) { emptyList() }
    private fun times(s: JSONObject): List<Long> { val a = s.optJSONArray("t") ?: return emptyList(); return (0 until a.length()).map { a.optLong(it) } }
    private fun find(ctx: Context, at: Long): JSONObject? = sessions(ctx).firstOrNull { times(it).contains(at) }

    private fun alarm(ctx: Context, n: Int, at: Long): PendingIntent = PendingIntent.getBroadcast(ctx, 7300 + n, Intent(ctx, RemindReceiver::class.java).setAction("sl.remind.alarm$n").putExtra("at", at),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    fun exact(ctx: Context): Boolean = Build.VERSION.SDK_INT < 31 || (ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager).canScheduleExactAlarms()

    /** the next two moments after now (and after the one that came last) */
    fun schedule(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val next = sessions(ctx).flatMap { times(it) }.filter { it > now }.sorted().take(2)
        for (n in 0..1) {
            val at = next.getOrNull(n)
            val pi = alarm(ctx, n, at ?: 0L)
            try {
                if (at == null) am.cancel(pi)
                else if (exact(ctx)) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)      // (Android may hold it back some minutes – "Exact time" is off)
            } catch (e: Throwable) { /* no alarm: the app's own page says what is off */ }
        }
    }

    /** a moment came: the next ones first, then this one – once, and only while it still makes sense */
    fun came(ctx: Context, at: Long, done: () -> Unit) {
        schedule(ctx)
        val s = find(ctx, at)
        val now = System.currentTimeMillis()
        val last = pref(ctx).getLong("last", 0L)
        if (s == null || now > s.optLong("end") + 60000L || (last >= at && last < now + 60000L)) { done(); return }      // (not a moment of today's plan · too late · shown already)
        pref(ctx).edit().putLong("last", at).apply()
        val w = try { JSONObject(pref(ctx).getString("plan", "") ?: "").optJSONObject("w") ?: JSONObject() } catch (e: Throwable) { JSONObject() }
        val b = Bundle()
        for (k in arrayOf("kind", "title", "sub", "short", "boxt", "box")) b.putString(k, s.optString(k))
        for (k in arrayOf("head", "left", "late", "mins", "mark", "ignore", "nextt", "test")) if (w.optString(k).isNotEmpty()) b.putString(k, w.optString(k))
        b.putLong("goal", s.optLong("goal")); b.putLong("end", s.optLong("end")); b.putLong("at", at)
        b.putLong("next", times(s).filter { it > now }.minOrNull() ?: 0L)
        show(ctx, b, done)
    }

    /* ---------------- shown ---------------- */
    private fun nm(ctx: Context) = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    fun channels(ctx: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val a = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
        nm(ctx).createNotificationChannel(NotificationChannel(CH, "Attendance reminder", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "Mark your IN / OUT – full screen, with sound"; setSound(Uri.parse("android.resource://" + ctx.packageName + "/" + R.raw.sl_attend), a)
            enableVibration(true); vibrationPattern = longArrayOf(0, 600, 300, 600, 300, 900); lockscreenVisibility = Notification.VISIBILITY_PUBLIC })
        nm(ctx).createNotificationChannel(NotificationChannel(CH_QUIET, "Attendance reminder (quiet)", NotificationManager.IMPORTANCE_LOW).apply {
            description = "Stays after a reminder until IN / OUT is marked"; setSound(null, null); enableVibration(false); lockscreenVisibility = Notification.VISIBILITY_PUBLIC })
    }
    fun locked(ctx: Context): Boolean = (ctx.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager).isKeyguardLocked || !(ctx.getSystemService(Context.POWER_SERVICE) as PowerManager).isInteractive
    fun over(ctx: Context): Boolean = Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(ctx)
    fun full(ctx: Context): Boolean = Build.VERSION.SDK_INT < 34 || nm(ctx).canUseFullScreenIntent()
    private fun allowed(ctx: Context): Boolean = NotificationManagerCompat.from(ctx).areNotificationsEnabled() && (Build.VERSION.SDK_INT < 26 || (nm(ctx).getNotificationChannel(CH)?.importance ?: 4) > 0)

    private fun screen(ctx: Context, b: Bundle, card: Boolean) = Intent(ctx, RemindActivity::class.java).putExtras(b).putExtra("card", card).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_NO_USER_ACTION)
    fun app(ctx: Context, b: Bundle): Intent = Intent(ctx, MainActivity::class.java).setAction("sl.remind.open").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        .putExtra("sl_remind", b.getString("kind") ?: "in").putExtra("sl_test", b.getBoolean("test")).putExtras(tid(b))
    private fun tid(b: Bundle) = Bundle().apply { for (k in arrayOf("t_u", "t_tid", "t_d", "t_k")) b.getString(k)?.let { putString(k, it) } }

    fun note(ctx: Context, b: Bundle, loud: Boolean) {
        channels(ctx)
        val f = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val go = PendingIntent.getActivity(ctx, 7311, app(ctx, b), f)
        val no = PendingIntent.getBroadcast(ctx, 7312, Intent(ctx, RemindReceiver::class.java).setAction("sl.remind.ignore").putExtras(tid(b)), f)
        val quiet = PendingIntent.getBroadcast(ctx, 7313, Intent(ctx, RemindReceiver::class.java).setAction("sl.remind.quiet").putExtra("since", System.currentTimeMillis()).putExtra("b", b), f)
        val n = NotificationCompat.Builder(ctx, if (loud) CH else CH_QUIET).setSmallIcon(R.mipmap.ic_launcher).setContentTitle((if (b.getBoolean("test")) "TEST – " else "") + (b.getString("title") ?: ""))
            .setContentText(b.getString("sub") ?: "").setStyle(NotificationCompat.BigTextStyle().bigText(listOf(b.getString("sub"), b.getString("box")).filter { !it.isNullOrEmpty() }.joinToString("\n")))
            .setContentIntent(go).setAutoCancel(true).setVisibility(NotificationCompat.VISIBILITY_PUBLIC).setColor(0xFF10203F.toInt()).setOnlyAlertOnce(!loud)
            .addAction(0, b.getString("mark") ?: "Mark Attendance", go).addAction(0, b.getString("ignore") ?: "Ignore", no)
        if (loud) {
            n.setCategory(NotificationCompat.CATEGORY_ALARM).setPriority(NotificationCompat.PRIORITY_MAX).setTimeoutAfter(RING_MS + 5000).setDeleteIntent(quiet)
            if (locked(ctx) && full(ctx)) n.setFullScreenIntent(PendingIntent.getActivity(ctx, 7314, screen(ctx, b, false), f), true)
            if (Build.VERSION.SDK_INT < 26) n.setSound(Uri.parse("android.resource://" + ctx.packageName + "/" + R.raw.sl_attend)).setVibrate(longArrayOf(0, 600, 300, 600, 300, 900))
        } else n.setPriority(NotificationCompat.PRIORITY_LOW)
        val x = n.build()
        if (loud && Build.VERSION.SDK_INT >= 26) x.flags = x.flags or Notification.FLAG_INSISTENT      // rings until pressed – at most the 45 seconds above
        try { NotificationManagerCompat.from(ctx).cancel(if (loud) ID_QUIET else ID); NotificationManagerCompat.from(ctx).notify(if (loud) ID else ID_QUIET, x) } catch (e: SecurityException) { /* notifications not allowed */ }
    }
    /** nothing of the reminder in the shade any more */
    fun clear(ctx: Context) { try { nm(ctx).cancel(ID); nm(ctx).cancel(ID_QUIET) } catch (e: Throwable) { /* nothing there */ }; pref(ctx).edit().remove("on").apply() }
    fun hush(ctx: Context) { try { nm(ctx).cancel(ID) } catch (e: Throwable) { /* nothing there */ } }

    fun show(ctx: Context, b: Bundle, done: () -> Unit) {
        val hand = Handler(Looper.getMainLooper())
        try {
            pref(ctx).edit().putString("on", (b.getString("kind") ?: "in") + "|" + b.getLong("at")).apply()
            channels(ctx)
            val dark = locked(ctx)
            RemindActivity.up = false
            val direct = (over(ctx) || (!dark && MainActivity.front)) && (!dark || !full(ctx) || !allowed(ctx))
            if (direct) try { ctx.startActivity(screen(ctx, b, !dark)) } catch (e: Throwable) { /* the notification below */ }
            else note(ctx, b, true)
            // did the screen come? No – Android's own loud notification (and, for a test, HR is told what was seen)
            hand.postDelayed({
                try {
                    if (!RemindActivity.up) {
                        if (direct) note(ctx, b, true)
                        ack(b, if (allowed(ctx)) "notification" else "blocked")
                    }
                } catch (e: Throwable) { /* no reminder, never more */ }
                hand.postDelayed({ done() }, 1200)
            }, 1800)
        } catch (e: Throwable) { done() }
    }

    /** a test sent by HR: the phone's answer – how it was shown, what was pressed (signed for this test and this phone by the Portal) */
    fun ack(b: Bundle, how: String) {
        val u = b.getString("t_u") ?: return
        if (!u.startsWith("https://")) return
        val body = JSONObject().put("t", b.getString("t_tid")).put("d", b.getString("t_d")).put("k", b.getString("t_k")).put("how", how).toString().toByteArray()
        Thread {
            for (n in 0..2) try {
                val c = URL(u).openConnection() as HttpURLConnection
                c.requestMethod = "POST"; c.connectTimeout = 5000; c.readTimeout = 5000; c.doOutput = true; c.setRequestProperty("Content-Type", "application/json")
                c.outputStream.use { it.write(body) }
                val code = c.responseCode; c.disconnect()
                if (code < 500) break
            } catch (e: Throwable) { try { Thread.sleep(700) } catch (x: InterruptedException) { break } }
        }.start()
    }

    /* ---------------- sound and vibration while the screen is up ---------------- */
    private var player: MediaPlayer? = null
    fun ring(ctx: Context) {
        quiet(ctx)
        try {
            val a = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build()
            player = MediaPlayer().apply { setAudioAttributes(a); setDataSource(ctx, Uri.parse("android.resource://" + ctx.packageName + "/" + R.raw.sl_attend)); isLooping = true; prepare(); start() }      // (the ring volume and "silent" of the phone are obeyed)
        } catch (e: Throwable) { player = null }
        try {
            val v = ctx.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            val p = longArrayOf(0, 600, 300, 600, 900)
            if (Build.VERSION.SDK_INT >= 26) v.vibrate(VibrationEffect.createWaveform(p, 0)) else @Suppress("DEPRECATION") v.vibrate(p, 0)
        } catch (e: Throwable) { /* a phone without */ }
    }
    fun quiet(ctx: Context) {
        try { player?.stop() } catch (e: Throwable) { /* not playing */ }
        try { player?.release() } catch (e: Throwable) { /* gone */ }
        player = null
        try { (ctx.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator).cancel() } catch (e: Throwable) { /* none */ }
    }

    /* ---------------- what it needs, as Android says it ---------------- */
    fun health(ctx: Context): Map<String, Any?> {
        channels(ctx)
        val out = HashMap<String, Any?>()
        out["notifications"] = NotificationManagerCompat.from(ctx).areNotificationsEnabled()
        out["sound"] = if (Build.VERSION.SDK_INT >= 26) nm(ctx).getNotificationChannel(CH)?.let { it.importance >= NotificationManager.IMPORTANCE_HIGH && it.sound != null } else true
        out["exact"] = exact(ctx)
        out["full"] = full(ctx)
        out["over"] = over(ctx)
        if (Build.VERSION.SDK_INT >= 23) out["battery"] = (ctx.getSystemService(Context.POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(ctx.packageName)
        if (Build.VERSION.SDK_INT >= 28) out["restricted"] = (ctx.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager).isBackgroundRestricted
        out["location"] = ctx.checkCallingOrSelfPermission(android.Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED
        out["maker"] = Build.MANUFACTURER ?: ""
        out["sdk"] = Build.VERSION.SDK_INT
        return out
    }
    private fun go(ctx: Context, i: Intent): Boolean = try { ctx.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); true } catch (e: Throwable) { false }
    private fun mine(ctx: Context, action: String) = Intent(action, Uri.fromParts("package", ctx.packageName, null))
    fun open(ctx: Context, what: String): Boolean {
        val page = mine(ctx, Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
        return when (what) {
            "sound" -> NoteKit.open(ctx, "channel:$CH")
            "exact" -> (Build.VERSION.SDK_INT >= 31 && go(ctx, mine(ctx, Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM))) || go(ctx, page)
            "full" -> (Build.VERSION.SDK_INT >= 34 && go(ctx, mine(ctx, Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT))) || go(ctx, page)
            "over" -> (Build.VERSION.SDK_INT >= 23 && go(ctx, mine(ctx, Settings.ACTION_MANAGE_OVERLAY_PERMISSION))) || go(ctx, page)
            "location" -> go(ctx, page)
            else -> NoteKit.open(ctx, what)
        }
    }

    /** MainActivity was opened by "Mark Attendance" (the screen's or the notification's button) */
    fun fromIntent(ctx: Context, i: Intent?) {
        val kind = i?.getStringExtra("sl_remind") ?: return
        i.removeExtra("sl_remind")
        clear(ctx); quiet(ctx); RemindActivity.close()
        val b = Bundle(i.extras ?: Bundle()); if (!b.getBoolean("sl_said")) ack(b, "mark")
        opened = mapOf("kind" to kind, "test" to i.getBooleanExtra("sl_test", false))
        onOpen?.invoke()
    }
    /** a test: the words come with the call (the app's page) or with HR's message */
    fun test(ctx: Context, m: Map<String, String?>, done: () -> Unit) {
        val now = System.currentTimeMillis()
        val b = Bundle()
        for (k in arrayOf("kind", "title", "sub", "short", "boxt", "box", "head", "left", "late", "mins", "mark", "ignore", "testw", "t_u", "t_tid", "t_d", "t_k")) m[k]?.let { if (it.isNotEmpty()) b.putString(k, it) }
        if (b.getString("kind") != "out") b.putString("kind", "in")
        b.putBoolean("test", true); b.putLong("goal", now + 20 * 60000L); b.putLong("end", now + 35 * 60000L); b.putLong("at", now)
        show(ctx, b, done)
    }
}

/** the alarm, the buttons of the notification; the phone started again, the app updated, the clock or a permission changed: the plan is set again */
class RemindReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent) {
        val a = i.action ?: ""
        try {
            when {
                a.startsWith("sl.remind.alarm") -> {
                    val wait = goAsync()
                    RemindKit.came(ctx.applicationContext, i.getLongExtra("at", 0L)) { try { wait.finish() } catch (e: Throwable) { /* finished */ } }
                }
                a == "sl.remind.ignore" -> { RemindKit.clear(ctx); RemindKit.quiet(ctx); RemindKit.ack(i.extras ?: Bundle(), "ignore") }
                // the loud notification went away: by its own time → a quiet one stays; swiped away by him → "Ignore"
                a == "sl.remind.quiet" -> { val b = i.getBundleExtra("b") ?: Bundle(); if (System.currentTimeMillis() - i.getLongExtra("since", 0L) > RemindKit.RING_MS) RemindKit.note(ctx, b, false) else { RemindKit.clear(ctx); RemindKit.ack(b, "ignore") } }
                else -> RemindKit.schedule(ctx)
            }
        } catch (e: Throwable) { /* no reminder, never more */ }
    }
}

/** HR's test (rcl-portal lib/attalert.js) – Firebase's message heard by the app itself, also when it is closed; any other message is not this one's */
class RemindPush : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent) {
        try {
            if (i.getStringExtra("t") != "att" || i.getStringExtra("a") != "test") return
            val s = i.getStringExtra("at")?.toLongOrNull() ?: 0L
            if (s > 0 && System.currentTimeMillis() - s > 10 * 60000L) return      // an old test, come much later
            val wait = goAsync()
            RemindKit.test(ctx.applicationContext, mapOf("kind" to i.getStringExtra("kind"), "title" to i.getStringExtra("title"), "sub" to i.getStringExtra("sub"), "short" to "TEST", "box" to i.getStringExtra("place"),
                "t_u" to i.getStringExtra("u"), "t_tid" to i.getStringExtra("tid"), "t_d" to i.getStringExtra("d"), "t_k" to i.getStringExtra("k"))) { try { wait.finish() } catch (e: Throwable) { /* finished */ } }
        } catch (e: Throwable) { /* nothing shown – the web says "Not reached" */ }
    }
}
