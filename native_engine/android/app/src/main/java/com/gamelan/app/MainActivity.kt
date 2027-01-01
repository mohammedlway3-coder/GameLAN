package com.gamelan.app
import android.app.Activity
import android.opengl.GLSurfaceView
import android.os.Bundle
import android.view.View
import android.widget.FrameLayout
import android.widget.TextView
class MainActivity : Activity() {
    private lateinit var surface: GLSurfaceView
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_LAYOUT_STABLE or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
        surface = GLSurfaceView(this).apply {
            setEGLContextClientVersion(3)
            setRenderer(GameRenderer())
            renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
        }
        val overlay = TextView(this).apply {
            text = "GAMELAN  •  NATIVE ENGINE PREVIEW"
            textSize = 13f
            setTextColor(0xFFE8F2FF.toInt())
            setPadding(20, 28, 20, 16)
        }
        setContentView(FrameLayout(this).apply {
            addView(surface, FrameLayout.LayoutParams(-1, -1))
            addView(overlay)
        })
    }
    override fun onResume() { super.onResume(); if (::surface.isInitialized) surface.onResume() }
    override fun onPause() { if (::surface.isInitialized) surface.onPause(); super.onPause() }
}
