package com.gamelan.app

import android.opengl.GLSurfaceView
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

class GameRenderer(private val onFailure: (String) -> Unit) : GLSurfaceView.Renderer {
    @Volatile private var failed = false
    @Volatile private var moveX = 0f
    @Volatile private var moveY = 0f
    @Volatile private var lookX = 0f
    @Volatile private var lookY = 0f
    @Volatile private var cameraFirst = false
    private var appliedCameraFirst = false
    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        try { if (!nativeOnSurfaceCreated()) { failed = true; onFailure("The world renderer could not initialize its OpenGL pipeline.") } }
        catch (e: Throwable) { report("Native renderer initialization failed", e) }
    }
    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        if (!failed && width > 0 && height > 0) invoke("Native surface resize failed") { nativeOnSurfaceChanged(width, height) }
    }
    override fun onDrawFrame(gl: GL10?) {
        if (!failed) invoke("Native world update failed") {
            nativeOnInput(moveX, moveY, lookX, lookY)
            lookX = 0f; lookY = 0f
            if (appliedCameraFirst != cameraFirst) { nativeSetCameraMode(cameraFirst); appliedCameraFirst = cameraFirst }
            nativeOnDrawFrame()
        }
    }
    fun setMovement(x: Float, y: Float) { moveX = x; moveY = y }
    fun look(dx: Float, dy: Float) { lookX = (lookX + dx * 7f).coerceIn(-1.2f, 1.2f); lookY = (lookY + dy * 5f).coerceIn(-.8f, .8f) }
    fun setCameraMode(first: Boolean) { cameraFirst = first }
    fun placeBlock() { if (!failed) invoke("Block placement failed") { nativeOnTap(false) } }
    private inline fun invoke(label: String, action: () -> Unit) { if (!failed) try { action() } catch (e: Throwable) { report(label, e) } }
    private fun report(label: String, e: Throwable) { failed = true; onFailure("$label.\n\n${e.javaClass.simpleName}: ${e.message ?: "No further details"}") }
    private external fun nativeOnSurfaceCreated(): Boolean
    private external fun nativeOnSurfaceChanged(width: Int, height: Int)
    private external fun nativeOnInput(moveX: Float, moveY: Float, lookX: Float, lookY: Float)
    private external fun nativeSetCameraMode(firstPerson: Boolean)
    private external fun nativeOnTap(remove: Boolean)
    private external fun nativeOnDrawFrame()
}
