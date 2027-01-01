#include <jni.h>
#include <GLES3/gl3.h>
namespace gamelan { bool initialize_android_renderer() noexcept; void resize_android_renderer(int,int) noexcept; void tap_build_world(float,float,bool) noexcept; void render_android_frame(float) noexcept; }
extern "C" JNIEXPORT jboolean JNICALL Java_com_gamelan_app_GameRenderer_nativeOnSurfaceCreated(JNIEnv*,jobject){glDisable(GL_CULL_FACE);return gamelan::initialize_android_renderer()?JNI_TRUE:JNI_FALSE;}
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnSurfaceChanged(JNIEnv*,jobject,jint w,jint h){gamelan::resize_android_renderer(w,h);}
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnTap(JNIEnv*,jobject,jfloat x,jfloat y,jboolean remove){gamelan::tap_build_world(x,y,remove==JNI_TRUE);}
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnDrawFrame(JNIEnv*,jobject,jfloat phase){gamelan::render_android_frame(phase);}
