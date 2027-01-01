#include <GLES3/gl3.h>
namespace gamelan {
void render_android_frame(float phase) noexcept {
    const float pulse = 0.5F + 0.5F * (phase - static_cast<int>(phase));
    glClearColor(0.025F + pulse * 0.035F, 0.045F, 0.09F + pulse * 0.08F, 1.0F);
    glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
}
}
