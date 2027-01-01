#include <jni.h>
#include <GLES3/gl3.h>
namespace gamelan {
bool initialize_android_renderer() noexcept;
void resize_android_renderer(int, int) noexcept;
void update_android_input(float, float, float, float) noexcept;
void set_android_camera_mode(bool) noexcept;
void tap_build_world(bool) noexcept;
void render_android_frame() noexcept;
}
extern "C" JNIEXPORT jboolean JNICALL Java_com_gamelan_app_GameRenderer_nativeOnSurfaceCreated(JNIEnv*, jobject) {
    glDisable(GL_CULL_FACE);
    return gamelan::initialize_android_renderer() ? JNI_TRUE : JNI_FALSE;
}
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnSurfaceChanged(JNIEnv*, jobject, jint w, jint h) { gamelan::resize_android_renderer(w, h); }
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnInput(JNIEnv*, jobject, jfloat mx, jfloat my, jfloat lx, jfloat ly) { gamelan::update_android_input(mx, my, lx, ly); }
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeSetCameraMode(JNIEnv*, jobject, jboolean first) { gamelan::set_android_camera_mode(first == JNI_TRUE); }
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnTap(JNIEnv*, jobject, jboolean remove) { gamelan::tap_build_world(remove == JNI_TRUE); }
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnDrawFrame(JNIEnv*, jobject) { gamelan::render_android_frame(); }
