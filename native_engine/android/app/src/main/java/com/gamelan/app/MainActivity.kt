package com.gamelan.app

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.pm.ConfigurationInfo
import android.graphics.Color
import android.opengl.GLSurfaceView
import android.os.Bundle
import android.view.Gravity
import android.widget.FrameLayout
import android.widget.TextView

/**
 * Small Android shell for the native preview.
 *
 * Keep the Activity alive if the native library or requested GLES version is
 * unavailable. The renderer reports Java/JNI startup failures back to this UI.
 */
class MainActivity : Activity() {
    private var surface: GLSurfaceView? = null
    private var nativeReady = false
    private lateinit var root: FrameLayout
    private lateinit var status: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.rgb(7, 10, 18)
        window.navigationBarColor = Color.rgb(7, 10, 18)

        root = FrameLayout(this).apply { setBackgroundColor(Color.rgb(7, 10, 18)) }
        status = TextView(this).apply {
            text = "GAMELAN\n\nStarting native preview…"
            textSize = 16f
            gravity = Gravity.CENTER
            setTextColor(Color.rgb(232, 242, 255))
            setPadding(32, 32, 32, 32)
        }
        root.addView(status, FrameLayout.LayoutParams(-1, -1))
        setContentView(root)

        startNativePreview()
    }

    private fun startNativePreview() {
        if (!supportsGles3()) {
            showStartupError("This device does not report OpenGL ES 3.0 support. The preview is still open, but its renderer cannot start.")
            return
        }

        // Load before constructing GLSurfaceView so linker errors are handled
        // on the Activity thread instead of killing the GL renderer thread.
        try {
            System.loadLibrary("gamelan_android_jni")
            nativeReady = true
        } catch (error: Throwable) {
            showStartupError(
                "The native engine library could not be loaded.\n\n" +
                    "${error.javaClass.simpleName}: ${error.message ?: "No further details"}"
            )
            return
        }

        try {
            val gameSurface = GLSurfaceView(this).apply {
                setEGLContextClientVersion(3)
                setEGLConfigChooser(8, 8, 8, 8, 16, 0)
                setPreserveEGLContextOnPause(true)
                setRenderer(GameRenderer { message ->
                    runOnUiThread { showStartupError(message) }
                })
                renderMode = GLSurfaceView.RENDERMODE_CONTINUOUSLY
            }
            surface = gameSurface
            root.removeView(status)
            root.addView(gameSurface, FrameLayout.LayoutParams(-1, -1))
            status = TextView(this).apply {
                text = "GAMELAN  •  NATIVE ENGINE PREVIEW"
                textSize = 13f
                setTextColor(Color.rgb(232, 242, 255))
                setPadding(20, 28, 20, 16)
                setBackgroundColor(Color.TRANSPARENT)
            }
            root.addView(status, FrameLayout.LayoutParams(-1, -2, Gravity.TOP))
        } catch (error: Throwable) {
            showStartupError(
                "The graphics surface could not be created.\n\n" +
                    "${error.javaClass.simpleName}: ${error.message ?: "No further details"}"
            )
        }
    }

    private fun supportsGles3(): Boolean {
        val manager = getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return false
        val info: ConfigurationInfo = manager.deviceConfigurationInfo ?: return false
        return info.reqGlEsVersion >= 0x00030000
    }

    private fun showStartupError(message: String) {
        nativeReady = false
        surface?.let { root.removeView(it) }
        surface = null
        status = TextView(this).apply {
            text = "GAMELAN\n\nNATIVE PREVIEW UNAVAILABLE\n\n$message\n\nThe app stayed open so this error can be diagnosed."
            textSize = 15f
            gravity = Gravity.CENTER
            setTextColor(Color.rgb(255, 220, 220))
            setPadding(28, 28, 28, 28)
        }
        root.removeAllViews()
        root.addView(status, FrameLayout.LayoutParams(-1, -1))
    }

    override fun onResume() {
        super.onResume()
        surface?.onResume()
    }

    override fun onPause() {
        surface?.onPause()
        super.onPause()
    }

    override fun onDestroy() {
        surface = null
        nativeReady = false
        super.onDestroy()
    }
}
