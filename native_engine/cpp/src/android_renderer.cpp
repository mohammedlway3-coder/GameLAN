#include <GLES3/gl3.h>
#include "gamelan/engine_runtime.hpp"
#include "gamelan/material.hpp"
#include "gamelan/voxel_world.hpp"
#include "gamelan/voxel_collision.hpp"
#include "gamelan/voxel_raycast.hpp"
#include "gamelan/physics_world.hpp"
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <iterator>
#include <iomanip>
#include <sstream>
#include <string>
#include <vector>
#include <unordered_map>

namespace gamelan {
namespace {
struct V3 { float x, y, z; };
struct Vertex { float x, y, z, r, g, b, nx, ny, nz, roughness, metallic, ao; };
GLuint program = 0, buffer = 0, terrainBuffer = 0, waterBuffer = 0, landmarkBuffer = 0, blocksBuffer = 0, shadowBuffer = 0, vertexArray = 0;
GLsizei terrainVertexCount = 0, waterVertexCount = 0, landmarkVertexCount = 0, blocksVertexCount = 0, shadowVertexCount = 0;
std::uint64_t uploadedBlocksRevision = UINT64_MAX;
float lastShadowPhase = -1.0F;
std::vector<Vertex> blockMeshCache, blockShadowMesh;
GLint mvpLoc = -1, eyeLoc = -1, fogLoc = -1, sunDirectionLoc = -1, sunColorLoc = -1, ambientColorLoc = -1, lightCountLoc = -1, lightsLoc = -1;
V3 renderEye{0,0,0};
float dayPhase = .22F;
int width = 1, height = 1;
VoxelWorld blocks;
PhysicsWorld physicsWorld;
PhysicsBodyHandle playerPhysicsBody=0, terrainPhysicsBody=0;
std::unordered_map<VoxelCoord,PhysicsBodyHandle,VoxelCoordHash> blockPhysicsBodies;
bool useJoltPhysics=false;
std::vector<Vertex> terrainMesh, landmarkMesh;
V3 player{0, 0, 0};
V3 horizontalVelocity{0, 0, 0};
V3 cameraPosition{0, 3, 6};
float yaw = 0.0F, pitch = -0.10F, cameraYaw = 0.0F, cameraPitch = -0.10F, cameraDistance = 5.5F;
float smoothedCameraDistance = 5.5F;
float verticalVelocity = 0.0F;
float characterWalkPhase = 0.0F;
float playerFacing = 0.0F;
bool grounded = true;
int selectedMaterial = -1;
int selectedShape = 0;
constexpr int maxLanternLights = 16;
EngineRuntime simulationClock{60.0, 0.25, 5};
bool firstPerson = false;
int streamedChunkX=INT32_MIN,streamedChunkZ=INT32_MIN;
constexpr float pi = 3.14159265358979323846F;
float terrain(float x,float z);
V3 add(V3 a,V3 b){return {a.x+b.x,a.y+b.y,a.z+b.z};}
V3 sub(V3 a,V3 b){return {a.x-b.x,a.y-b.y,a.z-b.z};}
V3 scale(V3 a,float s){return {a.x*s,a.y*s,a.z*s};}
float dot(V3 a,V3 b){return a.x*b.x+a.y*b.y+a.z*b.z;}
V3 cross(V3 a,V3 b){return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
V3 norm(V3 v){float n=std::sqrt(std::max(.000001F,dot(v,v)));return scale(v,1.0F/n);}
std::array<float,16> identity(){return {1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1};}
std::array<float,16> mul(const std::array<float,16>&a,const std::array<float,16>&b){
 std::array<float,16>o{};for(int c=0;c<4;c++)for(int r=0;r<4;r++)for(int k=0;k<4;k++)o[c*4+r]+=a[k*4+r]*b[c*4+k];return o;
}
std::array<float,16> perspective(float aspect){
 float f=1.0F/std::tan(70.0F*pi/360.0F),n=.1F,z=180.0F;std::array<float,16>m{};
 m[0]=f/aspect;m[5]=f;m[10]=(z+n)/(n-z);m[11]=-1;m[14]=(2*z*n)/(n-z);return m;
}
std::array<float,16> lookAt(V3 eye,V3 center,V3 up){
 V3 f=norm(sub(center,eye)),s=norm(cross(f,up)),u=cross(s,f);auto m=identity();
 m[0]=s.x;m[4]=s.y;m[8]=s.z;m[1]=u.x;m[5]=u.y;m[9]=u.z;m[2]=-f.x;m[6]=-f.y;m[10]=-f.z;
 m[12]=-dot(s,eye);m[13]=-dot(u,eye);m[14]=dot(f,eye);return m;
}
GLuint shader(GLenum type,const char*src){GLuint s=glCreateShader(type);glShaderSource(s,1,&src,nullptr);glCompileShader(s);GLint ok=0;glGetShaderiv(s,GL_COMPILE_STATUS,&ok);if(!ok){glDeleteShader(s);return 0;}return s;}
bool init(){
 const char*vs="#version 300 es\nin vec3 aPosition;in vec3 aColor;in vec3 aNormal;in vec3 aSurface;uniform mat4 uMvp;out vec3 vColor;out vec3 vWorld;out vec3 vNormal;out vec3 vSurface;void main(){vColor=aColor;vWorld=aPosition;vNormal=aNormal;vSurface=aSurface;gl_Position=uMvp*vec4(aPosition,1.0);}";
 const char*fs="#version 300 es\nprecision highp float;in vec3 vColor;in vec3 vWorld;in vec3 vNormal;in vec3 vSurface;uniform vec3 uEye;uniform vec3 uFogColor;uniform vec3 uSunDirection;uniform vec3 uSunColor;uniform vec3 uAmbientColor;uniform int uLightCount;uniform vec4 uLights[16];out vec4 fragColor;const float PI=3.14159265359;float hash(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}float noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);}float D(float nh,float r){float a=r*r,a2=a*a,d=nh*nh*(a2-1.0)+1.0;return a2/max(PI*d*d,0.0001);}float G(float n,float r){float k=(r+1.0);k=k*k/8.0;return n/max(n*(1.0-k)+k,0.0001);}void main(){vec3 n=normalize(vNormal),l=normalize(uSunDirection),v=normalize(uEye-vWorld),h=normalize(v+l);float nl=max(dot(n,l),0.0),nv=max(dot(n,v),0.001),nh=max(dot(n,h),0.0),vh=max(dot(v,h),0.0);float r=clamp(vSurface.x,0.04,1.0),m=clamp(vSurface.y,0.0,1.0),ao=clamp(vSurface.z,0.0,1.0);float fine=noise(vWorld*vec3(7.0,13.0,7.0)),broad=noise(vWorld*1.7);vec3 albedo=vColor*(.91+.12*fine+.055*broad);if(vColor.g>vColor.r*1.22&&vColor.g>vColor.b*1.25){float fleck=noise(vWorld*vec3(15.0,5.0,15.0));albedo*=.88+.20*fleck;}else if(vColor.r>vColor.g*1.25&&vColor.g>vColor.b*1.18){float grain=noise(vec3(vWorld.x*24.0,vWorld.y*3.0,vWorld.z*24.0));albedo*=.84+.25*grain;}vec3 f0=mix(vec3(0.04),albedo,m),f=f0+(1.0-f0)*pow(1.0-vh,5.0);vec3 spec=D(nh,r)*G(nv,r)*G(max(nl,0.001),r)*f/max(4.0*nv*max(nl,0.001),0.001);vec3 diff=(1.0-f)*(1.0-m)*albedo/PI;float skyFill=.35+.65*max(n.y,0.0);vec3 color=(diff+spec)*nl*uSunColor+albedo*uAmbientColor*ao*skyFill;for(int i=0;i<16;i++){if(i>=uLightCount)break;vec3 delta=uLights[i].xyz-vWorld;float dist=length(delta);float attenuation=1.0/(1.0+0.32*dist+0.16*dist*dist);float lambert=max(dot(n,normalize(delta)),0.0);color+=albedo*vec3(1.0,.58,.25)*uLights[i].w*attenuation*(.22+.78*lambert);}float fog=smoothstep(58.0,132.0,length(vWorld-uEye));color=mix(color,uFogColor,fog);color=color/(color+vec3(1.0));color=pow(max(color,vec3(0.0)),vec3(1.0/2.2));fragColor=vec4(color,1.0);}";
 GLuint v=shader(GL_VERTEX_SHADER,vs),f=shader(GL_FRAGMENT_SHADER,fs);if(!v||!f)return false;
 program=glCreateProgram();glAttachShader(program,v);glAttachShader(program,f);glBindAttribLocation(program,0,"aPosition");glBindAttribLocation(program,1,"aColor");glLinkProgram(program);glDeleteShader(v);glDeleteShader(f);
 GLint ok=0;glGetProgramiv(program,GL_LINK_STATUS,&ok);if(!ok){glDeleteProgram(program);program=0;return false;}
 mvpLoc=glGetUniformLocation(program,"uMvp");eyeLoc=glGetUniformLocation(program,"uEye");fogLoc=glGetUniformLocation(program,"uFogColor");sunDirectionLoc=glGetUniformLocation(program,"uSunDirection");sunColorLoc=glGetUniformLocation(program,"uSunColor");ambientColorLoc=glGetUniformLocation(program,"uAmbientColor");lightCountLoc=glGetUniformLocation(program,"uLightCount");lightsLoc=glGetUniformLocation(program,"uLights");buffer=0;terrainBuffer=0;waterBuffer=0;landmarkBuffer=0;blocksBuffer=0;glGenBuffers(1,&buffer);glGenBuffers(1,&blocksBuffer);glGenBuffers(1,&shadowBuffer);glGenVertexArrays(1,&vertexArray);glEnable(GL_DEPTH_TEST);glDepthFunc(GL_LEQUAL);return buffer!=0&&blocksBuffer!=0&&shadowBuffer!=0&&vertexArray!=0;
}
void quad(std::vector<Vertex>&o,V3 a,V3 b,V3 c,V3 d,float r,float g,float bl,float roughness=.82F,float metallic=0.0F,float ao=1.0F){
 const V3 n=norm(cross(sub(b,a),sub(c,a)));
 auto vertex=[&](V3 p){return Vertex{p.x,p.y,p.z,r,g,bl,n.x,n.y,n.z,roughness,metallic,ao};};
 Vertex v[]={vertex(a),vertex(b),vertex(c),vertex(a),vertex(c),vertex(d)};
 o.insert(o.end(),std::begin(v),std::end(v));
}
void cube(std::vector<Vertex>&o,float x,float y,float z,float h,float r,float g,float b,float roughness=.82F,float metallic=0.0F,float ao=1.0F){
 V3 a{x-h,y-h,z-h},bb{x-h,y-h,z+h},c{x-h,y+h,z-h},d{x-h,y+h,z+h};
 V3 e{x+h,y-h,z-h},f{x+h,y-h,z+h},gg{x+h,y+h,z-h},hh{x+h,y+h,z+h};
 quad(o,bb,f,hh,d,r,g,b,roughness,metallic,ao);quad(o,e,a,c,gg,r,g,b,roughness,metallic,ao);
 quad(o,a,bb,d,c,r,g,b,roughness,metallic,ao);quad(o,f,e,gg,hh,r,g,b,roughness,metallic,ao);
 quad(o,c,d,hh,gg,r,g,b,roughness,metallic,ao);quad(o,a,e,f,bb,r,g,b,roughness,metallic,ao);
}
void cuboid(std::vector<Vertex>&out,float x,float y,float z,float hx,float hy,float hz,float r,float g,float b,float roughness=.9F,float ao=.92F){
 V3 a{x-hx,y-hy,z-hz},bb{x-hx,y-hy,z+hz},c{x-hx,y+hy,z-hz},d{x-hx,y+hy,z+hz};
 V3 e{x+hx,y-hy,z-hz},ff{x+hx,y-hy,z+hz},gg{x+hx,y+hy,z-hz},hh{x+hx,y+hy,z+hz};
 quad(out,bb,ff,hh,d,r,g,b,roughness,0.0F,ao);quad(out,e,a,c,gg,r,g,b,roughness,0.0F,ao);
 quad(out,a,bb,d,c,r,g,b,roughness,0.0F,ao);quad(out,ff,e,gg,hh,r,g,b,roughness,0.0F,ao);
 quad(out,c,d,hh,gg,r,g,b,roughness,0.0F,ao);quad(out,a,e,ff,bb,r,g,b,roughness,0.0F,ao);
}
void orientedCube(std::vector<Vertex>&out,float x,float y,float z,float h,float r,float g,float b,float angle,float rootX,float rootZ){
 std::vector<Vertex>part;part.reserve(36);cube(part,x,y,z,h,r,g,b);
 const float c=std::cos(angle),sn=std::sin(angle);
 for(auto&v:part){const float dx=v.x-rootX,dz=v.z-rootZ;v.x=rootX+dx*c+dz*sn;v.z=rootZ-dx*sn+dz*c;}
 out.insert(out.end(),part.begin(),part.end());
}
void ellipsoid(std::vector<Vertex>&out,V3 center,V3 radii,float r,float g,float b,float roughness=.72F,float angle=0.0F){
 constexpr int rings=10,sectors=16;
 const float ca=std::cos(angle),sa=std::sin(angle);
 auto point=[&](float latitude,float longitude){
  const float cl=std::cos(latitude),sl=std::sin(latitude),co=std::cos(longitude),so=std::sin(longitude);
  V3 local{radii.x*cl*co,radii.y*sl,radii.z*cl*so};
  return V3{center.x+local.x*ca+local.z*sa,center.y+local.y,center.z-local.x*sa+local.z*ca};
 };
 auto normal=[&](float latitude,float longitude){
  const float cl=std::cos(latitude),sl=std::sin(latitude),co=std::cos(longitude),so=std::sin(longitude);
  V3 n=norm({cl*co/radii.x,sl/radii.y,cl*so/radii.z});
  return V3{n.x*ca+n.z*sa,n.y,-n.x*sa+n.z*ca};
 };
 for(int ring=0;ring<rings;++ring){
  const float a0=-pi*.5F+pi*float(ring)/float(rings),a1=-pi*.5F+pi*float(ring+1)/float(rings);
  for(int sector=0;sector<sectors;++sector){
   const float b0=2*pi*float(sector)/float(sectors),b1=2*pi*float(sector+1)/float(sectors);
   V3 p[4]={point(a0,b0),point(a0,b1),point(a1,b1),point(a1,b0)};
   float uv[4][2]={{a0,b0},{a0,b1},{a1,b1},{a1,b0}};
   Vertex v[4];
   for(int i=0;i<4;++i){V3 n=normal(uv[i][0],uv[i][1]);v[i]={p[i].x,p[i].y,p[i].z,r,g,b,n.x,n.y,n.z,roughness,0.0F,.96F};}
   const Vertex tri[6]={v[0],v[2],v[1],v[0],v[3],v[2]};
   out.insert(out.end(),std::begin(tri),std::end(tri));
  }
 }
}
void bindAndDraw(GLuint handle,GLsizei count,const std::array<float,16>&m){
 if(!handle||count<=0)return;
 glUseProgram(program);glUniformMatrix4fv(mvpLoc,1,GL_FALSE,m.data());glUniform3f(eyeLoc,renderEye.x,renderEye.y,renderEye.z);const float sunWave=std::sin(dayPhase*2.0F*pi),daylight=std::clamp(.5F+.5F*sunWave,0.0F,1.0F),horizon=1.0F-std::min(1.0F,std::abs(sunWave)*2.0F);const V3 sun=norm({-.42F,sunWave,.36F});glUniform3f(sunDirectionLoc,sun.x,sun.y,sun.z);glUniform3f(sunColorLoc,.28F+.92F*daylight+.32F*horizon,.32F+.88F*daylight+.20F*horizon,.48F+.72F*daylight+.08F*horizon);glUniform3f(ambientColorLoc,.025F+.105F*daylight+.035F*horizon,.035F+.12F*daylight+.025F*horizon,.075F+.15F*daylight+.015F*horizon);glUniform3f(fogLoc,.004F+.34F*daylight+.13F*horizon,.006F+.43F*daylight+.12F*horizon,.018F+.56F*daylight+.07F*horizon);std::array<float,64> lightData{};int lightCount=0;for(const auto&entry:blocks.entries()){const auto&b=entry.second;if(voxel_emits_light(b)&&lightCount<maxLanternLights){const int i=lightCount++*4;lightData[std::size_t(i)]=float(b.x);lightData[std::size_t(i+1)]=terrain(float(b.x),float(b.z))+float(b.y)-.12F;lightData[std::size_t(i+2)]=float(b.z);lightData[std::size_t(i+3)]=3.8F;}}glUniform1i(lightCountLoc,lightCount);if(lightCount>0)glUniform4fv(lightsLoc,lightCount,lightData.data());glBindVertexArray(vertexArray);glBindBuffer(GL_ARRAY_BUFFER,handle);
 glEnableVertexAttribArray(0);glEnableVertexAttribArray(1);glEnableVertexAttribArray(2);glEnableVertexAttribArray(3);
 glVertexAttribPointer(0,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),nullptr);
 glVertexAttribPointer(1,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),reinterpret_cast<void*>(sizeof(float)*3));
 glVertexAttribPointer(2,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),reinterpret_cast<void*>(sizeof(float)*6));
 glVertexAttribPointer(3,3,GL_FLOAT,GL_FALSE,sizeof(Vertex),reinterpret_cast<void*>(sizeof(float)*9));
 glDrawArrays(GL_TRIANGLES,0,count);glDisableVertexAttribArray(0);glDisableVertexAttribArray(1);glDisableVertexAttribArray(2);glDisableVertexAttribArray(3);glBindVertexArray(0);
}
void uploadStatic(GLuint&handle,const std::vector<Vertex>&vertices,GLsizei&count){
 if(vertices.empty())return;
 if(!handle)glGenBuffers(1,&handle);
 glBindBuffer(GL_ARRAY_BUFFER,handle);
 glBufferData(GL_ARRAY_BUFFER,GLsizeiptr(vertices.size()*sizeof(Vertex)),vertices.data(),GL_STATIC_DRAW);
 count=GLsizei(vertices.size());
}
float terrain(float x,float z);
void exposedVoxel(std::vector<Vertex>&,const VoxelWorld&,const VoxelBlock&);
void rebuildBlockMeshIfNeeded(){
 if(lastShadowPhase<0.0F||std::abs(dayPhase-lastShadowPhase)>.0015F){lastShadowPhase=dayPhase;uploadedBlocksRevision=UINT64_MAX;}
 const std::uint64_t revision=blocks.revision();if(uploadedBlocksRevision==revision)return;
 blockMeshCache.clear();blockShadowMesh.clear();blockMeshCache.reserve(72U*blocks.size());blockShadowMesh.reserve(6U*blocks.size());
 const float sunHeight=std::sin(dayPhase*2.0F*pi);
 for(const auto&entry:blocks.entries()){const auto&b=entry.second;exposedVoxel(blockMeshCache,blocks,b);if(sunHeight>.08F&&b.shape!=4){const float h=std::max(0.0F,float(b.y)-.5F),shadowX=std::clamp(.42F*h/sunHeight,-3.0F,3.0F),shadowZ=std::clamp(-.36F*h/sunHeight,-3.0F,3.0F),gx=float(b.x),gz=float(b.z),gy=terrain(gx,gz)+.018F;quad(blockShadowMesh,{gx-.48F,gy,gz-.48F},{gx+.48F,gy,gz-.48F},{gx+shadowX+.48F,gy,gz+shadowZ+.48F},{gx+shadowX-.48F,gy,gz+shadowZ+.48F},.025F,.030F,.042F,.98F,0.0F,.22F);}}
 if(!blocksBuffer)glGenBuffers(1,&blocksBuffer);
 glBindBuffer(GL_ARRAY_BUFFER,blocksBuffer);
 glBufferData(GL_ARRAY_BUFFER,GLsizeiptr(blockMeshCache.size()*sizeof(Vertex)),
              blockMeshCache.empty()?nullptr:blockMeshCache.data(),GL_STATIC_DRAW);
 blocksVertexCount=GLsizei(blockMeshCache.size());glBindBuffer(GL_ARRAY_BUFFER,shadowBuffer);glBufferData(GL_ARRAY_BUFFER,GLsizeiptr(blockShadowMesh.size()*sizeof(Vertex)),blockShadowMesh.empty()?nullptr:blockShadowMesh.data(),GL_DYNAMIC_DRAW);shadowVertexCount=GLsizei(blockShadowMesh.size());uploadedBlocksRevision=revision;
}
void drawDynamic(const std::vector<Vertex>&vertices,const std::array<float,16>&m){
 if(vertices.empty())return;
 glBindBuffer(GL_ARRAY_BUFFER,buffer);
 glBufferData(GL_ARRAY_BUFFER,GLsizeiptr(vertices.size()*sizeof(Vertex)),vertices.data(),GL_STREAM_DRAW);
 bindAndDraw(buffer,GLsizei(vertices.size()),m);
}
float terrain(float x,float z){
 const float a=std::sin(x*.085F)*std::cos(z*.072F);
 const float b=std::sin((x+z)*.155F)*.42F;
 const float c=std::cos(x*.031F-z*.028F)*1.35F;
 return std::round(a*2.15F+b+c);
}
int worldHash(int x,int z) noexcept {std::uint32_t h=std::uint32_t(x)*0x8da6b343U^std::uint32_t(z)*0xd8163841U;h^=h>>13U;h*=0x85ebca6bU;h^=h>>16U;return int(h&0x7fffffffU);}
int surfaceHeight(int x,int z){return int(terrain(float(x),float(z)));}
void appendTerrainColumn(std::vector<Vertex>&out,int x,int z){
 const int h=surfaceHeight(x,z);const float x0=float(x)-.5F,x1=float(x)+.5F,z0=float(z)-.5F,z1=float(z)+.5F,top=float(h),tint=float(worldHash(x,z)%13)/100.0F;
 const float gr=.20F+tint,gg=.43F+tint,gb=.16F,dr=.34F+tint,dg=.22F+tint*.5F,db=.12F;
 quad(out,{x0,top,z1},{x1,top,z1},{x1,top,z0},{x0,top,z0},gr,gg,gb);
 const int n[4]={surfaceHeight(x,z+1),surfaceHeight(x,z-1),surfaceHeight(x-1,z),surfaceHeight(x+1,z)};
 if(n[0]<h)quad(out,{x0,float(n[0]),z1},{x1,float(n[0]),z1},{x1,top,z1},{x0,top,z1},dr,dg,db);
 if(n[1]<h)quad(out,{x1,float(n[1]),z0},{x0,float(n[1]),z0},{x0,top,z0},{x1,top,z0},dr,dg,db);
 if(n[2]<h)quad(out,{x0,float(n[2]),z0},{x0,float(n[2]),z1},{x0,top,z1},{x0,top,z0},dr,dg,db);
 if(n[3]<h)quad(out,{x1,float(n[3]),z1},{x1,float(n[3]),z0},{x1,top,z0},{x1,top,z1},dr,dg,db);
}
void appendTree(std::vector<Vertex>&out,int x,int z){
 const float ground=float(surfaceHeight(x,z));
 const int variant=worldHash(x+71,z-29)%4;
 const float leanX=float((worldHash(x+9,z+41)%7)-3)*.035F;
 const float leanZ=float((worldHash(x-17,z+13)%7)-3)*.035F;
 const float bark=float(worldHash(x+5,z+7)%9)*.009F;
 // Tapered trunk and branch forks, with deterministic variation per tree.
 cuboid(out,float(x),ground+.78F,float(z),.22F,.78F,.22F,.29F+bark,.16F+bark*.5F,.085F,.96F);
 cuboid(out,float(x)+leanX,ground+1.92F,float(z)+leanZ,.155F,.42F,.155F,.35F+bark,.205F+bark*.5F,.105F,.94F);
 cuboid(out,float(x)-.34F,ground+2.35F,float(z)+.05F,.075F,.48F,.075F,.31F,.18F,.09F,.98F);
 cuboid(out,float(x)+.34F,ground+2.42F,float(z)-.08F,.07F,.43F,.07F,.32F,.19F,.095F,.98F);
 if(variant==0){
  ellipsoid(out,{float(x),ground+3.12F,float(z)},{1.18F,1.20F,1.12F},.105F,.31F,.125F,.94F);
  ellipsoid(out,{float(x)+leanX,ground+3.92F,float(z)+leanZ},{.88F,1.02F,.86F},.115F,.36F,.145F,.96F);
  ellipsoid(out,{float(x)+leanX*1.5F,ground+4.58F,float(z)+leanZ*1.5F},{.48F,.76F,.49F},.13F,.40F,.16F,.96F);
 }else{
  const float tint=float(variant)*.012F;
  ellipsoid(out,{float(x)-.43F,ground+3.55F,float(z)+.12F},{.86F,.88F,.82F},.12F,.35F+tint,.13F,.98F);
  ellipsoid(out,{float(x)+.43F,ground+3.60F,float(z)-.10F},{.86F,.91F,.82F},.14F,.40F+tint,.16F,.98F);
  ellipsoid(out,{float(x),ground+4.05F,float(z)},{.76F,.82F,.75F},.16F,.43F+tint,.18F,.98F);
 }
 if(variant==1||variant==3){
  ellipsoid(out,{float(x)+.58F,ground+.16F,float(z)+.36F},{.27F,.16F,.24F},.12F,.29F,.095F,.98F);
  ellipsoid(out,{float(x)-.48F,ground+.13F,float(z)-.42F},{.22F,.13F,.20F},.16F,.34F,.11F,.98F);
 }
}
void buildStreamedWorld(){
 terrainMesh.clear();landmarkMesh.clear();constexpr int chunkSize=16,chunkRadius=3;
 const int centerX=int(std::floor(player.x/float(chunkSize))),centerZ=int(std::floor(player.z/float(chunkSize)));
 terrainMesh.reserve(220000U);landmarkMesh.reserve(45000U);
 for(int cz=centerZ-chunkRadius;cz<=centerZ+chunkRadius;++cz)for(int cx=centerX-chunkRadius;cx<=centerX+chunkRadius;++cx){
  const int sx=cx*chunkSize,sz=cz*chunkSize;
  for(int z=sz;z<sz+chunkSize;++z)for(int x=sx;x<sx+chunkSize;++x){
   appendTerrainColumn(terrainMesh,x,z);const int hash=worldHash(x,z);const bool spawnClear=(x*x+z*z)<144;
   if(!spawnClear&&hash%23==0)appendTree(landmarkMesh,x,z);
   if(!spawnClear&&hash%97==0){
    const float y=float(surfaceHeight(x,z));
    const float sx=.34F+float(hash%5)*.045F,sz=.30F+float((hash/7)%5)*.045F;
    ellipsoid(landmarkMesh,{float(x),y+sx*.52F,float(z)},{sx,sx*.72F,sz},.34F,.37F,.39F,.94F);
    if(hash%3==0)ellipsoid(landmarkMesh,{float(x)+.42F,y+.19F,float(z)-.18F},{.22F,.18F,.25F},.42F,.44F,.45F,.96F);
   }
   if(!spawnClear&&hash%173==0){
    const float y=float(surfaceHeight(x,z));
    cuboid(landmarkMesh,float(x),y+.20F,float(z),.13F,.18F,.78F,.28F,.17F,.09F,.98F);
    ellipsoid(landmarkMesh,{float(x)-.36F,y+.24F,float(z)+.18F},{.18F,.17F,.18F},.34F,.22F,.12F,.98F);
   }
  }
 }
 const float spawnGround=float(surfaceHeight(0,0));
 for(int level=0;level<4;++level)cube(landmarkMesh,0,spawnGround+.55F+float(level)*.72F,0,.52F,.28F,.42F,.62F);
 cube(landmarkMesh,0,spawnGround+3.65F,0,.68F,.92F,.62F,.22F);
 for(int side=-1;side<=1;side+=2){const float x=float(side)*7.0F,z=4.0F;cube(landmarkMesh,x,spawnGround+.72F,z,.62F,.72F,.36F,.18F);cube(landmarkMesh,x,spawnGround+1.48F,z,.70F,.92F,.76F,.28F);cube(landmarkMesh,x,spawnGround+2.08F,z,.76F,.30F,.16F,.12F);}
 uploadStatic(terrainBuffer,terrainMesh,terrainVertexCount);
 std::vector<Vertex> water;water.reserve(6);
 constexpr float waterLevel=-.35F,waterExtent=110.0F;
 quad(water,{-waterExtent,waterLevel,-waterExtent},{-waterExtent,waterLevel,waterExtent},
      {waterExtent,waterLevel,waterExtent},{waterExtent,waterLevel,-waterExtent},
      .045F,.17F,.20F,.18F,.15F,.82F);
 uploadStatic(waterBuffer,water,waterVertexCount);
 uploadStatic(landmarkBuffer,landmarkMesh,landmarkVertexCount);
}
bool touchingLadder(){
 for(const auto&entry:blocks.entries()){
  const auto&b=entry.second;if(!voxel_is_climbable(b))continue;
  float lx=0.0F,lz=0.0F;voxel_local_xz(b,player.x,player.z,lx,lz);
  if(std::abs(lx)>.78F||std::abs(lz)>.78F)continue;
  const float bottom=terrain(float(b.x),float(b.z))+float(b.y-1),top=bottom+1.0F;
  if(player.y+1.8F>bottom-.25F&&player.y<top+.45F)return true;
 }
 return false;
}
float supportHeight(float px,float pz){
 float floor=terrain(px,pz);
 const int cx=int(std::floor(px+.5F)),cz=int(std::floor(pz+.5F));
 for(int x=cx-1;x<=cx+1;++x)for(int z=cz-1;z<=cz+1;++z){
  for(int y=1;y<=15;++y){
   const auto*block=blocks.find(x,y,z);if(!block)continue;
   const float surface=voxel_step_height(*block,px,pz,terrain(float(x),float(z)));
   if(std::isfinite(surface))floor=std::max(floor,surface);
  }
 }
 return floor;
}
void addBlockCollider(const VoxelBlock&b){
 if(!useJoltPhysics)return;
 const VoxelCoord key{b.x,b.y,b.z};
 if(blockPhysicsBodies.find(key)!=blockPhysicsBodies.end())return;
 const auto handle=physicsWorld.create_box(
  {float(b.x),terrain(float(b.x),float(b.z))+float(b.y)-.5F,float(b.z)},
  {.5F,.5F,.5F},false);
 if(handle)blockPhysicsBodies.emplace(key,handle);
}
void removeBlockCollider(int x,int y,int z){
 const auto it=blockPhysicsBodies.find(VoxelCoord{x,y,z});
 if(it==blockPhysicsBodies.end())return;
 physicsWorld.remove_body(it->second);
 blockPhysicsBodies.erase(it);
}
void rebuildPhysicsWorld(){
 // The streamed terrain is non-flat and blocks have non-box collision profiles.
 // Use the shape-aware character controller until matching Jolt terrain and
 // convex colliders are available, rather than colliding with invisible cubes.
 useJoltPhysics=false;playerPhysicsBody=0;terrainPhysicsBody=0;
 blockPhysicsBodies.clear();physicsWorld.clear_bodies();
}

void rotateBlockPart(std::vector<Vertex>&part,const VoxelBlock&b){const float a=float(b.rotation)*pi*.5F,c=std::cos(a),sn=std::sin(a);for(auto&v:part){const float dx=v.x-float(b.x),dz=v.z-float(b.z);v.x=float(b.x)+dx*c+dz*sn;v.z=float(b.z)-dx*sn+dz*c;}}
void appendVoxelShape(std::vector<Vertex>&out,const VoxelBlock&b,float y0,
                       float r,float g,float bl,float rough,float metal,float ao){
 std::vector<Vertex> part;part.reserve(180);
 const float x=float(b.x),z=float(b.z),y=y0;
 if(b.shape==1){
  cuboid(part,x,y+.25F,z,.5F,.25F,.5F,r,g,bl,rough,ao);
  cuboid(part,x,y+.75F,z-.25F,.5F,.25F,.25F,r,g,bl,rough,ao);
 }else if(b.shape==2){
  const V3 a{x-.5F,y,z-.5F},bb{x+.5F,y,z-.5F},c{x+.5F,y,z+.5F},d{x-.5F,y,z+.5F};
  const V3 e{x-.5F,y+1.0F,z-.5F},f{x+.5F,y+1.0F,z-.5F};
  quad(part,a,bb,c,d,r,g,bl,rough,metal,ao);
  quad(part,a,e,f,bb,r,g,bl,rough,metal,ao);
  quad(part,e,d,c,f,r,g,bl,rough,metal,ao);
  quad(part,a,d,e,e,r,g,bl,rough,metal,ao);
  quad(part,bb,f,c,c,r,g,bl,rough,metal,ao);
 }else if(b.shape==3){
  cuboid(part,x,y+.25F,z,.5F,.25F,.5F,r,g,bl,rough,ao);
  cuboid(part,x-.25F,y+.75F,z-.25F,.25F,.25F,.25F,r,g,bl,rough,ao);
 }else if(b.shape==4){
  cuboid(part,x-.32F,y+.50F,z+.32F,.04F,.45F,.045F,r*.78F,g*.78F,bl*.78F,.92F,ao);
  cuboid(part,x+.32F,y+.50F,z+.32F,.04F,.45F,.045F,r*.78F,g*.78F,bl*.78F,.92F,ao);
  for(float rungY:{.20F,.50F,.80F})
   cuboid(part,x,y+rungY,z+.32F,.34F,.04F,.055F,r,g,bl,.86F,ao);
 }else if(b.shape==5){
  cuboid(part,x,y+.055F,z,.12F,.055F,.12F,.42F,.25F,.11F,.72F,.88F);
  cuboid(part,x,y+.39F,z,.065F,.34F,.065F,.48F,.28F,.12F,.65F,.90F);
  cuboid(part,x,y+.78F,z,.18F,.14F,.18F,.98F,.62F,.25F,.28F,.98F);
  cuboid(part,x,y+.78F,z,.105F,.09F,.105F,1.0F,.84F,.48F,.22F,1.0F);
 }
 rotateBlockPart(part,b);
 out.insert(out.end(),part.begin(),part.end());
}
void exposedVoxel(std::vector<Vertex>&out,const VoxelWorld&world,const VoxelBlock&b){
 const float x0=float(b.x)-.5F,x1=float(b.x)+.5F,z0=float(b.z)-.5F,z1=float(b.z)+.5F;
 const float y0=terrain(float(b.x),float(b.z))+float(b.y-1),y1=y0+1.0F;
 const auto&m=BlockMaterialLibrary::get(b.material);
 const float r=m.base_color[0],g=m.base_color[1],bl=m.base_color[2];
 const float rough=m.roughness,metal=m.metallic,ao=m.ambient_occlusion;
 if(b.shape!=0){appendVoxelShape(out,b,y0,r,g,bl,rough,metal,ao);return;}
 if(!world.find(b.x,b.y,b.z+1))quad(out,{x0,y0,z1},{x1,y0,z1},{x1,y1,z1},{x0,y1,z1},r,g,bl,rough,metal,ao);
 if(!world.find(b.x,b.y,b.z-1))quad(out,{x1,y0,z0},{x0,y0,z0},{x0,y1,z0},{x1,y1,z0},r,g,bl,rough,metal,ao);
 if(!world.find(b.x-1,b.y,b.z))quad(out,{x0,y0,z0},{x0,y0,z1},{x0,y1,z1},{x0,y1,z0},r,g,bl,rough,metal,ao);
 if(!world.find(b.x+1,b.y,b.z))quad(out,{x1,y0,z1},{x1,y0,z0},{x1,y1,z0},{x1,y1,z1},r,g,bl,rough,metal,ao);
 if(!world.find(b.x,b.y+1,b.z))quad(out,{x0,y1,z1},{x1,y1,z1},{x1,y1,z0},{x0,y1,z0},r,g,bl,rough,metal,ao);
 if(!world.find(b.x,b.y-1,b.z))quad(out,{x0,y0,z0},{x1,y0,z0},{x1,y0,z1},{x0,y0,z1},r,g,bl,rough,metal,ao);
}

}
bool initialize_android_renderer() noexcept {blocks.clear();player={0,terrain(0,0),0};yaw=0;pitch=-.10F;cameraYaw=0;cameraPitch=-.10F;cameraDistance=5.5F;smoothedCameraDistance=5.5F;horizontalVelocity={0,0,0};cameraPosition={0,3,6};verticalVelocity=0;grounded=true;selectedMaterial=-1;selectedShape=0;simulationClock.reset();firstPerson=false;if(!init())return false;streamedChunkX=INT32_MIN;streamedChunkZ=INT32_MIN;buildStreamedWorld();streamedChunkX=int(std::floor(player.x/16.0F));streamedChunkZ=int(std::floor(player.z/16.0F));rebuildPhysicsWorld();return true;}
void resize_android_renderer(int w,int h) noexcept {width=std::max(1,w);height=std::max(1,h);glViewport(0,0,width,height);}
void update_android_input(float mx,float my,float lx,float ly,float deltaSeconds) noexcept {
 yaw+=lx*.65F;pitch=std::clamp(pitch-ly*.62F,-1.05F,.78F);
 dayPhase=std::fmod(dayPhase+std::clamp(deltaSeconds,0.0F,.25F)*(1.0F/1440.0F),1.0F);
 const FrameStep frame=simulationClock.advance(double(deltaSeconds));
 constexpr float fixedDt=1.0F/60.0F;
 const float forward=-my,side=mx;
 V3 f{std::sin(yaw),0,-std::cos(yaw)},r{std::cos(yaw),0,std::sin(yaw)};
 V3 desired=add(scale(f,forward),scale(r,side));
 const float inputLength=std::sqrt(dot(desired,desired));
 if(inputLength>1.0F)desired=scale(desired,1.0F/inputLength);
 const float moveSpeed=6.0F;
 if(useJoltPhysics&&playerPhysicsBody!=0){
  for(std::uint32_t tick=0;tick<frame.fixed_updates;++tick){
   const V3 targetVelocity=scale(desired,moveSpeed);
   const float response=(inputLength>.06F)?18.0F:12.0F;
   const float blend=std::min(1.0F,response*fixedDt);
   horizontalVelocity=add(horizontalVelocity,scale(sub(targetVelocity,horizontalVelocity),blend));
   PhysicsVector velocity{};
   if(!physicsWorld.get_linear_velocity(playerPhysicsBody,velocity)){useJoltPhysics=false;break;}
   if(!physicsWorld.set_linear_velocity(playerPhysicsBody,{horizontalVelocity.x,velocity.y,horizontalVelocity.z})||
      !physicsWorld.step(fixedDt)){useJoltPhysics=false;break;}
   PhysicsVector position{},updatedVelocity{};
   if(!physicsWorld.get_position(playerPhysicsBody,position)||
      !physicsWorld.get_linear_velocity(playerPhysicsBody,updatedVelocity)){useJoltPhysics=false;break;}
   player={position.x,position.y-.9F,position.z};
   grounded=player.y<=supportHeight(player.x,player.z)+.07F&&updatedVelocity.y<=.15F;
   if(inputLength>.06F)playerFacing=std::atan2(-horizontalVelocity.x,-horizontalVelocity.z);
   characterWalkPhase+=std::sqrt(horizontalVelocity.x*horizontalVelocity.x+
                                  horizontalVelocity.z*horizontalVelocity.z)*fixedDt;
  }
  if(useJoltPhysics)return;
 }
 auto overlapsBlock=[&](float px,float py,float pz,const VoxelBlock&block){
  return voxel_overlaps_player(block,px,py,pz,1.78F,terrain(float(block.x),float(block.z)));
 };
 for(std::uint32_t tick=0;tick<frame.fixed_updates;++tick){
  const V3 targetVelocity=scale(desired,moveSpeed);
  const float response=(inputLength>.06F)?18.0F:12.0F;
  const float blend=std::min(1.0F,response*fixedDt);
  horizontalVelocity=add(horizontalVelocity,scale(sub(targetVelocity,horizontalVelocity),blend));
  const float nextX=player.x+horizontalVelocity.x*fixedDt;
  const float stepFloorX=supportHeight(nextX,player.z);
  if(stepFloorX-player.y<=.56F&&stepFloorX>=player.y-.12F)player.y=stepFloorX;
  bool blockedX=false;
  for(int bx=int(std::floor(nextX))-1;bx<=int(std::floor(nextX))+1&&!blockedX;++bx)
   for(int bz=int(std::floor(player.z))-1;bz<=int(std::floor(player.z))+1&&!blockedX;++bz)
    for(int by=1;by<=15;++by){const auto*block=blocks.find(bx,by,bz);if(block&&overlapsBlock(nextX,player.y,player.z,*block)){blockedX=true;break;}}
  if(!blockedX)player.x=nextX;else horizontalVelocity.x=0;
  const float nextZ=player.z+horizontalVelocity.z*fixedDt;
  const float stepFloorZ=supportHeight(player.x,nextZ);
  if(stepFloorZ-player.y<=.56F&&stepFloorZ>=player.y-.12F)player.y=stepFloorZ;
  bool blockedZ=false;
  for(int bx=int(std::floor(player.x))-1;bx<=int(std::floor(player.x))+1&&!blockedZ;++bx)
   for(int bz=int(std::floor(nextZ))-1;bz<=int(std::floor(nextZ))+1&&!blockedZ;++bz)
    for(int by=1;by<=15;++by){const auto*block=blocks.find(bx,by,bz);if(block&&overlapsBlock(player.x,player.y,nextZ,*block)){blockedZ=true;break;}}
  if(!blockedZ)player.z=nextZ;else horizontalVelocity.z=0;
  if(inputLength>.06F&&std::sqrt(horizontalVelocity.x*horizontalVelocity.x+horizontalVelocity.z*horizontalVelocity.z)>.08F)
   playerFacing=std::atan2(-horizontalVelocity.x,-horizontalVelocity.z);

  float floor=supportHeight(player.x,player.z);
  const bool climbing=touchingLadder()&&std::abs(forward)>.12F;
  if(climbing){verticalVelocity=forward*4.0F;grounded=false;}
  else verticalVelocity-=19.0F*fixedDt;
  player.y+=verticalVelocity*fixedDt;
  if(player.y<=floor&&verticalVelocity<=0.0F){player.y=floor;verticalVelocity=0;grounded=true;}
  const float horizontalSpeed=std::sqrt(horizontalVelocity.x*horizontalVelocity.x+horizontalVelocity.z*horizontalVelocity.z);
  characterWalkPhase+=horizontalSpeed*fixedDt*1.35F;
 }
}
void set_android_camera_mode(bool first) noexcept {firstPerson=first;cameraPosition=add(player,{0,3,6});}
void set_android_camera_zoom(float distance) noexcept {cameraDistance=std::clamp(distance,1.25F,18.0F);}
void jump_android_player() noexcept {
 if(!grounded)return;
 if(useJoltPhysics&&playerPhysicsBody!=0){
  PhysicsVector velocity{};
  if(physicsWorld.get_linear_velocity(playerPhysicsBody,velocity)){
   velocity.y=7.2F;physicsWorld.set_linear_velocity(playerPhysicsBody,velocity);grounded=false;
  }
  return;
 }
 verticalVelocity=7.2F;grounded=false;
}
void set_android_block_material(int material) noexcept {selectedMaterial=std::clamp(material,-1,4);}
void set_android_block_shape(int shape) noexcept {selectedShape=std::clamp(shape,0,5);}
void tap_build_world(bool remove) noexcept {
 V3 eye=cameraPosition;V3 direction;
 if(firstPerson){direction={std::sin(cameraYaw)*std::cos(cameraPitch),std::sin(cameraPitch),-std::cos(cameraYaw)*std::cos(cameraPitch)};eye=add(player,{0,1.62F,0});}
 else {const V3 target=add(player,{0,1.18F,0});direction=norm(sub(target,eye));}
 const VoxelRayHit hit=raycast_voxels(blocks,{eye.x,eye.y,eye.z,direction.x,direction.y,direction.z},12.0F,
  +[](float x,float z) noexcept{return terrain(x,z);});
 if(!hit.hit)return;
 const V3 hitPoint=add(eye,scale(direction,hit.distance)),offset=sub(hitPoint,player);
 if(dot(offset,offset)>144.0F)return;
 if(remove){if(!hit.ground){removeBlockCollider(hit.voxel.x,hit.voxel.y,hit.voxel.z);blocks.erase(hit.voxel.x,hit.voxel.y,hit.voxel.z);}return;}
 if(selectedMaterial<0||blocks.size()>=1500)return;
 const VoxelCoord place=hit.ground?hit.voxel:(hit.has_previous?hit.previous:VoxelCoord{hit.voxel.x,hit.voxel.y+1,hit.voxel.z});
 if(place.y<1||place.y>15||blocks.find(place.x,place.y,place.z))return;
 const VoxelBlock candidate{place.x,place.y,place.z,selectedMaterial,selectedShape,int(std::lround(cameraYaw/(pi*.5F)))&3};
 if(voxel_overlaps_player(candidate,player.x,player.y,player.z,1.78F,terrain(float(place.x),float(place.z))))return;
 blocks.insert(candidate);
 if(const auto*placed=blocks.find(place.x,place.y,place.z))addBlockCollider(*placed);
}
std::string save_android_world() {
 std::ostringstream out;
 out<<std::fixed<<std::setprecision(5)<<"GLW2 "<<player.x<<' '<<player.y<<' '<<player.z<<' '<<yaw<<' '<<pitch<<' '<<cameraDistance<<' '<<firstPerson<<' '<<blocks.size()<<'\n';
 for(const auto&entry:blocks.entries()){const auto&b=entry.second;out<<b.x<<' '<<b.y<<' '<<b.z<<' '<<b.material<<' '<<b.shape<<' '<<b.rotation<<'\n';}
 return out.str();
}
bool load_android_world(const std::string&data) noexcept {
 try{
  std::istringstream in(data);std::string magic;float px,py,pz,loadedYaw,loadedPitch,loadedZoom;bool loadedFirst=false;std::size_t count=0;
  if(!(in>>magic>>px>>py>>pz>>loadedYaw>>loadedPitch>>loadedZoom>>loadedFirst>>count)||(magic!="GLW1"&&magic!="GLW2")||count>1500)return false;
  if(!std::isfinite(px)||!std::isfinite(py)||!std::isfinite(pz)||!std::isfinite(loadedYaw)||!std::isfinite(loadedPitch)||!std::isfinite(loadedZoom))return false;
  VoxelWorld restored;restored.reserve(count);
  for(std::size_t i=0;i<count;++i){VoxelBlock b{};if(!(in>>b.x>>b.y>>b.z>>b.material))return false;if(magic=="GLW2"&&!(in>>b.shape>>b.rotation))return false;if(std::abs(b.x)>100000||std::abs(b.z)>100000||b.y<1||b.y>15||b.material<0||b.material>4||b.shape<0||b.shape>5||b.rotation<0||b.rotation>3)return false;if(!restored.insert(b))return false;}
  std::string extra;if(in>>extra)return false;
  blocks=std::move(restored);uploadedBlocksRevision=UINT64_MAX;player={px,py,pz};yaw=loadedYaw;pitch=std::clamp(loadedPitch,-1.05F,.78F);cameraDistance=std::clamp(loadedZoom,1.25F,18.0F);smoothedCameraDistance=cameraDistance;firstPerson=loadedFirst;horizontalVelocity={0,0,0};rebuildPhysicsWorld();return true;
 }catch(...){return false;}
}
void render_android_frame() noexcept {
 const int currentChunkX=int(std::floor(player.x/16.0F)),currentChunkZ=int(std::floor(player.z/16.0F));
 if(currentChunkX!=streamedChunkX||currentChunkZ!=streamedChunkZ){buildStreamedWorld();streamedChunkX=currentChunkX;streamedChunkZ=currentChunkZ;}
 const float daylight=.5F+.5F*std::sin(dayPhase*2.0F*pi);
 glClearColor(.055F+.30F*daylight,.09F+.43F*daylight,.18F+.52F*daylight,1);glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);if(!program)return;
 float yawDelta=std::remainder(yaw-cameraYaw,2.0F*pi);
 cameraYaw+=yawDelta*.22F;cameraPitch+=(pitch-cameraPitch)*.22F;
 V3 forward{std::sin(cameraYaw)*std::cos(cameraPitch),std::sin(cameraPitch),-std::cos(cameraYaw)*std::cos(cameraPitch)};
 smoothedCameraDistance += (cameraDistance-smoothedCameraDistance)*.16F;
 V3 target=add(player,{0,1.18F,0});
 V3 desiredEye=firstPerson?add(player,{0,1.62F,0}):add(target,{-forward.x*smoothedCameraDistance,-forward.y*smoothedCameraDistance+1.05F,-forward.z*smoothedCameraDistance});
 bool cameraBlocked=false;
 if(!firstPerson){
  V3 boom=sub(desiredEye,target);
  for(int sample=1;sample<=28;++sample){
   const float t=float(sample)/28.0F;const V3 point=add(target,scale(boom,t));
   if(point.y<terrain(point.x,point.z)+.38F){desiredEye=add(target,scale(boom,std::max(.08F,t-.055F)));cameraBlocked=true;break;}
   for(int bx=int(std::floor(point.x))-1;bx<=int(std::floor(point.x))+1&&!cameraBlocked;++bx)
    for(int bz=int(std::floor(point.z))-1;bz<=int(std::floor(point.z))+1&&!cameraBlocked;++bz)
     for(int by=1;by<=15;++by){const auto*block=blocks.find(bx,by,bz);if(block&&std::abs(point.x-float(block->x))<.56F&&std::abs(point.z-float(block->z))<.56F){
      const float bottom=terrain(float(block->x),float(block->z))+float(block->y-1);
      if(point.y>bottom-.02F&&point.y<bottom+1.02F){cameraBlocked=true;break;}
     }}
   if(cameraBlocked){desiredEye=add(target,scale(boom,std::max(.08F,t-.055F)));break;}
  }
 }
 const float cameraBlend=1.0F-std::exp(-12.0F/60.0F);
 if(cameraBlocked)cameraPosition=desiredEye;
 else cameraPosition=add(cameraPosition,scale(sub(desiredEye,cameraPosition),cameraBlend));
 V3 eye=firstPerson?desiredEye:cameraPosition;
 if(firstPerson)target=add(eye,scale(forward,10.0F));
 renderEye=eye;auto m=mul(perspective(float(width)/float(height)),lookAt(eye,target,{0,1,0}));
 std::vector<Vertex>world;world.reserve(36U*(blocks.size()+4U));
 // Static terrain and landmark meshes are generated once at renderer startup.
 // Player body is visible in third person; first person places the camera at eye height.
 if(!firstPerson){
  const float gait=std::sin(characterWalkPhase);
  const float stride=gait*.19F;
  const float legLift=std::max(0.0F,std::cos(characterWalkPhase*2.0F))*.045F;
  const float bob=std::abs(gait)*.025F;
  const float bodyY=player.y+bob;
  const float sn=std::sin(playerFacing),cs=std::cos(playerFacing);
  auto local=[&](float x,float y,float z){return V3{player.x+x*cs+z*sn,bodyY+y,player.z-x*sn+z*cs};};
  // Longer legs remain visibly separated from the jacket, with alternating foot lift.
  ellipsoid(world,local(-.135F,.245F+legLift,-stride),{.112F,.235F,.125F},.16F,.19F,.25F,.88F,0.0F);
  ellipsoid(world,local(.135F,.245F+legLift,stride),{.112F,.235F,.125F},.16F,.19F,.25F,.88F,0.0F);
  ellipsoid(world,local(-.135F,.055F+legLift,-stride*1.12F),{.12F,.075F,.17F},.12F,.13F,.17F,.9F,0.0F);
  ellipsoid(world,local(.135F,.055F+legLift,stride*1.12F),{.12F,.075F,.17F},.12F,.13F,.17F,.9F,0.0F);
  ellipsoid(world,local(0,.91F,0),{.31F,.43F,.19F},.12F,.34F,.58F,.78F,0.0F);
  ellipsoid(world,local(0,1.24F,-.005F),{.27F,.13F,.185F},.10F,.27F,.47F,.75F,0.0F);
  // Arms swing opposite the legs for a more balanced walk cycle.
  ellipsoid(world,local(-.365F,.99F+stride*.48F,0),{.125F,.34F,.13F},.78F,.48F,.29F,.78F,0.0F);
  ellipsoid(world,local(.365F,.99F-stride*.48F,0),{.125F,.34F,.13F},.78F,.48F,.29F,.78F,0.0F);
  ellipsoid(world,local(-.385F,.62F+stride*.48F,-.005F),{.105F,.12F,.11F},.78F,.48F,.29F,.8F,0.0F);
  ellipsoid(world,local(.385F,.62F-stride*.48F,-.005F),{.105F,.12F,.11F},.78F,.48F,.29F,.8F,0.0F);
  ellipsoid(world,local(0,1.38F,0),{.105F,.13F,.105F},.64F,.39F,.27F,.8F,0.0F);
  ellipsoid(world,local(0,1.66F,0),{.225F,.255F,.205F},.88F,.67F,.49F,.72F,0.0F);
  ellipsoid(world,local(0,1.835F,-.012F),{.225F,.105F,.205F},.20F,.13F,.09F,.92F,0.0F);
  ellipsoid(world,local(-.078F,1.685F,-.184F),{.025F,.032F,.018F},.075F,.10F,.13F,.35F,0.0F);
  ellipsoid(world,local(.078F,1.685F,-.184F),{.025F,.032F,.018F},.075F,.10F,.13F,.35F,0.0F);
 }
 bindAndDraw(terrainBuffer,terrainVertexCount,m);
 bindAndDraw(waterBuffer,waterVertexCount,m);
 bindAndDraw(landmarkBuffer,landmarkVertexCount,m);
 drawDynamic(world,m);
 rebuildBlockMeshIfNeeded();
 bindAndDraw(blocksBuffer,blocksVertexCount,m);
}
}
