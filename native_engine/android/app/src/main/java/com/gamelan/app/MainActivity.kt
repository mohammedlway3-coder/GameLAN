package com.gamelan.app

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.pm.ConfigurationInfo
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.opengl.GLSurfaceView
import android.os.Bundle
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.PopupWindow
import android.widget.TextView
import kotlin.math.abs

class MainActivity : Activity() {
    private lateinit var root: FrameLayout
    private lateinit var updater: GameLanUpdater
    private lateinit var updateLabel: TextView
    private var surface: GameSurfaceView? = null
    private var joystick: VirtualJoystick? = null
    private var inGame = false
    private var firstPerson = false
    private var statusMessage = "Ready to build."

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.rgb(8, 13, 24)
        window.navigationBarColor = Color.rgb(8, 13, 24)
        root = FrameLayout(this).apply { setBackgroundColor(Color.rgb(8, 13, 24)) }
        setContentView(root)
        updateLabel = label(statusMessage, 11, Color.rgb(190, 207, 229))
        updater = GameLanUpdater(this) { message -> runOnUiThread { statusMessage = message; updateLabel.text = message } }
        showHome()
    }

    private fun showHome() {
        inGame = false
        root.removeAllViews()
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(28, 32, 28, 32)
        }
        val eyebrow = label("GAMELAN PRESENTS", 13, Color.rgb(90, 205, 255))
        eyebrow.letterSpacing = .18f
        val title = label("BLOCKWORKS", 38, Color.WHITE).apply { typeface = Typeface.DEFAULT_BOLD; gravity = Gravity.CENTER }
        val meme = label("I came. I saw.\nI placed one block.\nNow it's a civilisation.", 20, Color.rgb(225, 237, 255)).apply {
            gravity = Gravity.CENTER; setPadding(12, 24, 12, 28)
        }
        val play = button("▶   ENTER THE WORLD").apply { setOnClickListener { startWorld() } }
        panel.addView(eyebrow)
        panel.addView(title)
        panel.addView(meme)
        panel.addView(play, LinearLayout.LayoutParams(-1, 58))
        val hint = label("A tiny block can become a very large problem.", 12, Color.rgb(126, 146, 174)).apply {
            gravity = Gravity.CENTER; setPadding(8, 22, 8, 0)
        }
        panel.addView(hint)
        root.addView(panel, FrameLayout.LayoutParams(-1, -2, Gravity.CENTER))
        val dots = button("SETTINGS").apply { textSize = 11f; setOnClickListener { showSettings(it) } }
        root.addView(dots, FrameLayout.LayoutParams(58, 58, Gravity.TOP or Gravity.END).apply { setMargins(0, 18, 16, 0) })
        val footer = label("NATIVE WORLD BUILDING • EARLY ACCESS", 10, Color.rgb(103, 122, 149)).apply { gravity = Gravity.CENTER }
        root.addView(footer, FrameLayout.LayoutParams(-1, 30, Gravity.BOTTOM))
    }

    private fun startWorld() {
        if (!supportsGles3()) { showMessage("This device does not report OpenGL ES 3.0 support."); return }
        try { System.loadLibrary("gamelan_android_jni") }
        catch (e: Throwable) { showMessage("Native engine could not load: ${e.message ?: e.javaClass.simpleName}"); return }
        inGame = true
        root.removeAllViews()
        val worldPrefs = getSharedPreferences("blockworks_world", Context.MODE_PRIVATE)
        val renderer = GameRenderer(
            onFailure = { message -> runOnUiThread { showMessage(message) } },
            onSave = { snapshot -> worldPrefs.edit().putString("snapshot", snapshot).apply() },
            savedWorld = worldPrefs.getString("snapshot", "") ?: ""
        )
        val view = GameSurfaceView(this, renderer) { renderer.placeBlock() }.apply {
            setEGLContextClientVersion(3)
            setEGLConfigChooser(8, 8, 8, 8, 16, 0)
            setPreserveEGLContextOnPause(true)
            setRenderer(renderer)
            renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
        }
        surface = view
        renderer.setCameraMode(firstPerson)
        root.addView(view, FrameLayout.LayoutParams(-1, -1))
        val stick = VirtualJoystick(this) { x, y -> renderer.setMovement(x, y) }
        joystick = stick
        root.addView(stick, FrameLayout.LayoutParams(154, 154, Gravity.BOTTOM or Gravity.START).apply { setMargins(18, 0, 0, 24) })

        val top = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.END; setPadding(8, 12, 12, 8) }
        top.addView(button("MENU").apply { textSize = 11f; setOnClickListener { showSettings(it) } }, LinearLayout.LayoutParams(78, 48))
        root.addView(top, FrameLayout.LayoutParams(-1, -2, Gravity.TOP))

        val mode = button("3RD PERSON").apply { textSize = 11f; setOnClickListener {
            firstPerson = !firstPerson
            renderer.setCameraMode(firstPerson)
            text = if (firstPerson) "1ST PERSON" else "3RD PERSON"
        } }
        root.addView(mode, FrameLayout.LayoutParams(118, 46, Gravity.TOP or Gravity.START).apply { setMargins(12, 14, 0, 0) })

        val remove = button("REMOVE BLOCK").apply { textSize = 11f; background = rounded(Color.rgb(154, 65, 65), 12); setOnClickListener { renderer.removeBlock() } }
        root.addView(remove, FrameLayout.LayoutParams(104, 44, Gravity.BOTTOM or Gravity.END).apply { setMargins(0, 0, 16, 28) })
        val jump = button("↑ JUMP").apply { textSize = 12f; background = rounded(Color.rgb(45, 135, 100), 12); setOnClickListener { renderer.jump() } }
        root.addView(jump, FrameLayout.LayoutParams(92, 46, Gravity.TOP or Gravity.END).apply { setMargins(0, 76, 16, 0) })
        val palette = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER; background = rounded(Color.argb(190, 12, 22, 38), 16); setPadding(5, 5, 5, 5) }
        val materials = listOf("BLUE", "RED", "GOLD", "GREEN", "PURPLE")
        val materialColors = listOf(Color.rgb(55,145,220), Color.rgb(220,75,60), Color.rgb(220,160,45), Color.rgb(55,170,105), Color.rgb(145,90,205))
        var activeMaterial = -1
        materials.forEachIndexed { index, name ->
            palette.addView(Button(this).apply {
                text = name; textSize = 9f; isAllCaps = false; setTextColor(Color.WHITE); background = rounded(materialColors[index], 9)
                alpha = .62f
                setOnClickListener {
                    activeMaterial = if (activeMaterial == index) -1 else index
                    renderer.setMaterial(activeMaterial)
                    materials.indices.forEach { i -> palette.getChildAt(i).alpha = if (i == activeMaterial) 1f else .62f }
                }
            }, LinearLayout.LayoutParams(0, 38, 1f).apply { setMargins(2, 0, 2, 0) })
        }
        root.addView(palette, FrameLayout.LayoutParams(250, 48, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL).apply { setMargins(0, 0, 0, 72) })\n        val shapes = listOf("CUBE", "STAIR", "SLOPE", "CORNER", "LADDER", "LANTERN")\n        val shapePalette = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER; background = rounded(Color.argb(205, 12, 22, 38), 14); setPadding(3, 3, 3, 3) }\n        var activeShape = 0\n        shapes.forEachIndexed { index, name -> shapePalette.addView(Button(this).apply { text = name; textSize = 8f; isAllCaps = false; setTextColor(Color.WHITE); background = rounded(if (index == 0) Color.rgb(45, 135, 100) else Color.rgb(42, 61, 82), 7); setOnClickListener { activeShape = index; renderer.setShape(index); shapes.indices.forEach { i -> shapePalette.getChildAt(i).alpha = if (i == activeShape) 1f else .58f } } }, LinearLayout.LayoutParams(0, 36, 1f).apply { setMargins(1, 0, 1, 0) }) }\n        root.addView(shapePalette, FrameLayout.LayoutParams(340, 44, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL).apply { setMargins(0, 0, 0, 24) })
        root.addView(label("SHAPE + MATERIAL • ROTATION FOLLOWS VIEW", 9, Color.rgb(220, 232, 248)).apply {
            gravity = Gravity.CENTER; setBackgroundColor(Color.argb(150, 8, 13, 24))
        }, FrameLayout.LayoutParams(250, 22, Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL).apply { setMargins(0, 0, 0, 76) })
        root.addView(label("MOVE", 9, Color.WHITE).apply {
            gravity = Gravity.CENTER; setBackgroundColor(Color.argb(125, 8, 13, 24))
        }, FrameLayout.LayoutParams(70, 20, Gravity.BOTTOM or Gravity.START).apply { setMargins(60, 0, 0, 178) })
        root.addView(AimReticle(this), FrameLayout.LayoutParams(34, 34, Gravity.CENTER))

        val back = button("HOME").apply { textSize = 11f; setOnClickListener { surface?.onPause(); surface = null; showHome() } }
        root.addView(back, FrameLayout.LayoutParams(78, 42, Gravity.TOP or Gravity.START).apply { setMargins(12, 68, 0, 0) })
    }

    private fun showSettings(anchor: View) {
        val content = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(16, 14, 16, 14)
            background = rounded(Color.rgb(20, 31, 49), 18)
        }
        content.addView(label("QUICK SETTINGS", 14, Color.WHITE).apply { typeface = Typeface.DEFAULT_BOLD; setPadding(4, 4, 4, 12) })
        content.addView(button("Check for updates").apply { setOnClickListener { updater.check(); updateLabel.text = "Checking for updates…"; } })
        content.addView(updateLabel.also { it.text = statusMessage; it.textSize = 11f; it.setPadding(8, 8, 8, 8) })
        content.addView(button(if (firstPerson) "Switch to third person" else "Switch to first person").apply {
            setOnClickListener { firstPerson = !firstPerson; surface?.rendererBridge?.setCameraMode(firstPerson); text = "Camera mode changed"; dismissPopup() }
        })
        content.addView(button("Back to home").apply { setOnClickListener { dismissPopup(); surface?.onPause(); surface = null; showHome() } })
        val popup = PopupWindow(content, dp(250), -2, true).apply { isOutsideTouchable = true; elevation = dp(14).toFloat() }
        activePopup = popup
        popup.setBackgroundDrawable(rounded(Color.TRANSPARENT, 18))
        popup.showAtLocation(root, Gravity.TOP or Gravity.END, dp(12), dp(72))
    }
    private var activePopup: PopupWindow? = null
    private fun dismissPopup() { activePopup?.dismiss(); activePopup = null }

    private fun supportsGles3(): Boolean {
        val manager = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return false
        val info: ConfigurationInfo = manager.deviceConfigurationInfo ?: return false
        return info.reqGlEsVersion >= 0x00030000
    }
    private fun showMessage(message: String) {
        root.removeAllViews()
        root.addView(label("BLOCKWORKS\n\n$message", 16, Color.WHITE).apply { gravity = Gravity.CENTER; setPadding(24, 24, 24, 24) },
            FrameLayout.LayoutParams(-1, -1))
        root.addView(button("BACK TO HOME").apply { setOnClickListener { showHome() } },
            FrameLayout.LayoutParams(-1, 56, Gravity.BOTTOM).apply { setMargins(24, 0, 24, 24) })
    }
    private fun label(text: String, size: Int, color: Int) = TextView(this).apply { this.text = text; textSize = size.toFloat(); setTextColor(color) }
    private fun button(text: String) = Button(this).apply {
        this.text = text; isAllCaps = false; textSize = 14f; setTextColor(Color.WHITE)
        background = rounded(Color.rgb(30, 103, 160), 14)
    }
    private fun rounded(color: Int, radius: Int) = GradientDrawable().apply { setColor(color); cornerRadius = dp(radius).toFloat() }
    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()
    override fun onResume() { super.onResume(); surface?.onResume() }
    override fun onPause() { surface?.onPause(); super.onPause() }
    override fun onDestroy() { dismissPopup(); surface = null; super.onDestroy() }
}

private class GameSurfaceView(context: Context, val rendererBridge: GameRenderer, private val onWorldTap: () -> Unit) : GLSurfaceView(context) {
    private var lastX = 0f
    private var lastY = 0f
    private var lastPinchDistance = 0f
    private var zoomDistance = rendererBridge.currentCameraZoom()
    private var activeLookPointer = -1
    private var tapCandidate = false
    private var downX = 0f
    private var downY = 0f
    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                downX = event.x; downY = event.y
                tapCandidate = event.x > width * .38f
                activeLookPointer = if (tapCandidate) event.getPointerId(0) else -1
                lastX = event.x; lastY = event.y
                return true
            }
            MotionEvent.ACTION_POINTER_DOWN -> { tapCandidate = false; if (event.pointerCount >= 2) { lastPinchDistance = pointerDistance(event); activeLookPointer = -1 }; return true }
            MotionEvent.ACTION_MOVE -> {
                if (event.pointerCount >= 2) {
                    val distance = pointerDistance(event)
                    if (lastPinchDistance > 0f) {
                        zoomDistance = (zoomDistance + (lastPinchDistance - distance) * .018f).coerceIn(1.25f, 18f)
                        rendererBridge.setCameraZoom(zoomDistance)
                    }
                    lastPinchDistance = distance
                    return true
                }
                val dx = event.x - lastX; val dy = event.y - lastY
                if (kotlin.math.abs(event.x - downX) > 14f || kotlin.math.abs(event.y - downY) > 14f) tapCandidate = false
                lastX = event.x; lastY = event.y
                if (activeLookPointer >= 0 && !tapCandidate) rendererBridge.look(dx / width.coerceAtLeast(1), dy / height.coerceAtLeast(1))
                return true
            }
            MotionEvent.ACTION_POINTER_UP -> {
                lastPinchDistance = 0f
                val remaining = if (event.actionIndex == 0) 1 else 0
                if (remaining < event.pointerCount) { lastX = event.getX(remaining); lastY = event.getY(remaining); activeLookPointer = event.getPointerId(remaining) }
                return true
            }
            MotionEvent.ACTION_UP -> {
                lastPinchDistance = 0f
                if (tapCandidate && event.x > width * .38f) onWorldTap()
                tapCandidate = false; activeLookPointer = -1; performClick(); return true
            }
            MotionEvent.ACTION_CANCEL -> { lastPinchDistance = 0f; tapCandidate = false; activeLookPointer = -1; return true }
        }
        return true
    }
    private fun pointerDistance(event: MotionEvent): Float {
        val dx = event.getX(0) - event.getX(1)
        val dy = event.getY(0) - event.getY(1)
        return kotlin.math.sqrt(dx * dx + dy * dy)
    }
    override fun performClick(): Boolean { super.performClick(); return true }
}

private class VirtualJoystick(context: Context, private val changed: (Float, Float) -> Unit) : View(context) {
    private var xValue = 0f
    private var yValue = 0f
    private val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
    override fun onDraw(canvas: android.graphics.Canvas) {
        super.onDraw(canvas)
        val cx = width / 2f; val cy = height / 2f; val r = width.coerceAtMost(height) * .43f
        paint.color = Color.argb(100, 12, 22, 38); canvas.drawCircle(cx, cy, r, paint)
        paint.color = Color.argb(180, 120, 190, 235); paint.style = android.graphics.Paint.Style.STROKE; paint.strokeWidth = 3f
        canvas.drawCircle(cx, cy, r, paint); paint.style = android.graphics.Paint.Style.FILL
        paint.color = Color.argb(210, 45, 145, 220)
        canvas.drawCircle(cx + xValue * r * .62f, cy + yValue * r * .62f, r * .34f, paint)
    }
    override fun onTouchEvent(event: MotionEvent): Boolean {
        val r = width.coerceAtMost(height) * .43f
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_MOVE -> {
                xValue = ((event.x - width / 2f) / r).coerceIn(-1f, 1f)
                yValue = ((event.y - height / 2f) / r).coerceIn(-1f, 1f)
                if (xValue * xValue + yValue * yValue > 1f) { val n = kotlin.math.sqrt(xValue*xValue+yValue*yValue); xValue /= n; yValue /= n }
                changed(xValue, yValue); invalidate(); return true
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> { xValue = 0f; yValue = 0f; changed(0f, 0f); invalidate(); return true }
        }
        return true
    }
}

private class AimReticle(context: Context) : View(context) {
    private val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.WHITE
        style = android.graphics.Paint.Style.STROKE
        strokeWidth = 2f
    }
    override fun onDraw(canvas: android.graphics.Canvas) {
        super.onDraw(canvas)
        val cx = width / 2f
        val cy = height / 2f
        paint.color = Color.argb(190, 8, 13, 24)
        paint.strokeWidth = 5f
        canvas.drawCircle(cx, cy, 7f, paint)
        paint.color = Color.WHITE
        paint.strokeWidth = 1.8f
        canvas.drawCircle(cx, cy, 7f, paint)
        canvas.drawLine(cx - 15f, cy, cx - 9f, cy, paint)
        canvas.drawLine(cx + 9f, cy, cx + 15f, cy, paint)
        canvas.drawLine(cx, cy - 15f, cx, cy - 9f, paint)
        canvas.drawLine(cx, cy + 9f, cx, cy + 15f, paint)
    }
}
