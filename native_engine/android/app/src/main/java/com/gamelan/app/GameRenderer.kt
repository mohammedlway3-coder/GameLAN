package com.gamelan.app
import android.opengl.GLSurfaceView
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
class GameRenderer : GLSurfaceView.Renderer {
    private var phase = 0f
    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        System.loadLibrary("gamelan_android_jni")
        nativeOnSurfaceCreated()
    }
    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) { nativeOnSurfaceChanged(width, height) }
    override fun onDrawFrame(gl: GL10?) { phase += 0.008f; nativeOnDrawFrame(phase) }
    private external fun nativeOnSurfaceCreated()
    private external fun nativeOnSurfaceChanged(width: Int, height: Int)
    private external fun nativeOnDrawFrame(phase: Float)
}
