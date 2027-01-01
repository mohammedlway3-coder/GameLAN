#include <GLES3/gl3.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <iterator>
#include <vector>
namespace gamelan {
namespace {
struct V3 { float x,y,z; };
struct Vertex { float x,y,z,r,g,b; };
struct Block { int x,z,level; };
GLuint program=0, buffer=0;
GLint mvpLoc=-1;
int width=1,height=1;
std::vector<Block> blocks;
constexpr float pi=3.14159265358979323846F;
V3 sub(V3 a,V3 b){return {a.x-b.x,a.y-b.y,a.z-b.z};}
V3 cross(V3 a,V3 b){return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
float dot(V3 a,V3 b){return a.x*b.x+a.y*b.y+a.z*b.z;}
V3 norm(V3 v){float n=std::sqrt(std::max(0.000001F,dot(v,v)));return {v.x/n,v.y/n,v.z/n};}
std::array<float,16> identity(){return {1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1};}
std::array<float,16> mul(const std::array<float,16>&a,const std::array<float,16>&b){
 std::array<float,16> o{};for(int c=0;c<4;c++)for(int r=0;r<4;r++)for(int k=0;k<4;k++)o[c*4+r]+=a[k*4+r]*b[c*4+k];return o;
}
std::array<float,16> perspective(float aspect){
 float f=1.0F/std::tan(55.0F*pi/360.0F),n=0.1F,z=80.0F;std::array<float,16>m{};
 m[0]=f/aspect;m[5]=f;m[10]=(z+n)/(n-z);m[11]=-1;m[14]=(2*z*n)/(n-z);return m;
}
std::array<float,16> lookAt(V3 eye,V3 center,V3 up){
 V3 f=norm(sub(center,eye)),s=norm(cross(f,up)),u=cross(s,f);auto m=identity();
 m[0]=s.x;m[4]=s.y;m[8]=s.z;m[1]=u.x;m[5]=u.y;m[9]=u.z;m[2]=-f.x;m[6]=-f.y;m[10]=-f.z;
 m[12]=-dot(s,eye);m[13]=-dot(u,eye);m[14]=dot(f,eye);return m;
}
GLuint shader(GLenum type,const char*src){GLuint s=glCreateShader(type);glShaderSource(s,1,&src,nullptr);glCompileShader(s);GLint ok=0;glGetShaderiv(s,GL_COMPILE_STATUS,&ok);if(!ok){glDeleteShader(s);return 0;}return s;}
bool init(){
 const char*vs="#version 300 es\nin vec3 aPosition;in vec3 aColor;uniform mat4 uMvp;out vec3 vColor;void main(){vColor=aColor;gl_Position=uMvp*vec4(aPosition,1.0);}";
 const char*fs="#version 300 es\nprecision mediump float;in vec3 vColor;out vec4 fragColor;void main(){fragColor=vec4(vColor,1.0);}";
 GLuint v=shader(GL_VERTEX_SHADER,vs),f=shader(GL_FRAGMENT_SHADER,fs);if(!v||!f)return false;
 program=glCreateProgram();glAttachShader(program,v);glAttachShader(program,f);glBindAttribLocation(program,0,"aPosition");glBindAttribLocation(program,1,"aColor");glLinkProgram(program);glDeleteShader(v);glDeleteShader(f);
 GLint ok=0;glGetProgramiv(program,GL_LINK_STATUS,&ok);if(!ok){glDeleteProgram(program);program=0;return false;}
 mvpLoc=glGetUniformLocation(program,"uMvp");glGenBuffers(1,&buffer);glEnable(GL_DEPTH_TEST);glDepthFunc(GL_LEQUAL);return buffer!=0;
}
void quad(std::vector<Vertex>&o,V3 a,V3 b,V3 c,V3 d,float r,float g,float bl){
 Vertex v[]={{a.x,a.y,a.z,r,g,bl},{b.x,b.y,b.z,r,g,bl},{c.x,c.y,c.z,r,g,bl},{a.x,a.y,a.z,r,g,bl},{c.x,c.y,c.z,r,g,bl},{d.x,d.y,d.z,r,g,bl}};
 o.insert(o.end(),std::begin(v),std::end(v));
}
void cube(std::vector<Vertex>&o,const Block&b){
 float x=float(b.x),z=float(b.z),y=.5F+float(b.level),h=.46F;
 V3 a{x-h,y-h,z-h},bb{x-h,y-h,z+h},c{x-h,y+h,z-h},d{x-h,y+h,z+h};
 V3 e{x+h,y-h,z-h},f{x+h,y-h,z+h},g{x+h,y+h,z-h},hh{x+h,y+h,z+h};
 float t=std::min(.12F,float(b.level)*.025F);
 quad(o,bb,f,hh,d,.24F+t,.62F,.92F);quad(o,e,a,c,g,.12F,.39F,.68F);
 quad(o,a,bb,d,c,.18F,.49F,.78F);quad(o,f,e,g,hh,.16F,.45F,.73F);
 quad(o,c,d,hh,g,.38F+t,.75F,.98F);quad(o,a,e,f,bb,.10F,.32F,.56F);
}
void draw(const std::vector<Vertex>&v,GLenum mode,const std::array<float,16>&m){
 if(v.empty())return;glUseProgram(program);glUniformMatrix4fv(mvpLoc,1,GL_FALSE,m.data());glBindBuffer(GL_ARRAY_BUFFER,buffer);
 glBufferData(GL_ARRAY_BUFFER,GLsizeiptr(v.size()*sizeof(Vertex)),v.data(),GL_DYNAMIC_DRAW);
 glEnableVertexAttribArray(0);glEnableVertexAttribArray(1);
 glVertexAttribPointer(0,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),nullptr);
 glVertexAttribPointer(1,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),reinterpret_cast<void*>(sizeof(float)*3));
 glDrawArrays(mode,0,GLsizei(v.size()));glDisableVertexAttribArray(0);glDisableVertexAttribArray(1);
}
}
bool initialize_android_renderer() noexcept {blocks.clear();return init();}
void resize_android_renderer(int w,int h) noexcept {width=std::max(1,w);height=std::max(1,h);glViewport(0,0,width,height);}
void tap_build_world(float x,float y,bool remove) noexcept {
 int cx=std::clamp(int(x*8.0F)-4,-4,3),cz=std::clamp(int(y*8.0F)-4,-4,3);auto top=blocks.end();
 for(auto it=blocks.begin();it!=blocks.end();++it)if(it->x==cx&&it->z==cz&&(top==blocks.end()||it->level>top->level))top=it;
 if(remove){if(top!=blocks.end())blocks.erase(top);return;}
 int level=top==blocks.end()?0:top->level+1;if(level<12&&blocks.size()<400)blocks.push_back({cx,cz,level});
}
void render_android_frame(float) noexcept {
 glClearColor(.035F,.055F,.085F,1);glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);if(!program)return;
 auto view=lookAt({9,10.5F,12},{0,0,0},{0,1,0});auto proj=perspective(float(width)/float(height));auto m=mul(proj,view);
 std::vector<Vertex>grid;grid.reserve(72);
 for(int i=-4;i<=4;i++){float p=float(i),s=i==0?.32F:.19F;grid.push_back({p,.015F,-4,s,.34F,.39F});grid.push_back({p,.015F,4,s,.34F,.39F});grid.push_back({-4,.015F,p,s,.34F,.39F});grid.push_back({4,.015F,p,s,.34F,.39F});}
 draw(grid,GL_LINES,m);std::vector<Vertex>world;world.reserve(blocks.size()*36);for(const auto&b:blocks)cube(world,b);draw(world,GL_TRIANGLES,m);
}
}
