package si.sketchline.lion

import androidx.core.content.FileProvider

/* (3.230.0) The app's OWN provider of a shared report's PDF (ShareKit.kt; authority <package>.sl_share, res/xml/sl_share_paths.xml – the
 * cache's folder share/ only). A class of its own so that it never meets another FileProvider of the manifest; the update's provider is
 * taken out of the Play Store's app, so the PDF never goes through that one. */
class ShareFileProvider : FileProvider()
