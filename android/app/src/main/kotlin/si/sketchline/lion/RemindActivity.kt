package si.sketchline.lion

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.content.res.ColorStateList
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat

/* (3.256.0) THE REMINDER'S SCREEN – his picture Attendance_Reminder_1: 1 · over the locked phone, full; 2 · over another app, a card at the foot; 3 · OUT in its own colour. Drawn by Android itself (no
 * Flutter – it stands in a moment, also with the app closed). RemindKit.kt brings it. */
class RemindActivity : Activity() {
    companion object {
        @Volatile var up = false
        private var here: RemindActivity? = null
        fun close() { val a = here ?: return; Handler(Looper.getMainLooper()).post { a.end() } }
    }

    private val hand = Handler(Looper.getMainLooper())
    private var b = Bundle()
    private var said = false
    private var ring: Ring? = null
    private var big: TextView? = null
    private var small: TextView? = null
    private val dp get() = resources.displayMetrics.density
    private fun px(v: Number) = (v.toFloat() * dp + 0.5f).toInt()
    private fun font(name: String, bold: Boolean): Typeface = try { Typeface.createFromAsset(assets, "flutter_assets/assets/fonts/$name.ttf") } catch (e: Throwable) { if (bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT }
    private val out get() = b.getString("kind") == "out"
    private val card get() = intent.getBooleanExtra("card", false)

    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        if (Build.VERSION.SDK_INT >= 27) { setShowWhenLocked(true); setTurnScreenOn(true) }
        else @Suppress("DEPRECATION") window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        @Suppress("DEPRECATION") if (Build.VERSION.SDK_INT < 35) { window.statusBarColor = Color.TRANSPARENT; window.navigationBarColor = Color.TRANSPARENT }
        here = this
        begin()
    }
    override fun onNewIntent(i: Intent) { super.onNewIntent(i); setIntent(i); hand.removeCallbacksAndMessages(null); said = false; begin() }
    override fun onDestroy() { if (here === this) { here = null; RemindKit.quiet(applicationContext) }; hand.removeCallbacksAndMessages(null); super.onDestroy() }
    @Deprecated("Android's own Back") override fun onBackPressed() { ignore() }

    private fun begin() {
        b = Bundle(intent.extras ?: Bundle())
        setContentView(if (card) cardView() else fullView())
        tick()
        up = true
        RemindKit.hush(applicationContext)      // the loud notification that brought it: its sound is this screen's from here
        RemindKit.ring(applicationContext)
        RemindKit.ack(b, if (card) "popup" else "locked")
        hand.postDelayed({ RemindKit.quiet(applicationContext) }, RemindKit.RING_MS)
        // nobody there: the screen may sleep again; a quiet notification stays until IN / OUT is marked
        hand.postDelayed({ RemindKit.note(applicationContext, b, false); end() }, RemindKit.RING_MS + 20000L)
    }
    fun end() { RemindKit.quiet(applicationContext); if (!isFinishing) finishAndRemoveTask() }
    private fun ignore() { if (said) return; said = true; RemindKit.ack(b, "ignore"); RemindKit.clear(applicationContext); end() }
    private fun mark() {
        if (said) return
        said = true; RemindKit.ack(b, "mark"); RemindKit.clear(applicationContext); RemindKit.quiet(applicationContext)
        val go = { try { startActivity(RemindKit.app(this, b).putExtra("sl_said", true)) } catch (e: Throwable) { /* the app is opened by hand */ }; end() }
        val k = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        if (Build.VERSION.SDK_INT >= 26 && k.isKeyguardLocked) k.requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
            override fun onDismissSucceeded() { go() }
            override fun onDismissError() { go() }
            override fun onDismissCancelled() { said = false }      // he did not unlock: the buttons stay
        }) else go()
    }

    /** the minutes: until the shift (or the close); after it until the late time ends */
    private fun tick() {
        val now = System.currentTimeMillis(); val goal = b.getLong("goal"); val late = now > goal
        val ms = (if (late) b.getLong("end") else goal) - now; val m = Math.max(0, Math.ceil(ms / 60000.0).toInt())
        big?.text = "$m"
        small?.text = if (card) (b.getString("mins") ?: "{n} min left").replace("{n}", "$m") + " • " + (b.getString("short") ?: b.getString("sub") ?: "") else b.getString(if (late) "late" else "left") ?: "minutes left"
        ring?.part = Math.max(0f, Math.min(1f, ms / (30f * 60000f))); ring?.invalidate()
        hand.postDelayed({ tick() }, 5000)
    }

    private fun text(t: String, sp: Float, color: Int, f: Typeface, center: Boolean = true) = TextView(this).apply { text = t; textSize = sp; setTextColor(color); typeface = f; if (center) gravity = Gravity.CENTER; includeFontPadding = true }
    private fun shape(r: Int, vararg c: Int, line: Int = 0) = GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM, if (c.size > 1) c else intArrayOf(c[0], c[0])).apply { cornerRadius = px(r).toFloat(); if (line != 0) setStroke(px(1), line) }
    private fun button(t: String, back: GradientDrawable, color: Int, key: String, go: () -> Unit) = text(t, 18f, color, font("Rubik_600SemiBold", true)).apply {
        background = RippleDrawable(ColorStateList.valueOf(0x33000000), back, null); isClickable = true; isFocusable = true; minHeight = px(56); setPadding(px(12), px(12), px(12), px(12)); tag = key; contentDescription = t
        setOnClickListener { go() }
        ViewCompat.setAccessibilityDelegate(this, object : androidx.core.view.AccessibilityDelegateCompat() { override fun onInitializeAccessibilityNodeInfo(h: View, i: androidx.core.view.accessibility.AccessibilityNodeInfoCompat) { super.onInitializeAccessibilityNodeInfo(h, i); i.className = "android.widget.Button" } })
    }
    private fun lp(top: Int = 0, w: Int = ViewGroup.LayoutParams.MATCH_PARENT, h: Int = ViewGroup.LayoutParams.WRAP_CONTENT, g: Int = Gravity.CENTER_HORIZONTAL) = LinearLayout.LayoutParams(w, h).apply { topMargin = px(top); gravity = g }
    private fun gap(w: Float) = View(this).apply { layoutParams = LinearLayout.LayoutParams(1, 0, w) }
    private fun pill(t: String, back: Int, color: Int) = text(t, 13.5f, color, font("Rubik_600SemiBold", true)).apply { background = shape(20, back); setPadding(px(14), px(6), px(14), px(6)) }
    private val testWord get() = b.getString("testw") ?: "TEST · no attendance is marked"
    private val gold = intArrayOf(0xFFF0C862.toInt(), 0xFFDCAD3F.toInt())

    /* 1 and 3 – over the locked phone */
    private fun fullView(): View {
        val head = if (out) 0xFFFFC08A.toInt() else 0xFFF0C862.toInt(); val soft = if (out) 0xFFE9CFC5.toInt() else 0xFFC3CFEA.toInt()
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER_HORIZONTAL; setPadding(px(24), px(16), px(24), px(8)) }
        val side = Math.max(140, Math.min(260, (resources.configuration.screenHeightDp * 0.32f).toInt()))
        col.addView(gap(0.7f))
        if (b.getBoolean("test")) col.addView(pill(testWord, 0x33FFFFFF, Color.WHITE), lp(0, ViewGroup.LayoutParams.WRAP_CONTENT))
        col.addView(text(b.getString("head") ?: "Attendance reminder", 16f, head, font("Rubik_600SemiBold", true)), lp(12))
        col.addView(text(b.getString("title") ?: "", 33f, Color.WHITE, font("Montserrat_800ExtraBold", true)), lp(2))
        col.addView(text(b.getString("sub") ?: "", 17f, soft, font("Rubik_400Regular", false)), lp(4))
        col.addView(gap(1f))
        val f = FrameLayout(this); ring = Ring(this, out, false)
        f.addView(ring, FrameLayout.LayoutParams(px(side), px(side)))
        val mid = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER }
        big = text("", 1f, Color.WHITE, font("Montserrat_800ExtraBold", true)).apply { includeFontPadding = false; setTextSize(TypedValue.COMPLEX_UNIT_DIP, side / 4.1f) }
        small = text("", 1f, soft, font("Rubik_500Medium", false)).apply { setTextSize(TypedValue.COMPLEX_UNIT_DIP, side / 15.5f); maxWidth = px(side * 0.56f) }
        mid.addView(big); mid.addView(small, lp(4)); f.addView(mid, FrameLayout.LayoutParams(px(side), px(side), Gravity.CENTER))
        col.addView(f, lp(16, px(side), px(side)))
        col.addView(gap(1f))
        if (!b.getString("box").isNullOrEmpty()) {
            val box = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; background = shape(16, 0x1FFFFFFF); setPadding(px(18), px(12), px(18), px(12)) }
            if (!b.getString("boxt").isNullOrEmpty()) box.addView(text(b.getString("boxt")!!, 15.5f, soft, font("Rubik_500Medium", false), false))
            box.addView(text(b.getString("box")!!, 17f, Color.WHITE, font("Rubik_600SemiBold", true), false), lp(2)); col.addView(box, lp(16))
        }
        col.addView(gap(0.8f))
        val foot = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(px(24), px(8), px(24), px(20)) }      // always in sight: on a small phone, with big letters, what is above them scrolls
        foot.addView(button(b.getString("mark") ?: "Mark Attendance", shape(18, *gold), 0xFF1B1608.toInt(), "mark") { mark() }, lp())
        foot.addView(button(b.getString("ignore") ?: "Ignore", shape(18, Color.TRANSPARENT, line = 0x73FFFFFF), Color.WHITE, "ignore") { ignore() }, lp(12))
        val nx = b.getLong("next"); foot.addView(text(if (nx > 0) (b.getString("nextt") ?: "Next reminder at") + " " + RemindKit.hm(nx) else " ", 14.5f, soft, font("Rubik_400Regular", false)), lp(12))
        val sc = ScrollView(this).apply { isFillViewport = true; isVerticalScrollBarEnabled = false; addView(col, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT)) }
        val all = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; addView(sc, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f)); addView(foot, lp()) }
        val root = Night(this, out).apply { addView(all, FrameLayout.LayoutParams(Math.min(resources.displayMetrics.widthPixels, px(520)), ViewGroup.LayoutParams.MATCH_PARENT, Gravity.CENTER_HORIZONTAL)) }
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, i -> val s = i.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout()); v.setPadding(s.left, s.top, s.right, s.bottom); i }
        return root
    }

    /* 2 – over another app */
    private fun cardView(): View {
        val c1 = if (out) 0xFF3A150C.toInt() else 0xFF16284F.toInt(); val c2 = if (out) 0xFF7C341B.toInt() else 0xFF24438A.toInt(); val soft = if (out) 0xFFE9CFC5.toInt() else 0xFFC3CFEA.toInt()
        val cardBox = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; background = shape(26, Color.WHITE); clipToOutline = true; elevation = px(12).toFloat() }
        val top = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL; setPadding(px(18), px(16), px(18), px(16)); background = GradientDrawable(GradientDrawable.Orientation.TL_BR, intArrayOf(c1, c2)).apply { val r = px(26).toFloat(); cornerRadii = floatArrayOf(r, r, r, r, 0f, 0f, 0f, 0f) } }
        val f = FrameLayout(this); ring = Ring(this, out, true); f.addView(ring, FrameLayout.LayoutParams(px(64), px(64)))
        big = text("", 1f, Color.WHITE, font("Montserrat_800ExtraBold", true)).apply { setTextSize(TypedValue.COMPLEX_UNIT_DIP, 21f) }; f.addView(big, FrameLayout.LayoutParams(px(64), px(64), Gravity.CENTER)); top.addView(f)
        val words = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(px(16), 0, 0, 0) }
        words.addView(text(b.getString("title") ?: "", 23f, Color.WHITE, font("Montserrat_800ExtraBold", true), false)); small = text("", 15.5f, soft, font("Rubik_400Regular", false), false); words.addView(small, lp(2))
        top.addView(words, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)); cardBox.addView(top, lp())
        val low = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(px(18), px(14), px(18), px(18)) }
        if (b.getBoolean("test")) low.addView(pill(testWord, 0xFFFFF1D6.toInt(), 0xFF7A4B00.toInt()), lp(0, ViewGroup.LayoutParams.WRAP_CONTENT, g = Gravity.START))
        if (!b.getString("box").isNullOrEmpty()) low.addView(text((b.getString("boxt") ?: "").let { if (it.isEmpty()) "" else "$it: " } + b.getString("box"), 16f, 0xFF3A4356.toInt(), font("Rubik_500Medium", false), false), lp(if (b.getBoolean("test")) 8 else 0))
        low.addView(button(b.getString("mark") ?: "Mark Attendance", shape(18, *gold), 0xFF1B1608.toInt(), "mark") { mark() }, lp(14))
        low.addView(button(b.getString("ignore") ?: "Ignore", shape(18, 0xFFEDF0F5.toInt()), 0xFF3A4356.toInt(), "ignore") { ignore() }, lp(10)); cardBox.addView(low, lp())
        val root = FrameLayout(this).apply { setBackgroundColor(0x8C0A0E18.toInt()) }
        val sc = ScrollView(this).apply { isVerticalScrollBarEnabled = false; clipToPadding = false; setPadding(px(12), px(24), px(12), px(12)); addView(cardBox) }
        root.addView(sc, FrameLayout.LayoutParams(Math.min(resources.displayMetrics.widthPixels, px(480)), ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL))
        ViewCompat.setOnApplyWindowInsetsListener(root) { v, i -> val s = i.getInsets(WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout()); v.setPadding(s.left, s.top, s.right, s.bottom); i }
        return root
    }

    /** the night behind the full screen */
    private class Night(c: Context, private val out: Boolean) : FrameLayout(c) {
        private val p = Paint(Paint.ANTI_ALIAS_FLAG)
        init { setWillNotDraw(false) }
        override fun onSizeChanged(w: Int, h: Int, ow: Int, oh: Int) { super.onSizeChanged(w, h, ow, oh); if (w > 0 && h > 0) p.shader = RadialGradient(w / 2f, h * 0.2f, Math.max(w, h) * 0.75f, if (out) intArrayOf(0xFF7C341B.toInt(), 0xFF401A10.toInt(), 0xFF1E0B07.toInt()) else intArrayOf(0xFF24438A.toInt(), 0xFF152A57.toInt(), 0xFF0A1633.toInt()), floatArrayOf(0f, 0.45f, 1f), Shader.TileMode.CLAMP) }
        override fun onDraw(c: Canvas) { c.drawRect(0f, 0f, width.toFloat(), height.toFloat(), p) }
    }
    /** the ring with the minutes that are left */
    private class Ring(c: Context, private val out: Boolean, private val mini: Boolean) : View(c) {
        var part = 0f
        private val p = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun onDraw(c: Canvas) {
            val w = width.toFloat(); val m = w / 2; val gold = if (out) 0xFFFF9A4D.toInt() else 0xFFEFC65B.toInt()
            p.style = Paint.Style.FILL
            if (!mini) { p.color = gold and 0x1AFFFFFF; c.drawCircle(m, m, m, p); c.drawCircle(m, m, m * 0.87f, p) }
            val r = if (mini) m * 0.88f else m * 0.725f; val line = if (mini) w * 0.095f else w * 0.042f
            p.color = if (out) 0xFF2A100B.toInt() else 0xFF10203F.toInt(); c.drawCircle(m, m, r, p)
            p.style = Paint.Style.STROKE; p.strokeWidth = line; p.color = if (out) 0xFF6B2C18.toInt() else 0xFF3A5291.toInt(); c.drawCircle(m, m, r, p)
            p.color = gold; p.strokeCap = Paint.Cap.ROUND; if (part > 0f) c.drawArc(RectF(m - r, m - r, m + r, m + r), -90f, 360f * part, false, p); p.strokeCap = Paint.Cap.BUTT
        }
    }
}
