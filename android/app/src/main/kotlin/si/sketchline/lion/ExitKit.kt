package si.sketchline.lion

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.os.Build

/* (3.259.0) WHY THE PHONE CLOSED THE APP – Android's own record of the last times this app ended (Android 11 on; lib/core/exit_note.dart, channel "sl/exit"): the reason, when, was it in front, how much memory it held.
 * Nothing of the person, of other apps or of what was on the screen. */
object ExitKit {
    fun last(ctx: Context): List<Map<String, Any?>> {
        if (Build.VERSION.SDK_INT < 30) return emptyList()
        val am = ctx.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return emptyList()
        val mem = ActivityManager.MemoryInfo(); am.getMemoryInfo(mem)
        return am.getHistoricalProcessExitReasons(ctx.packageName, 0, 8).filter { it.processName == ctx.packageName }.map {
            mapOf("why" to why(it.reason), "at" to it.timestamp, "imp" to it.importance, "status" to it.status, "mb" to it.rss / 1024, "words" to (it.description ?: "").take(120), "ram" to mem.totalMem / 1048576, "free" to mem.availMem / 1048576)
        }
    }

    private fun why(r: Int): String = when (r) {
        ApplicationExitInfo.REASON_EXIT_SELF -> "itself"
        ApplicationExitInfo.REASON_SIGNALED -> "killed"
        ApplicationExitInfo.REASON_LOW_MEMORY -> "low memory"
        ApplicationExitInfo.REASON_CRASH -> "crash"
        ApplicationExitInfo.REASON_CRASH_NATIVE -> "native crash"
        ApplicationExitInfo.REASON_ANR -> "not answering"
        ApplicationExitInfo.REASON_INITIALIZATION_FAILURE -> "did not start"
        ApplicationExitInfo.REASON_PERMISSION_CHANGE -> "permission changed"
        ApplicationExitInfo.REASON_EXCESSIVE_RESOURCE_USAGE -> "too much used"
        ApplicationExitInfo.REASON_USER_REQUESTED -> "closed by the person"
        ApplicationExitInfo.REASON_USER_STOPPED -> "user stopped"
        ApplicationExitInfo.REASON_DEPENDENCY_DIED -> "dependency"
        else -> "other $r"
    }
}
