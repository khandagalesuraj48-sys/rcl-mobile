package si.sketchline.lion

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.os.Build
import android.util.Base64
import androidx.core.content.ContextCompat
import com.google.android.gms.auth.api.phone.SmsRetriever
import com.google.android.gms.common.api.CommonStatusCodes
import com.google.android.gms.common.api.Status
import java.security.MessageDigest

/* (3.202.0 – his words of 07-12-2026: "otp auto fetch banwaych aahe user la otp takaychi garaj lagu naye otp ala ki lagech app auto fetch krel
 * otp fill krel login krel") THE SIGN-IN CODE READ FROM ITS SMS BY ITSELF (lib/core/sms_code.dart, channel "sl/sms") – Google Play services'
 * two ways, neither needs an SMS permission and neither lets the app read any other message:
 *   consent – SMS User Consent: when the SMS comes, Android itself asks "Allow LION to read this message?" (one tap) – nothing in the SMS
 *             needed (works with the DLT template of today);
 *   hash    – SMS Retriever: an SMS that carries THIS app's 11-letter hash is handed to the app with NO tap (only when the Portal says the
 *             hash went in it – MSG91_HASH_VAR, a DLT template that has it).
 * Each listens for ONE message for at most 5 minutes; only the 6-digit code goes to Dart, never the message. */
object SmsKit {
    private var receiver: BroadcastReceiver? = null
    /** the code read (main thread) */
    var onCode: ((String) -> Unit)? = null
    /** Android's own "Allow …?" to be shown (MainActivity's launcher) */
    var askConsent: ((Intent) -> Unit)? = null

    /** the six digits of the message – null when it has none (never another number of it) */
    fun codeOf(message: String?): String? = message?.let { Regex("(?<!\\d)(\\d{6})(?!\\d)").find(it)?.groupValues?.get(1) }

    /** the message given after "Allow" */
    fun fromMessage(message: String?) { codeOf(message)?.let { onCode?.invoke(it) } }

    /** THIS install's 11-letter hash (its package and the certificate it is signed with – the Play Store's app and the app given by its file
     *  differ) – Google's AppSignatureHelper's way; '' when it cannot be read */
    fun hash(ctx: Context): String = try {
        val pm = ctx.packageManager
        val sig: Signature? = if (Build.VERSION.SDK_INT >= 28) {
            pm.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNING_CERTIFICATES).signingInfo?.apkContentsSigners?.firstOrNull()
        } else {
            @Suppress("DEPRECATION") pm.getPackageInfo(ctx.packageName, PackageManager.GET_SIGNATURES).signatures?.firstOrNull()
        }
        if (sig == null) "" else {
            val d = MessageDigest.getInstance("SHA-256").digest((ctx.packageName + " " + sig.toCharsString()).toByteArray(Charsets.UTF_8))
            Base64.encodeToString(d.copyOfRange(0, 9), Base64.NO_PADDING or Base64.NO_WRAP).substring(0, 11)
        }
    } catch (e: Throwable) { "" }

    /** starts listening for the next SMS (5 minutes): [byHash] – the SMS carries the hash (no tap); else Android asks "Allow" */
    fun listen(ctx: Context, byHash: Boolean): Boolean {
        stop(ctx)
        val app = ctx.applicationContext
        val r = object : BroadcastReceiver() {
            override fun onReceive(c: Context, i: Intent) {
                if (i.action != SmsRetriever.SMS_RETRIEVED_ACTION) return
                val extras = i.extras ?: return
                @Suppress("DEPRECATION") val status = extras.get(SmsRetriever.EXTRA_STATUS) as? Status ?: return
                if (status.statusCode != CommonStatusCodes.SUCCESS) { stop(app); return }      // TIMEOUT – the 5 minutes are over
                val message = extras.getString(SmsRetriever.EXTRA_SMS_MESSAGE)
                if (message != null) { stop(app); fromMessage(message); return }      // the Retriever: the message itself
                @Suppress("DEPRECATION") val consent = extras.getParcelable<Intent>(SmsRetriever.EXTRA_CONSENT_INTENT) ?: return
                stop(app)
                // only Google Play services' own "Allow …?" screen, never an intent that hands out a file (Play's intent-redirection rule)
                val to = consent.component?.packageName ?: try { consent.resolveActivity(app.packageManager)?.packageName } catch (e: Throwable) { null }
                val grants = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
                if (to == "com.google.android.gms" && consent.flags and grants == 0) askConsent?.invoke(consent)
            }
        }
        return try {
            ContextCompat.registerReceiver(app, r, IntentFilter(SmsRetriever.SMS_RETRIEVED_ACTION), SmsRetriever.SEND_PERMISSION, null, ContextCompat.RECEIVER_EXPORTED)
            receiver = r
            val client = SmsRetriever.getClient(app)
            if (byHash) client.startSmsRetriever() else client.startSmsUserConsent(null)
            true
        } catch (e: Throwable) { stop(app); false }
    }

    fun stop(ctx: Context) {
        val r = receiver ?: return
        receiver = null
        try { ctx.applicationContext.unregisterReceiver(r) } catch (e: Throwable) { /* already gone */ }
    }
}
