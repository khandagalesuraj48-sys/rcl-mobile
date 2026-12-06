package si.sketchline.lion

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream
import java.io.File

/* (3.198.0 – his brief "HR APP – NEW UI IMPROVEMENTS": "preview mandatory … PDF … zoom") A PDF of his own papers shown INSIDE the app
 * (lib/core/pdf_pages.dart, channel "sl/pdf"): Android's own PdfRenderer draws a page of a file the app keeps in its cache – no other
 * app, no link handed out. pages {path} – how many pages; page {path, index, width} – that page as a PNG, [width] points wide.
 * (PdfRenderer closes the file it was given when it is closed itself.) */
object PdfKit {
    private fun open(path: String) = PdfRenderer(ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY))

    fun pages(path: String): Int = open(path).use { it.pageCount }

    fun page(path: String, index: Int, width: Int): ByteArray = open(path).use { r ->
        r.openPage(index.coerceIn(0, r.pageCount - 1)).use { p ->
            val w = width.coerceIn(200, 2400)
            val h = (w.toFloat() * p.height / p.width).toInt().coerceAtLeast(1)
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            bmp.eraseColor(Color.WHITE)
            p.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
            val out = ByteArrayOutputStream()
            bmp.compress(Bitmap.CompressFormat.PNG, 100, out)
            bmp.recycle()
            out.toByteArray()
        }
    }
}
