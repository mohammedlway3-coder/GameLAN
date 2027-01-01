package com.gamelan.app

import android.opengl.GLSurfaceView
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

/**
 * Thin JNI bridge. Library loading is performed by MainActivity so failures
 * can be shown in the normal Android UI rather than crashing the GL thread.
 */
class GameRenderer(
    private val onFailure: (String) -> Unit
) : GLSurfaceView.Renderer {
    private var phase = 0f
    @Volatile private var failed = false

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        invokeNative("Native surface initialization failed") {
            nativeOnSurfaceCreated()
        }
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        if (failed || width <= 0 || height <= 0) return
        invokeNative("Native surface resize failed") {
            nativeOnSurfaceChanged(width, height)
        }
    }

    override fun onDrawFrame(gl: GL10?) {
        if (failed) return
        phase += 0.008f
        invokeNative("Native rendering failed") {
            nativeOnDrawFrame(phase)
        }
    }

    private inline fun invokeNative(label: String, action: () -> Unit) {
        if (failed) return
        try {
            action()
        } catch (error: Throwable) {
            failed = true
            onFailure(
                "$label.\n\n${error.javaClass.simpleName}: " +
                    (error.message ?: "No further details")
            )
        }
    }

    private external fun nativeOnSurfaceCreated()
    private external fun nativeOnSurfaceChanged(width: Int, height: Int)
    private external fun nativeOnDrawFrame(phase: Float)
}
