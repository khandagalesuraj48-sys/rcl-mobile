package si.sketchline.lion

import android.annotation.SuppressLint
import android.content.Context
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock

/* (3.254.0 – his words of 26-12-2026 with a picture of "Your location could not be found": "location find hot nahiye urgent fix") THE PHONE'S PLACE STRAIGHT
 * FROM ANDROID (lib/core/gps_fast.dart, channel "rcl/attend"): the GPS itself and the network's own reading – not through Google Play services, whose
 * reading can stay away for minutes on some phones although the phone knows where it is. Asked only when Google's way gave nothing in the first
 * seconds. "place" {limit, want, young} – the first reading that is exact enough (want > 0: to so many metres), at the end the most exact one, null = none;
 * its age by the phone's own running clock (a person cannot set it), never older than [young]; a made-up location says so (mocked). "placeStop" – another
 * way was first. Only with the location allowed for the app already (nothing is asked here). */
object PlaceKit {
    private var stop: (() -> Unit)? = null

    fun cancel() { val s = stop; stop = null; s?.invoke() }

    @SuppressLint("MissingPermission")
    fun ask(ctx: Context, limitMs: Long, want: Double, youngMs: Long, done: (Map<String, Any>?) -> Unit) {
        cancel()
        val lm = ctx.applicationContext.getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        val hand = Handler(Looper.getMainLooper())
        var best: Location? = null
        var said = false
        var listener: LocationListener? = null
        fun end(l: Location?) {
            if (said) return
            said = true
            stop = null
            hand.removeCallbacksAndMessages(null)
            listener?.let { try { lm?.removeUpdates(it) } catch (e: Exception) { /* gone already */ } }
            done(if (l == null) null else mapOf(
                "latitude" to l.latitude, "longitude" to l.longitude, "accuracy" to (if (l.hasAccuracy()) l.accuracy.toDouble() else -1.0),
                "age" to age(l), "is_mocked" to mocked(l), "provider" to (l.provider ?: "")))
        }
        if (lm == null) { done(null); return }
        val on = object : LocationListener {
            override fun onLocationChanged(l: Location) {
                if (said || age(l) > youngMs) return
                val b = best
                if (b == null || (l.hasAccuracy() && (!b.hasAccuracy() || l.accuracy < b.accuracy))) best = l
                if (mocked(l) || (l.hasAccuracy() && (want <= 0 || l.accuracy <= want))) end(l)
            }
            // (Android 9 and older call these – without them the app would stop there)
            @Deprecated("Deprecated in Java") override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}
            override fun onProviderEnabled(provider: String) {}
            override fun onProviderDisabled(provider: String) {}
        }
        listener = on
        var asked = 0
        for (p in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) {
            try {
                if (lm.isProviderEnabled(p)) { lm.requestLocationUpdates(p, 1000L, 0f, on, Looper.getMainLooper()); asked++ }
            } catch (e: Exception) { /* this phone has not this one, or it is not allowed: the other */ }
        }
        if (asked == 0) { end(null); return }
        stop = { end(best) }
        hand.postDelayed({ end(best) }, limitMs.coerceIn(1000L, 60000L))
    }

    private fun age(l: Location): Long = ((SystemClock.elapsedRealtimeNanos() - l.elapsedRealtimeNanos) / 1000000L).coerceAtLeast(0L)

    @Suppress("DEPRECATION")
    private fun mocked(l: Location): Boolean = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) l.isMock else l.isFromMockProvider
}
