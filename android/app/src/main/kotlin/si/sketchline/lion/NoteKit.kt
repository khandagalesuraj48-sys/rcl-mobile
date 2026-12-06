package si.sketchline.lion

import android.app.ActivityManager
import android.app.NotificationManager
import android.content.ComponentName
import android.media.AudioManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat

/* (3.196.0, his brief "SKETCHLINE LION – FINAL PRODUCTION UPGRADE" – the notification set-up and the Health Centre; channel "sl/notes",
 * lib/core/note_kit.dart). Only what Android lets an app READ is read – nothing is switched on or off from here:
 *   health  – notifications allowed (the app), each channel's importance / sound / vibration / lock-screen visibility, the battery saver
 *             leaves the app alone (isIgnoringBatteryOptimizations – read only; the app never asks for the "ignore" permission), background
 *             restricted (Android 9+), Do Not Disturb, the maker, the model, Android's version, WHO INSTALLED the app (Google Play / a file /
 *             another store – the installer's package name, as Android says it; empty = not known)
 *   open    – one of Android's own settings pages: the app's notifications, one channel, the battery list, the app's page, Do Not Disturb,
 *             and the maker's own "auto start" page where it is known (Xiaomi, Vivo, Oppo, Realme, Huawei, Honor, Asus) – the app's page
 *             when that page is not on the phone. Never a setting is changed by the app.
 * (3.197.0 – his brief "URGENT PRODUCTION IMPROVEMENTS" §1: "verify the correctness of the current Lock Screen and Sound verification status")
 *   health  + the phone's ringer (silent / vibrate / normal) and the notification volume – a sound can be called "verified" only with
 *             them; the phone's own "notifications on the lock screen" is NOT readable by an app – never reported as fine
 *   open    "battery" – the most specific page: Android 12 and later the app's own page (its "App battery usage" → Unrestricted);
 *             before, the battery-optimisation list. The app never asks for the "ignore battery optimisations" permission (Google
 *             Play allows it only to apps whose core function needs it – the notifications come by Firebase's high-priority messages). */
object NoteKit {
    fun health(ctx: Context): Map<String, Any?> {
        val out = HashMap<String, Any?>()
        val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        out["notifications"] = NotificationManagerCompat.from(ctx).areNotificationsEnabled()
        if (Build.VERSION.SDK_INT >= 26) {
            val ch = HashMap<String, Any?>()
            for (c in nm.notificationChannels) {
                if (!c.id.startsWith("sl_")) continue
                ch[c.id] = mapOf("importance" to c.importance, "sound" to (c.sound != null), "vibrate" to c.shouldVibrate(), "lock" to c.lockscreenVisibility, "dnd" to c.canBypassDnd())
            }
            out["channels"] = ch
        }
        if (Build.VERSION.SDK_INT >= 23) {
            val pm = ctx.getSystemService(Context.POWER_SERVICE) as PowerManager
            out["battery_free"] = pm.isIgnoringBatteryOptimizations(ctx.packageName)
            out["dnd"] = nm.currentInterruptionFilter      // 1 = all, 2 = priority, 3 = none, 4 = alarms
        }
        if (Build.VERSION.SDK_INT >= 28) {
            val am = ctx.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            out["bg_restricted"] = am.isBackgroundRestricted
        }
        try {
            val am = ctx.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            out["ringer"] = am.ringerMode                       // 0 silent, 1 vibrate, 2 normal
            out["notif_vol"] = am.getStreamVolume(AudioManager.STREAM_NOTIFICATION)
        } catch (e: Throwable) { /* not said */ }
        out["maker"] = Build.MANUFACTURER ?: ""
        out["model"] = Build.MODEL ?: ""
        out["sdk"] = Build.VERSION.SDK_INT
        out["release"] = Build.VERSION.RELEASE ?: ""
        out["package"] = ctx.packageName
        out["installer"] = installer(ctx)
        return out
    }

    private fun installer(ctx: Context): String = try {
        if (Build.VERSION.SDK_INT >= 30) ctx.packageManager.getInstallSourceInfo(ctx.packageName).installingPackageName ?: ""
        else @Suppress("DEPRECATION") (ctx.packageManager.getInstallerPackageName(ctx.packageName) ?: "")
    } catch (e: Throwable) { "" }

    private fun go(ctx: Context, i: Intent): Boolean = try {
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (i.resolveActivity(ctx.packageManager) == null) false else { ctx.startActivity(i); true }
    } catch (e: Throwable) { false }

    private fun appPage(ctx: Context) = go(ctx, Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", ctx.packageName, null)))

    fun open(ctx: Context, what: String): Boolean {
        return when {
            what == "notifications" -> if (Build.VERSION.SDK_INT >= 26) go(ctx, Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName)) || appPage(ctx) else appPage(ctx)
            what.startsWith("channel:") -> if (Build.VERSION.SDK_INT >= 26) go(ctx, Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName)
                .putExtra(Settings.EXTRA_CHANNEL_ID, what.removePrefix("channel:"))) || open(ctx, "notifications") else appPage(ctx)
            what == "battery" -> if (Build.VERSION.SDK_INT >= 31) appPage(ctx) || go(ctx, Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                else (Build.VERSION.SDK_INT >= 23 && go(ctx, Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))) || appPage(ctx)
            what == "dnd" -> (Build.VERSION.SDK_INT >= 23 && go(ctx, Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))) || go(ctx, Intent(Settings.ACTION_SETTINGS))
            what == "autostart" -> autostart(ctx) || appPage(ctx)
            else -> appPage(ctx)
        }
    }

    // the makers' own "auto start / background" pages (known component names; a phone without it: false → the app's page)
    private fun autostart(ctx: Context): Boolean {
        val list = listOf(
            "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
            "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
            "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
            "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.asus.mobilemanager" to "com.asus.mobilemanager.autostart.AutoStartActivity",
            "com.oneplus.security" to "com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity",
        )
        for ((p, c) in list) if (go(ctx, Intent().setComponent(ComponentName(p, c)))) return true
        return false
    }
}
