package si.sketchline.lion

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.verify.domain.DomainVerificationManager
import android.content.pm.verify.domain.DomainVerificationUserState
import android.net.Uri
import android.os.Build
import android.provider.Settings

/* (3.223.0, his brief "AUTOMATIC APP LINK PERMISSION DETECTION", 15-12-2026) do the ERP's links (the "Scan with Mobile" QR –
 * https://oneclicksolution-erp.vercel.app/scan, AndroidManifest.xml) open in THIS app? Channel "sl/links", lib/core/app_links.dart.
 * Only what Android lets an app READ is read – nothing is switched on or off from here; the person does it in Android's settings.
 *   state – Android 12 and later: DomainVerificationManager – isLinkHandlingAllowed ("Open supported links") and each declared host's
 *           state (verified by the site's assetlinks.json / selected by the person / none). Enabled = allowed AND every host verified
 *           or selected. Before Android 12 (no such manager): which app Android opens the link with now – this app (enabled), the
 *           chooser or another app (not enabled). Not readable: enabled = null (the app never asks then).
 *           Another app's name never leaves this file (only "app" / "chooser" / "other").
 *   open  – Android's "Open by default" page of THIS app (Android 12+); else the app's own page (its "Open by default" is in it);
 *           else Android's settings. Answers which page opened ("default" / "app" / "settings" / "" = none). */
object AppLinkKit {
    private const val PROBE = "https://oneclicksolution-erp.vercel.app/scan"

    fun state(ctx: Context): Map<String, Any?> {
        val out = HashMap<String, Any?>()
        out["sdk"] = Build.VERSION.SDK_INT
        if (Build.VERSION.SDK_INT >= 31) {
            try {
                val dvm = ctx.getSystemService(DomainVerificationManager::class.java)
                val st = dvm?.getDomainVerificationUserState(ctx.packageName)
                if (st != null) {
                    val hosts = HashMap<String, String>()
                    for ((h, v) in st.hostToStateMap) {
                        hosts[h] = when (v) {
                            DomainVerificationUserState.DOMAIN_STATE_VERIFIED -> "verified"
                            DomainVerificationUserState.DOMAIN_STATE_SELECTED -> "selected"
                            else -> "none"
                        }
                    }
                    out["how"] = "dvm"
                    out["allowed"] = st.isLinkHandlingAllowed
                    out["hosts"] = hosts
                    out["enabled"] = if (hosts.isEmpty()) null else st.isLinkHandlingAllowed && hosts.values.all { it != "none" }
                    return out
                }
            } catch (e: Throwable) {
                out["error"] = e.javaClass.simpleName
            }
        }
        try {
            val i = Intent(Intent.ACTION_VIEW, Uri.parse(PROBE)).addCategory(Intent.CATEGORY_BROWSABLE)
            val who = ctx.packageManager.resolveActivity(i, PackageManager.MATCH_DEFAULT_ONLY)?.activityInfo?.packageName ?: ""
            out["how"] = "resolve"
            out["handler"] = when {
                who.isEmpty() -> ""
                who == ctx.packageName -> "app"
                who == "android" -> "chooser"
                else -> "other"
            }
            out["enabled"] = if (who.isEmpty()) null else who == ctx.packageName
        } catch (e: Throwable) {
            out["enabled"] = null
        }
        return out
    }

    fun open(ctx: Context): String {
        val pkg = Uri.parse("package:" + ctx.packageName)
        val tries = ArrayList<Pair<String, Intent>>()
        if (Build.VERSION.SDK_INT >= 31) tries.add("default" to Intent(Settings.ACTION_APP_OPEN_BY_DEFAULT_SETTINGS, pkg))
        tries.add("app" to Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
        tries.add("settings" to Intent(Settings.ACTION_SETTINGS))
        for ((name, i) in tries) {
            try {
                if (ctx !is Activity) i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                ctx.startActivity(i)
                return name
            } catch (e: ActivityNotFoundException) {
                // this phone has no such page – the next one
            } catch (e: SecurityException) {
                // a maker that closed the page to apps – the next one
            }
        }
        return ""
    }
}
