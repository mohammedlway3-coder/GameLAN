#include <jni.h>
#include <GLES3/gl3.h>
namespace gamelan { void render_android_frame(float phase) noexcept; }
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnSurfaceCreated(JNIEnv*, jclass) {
    glDisable(GL_DEPTH_TEST);
    glClearColor(0.025F, 0.045F, 0.09F, 1.0F);
}
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnSurfaceChanged(JNIEnv*, jclass, jint width, jint height) {
    glViewport(0, 0, width, height);
}
extern "C" JNIEXPORT void JNICALL Java_com_gamelan_app_GameRenderer_nativeOnDrawFrame(JNIEnv*, jclass, jfloat phase) {
    gamelan::render_android_frame(phase);
}
