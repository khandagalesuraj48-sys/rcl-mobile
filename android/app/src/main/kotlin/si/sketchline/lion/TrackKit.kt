package si.sketchline.lion

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.google.android.gms.location.CurrentLocationRequest
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.KeyStore
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/* (3.271.0 – his words of 31-12-2026: "app chalu aso ki band aso, background madhe aso ki lock aso … location alich pahije") THE PHONE'S OWN LOCATION SERVICE, IN → OUT (lib/core/hr_track.dart, channel "sl/track").
 * Before, the places were taken and sent by the app's own page: closed, or put to sleep by the phone, nothing came until it was opened again (measured live on 31-12-2026: 21 % of the places of four days – the same with
 * and without the battery saver). Now Android's foreground service takes them AND sends them itself – with the key HR gave for this duty (rcl-hr api/track.js): no sign-in is kept here, the key can only add places.
 *   start {key, url, until, every, title, text, tapTitle, tapText} – only from the app while it is open (Android lets a service read the place only then); again = the new key / end, never a second one
 *   stop {send} · status
 *   A place every [every] minutes; sent by two (the first at once). No network: kept (sealed) and sent later, under the key of its own duty.
 *   A watchdog (Android's alarm) looks when no place came in time – also in the phone's deep sleep – asks for one place itself and sends it.
 *   It ends BY ITSELF: at the end HR gave, when HR answers "not on duty" (OUT marked), with a key that is not good any more.
 *   Stopped by the phone all the same (a maker's "clean up", a restart): the watchdog starts it again; where Android does not allow that without the app – one notification "tap to keep it on".
 * It can never touch IN / OUT: nothing of the attendance is here, every fault is swallowed. The notification says plainly that the location is on. */
object TrackKit {
    private const val PREF = "sl_track"
    const val CH = "sl_track_on"
    const val CH_TAP = "sl_track_tap"
    const val ID = 7401
    const val ID_TAP = 7402
    private const val MAX = 2000
    /** a test: the clock, the sending */
    @Volatile var now: () -> Long = { System.currentTimeMillis() }
    @Volatile var post: (String, String) -> Pair<Int, String> = ::http
    private val io = Executors.newSingleThreadExecutor()

    fun pref(ctx: Context) = ctx.applicationContext.getSharedPreferences(PREF, Context.MODE_PRIVATE)
    fun on(ctx: Context): Boolean = pref(ctx).getBoolean("on", false) && now() < pref(ctx).getLong("until", 0L)
    fun every(ctx: Context): Long = pref(ctx).getLong("every", 5L).coerceIn(1L, 60L) * 60000L
    fun allowed(ctx: Context): Boolean = ctx.checkCallingOrSelfPermission(android.Manifest.permission.ACCESS_FINE_LOCATION) == PackageManager.PERMISSION_GRANTED

    fun start(ctx: Context, m: Map<*, *>): Boolean {
        val key = "${m["key"] ?: ""}"; val url = "${m["url"] ?: ""}"; val until = (m["until"] as? Number)?.toLong() ?: 0L
        if (key.isEmpty() || !(url.startsWith("https://") || url.startsWith("http://127.0.0.1")) || until <= now() || !allowed(ctx)) return false
        val was = pref(ctx).getString("key", "") != key && !pref(ctx).getBoolean("on", false)
        val e = pref(ctx).edit().putBoolean("on", true).putString("key", key).putString("url", url).putLong("until", until).putLong("every", (m["every"] as? Number)?.toLong() ?: 5L)
        for (k in arrayOf("title", "text", "tapTitle", "tapText")) (m[k] as? String)?.let { e.putString(k, it) }
        if (was) e.remove("kept").remove("sent")      // (a new duty: its first place at once)
        e.apply()
        quietTap(ctx)
        alarm(ctx, every(ctx) + 60000L)
        if (TrackService.alive && !MainActivity.front) return true      // (it runs: the new key and end are enough – Android lets it be started again only with the app open)
        return go(ctx)
    }
    /** the service itself; false = Android does not let it start now */
    fun go(ctx: Context): Boolean = try {
        val i = Intent(ctx, TrackService::class.java)
        if (Build.VERSION.SDK_INT >= 26) ctx.startForegroundService(i) else ctx.startService(i)
        true
    } catch (e: Throwable) { false }

    fun stop(ctx: Context, send: Boolean) {
        pref(ctx).edit().putBoolean("on", false).apply()
        noAlarm(ctx); quietTap(ctx)
        // (only a service that stands: one just asked for that is stopped before it showed its notification is a crash of the app – it ends itself, onStartCommand sees "on" is off)
        if (TrackService.alive) try { ctx.stopService(Intent(ctx, TrackService::class.java)) } catch (e: Throwable) { /* not running */ }
        if (send) sendNow(ctx) { }
    }
    fun status(ctx: Context): Map<String, Any?> = mapOf("on" to on(ctx), "running" to TrackService.alive, "until" to pref(ctx).getLong("until", 0L), "waiting" to read(ctx).size, "kept" to pref(ctx).getLong("kept", 0L), "sent" to pref(ctx).getLong("sent", 0L))

    /* ---------------- the watchdog ---------------- */
    private fun pi(ctx: Context) = PendingIntent.getBroadcast(ctx, 7400, Intent(ctx, TrackReceiver::class.java).setAction("sl.track.look"), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    fun alarm(ctx: Context, inMs: Long) {
        try {
            val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager; val at = SystemClock.elapsedRealtime() + inMs
            if (RemindKit.exact(ctx)) am.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at, pi(ctx)) else am.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at, pi(ctx))
        } catch (e: Throwable) { /* no watchdog – the service goes on by itself */ }
    }
    fun noAlarm(ctx: Context) { try { (ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(pi(ctx)) } catch (e: Throwable) { /* none */ } }

    /* ---------------- a place ---------------- */
    fun due(ctx: Context): Boolean = now() - pref(ctx).getLong("kept", 0L) >= every(ctx) - 15000L
    /** kept (true) or not needed yet; sent by two – the first of a duty at once */
    @Synchronized fun take(ctx: Context, l: Location): Boolean {
        val age = ((SystemClock.elapsedRealtimeNanos() - l.elapsedRealtimeNanos) / 1000000L).coerceAtLeast(0L)
        if (!on(ctx) || age > 120000L || !due(ctx)) return false
        val t = now() - age
        val p = JSONObject().put("seq", t / 1000).put("t", iso(t)).put("lat", l.latitude).put("lng", l.longitude)
        if (l.hasAccuracy()) p.put("acc", Math.round(l.accuracy * 10) / 10.0)
        if (l.hasSpeed()) p.put("speed", Math.round(l.speed * 100) / 100.0)
        @Suppress("DEPRECATION") p.put("mock", if (Build.VERSION.SDK_INT >= 31) l.isMock else l.isFromMockProvider)
        val all = read(ctx); all.add(JSONObject().put("k", pref(ctx).getString("key", "")).put("p", p)); write(ctx, all)
        pref(ctx).edit().putLong("kept", t).apply()
        return true
    }
    fun iso(ms: Long): String = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date(ms))
    fun toSend(ctx: Context): Boolean { val n = read(ctx).size; return n > 0 && (n >= 2 || now() - pref(ctx).getLong("sent", 0L) >= 2 * every(ctx) - 30000L) }

    /* ---------------- sent – each under the key of its own duty ---------------- */
    fun sendNow(ctx: Context, done: () -> Unit) { io.execute { try { send(ctx) } catch (e: Throwable) { /* later */ }; done() } }
    fun send(ctx: Context) {
        val url = pref(ctx).getString("url", "") ?: ""; if (url.isEmpty()) return
        for ((key, list) in read(ctx).groupBy { it.optString("k") }) {
            for (part in list.chunked(200)) {
                val r = post(url, JSONObject().put("key", key).put("points", JSONArray(part.map { it.getJSONObject("p") })).toString())
                val mine = key == pref(ctx).getString("key", "")
                if (r.first == 200) {
                    drop(ctx, key, part); pref(ctx).edit().putLong("sent", now()).apply()
                    val a = try { JSONObject(r.second) } catch (e: Throwable) { JSONObject() }
                    if (mine && a.has("on")) { if (!a.optBoolean("on")) { end(ctx); return } else if (a.optLong("until") > now()) pref(ctx).edit().putLong("until", a.optLong("until")).apply() }
                } else if (r.first in 400..499 && r.first != 408 && r.first != 429) { drop(ctx, key, part); if (mine && r.first == 403) { end(ctx); return } }      // (HR will never take them)
                else return      // no network / HR busy: all of it waits
            }
        }
    }
    private fun end(ctx: Context) { if (pref(ctx).getBoolean("on", false)) stop(ctx, false) }
    private fun http(url: String, body: String): Pair<Int, String> = http(url, body, 2)
    private fun http(url: String, body: String, hops: Int): Pair<Int, String> = try {
        val c = URL(url).openConnection() as HttpURLConnection
        c.requestMethod = "POST"; c.connectTimeout = 15000; c.readTimeout = 25000; c.doOutput = true; c.setRequestProperty("Content-Type", "application/json")
        c.outputStream.use { it.write(body.toByteArray()) }
        val code = c.responseCode; val to = c.getHeaderField("Location")
        if ((code == 307 || code == 308) && hops > 0 && to != null) { val next = URL(URL(url), to); c.disconnect(); if (next.protocol == "https") http(next.toString(), body, hops - 1) else 0 to "" } else { val t = (if (code < 400) c.inputStream else c.errorStream)?.bufferedReader()?.use { it.readText() } ?: ""; c.disconnect(); code to t }      // (an address of HR that sends on to another one: followed – Java does not do it for a POST)
    } catch (e: Throwable) { 0 to "" }

    /* ---------------- what waits: a private file of the app, each line sealed by the phone's safe (a safe that does not answer in 3 s: plain – a place is never lost for it) ---------------- */
    private fun file(ctx: Context) = File(ctx.noBackupFilesDir, "sl_track_q")
    @Synchronized fun read(ctx: Context): MutableList<JSONObject> = try { file(ctx).takeIf { it.exists() }?.readLines()?.mapNotNull { try { JSONObject(open(it) ?: return@mapNotNull null) } catch (e: Throwable) { null } }?.toMutableList() ?: mutableListOf() } catch (e: Throwable) { mutableListOf() }
    @Synchronized fun write(ctx: Context, l: List<JSONObject>) { try { if (l.isEmpty()) { file(ctx).delete() } else { val t = File(ctx.noBackupFilesDir, "sl_track_q.new"); t.writeText(l.takeLast(MAX).joinToString("\n") { seal(it.toString()) }); if (!t.renameTo(file(ctx))) { file(ctx).delete(); t.renameTo(file(ctx)) } } } catch (e: Throwable) { /* the next one */ } }
    @Synchronized private fun drop(ctx: Context, key: String, sent: List<JSONObject>) { val s = sent.map { it.getJSONObject("p").optLong("seq") }.toSet(); write(ctx, read(ctx).filterNot { it.optString("k") == key && s.contains(it.getJSONObject("p").optLong("seq")) }) }
    private var safe: SecretKey? = null
    @Volatile private var noSafe = false
    private fun secret(): SecretKey? {
        safe?.let { return it }
        if (noSafe || Build.VERSION.SDK_INT < 23) return null
        val ex = Executors.newSingleThreadExecutor()
        return try {
            ex.submit<SecretKey?> {
                val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
                (ks.getKey("sl_track", null) as? SecretKey) ?: KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply {
                    init(KeyGenParameterSpec.Builder("sl_track", KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT).setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
                }.generateKey()
            }.get(3, TimeUnit.SECONDS)?.also { safe = it }
        } catch (e: Throwable) { noSafe = true; null } finally { ex.shutdown() }
    }
    private fun seal(t: String): String = try { val k = secret(); if (k == null) t else { val c = Cipher.getInstance("AES/GCM/NoPadding"); c.init(Cipher.ENCRYPT_MODE, k); "s1:" + Base64.encodeToString(c.iv + c.doFinal(t.toByteArray()), Base64.NO_WRAP) } } catch (e: Throwable) { t }
    private fun open(t: String): String? { if (!t.startsWith("s1:")) return t; val k = secret() ?: return null; val b = Base64.decode(t.substring(3), Base64.NO_WRAP); val c = Cipher.getInstance("AES/GCM/NoPadding"); c.init(Cipher.DECRYPT_MODE, k, GCMParameterSpec(128, b, 0, 12)); return String(c.doFinal(b, 12, b.size - 12)) }

    /* ---------------- the notifications ---------------- */
    private fun nm(ctx: Context) = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    private fun app(ctx: Context) = PendingIntent.getActivity(ctx, 7403, (ctx.packageManager.getLaunchIntentForPackage(ctx.packageName) ?: Intent(ctx, MainActivity::class.java)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    fun note(ctx: Context): Notification {
        if (Build.VERSION.SDK_INT >= 26) nm(ctx).createNotificationChannel(NotificationChannel(CH, "Attendance – location", NotificationManager.IMPORTANCE_LOW).apply { description = "On from IN to OUT"; setSound(null, null) })
        return NotificationCompat.Builder(ctx, CH).setSmallIcon(R.mipmap.ic_launcher).setContentTitle(pref(ctx).getString("title", null) ?: "Attendance").setContentText(pref(ctx).getString("text", null) ?: "Location is on until OUT")
            .setOngoing(true).setOnlyAlertOnce(true).setSilent(true).setPriority(NotificationCompat.PRIORITY_LOW).setCategory(NotificationCompat.CATEGORY_SERVICE).setContentIntent(app(ctx)).setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE).build()
    }
    /** the phone stopped it and Android does not let it start without the app: said once in 30 minutes; a touch opens the app – it goes on */
    fun tap(ctx: Context) {
        if (!on(ctx) || now() - pref(ctx).getLong("tapped", 0L) < 30 * 60000L) return
        pref(ctx).edit().putLong("tapped", now()).apply()
        try {
            if (Build.VERSION.SDK_INT >= 26) nm(ctx).createNotificationChannel(NotificationChannel(CH_TAP, "Attendance – location stopped", NotificationManager.IMPORTANCE_HIGH))
            NotificationManagerCompat.from(ctx).notify(ID_TAP, NotificationCompat.Builder(ctx, CH_TAP).setSmallIcon(R.mipmap.ic_launcher).setContentTitle(pref(ctx).getString("tapTitle", null) ?: "Attendance – location stopped")
                .setContentText(pref(ctx).getString("tapText", null) ?: "Tap to open the app – it goes on by itself").setPriority(NotificationCompat.PRIORITY_HIGH).setAutoCancel(true).setContentIntent(app(ctx)).build())
        } catch (e: SecurityException) { /* notifications not allowed */ } catch (e: Throwable) { /* nothing shown */ }
    }
    fun quietTap(ctx: Context) { try { nm(ctx).cancel(ID_TAP) } catch (e: Throwable) { /* none */ }; pref(ctx).edit().remove("tapped").apply() }
    /** may Android give this service the place when it starts NOW? (open app, or "Allow all the time") */
    fun mayRead(ctx: Context): Boolean = Build.VERSION.SDK_INT < 30 || MainActivity.front || ctx.checkCallingOrSelfPermission("android.permission.ACCESS_BACKGROUND_LOCATION") == PackageManager.PERMISSION_GRANTED
}

class TrackService : Service() {
    companion object { @Volatile var alive = false; @Volatile var me: TrackService? = null }
    private var thread: HandlerThread? = null
    private var cb: LocationCallback? = null
    private var own: LocationListener? = null
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val ok = try {
            if (Build.VERSION.SDK_INT >= 29) startForeground(TrackKit.ID, TrackKit.note(this), ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION) else startForeground(TrackKit.ID, TrackKit.note(this))
            true
        } catch (e: Throwable) { false }
        if (!ok || !TrackKit.on(this) || !TrackKit.allowed(this)) {
            if (!ok) TrackKit.tap(this)      // (Android: not without the app)
            if (TrackKit.on(this)) TrackKit.alarm(this, TrackKit.every(this)) else TrackKit.noAlarm(this)
            stopSelf(); return START_NOT_STICKY
        }
        if (!alive) { alive = true; me = this; if (!TrackKit.mayRead(this)) TrackKit.tap(this); listen() }
        TrackKit.alarm(this, TrackKit.every(this) + 60000L)
        return START_STICKY
    }

    @SuppressLint("MissingPermission")
    private fun listen() {
        val t = HandlerThread("sl_track").also { it.start(); thread = it }
        val ev = TrackKit.every(this)
        try {
            val c = object : LocationCallback() { override fun onLocationResult(r: LocationResult) { r.lastLocation?.let { got(it) } } }
            LocationServices.getFusedLocationProviderClient(this).requestLocationUpdates(LocationRequest.Builder(Priority.PRIORITY_HIGH_ACCURACY, ev).setMinUpdateIntervalMillis(ev / 2).setMaxUpdateDelayMillis(0).setWaitForAccurateLocation(false).build(), c, t.looper)
            cb = c
        } catch (e: Throwable) { /* no Google Play services: the phone's own, below */ }
        look { }      // the first place now
    }

    /** a place came: kept when its time has come, sent, the watchdog put off */
    private fun got(l: Location) {
        if (!TrackKit.on(this)) { TrackKit.stop(this, true); return }
        if (!TrackKit.take(this, l)) return
        TrackKit.quietTap(this)
        TrackKit.alarm(this, TrackKit.every(this) + 60000L)
        if (TrackKit.toSend(this)) sendAwake { }
    }
    private fun awake(ms: Long): PowerManager.WakeLock? = try { (getSystemService(Context.POWER_SERVICE) as PowerManager).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "lion:track").apply { setReferenceCounted(false); acquire(ms) } } catch (e: Throwable) { null }
    private fun free(w: PowerManager.WakeLock?) { try { if (w?.isHeld == true) w.release() } catch (e: Throwable) { /* gone by its time */ } }
    private fun sendAwake(done: () -> Unit) { val w = awake(60000L); TrackKit.sendNow(applicationContext) { free(w); done() } }

    /** the watchdog (and the start): no place in time → one is asked for now – Google's reading, and beside it the phone's own GPS and network; the first good one counts */
    @SuppressLint("MissingPermission")
    fun look(done: () -> Unit) {
        if (!TrackKit.on(this)) { TrackKit.stop(this, true); done(); return }
        TrackKit.alarm(this, TrackKit.every(this) + 60000L)
        if (!TrackKit.due(this)) { if (TrackKit.toSend(this)) sendAwake(done) else done(); return }
        val w = awake(50000L); val hand = Handler(thread?.looper ?: Looper.getMainLooper()); var over = false; val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        fun end(l: Location?) {
            if (over) return
            over = true
            own?.let { try { lm.removeUpdates(it) } catch (e: Throwable) { /* gone */ } }; own = null
            if (l != null) got(l)
            sendIf { free(w); done() }
        }
        try {
            LocationServices.getFusedLocationProviderClient(this).getCurrentLocation(CurrentLocationRequest.Builder().setPriority(Priority.PRIORITY_HIGH_ACCURACY).setDurationMillis(35000L).setMaxUpdateAgeMillis(60000L).build(), null)
                .addOnSuccessListener { l -> if (l != null) hand.post { end(l) } }
        } catch (e: Throwable) { /* the phone's own */ }
        val mine = object : LocationListener {
            override fun onLocationChanged(l: Location) { if (!l.hasAccuracy() || l.accuracy <= 200f) end(l) }
            @Deprecated("Deprecated in Java") override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }
        hand.postDelayed({ if (!over) { own = mine; for (p in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) try { if (lm.isProviderEnabled(p)) lm.requestLocationUpdates(p, 1000L, 0f, mine, hand.looper) } catch (e: Throwable) { /* the other */ } } }, 5000L)
        hand.postDelayed({ end(null) }, 40000L)
    }
    private fun sendIf(done: () -> Unit) { if (TrackKit.toSend(this)) sendAwake(done) else done() }

    /** the app swept away from "recent apps": the service stays; a phone that stops it all the same – the watchdog in a few seconds */
    override fun onTaskRemoved(rootIntent: Intent?) { if (TrackKit.on(this)) TrackKit.alarm(this, 8000L); super.onTaskRemoved(rootIntent) }
    override fun onDestroy() {
        alive = false; if (me === this) me = null
        try { cb?.let { LocationServices.getFusedLocationProviderClient(this).removeLocationUpdates(it) } } catch (e: Throwable) { /* gone */ }
        try { own?.let { (getSystemService(Context.LOCATION_SERVICE) as LocationManager).removeUpdates(it) } } catch (e: Throwable) { /* gone */ }
        cb = null; own = null; thread?.quitSafely(); thread = null
        if (TrackKit.on(this)) TrackKit.alarm(this, 15000L)      // (stopped by the phone, not by us)
        super.onDestroy()
    }
}

/** the watchdog; the phone started again, the app updated */
class TrackReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, i: Intent) {
        try {
            if (!TrackKit.on(ctx)) { TrackKit.noAlarm(ctx); if (TrackKit.read(ctx).isNotEmpty()) { val w = goAsync(); TrackKit.sendNow(ctx.applicationContext) { w.finish() } }; return }
            val s = TrackService.me
            if (s != null && TrackService.alive) { val w = goAsync(); var said = false; val end = { if (!said) { said = true; try { w.finish() } catch (e: Throwable) { /* finished */ } } }; Handler(Looper.getMainLooper()).postDelayed({ end() }, 9000L); s.look { end() } }
            else { TrackKit.alarm(ctx, TrackKit.every(ctx) + 60000L); if ((Build.VERSION.SDK_INT >= 34 && !TrackKit.mayRead(ctx)) || !TrackKit.go(ctx.applicationContext)) TrackKit.tap(ctx.applicationContext) }      // (Android 14 on: started without the app it could not show itself – a crash)
        } catch (e: Throwable) { /* never more than no place */ }
    }
}
