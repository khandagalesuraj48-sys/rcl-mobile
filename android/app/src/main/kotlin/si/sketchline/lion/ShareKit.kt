package si.sketchline.lion

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import androidx.core.content.FileProvider
import java.io.File

/* (3.230.0, Mechanical update-359 – his words: "share pdf kel ki te auto whats app war jayla haw") A report straight to WhatsApp
 * (lib/core/report_share.dart, channel "sl/share"): send {path?, text, title} – the file the app made in its cache (cache/share/…,
 * given to WhatsApp through the app's own provider – ShareFileProvider, res/xml/sl_share_paths.xml) and / or the message, handed to WhatsApp
 * (com.whatsapp, else WhatsApp Business com.whatsapp.w4b) – WhatsApp opens its own list to choose the contact or group. No WhatsApp
 * on the phone: the phone's own share sheet (answer "chooser"). Nothing is sent by the app itself; nothing else of the phone is read. */
object ShareKit {
    private val WA = listOf("com.whatsapp", "com.whatsapp.w4b")

    fun send(a: Activity, path: String?, text: String, title: String): String {
        val base = Intent(Intent.ACTION_SEND)
        if (!path.isNullOrEmpty()) {
            val f = File(path)
            if (!f.exists()) return "missing"
            val uri = FileProvider.getUriForFile(a, a.packageName + ".sl_share", f)      // (3.230.0) its own provider – also in the Play Store's app
            base.setType("application/pdf").putExtra(Intent.EXTRA_STREAM, uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            base.clipData = ClipData.newRawUri(title, uri)
        } else {
            base.setType("text/plain")
        }
        if (text.isNotEmpty()) base.putExtra(Intent.EXTRA_TEXT, text)
        for (p in WA) {
            try {
                a.startActivity(Intent(base).setPackage(p))
                return "whatsapp"
            } catch (e: ActivityNotFoundException) {
                // this one is not on the phone – the next
            }
        }
        a.startActivity(Intent.createChooser(base, title).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
        return "chooser"
    }
}
