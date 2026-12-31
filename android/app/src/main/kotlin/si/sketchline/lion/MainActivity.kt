package si.sketchline.lion

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.MediaStore
import android.provider.Settings
import android.view.WindowManager
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import com.google.android.gms.auth.api.phone.SmsRetriever
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.StandardIntegrityManager

/* (3.26.0) A call with the web (lib/core/rtc_kit.dart, channel "rcl/call"):
 *   start {mic, cam, screen, title, text} – the notification "Call is on" (CallService, a foreground service): Android shows the phone's
 *     screen only while it is on, and keeps the microphone (and the camera) working while another app is open. The answer comes once
 *     the service is really in the foreground (Android 14: before the screen is taken), at most after 3 s;
 *   stop – the notification goes;
 *   awake {on} – the screen stays on while a call is on (it may sleep again after it). */
// (3.27.0) a FragmentActivity: the app lock (local_auth – the phone's fingerprint / face box) needs it
class MainActivity : FlutterFragmentActivity() {
    companion object { @Volatile var front = false }
    /* (3.202.0) Android's own "Allow LION to read this message?" (SMS User Consent – SmsKit.kt): its answer – the message's code only */
    private val smsConsent = registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { r ->
        if (r.resultCode == RESULT_OK) SmsKit.fromMessage(r.data?.getStringExtra(SmsRetriever.EXTRA_SMS_MESSAGE))
    }

    /* (3.203.0 – his brief "Sketchline Lion – Android Compatibility": Google Play's "Edge-to-edge may not display for all users")
     * EDGE-TO-EDGE ON EVERY ANDROID VERSION. An app made for Android 15+ (target SDK 35 and above) is drawn edge-to-edge there by Android
     * itself; on Android 14 and older it was not. androidx's enableEdgeToEdge() – the call Google Play asks for – makes the older ones
     * the same: the page under transparent status and navigation bars (a scrim behind the three buttons), the screens keep clear of
     * them by the insets Flutter gives (SafeArea / MediaQuery padding – the same as on Android 15 and 16 already). After
     * super.onCreate: Flutter's own set-up of the window (its status bar colour below Android 15) must not put back the old way.
     * The Dart side asks for the same (SystemUiMode.edgeToEdge – lib/ui/sys_bars.dart), so it stays so after every resume. */
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        try { RemindKit.fromIntent(this, intent) } catch (e: Throwable) { /* (3.256.0) the app opens as always */ }
    }

    // (3.256.0) "Mark Attendance" of the reminder (RemindKit.kt) while the app is open; is the app itself on the screen
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        try { RemindKit.fromIntent(this, intent) } catch (e: Throwable) { /* the app stays as it is */ }
    }
    override fun onStart() { super.onStart(); front = true }
    override fun onStop() { front = false; super.onStop() }

    override fun onDestroy() {
        SmsKit.stop(this); SmsKit.onCode = null; SmsKit.askConsent = null
        PlaceKit.cancel()
        RemindKit.onOpen = null
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        /* (3.202.0 – his words of 07-12-2026: "otp ala ki lagech app auto fetch krel otp fill krel login krel") the sign-in code read from its
         * SMS (lib/core/sms_code.dart, channel "sl/sms"): hash – this install's 11-letter hash; listen {hash} – wait for the next SMS (5
         * minutes): hash true = the SMS carries it (no tap), else Android asks "Allow"; stop. The code comes back as "code" {code}. */
        val sms = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/sms")
        SmsKit.onCode = { code -> sms.invokeMethod("code", mapOf("code" to code)) }
        SmsKit.askConsent = { i -> try { smsConsent.launch(i) } catch (e: Exception) { /* the code is typed as before */ } }
        sms.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "hash" -> result.success(SmsKit.hash(this))
                    "listen" -> result.success(SmsKit.listen(this, call.argument<Boolean>("hash") == true))
                    "stop" -> { SmsKit.stop(this); result.success(true) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.success(false)
            }
        }
        MlReady.ask(applicationContext)      // (3.146.0) the camera's readers from Google Play services – fetched once if missing
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rcl/call").setMethodCallHandler { call, result ->
            when (call.method) {
                "awake" -> {
                    if (call.argument<Boolean>("on") == true) window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    else window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    result.success(true)
                }
                "start" -> {
                    val i = Intent(this, CallService::class.java)
                        .putExtra("mic", call.argument<Boolean>("mic") ?: false)
                        .putExtra("cam", call.argument<Boolean>("cam") ?: false)
                        .putExtra("screen", call.argument<Boolean>("screen") ?: false)
                        .putExtra("title", call.argument<String>("title") ?: "")
                        .putExtra("text", call.argument<String>("text") ?: "")
                    var done = false
                    val answer = { ok: Boolean -> if (!done) { done = true; result.success(ok) } }
                    CallService.onReady = { ok -> answer(ok) }
                    try {
                        if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                    } catch (e: Exception) {
                        CallService.onReady = null
                        answer(false)
                    }
                    Handler(Looper.getMainLooper()).postDelayed({ answer(false) }, 3000)
                }
                "stop" -> {
                    CallService.onReady = null
                    stopService(Intent(this, CallService::class.java))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        /* (3.103.0, HR attendance – lib/core/attend.dart, channel "rcl/attend"): what only the phone itself can say –
         *   info – this phone's own number for this app (ANDROID_ID: the same until the phone is reset), its make and Android;
         *     (27-11-2026, his words: "device tr same aahe n app play store aso ki apk") hw – the phone's DRM number (Widevine's device
         *     id), the SAME for every app on the phone (ANDROID_ID is not: it follows the app's signing key – the Play Store's app and
         *     the app given by its file differ), only its SHA-256 – never the number itself; '' where the phone has none;
         *   devOptions – are Developer Options switched on (then no punch – only attendance is stopped);
         *   elapsed – the milliseconds since the phone was switched on (a counter the person cannot set): the moment of a punch
         *     taken without a network is worked out from it. */
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rcl/attend").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "info" -> result.success(mapOf(
                        "id" to (Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: ""),
                        "model" to (Build.MANUFACTURER + " " + Build.MODEL).trim(),
                        "os" to ("Android " + Build.VERSION.RELEASE),
                        "hw" to drmId()))
                    "devOptions" -> result.success(Settings.Global.getInt(contentResolver, Settings.Global.DEVELOPMENT_SETTINGS_ENABLED, 0) != 0)
                    "elapsed" -> result.success(SystemClock.elapsedRealtime())
                    // (3.254.0) the phone's place straight from Android, when Google's way gives none (PlaceKit.kt)
                    "place" -> PlaceKit.ask(this, (call.argument<Number>("limit") ?: 20000).toLong(), (call.argument<Number>("want") ?: 0).toDouble(), (call.argument<Number>("young") ?: 15000).toLong()) { m -> try { result.success(m) } catch (e: Exception) { /* the page is gone */ } }
                    "placeStop" -> { PlaceKit.cancel(); result.success(true) }
                    /* (3.153.0, asked 20-11-2026: "attendance pdf download … direct phone madhe download hoil, user la warti disel notification")
                     * saveDownload {name, mime, bytes, text} – the file is put in the phone's Downloads (Android 10 and newer: no
                     * permission is needed for the app's own file) and a notification says so; a touch on it opens the file.
                     * false: an older Android – the app hands the file to the share sheet as before. */
                    "saveDownload" -> {
                        val name = call.argument<String>("name") ?: "file.pdf"
                        val mime = call.argument<String>("mime") ?: "application/pdf"
                        val text = call.argument<String>("text") ?: "Downloaded"
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                            result.success(false)
                        } else {
                            val values = ContentValues()
                            values.put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                            values.put(MediaStore.MediaColumns.MIME_TYPE, mime)
                            values.put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                            values.put(MediaStore.MediaColumns.IS_PENDING, 1)
                            val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                            if (uri == null) {
                                result.success(false)
                            } else {
                                contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                                val done = ContentValues()
                                done.put(MediaStore.MediaColumns.IS_PENDING, 0)
                                contentResolver.update(uri, done, null, null)
                                try {
                                    val nm = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
                                    nm.createNotificationChannel(NotificationChannel("rcl_downloads", "Downloads", NotificationManager.IMPORTANCE_HIGH))
                                    val open = Intent(Intent.ACTION_VIEW).setDataAndType(uri, mime).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                                    val tap = PendingIntent.getActivity(this, name.hashCode(), open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                                    val note = Notification.Builder(this, "rcl_downloads").setSmallIcon(android.R.drawable.stat_sys_download_done)
                                        .setContentTitle(name).setContentText(text).setContentIntent(tap).setAutoCancel(true).build()
                                    nm.notify(name.hashCode(), note)
                                } catch (e: Exception) { /* notifications not allowed: the file is in Downloads all the same */ }
                                result.success(true)
                            }
                        }
                    }
                    // (3.136.0, rcl-hr step 16) the phone's own proof (Google Play Integrity, the standard request): a token bound
                    // to this punch; any fault gives "" – the punch goes as before and the HR server decides
                    "integrity" -> {
                        val project = (call.argument<Any>("project") as? Number)?.toLong() ?: 0L
                        val hash = call.argument<String>("hash") ?: ""
                        if (project <= 0L) { result.success(""); return@setMethodCallHandler }
                        val done = java.util.concurrent.atomic.AtomicBoolean(false)
                        val give: (String) -> Unit = { t -> if (done.compareAndSet(false, true)) result.success(t) }
                        IntegrityManagerFactory.createStandard(applicationContext)
                            .prepareIntegrityToken(StandardIntegrityManager.PrepareIntegrityTokenRequest.builder().setCloudProjectNumber(project).build())
                            .addOnSuccessListener { provider ->
                                provider.request(StandardIntegrityManager.StandardIntegrityTokenRequest.builder().setRequestHash(hash).build())
                                    .addOnSuccessListener { t -> give(t.token()) }
                                    .addOnFailureListener { give("") }
                            }
                            .addOnFailureListener { give("") }
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("attend", e.message ?: e.toString(), null)
            }
        }
        /* (23-11-2026, his decision: "falcon … hr madhe jodaych"; pictures N6, N7 – lib/core/falcon_link.dart, channel "rcl/falcon")
         *   open {pass} – FALCON's own app (only the package si.sketchline.falcon – no other app can take the pass) with HR's pass: falcon://app/hr?p=…;
         *   false – FALCON is not on this phone (the app then opens FALCON's web). */
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rcl/falcon").setMethodCallHandler { call, result ->
            if (call.method != "open") { result.notImplemented(); return@setMethodCallHandler }
            val pass = call.argument<String>("pass") ?: ""
            if (!Regex("^v1\\.[A-Za-z0-9_-]+\\.[A-Za-z0-9_-]{43}$").matches(pass)) { result.success(false); return@setMethodCallHandler }
            try {
                val i = Intent(Intent.ACTION_VIEW, android.net.Uri.parse("falcon://app/hr?p=" + pass)).setPackage("si.sketchline.falcon")
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(i)
                result.success(true)
            } catch (e: Exception) {
                result.success(false)
            }
        }
        // (3.196.0) the notification set-up and the Health Centre – what Android lets the app read; its own settings pages (NoteKit.kt)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/notes").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "health" -> result.success(NoteKit.health(this))
                    "open" -> result.success(NoteKit.open(this, call.argument<String>("what") ?: ""))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("notes", e.message ?: e.toString(), null)
            }
        }
        /* (3.256.0) the attendance reminder (RemindKit.kt, lib/core/attend_remind.dart): set {plan} · clear · health · open {what} · test {…} · opened – what "Mark Attendance" asked for (once); "open" is said
         * back when it is pressed while the app runs */
        // (3.271.0) the location IN → OUT by the phone's own service (TrackKit.kt; lib/core/hr_track.dart)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/track").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> result.success(TrackKit.start(applicationContext, call.arguments as? Map<*, *> ?: emptyMap<String, Any>()))
                    "stop" -> { TrackKit.stop(applicationContext, call.argument<Boolean>("send") != false); result.success(true) }
                    "status" -> result.success(TrackKit.status(applicationContext))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) { result.success(null) }
        }
        val remind = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/remind")
        RemindKit.onOpen = { runOnUiThread { try { remind.invokeMethod("open", null) } catch (e: Throwable) { /* read at the next opening */ } } }
        remind.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "set" -> result.success(RemindKit.set(applicationContext, call.argument<String>("plan") ?: ""))
                    "health" -> result.success(RemindKit.health(this))
                    "open" -> result.success(RemindKit.open(this, call.argument<String>("what") ?: ""))
                    "test" -> { val m = HashMap<String, String?>(); (call.arguments as? Map<*, *>)?.forEach { (k, v) -> m["$k"] = v?.toString() }; val wait = (m["wait"]?.toLongOrNull() ?: 0L)
                        val app = applicationContext; Handler(Looper.getMainLooper()).postDelayed({ RemindKit.test(app, m) { } }, wait); result.success(true) }
                    "opened" -> { val o = RemindKit.opened; RemindKit.opened = null; result.success(o) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("remind", e.message ?: e.toString(), null)
            }
        }
        // (3.259.0) why the phone closed the app the last times (ExitKit.kt)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/exit").setMethodCallHandler { call, result ->
            try { if (call.method == "last") result.success(ExitKit.last(applicationContext)) else result.notImplemented() } catch (e: Throwable) { result.success(emptyList<Any>()) }
        }
        // (3.223.0) do the ERP's links open in this app – read from Android; its "Open by default" page (AppLinkKit.kt)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/links").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "state" -> result.success(AppLinkKit.state(this))
                    "open" -> result.success(AppLinkKit.open(this))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("links", e.message ?: e.toString(), null)
            }
        }
        // (3.230.0, Mechanical update-359) a report straight to WhatsApp – the PDF and / or the message (ShareKit.kt)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/share").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "send" -> result.success(ShareKit.send(this, call.argument<String>("path"), call.argument<String>("text") ?: "", call.argument<String>("title") ?: "Share"))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("share", e.message ?: e.toString(), null)
            }
        }
        // (3.198.0) a PDF of his own papers drawn inside the app – Android's PdfRenderer, off the screen's thread (PdfKit.kt)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sl/pdf").setMethodCallHandler { call, result ->
            val path = call.argument<String>("path") ?: ""
            val main = Handler(Looper.getMainLooper())
            Thread {
                try {
                    val v: Any = when (call.method) {
                        "pages" -> PdfKit.pages(path)
                        "page" -> PdfKit.page(path, call.argument<Int>("index") ?: 0, call.argument<Int>("width") ?: 1080)
                        else -> { main.post { result.notImplemented() }; return@Thread }
                    }
                    main.post { result.success(v) }
                } catch (e: Exception) {
                    main.post { result.error("pdf", e.message ?: e.toString(), null) }
                }
            }.start()
        }
        // (3.31.4) the update in the background – Android's Download Manager (UpdateKit.kt)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rcl/update").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> result.success(UpdateKit.start(this, call.argument<String>("url") ?: "", call.argument<String>("file") ?: "rcl-erp.apk",
                        call.argument<String>("version") ?: "", call.argument<Int>("build") ?: 0, call.argument<String>("sha") ?: "", call.argument<String>("alt") ?: ""))
                    "state" -> result.success(UpdateKit.state(this))
                    "install" -> result.success(UpdateKit.install(this, call.argument<String>("path") ?: ""))
                    "forget" -> { UpdateKit.forget(this); result.success(true) }
                    "clearNote" -> { UpdateKit.clearNote(this); result.success(true) }
                    "self" -> result.success(UpdateKit.self(this))
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("update", e.message ?: e.toString(), null)
            }
        }
    }

    /* (27-11-2026) the phone's DRM number (Widevine's device unique id) – the same for every app of this phone, kept until the phone is
     * reset – as SHA-256 hex: HR knows the Play Store's app and the app given by its file on ONE phone as one phone. '' when there is none. */
    private fun drmId(): String = try {
        val drm = android.media.MediaDrm(java.util.UUID(-0x121074568629b532L, -0x5c37d8232ae2de13L))      // Widevine edef8ba9-79d6-4ace-a3c8-27dcd51d21ed
        try {
            val raw = drm.getPropertyByteArray(android.media.MediaDrm.PROPERTY_DEVICE_UNIQUE_ID)
            if (raw == null || raw.isEmpty()) "" else java.security.MessageDigest.getInstance("SHA-256").digest(raw).joinToString("") { "%02x".format(it) }
        } finally {
            if (Build.VERSION.SDK_INT >= 28) drm.close() else @Suppress("DEPRECATION") drm.release()
        }
    } catch (e: Throwable) { "" }
}
