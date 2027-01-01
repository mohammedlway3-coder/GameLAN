package com.gamelan.app
import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.pm.ConfigurationInfo
import android.graphics.Color
import android.opengl.GLSurfaceView
import android.os.Bundle
import android.view.Gravity
import android.view.MotionEvent
import android.widget.FrameLayout
import android.widget.TextView
class MainActivity:Activity(){
 private var surface:GameSurfaceView?=null
 private lateinit var root:FrameLayout
 private lateinit var status:TextView
 private lateinit var updater:GameLanUpdater
 override fun onCreate(savedInstanceState:Bundle?){super.onCreate(savedInstanceState)
  window.statusBarColor=Color.rgb(7,12,20);window.navigationBarColor=Color.rgb(7,12,20)
  root=FrameLayout(this).apply{setBackgroundColor(Color.rgb(7,12,20))}
  status=TextView(this).apply{text="BLOCKWORKS\nTap a tile to place a block • Hold to remove\nTap here to check for updates";textSize=15f;gravity=Gravity.CENTER;setTextColor(Color.rgb(235,245,255));setPadding(18,22,18,22);setBackgroundColor(Color.argb(210,10,18,30));isClickable=true;setOnClickListener{updater.check()}}
  updater=GameLanUpdater(this){message->status.text="BLOCKWORKS\n$message\nTap here to check again"}
  root.addView(status,FrameLayout.LayoutParams(-1,-2,Gravity.TOP));setContentView(root);startGame()
 }
 private fun startGame(){
  if(!supportsGles3()){showError("This device does not report OpenGL ES 3.0 support.");return}
  try{System.loadLibrary("gamelan_android_jni")}catch(e:Throwable){showError("Native engine could not load: ${e.message?:e.javaClass.simpleName}");return}
  try{
   val renderer=GameRenderer{message->runOnUiThread{showError(message)}}
   val view=GameSurfaceView(this,renderer).apply{setEGLContextClientVersion(3);setEGLConfigChooser(8,8,8,8,16,0);setPreserveEGLContextOnPause(true);setRenderer(renderer);renderMode=GLSurfaceView.RENDERMODE_CONTINUOUSLY}
   surface=view;root.addView(view,0,FrameLayout.LayoutParams(-1,-1))
  }catch(e:Throwable){showError("Game surface could not start: ${e.message?:e.javaClass.simpleName}")}
 }
 private fun supportsGles3():Boolean{val m=getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager?:return false;val i:ConfigurationInfo=m.deviceConfigurationInfo?:return false;return i.reqGlEsVersion>=0x00030000}
 private fun showError(message:String){surface?.let{root.removeView(it)};surface=null;status.text="BLOCKWORKS\n\nENGINE STARTUP ERROR\n\n$message";status.gravity=Gravity.CENTER;root.removeAllViews();root.addView(status,FrameLayout.LayoutParams(-1,-1))}
 override fun onResume(){super.onResume();surface?.onResume()}
 override fun onPause(){surface?.onPause();super.onPause()}
 override fun onDestroy(){surface=null;super.onDestroy()}
}
private class GameSurfaceView(context:Context,private val rendererBridge:GameRenderer):GLSurfaceView(context){
 private var startX=0f;private var startY=0f;private var startTime=0L
 override fun onTouchEvent(e:MotionEvent):Boolean{
  when(e.actionMasked){
   MotionEvent.ACTION_DOWN->{startX=e.x;startY=e.y;startTime=e.eventTime;return true}
   MotionEvent.ACTION_UP->{val dx=e.x-startX;val dy=e.y-startY;if(dx*dx+dy*dy>900f)return true
    val remove=e.eventTime-startTime>=500L;val nx=(e.x/width.coerceAtLeast(1)).coerceIn(0f,.999f);val ny=(e.y/height.coerceAtLeast(1)).coerceIn(0f,.999f)
    queueEvent{rendererBridge.handleTap(nx,ny,remove)};performClick();return true}
   MotionEvent.ACTION_CANCEL->return true
  };return true
 }
 override fun performClick():Boolean{super.performClick();return true}
}
