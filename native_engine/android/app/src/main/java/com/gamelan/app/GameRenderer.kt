package com.gamelan.app

import android.opengl.GLSurfaceView
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

class GameRenderer(private val onFailure: (String) -> Unit, private val onSave: (String) -> Unit, savedWorld: String) : GLSurfaceView.Renderer {
    @Volatile private var latestSnapshot = savedWorld
    @Volatile private var failed = false
    @Volatile private var moveX = 0f
    @Volatile private var moveY = 0f
    @Volatile private var lookX = 0f
    @Volatile private var lookY = 0f
    @Volatile private var cameraFirst = false
    @Volatile private var cameraDistance = 5.5f
    @Volatile private var selectedMaterial = 0
    @Volatile private var selectedShape = 0
    @Volatile private var pendingTap = 0
    @Volatile private var pendingJump = false
    private var appliedCameraFirst = false
    private var appliedZoom = cameraDistance
    private var appliedMaterial = selectedMaterial
    private var appliedShape = selectedShape
    private var lastFrameNanos = 0L
    private var lastSaveNanos = 0L

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        lastFrameNanos = 0L
        try {
            if (!nativeOnSurfaceCreated()) {
                failed = true
                onFailure("The world renderer could not initialize its OpenGL pipeline.")
            } else if (latestSnapshot.isNotBlank()) {
                nativeLoadWorld(latestSnapshot)
            }
        } catch (e: Throwable) { report("Native renderer initialization failed", e) }
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        if (!failed && width > 0 && height > 0) invoke("Native surface resize failed") { nativeOnSurfaceChanged(width, height) }
    }

    override fun onDrawFrame(gl: GL10?) {
        if (failed) return
        invoke("Native world update failed") {
            val now = System.nanoTime()
            val dt = if (lastFrameNanos == 0L) 1f / 60f else ((now - lastFrameNanos) / 1_000_000_000f).coerceIn(0f, .05f)
            lastFrameNanos = now
            nativeOnInput(moveX, moveY, lookX, lookY, dt)
            lookX = 0f
            lookY = 0f
            if (appliedCameraFirst != cameraFirst) {
                nativeSetCameraMode(cameraFirst)
                appliedCameraFirst = cameraFirst
            }
            if (kotlin.math.abs(appliedZoom - cameraDistance) > .02f) {
                nativeSetCameraZoom(cameraDistance)
                appliedZoom = cameraDistance
            }
            if (appliedMaterial != selectedMaterial) {
                nativeSetBlockMaterial(selectedMaterial)
                appliedMaterial = selectedMaterial
            }
            if (appliedShape != selectedShape) { nativeSetBlockShape(selectedShape); appliedShape = selectedShape }\n            when (pendingTap) {
                1 -> nativeOnTap(false)
                2 -> nativeOnTap(true)
            }
            pendingTap = 0
            if (pendingJump) {
                nativeJump()
                pendingJump = false
            }
            nativeOnDrawFrame()
            if (now - lastSaveNanos >= 5_000_000_000L) {
                lastSaveNanos = now
                latestSnapshot = nativeSaveWorld()
                onSave(latestSnapshot)
            }
        }
    }

    fun setMovement(x: Float, y: Float) { moveX = x; moveY = y }
    fun look(dx: Float, dy: Float) {
        lookX = (lookX + dx * 7f).coerceIn(-1.2f, 1.2f)
        lookY = (lookY + dy * 5f).coerceIn(-.8f, .8f)
    }
    fun setCameraMode(first: Boolean) { cameraFirst = first }
    fun setCameraZoom(distance: Float) { cameraDistance = distance.coerceIn(1.25f, 18f) }
    fun currentCameraZoom(): Float = cameraDistance
    fun setMaterial(material: Int) { selectedMaterial = material.coerceIn(-1, 4) }
    fun setShape(shape: Int) { selectedShape = shape.coerceIn(0, 5) }
    fun placeBlock() { pendingTap = 1 }
    fun removeBlock() { pendingTap = 2 }
    fun jump() { pendingJump = true }

    private inline fun invoke(label: String, action: () -> Unit) {
        if (!failed) try { action() } catch (e: Throwable) { report(label, e) }
    }
    private fun report(label: String, e: Throwable) {
        failed = true
        onFailure("$label.\\n\\n${e.javaClass.simpleName}: ${e.message ?: "No further details"}")
    }

    private external fun nativeOnSurfaceCreated(): Boolean
    private external fun nativeOnSurfaceChanged(width: Int, height: Int)
    private external fun nativeOnInput(moveX: Float, moveY: Float, lookX: Float, lookY: Float, deltaSeconds: Float)
    private external fun nativeSetCameraMode(firstPerson: Boolean)
    private external fun nativeSetCameraZoom(distance: Float)
    private external fun nativeSetBlockMaterial(material: Int)
    private external fun nativeSetBlockShape(shape: Int)
    private external fun nativeJump()
    private external fun nativeOnTap(remove: Boolean)
    private external fun nativeOnDrawFrame()
    private external fun nativeSaveWorld(): String
    private external fun nativeLoadWorld(snapshot: String): Boolean
}
