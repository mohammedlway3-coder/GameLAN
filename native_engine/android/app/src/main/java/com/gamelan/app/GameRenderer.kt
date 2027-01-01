package com.gamelan.app
import android.opengl.GLSurfaceView
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10
class GameRenderer(private val onFailure:(String)->Unit):GLSurfaceView.Renderer {
 private var phase=0f
 @Volatile private var failed=false
 override fun onSurfaceCreated(gl:GL10?,config:EGLConfig?){
  try { if(!nativeOnSurfaceCreated()){failed=true;onFailure("The building game's OpenGL shader could not be initialized.")} }
  catch(e:Throwable){report("Native renderer initialization failed",e)}
 }
 override fun onSurfaceChanged(gl:GL10?,w:Int,h:Int){if(!failed&&w>0&&h>0)invoke("Native surface resize failed"){nativeOnSurfaceChanged(w,h)}}
 override fun onDrawFrame(gl:GL10?){if(!failed){phase+=.008f;invoke("Native rendering failed"){nativeOnDrawFrame(phase)}}}
 fun handleTap(x:Float,y:Float,remove:Boolean){if(!failed)invoke("Building input failed"){nativeOnTap(x.coerceIn(0f,.999f),y.coerceIn(0f,.999f),remove)}}
 private inline fun invoke(label:String,action:()->Unit){if(failed)return;try{action()}catch(e:Throwable){report(label,e)}}
 private fun report(label:String,e:Throwable){failed=true;onFailure("$label.\n\n${e.javaClass.simpleName}: ${e.message?:"No further details"}")}
 private external fun nativeOnSurfaceCreated():Boolean
 private external fun nativeOnSurfaceChanged(width:Int,height:Int)
 private external fun nativeOnTap(x:Float,y:Float,remove:Boolean)
 private external fun nativeOnDrawFrame(phase:Float)
}
