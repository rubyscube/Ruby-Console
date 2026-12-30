#import <QuartzCore/QuartzCore.h>
#import <MetalKit/MetalKit.h>
#import <AppKit/AppKit.h>
#include <cmath>
#include <cstring>
#include "discharge.h"

static bool (*valid)(void*,void*,const char*);


struct Host {int version; void* main; int (*reg)(const char*,void*);void* (*get)(const char*);};
static const char* (*theme)();
static int (*toggle)(int);
static void* (*project)(int,char*,int);
static void *currentProject;
static bool enabled(){
 const char *path=theme();
 if(!path||toggle(40078)!=1)return false;
 const char *leaf=strrchr(path,'/');
 return leaf && strcmp(leaf+1,"Drawer - Prism Sync - Copper - REC Rim - Prism Rec Lift Ring - Ruby Digital 0.9.52.ReaperThemeZip")==0;
}
static double (*peak)(void*,int);
static NSString *shader=@R"MSL(
#include <metal_stdlib>
using namespace metal;
struct Raster {float4 pos [[position]];float2 uv;uint index [[flat]];};
vertex Raster rubyVertex(uint i [[vertex_id]],uint n [[instance_id]],constant float4 *all [[buffer(0)]],constant float2 &size [[buffer(1)]]) {
 float2 uv=float2(i&1,i>>1);
 float4 rect=all[4*n];
 float2 p=(rect.xy+uv*rect.zw)/size;
 return Raster{float4(p.x*2.-1.,1.-2.*p.y,0.,1.),uv,n};
}
fragment float4 plasma(Raster in [[stage_in]],constant float4 *all [[buffer(0)]],constant float4 *lights [[buffer(1)]]) {
 constant float4 *u=all+4*in.index;
 float2 p=in.uv*float2(32,125);
 float y=125.-p.y;
 float3 c=float3(.068,.065,.061);
 float d=abs(p.x-16.);
 int side=int(p.x>16.);
 float a=abs(d-10.65);
 bool rms=u[2].w>0.&&side!=int(u[2].w-1.);
 if(rms){a*=.80;}
 float level=u[1][side]*125.;
 float h=u[1][side+2]*125.;
 c=mix(c,float3(.027,.022,.021),1.-smoothstep(3.1,3.9,a));
 c+=float3(.071,.055,.048)*exp(-abs(a-3.75)*3.);
 // Plasma remains straight inside the glass. The discharge spans
 // 4.64 of the 7.5 points between the two edges of each recess.
 float body=1.-smoothstep(1.91,2.73,a);
 // Discrete cathodes under a continuous diffusion layer. Resolve their pitch
 // on Retina only; never alias fine electrode gaps at smaller scales.
 // Keep electrode gaps aligned to device pixels for uniform brightness.
 float x=p.x-(side==0?5.35:26.65);
 if(rms)x*=.80;
 float stepPx=u[0].w/50.;
 float pitch=125.*stepPx/u[0].w;
 float row=floor(y/pitch);
 float cy=(row+.5)*pitch;
 float detail=smoothstep(1.5,2.8,u[0].w/50.);
 // At 2x: four lit pixels and a dark separator. Feather the adjacent edges.
 float phase=fract(y/pitch)*stepPx;
 float gapDist=abs(phase-stepPx+.5);
 gapDist=min(gapDist,stepPx-gapDist);
 float seam=1.-smoothstep(.16,1.39,gapDist);
 float strike=u[3][2+side];
 float head=exp(-abs(level-cy)*.52);
 float inner=exp(-x*x*.34);
 float cathode=mix(1.,mix(1.09,.115,seam),detail);
 // State is independent for each electrode and each stereo side.
 float4 lamp=lights[in.index*100+side*50+min(49u,uint(row))];
 // Shadow on the recessed tube wall, below the clear faceplate.
 float recess=smoothstep(2.64,3.84,a)*(1.-smoothstep(3.84,4.64,a));
 float occlusion=exp(-abs(x-3.25)*2.2);
 c*=1.-.51*occlusion-.32*exp(-(125.-y)*.53);
 float hot=lamp.x;
 // The strike envelope decays over 115 ms. Let its light recede
 // into the lit gas, independent of the level and hold positions.
 float energy=clamp(strike,0.,1.);
 float depthCells=(level-cy)/pitch;
 float cooling=1.-sqrt(energy);
 float offset=(depthCells-.45-4.6*cooling)/(1.58+1.45*cooling);
 float wave=energy*exp(-.5*offset*offset);
 float ignition=hot*min(1.,.73*lamp.y+.76*wave);
 float trail=max(0.,lamp.z-hot);
 float tip=exp(-abs(y-level)*1.48)*smoothstep(0.,2.,level);
 float spill=exp(-max(0.,y-level)*.65)*smoothstep(0.,2.,level);
 float edge=max(0.,a-1.73);
 float haze=.143*exp(-edge*.73)+.065*exp(-a*.28);
 // Fixed dBFS reference on the glass. Only illuminated segments change hue.
 float db=(y-125.)*.48;
 float3 champagne=float3(1.,.76,.44);
 float cal=1.-smoothstep(.08,.37,abs(db+18.));
 float mid=1.-smoothstep(.08,.30,abs(db+12.));
 float upper=1.-smoothstep(.08,.30,abs(db+6.));
 c+=champagne*(.19*cal+.11*upper)*(1.-smoothstep(3.4,4.,a));
 if(d>13.9 && d<15.8)c+=champagne*.55*mid;
 // Ruby alignment and colour cue; original console alignment is analogue.
 float bright=mix(.83,1.,smoothstep(-18.45,-17.55,(cy-125.)*.48));
 float amber=smoothstep(-19.8,-15.,db);
 float red=smoothstep(-6.,-.65,db);
 float3 core=mix(mix(float3(.808,.187,.034),float3(.83,.39,.082),amber),float3(.87,.024,.009),red);
 float3 glow=mix(mix(float3(1.,.198,.031),float3(1.,.38,.059),amber),float3(1.,.027,.015),red);
 float3 discharge=core+float3(.098,.109,.033)*inner*(1.-.85*red);
 c+=bright*(glow*haze*spill*(1.-.34*detail*seam)+discharge*cathode*body*hot);
 float bloom=(.56*strike*head+.38*wave)*hot*cathode;
 c+=bloom*((1.-red*.86)*float3(.14,.24,.095)*inner+.18*glow*exp(-.42*a));
 // The first bright discharge cools to the steady tube colour.
 float arc=exp(-abs(phase/stepPx-.38)*3.2);
 float3 flare=mix(float3(.34,.42,.205),float3(.34,.085,.028),red);
 c+=ignition*(flare*body*cathode*(.38+.62*arc)+.18*glow*exp(-a*.34));
 // A hot spot on each cathode, narrow enough to retain the orange body.
 float filament=exp(-x*x*.61)*exp(-abs(phase/stepPx-.40)*4.2);
 float white=.60*hot*filament*cathode*(.66+.34*ignition)*(1.-.92*red);
 c+=white*float3(.28,.62,.51);
 c+=trail*float3(.52,.106,.022)*(.84*body*cathode+.16*exp(-a*.38));
 c+=float3(.06,.054,.015)*arc*hot*body*cathode*(1.-red);
 c+=tip*(float3(.12,.16,.073)*body*(1.-.81*red)+.12*glow*exp(-a*.37));
 // Recessed glass catches light at the inner edge.
 float rim=exp(-abs(x+3.1)*5.);
 c+=float3(.052,.049,.044)*rim*(.46+.54*y/125.);
 // Diffuse only the light from lit cells. Keep the scale and idle glass dark.
 // The seam faces the next electrode. Spread their combined light through
 // the cover without adding a false lit segment above the signal.
 uint slot=min(49u,uint(row));
 float adjacent=lights[in.index*100+side*50+min(slot+1u,49u)].x;
 float coupled=min(hot,adjacent);
 float spillGap=detail*seam*(.118*hot+.145*coupled)*exp(-a*a*.085);
 float cloud=.064*coupled*exp(-a*a*.102);
 float wall=max(0.,a-2.24);
 float spillSide=.122*smoothstep(1.40,2.65,a)*exp(-wall*wall*.235)*spill;
 // Weak offset reflection and transient light on the glass lip.
 float reflection=hot*smoothstep(1.78,2.7,x)*(1.-smoothstep(2.9,4.4,x))*(.084-.045*seam);
 float lipLight=(.13+.22*strike)*exp(-abs(a-3.62)*2.7-abs(y-level)*.14)*smoothstep(0.,3.,level);
 c+=glow*bright*(spillGap+cloud+spillSide+spill*rim*.076+reflection+lipLight);
 // Reflected light on the side walls and behind the printed scale.
 float hit=exp(-abs(y-level)*.085)*strike*smoothstep(0.,3.,level);
 c+=glow*(recess*(.069*hot+.19*hit)+.104*hit*exp(-abs(d-5.2)*.34));
 float holdDB=(h-125.)*.48;
 float3 cap=mix(mix(float3(.88,.335,.104),float3(1.,.66,.22),smoothstep(-20.25,-14.8,holdDB)),float3(1.,.065,.02),smoothstep(-6.,-.65,holdDB));
 c+=cap*exp(-abs(y-h)*2.)*body*smoothstep(1.,2.,h)*smoothstep(.45,2.,h-level);
 float flash=u[2][1+side];
 float top=125.-y;
 c=mix(c,float3(1.,.025,.015),flash*(1.-smoothstep(1.15,2.05,top))*(1.-smoothstep(2.6,3.75,a)));
 c+=float3(.82,.025,.012)*flash*exp(-top*.32-a*.16);
 float tick=abs(fract((y-12.5)/25.+.5)-.5)*25.;
 if(d>13.7&&d<15.8)c+=float3(.56,.49,.39)*(1.-smoothstep(.15,.56,tick));
 // One soft strip light projected in mixer coordinates across all glass.
 float across=in.pos.x/max(1.,u[2].x);
 float band=p.y-(9.+19.*across+5.*across*across);
 float studio=(.027*exp(-band*band*.04)+.024*exp(-abs(band+3.8)*1.9))
              *(.56+.44*sin(across*3.14159));
 float glassEdge=exp(-abs(d-15.46)*3.);
 float3 sky=float3(.91,.90,.84);
 c+=sky*(studio+.052*glassEdge+.06*exp(-abs(y-1.)*2.2))*(1.-.66*hot*body);
 if(rms)c=mix(c,c*float3(1.,1.44,1.59),smoothstep(.07,.38,c.r)*.84);
 if(u[2].w>0.){
 float edgeX=(u[2].w==1.?32.-p.x:p.x);
 c*=smoothstep(.05,.85,edgeX)*.68+.32;
 }
 return float4(c,1.);
}
)MSL";
static void* (*masterTrack)(void*);
static int (*countTr)(void*);
static void* (*track)(void*,int);
static bool (*info)(void*,const char*,char*,bool);
static double (*getval)(void*,const char*);

struct Strip {int ink[5];LightCell lamps[2][50];void *tr;float level[2],hold[2],sample[2],strike[2];double fall[2],clipUntil[2];NSRect rect;};
static Strip strips[64];
static int used;
static double last;
static void pullTick();
static void amber();
static double drawUntil;
@interface RubyGlass: MTKView
@end
@implementation RubyGlass
-(NSView*)hitTest:(NSPoint)p{return nil;}
-(BOOL)isOpaque{return NO;}
@end
static void *(*getAPI)(const char*);
#include "face.h"
static const char* (*ext)(const char*,const char*);
static int (*fxCount)(void*);
static bool (*fxName)(void*,int,char*,int);
static double (*param)(void*,int,int,double*,double*);
static bool vuMode(){auto c=ext("RubyBridge","mode");return c&&!strcmp(c,"vu");}
struct VUmeter { void* tr;int slot,key;NSRect frame;float value;float led; };
static VUmeter meters[66];
static int num;
static void* session;
static NSString *dial=@R"MSL(
#include <metal_stdlib>
using namespace metal;
struct Pixel { float4 pos [[position]]; float2 uv; uint id [[flat]]; };
vertex Pixel face(uint i [[vertex_id]],uint n [[instance_id]],constant float4 *data [[buffer(0)]],constant float2 &size [[buffer(1)]]){
 float2 uv=float2(i&1,i>>1);
 float4 box=data[n*2];
 float2 p=(box.xy+uv*box.zw)/size;
 return Pixel{float4(2*p.x-1,1-2*p.y,0,1),uv,n};
}
float grain(float2 p){float3 v=fract(p.xyx*float3(.1031,.103,.0973));v+=dot(v,v.yzx+33.33);return fract((v.x+v.y)*v.z)-.5;}
fragment float4 instrument(Pixel f [[stage_in]],constant float4 *data [[buffer(0)]],texture2d<float> ink [[texture(0)]]){
 float4 meta=data[2*f.id+1];
 float2 p=f.uv*float2(86,72);
 float casing=p.y;
 bool big=meta.y<2.;
 if(!big)p.y=(p.y-4.5)*1.14;
 float y=p.y;
 float x=p.x-43;
 float grit=grain(floor(f.pos.xy));
 float3 c=float3(.159,.148,.139)-.048*casing/72+.026*grit;
 c+=.094*exp(-abs(casing-1.6)*3)-.082*exp(-casing*2);
 c*=1-.74*smoothstep(66.,70.,casing);
 c+=.078*exp(-abs(casing-70.)*3);
 float2 q=abs(float2(x,y-29.5))-float2(33.6,19.65);
 float d=min(max(q.x,q.y),0.)+length(max(q,0.))-1.;
 float lower=smoothstep(25.,46.,y);
 c+=.12*lower*exp(-abs(d-3.3)*2);
 c=mix(c,float3(.039,.034,.031)+lower*.025,1-smoothstep(2.4,3.1,d));
 c+=mix(.19,.016,lower)*exp(-abs(d-1.45)*3.);
 c+=.27*lower*exp(-abs(d-.45)*4.);
 if(d<.1){
  float3 paper=float3(.955,.754,.488)+float3(.052,.128,.165)*exp(-abs(x)*.043);
  float2 bulb=float2(x*.054,(y-51)*.09);
  float lamp=exp(-dot(bulb,bulb));
  paper+=float3(.14,.11,.016)*lamp;
  paper-=float3(.31,.32,.245)*exp(d*.47);
  paper-=float3(.17,.18,.16)*exp(-(y-9)*.32);
  paper+=grit*.019;
  c=mix(c,paper,1-smoothstep(-.63,.1,d));
 }
 constexpr sampler printSampler(filter::linear,mip_filter::linear);
 uint key=uint(meta.y);
 float2 uv=(float2(key%8,key/8)+float2(f.uv.x,clamp(p.y/72.,.005,.995)))/float2(8,9);
 float4 print=ink.sample(printSampler,uv);
 c=c*(1.-print.a)+print.rgb;
 if(d<-.15){
  float a=-.817+1.637*min(meta.x,1.48)/1.412538;
  float2 v=float2(sin(a),-cos(a)),w=float2(-v.y,v.x);
  float2 r=p-float2(43,59);
  float h=dot(r,v),t=dot(r,w);
  float shaft=1.-smoothstep(40.4,41.1,h);
  c*=1.-.38*exp(-powr(abs(t-1.05),2.)*.79)*shaft;
  c=mix(c,float3(.061,.037,.027),shaft*(1.-smoothstep(.16,.78,abs(t)))*.995);
  float ref=y-11.-.09*x;
  c+=float3(.083,.078,.074)*(1.-smoothstep(0.,2.,ref))+.038*exp(-abs(ref-1.4)*2.);
  c+=.12*exp(-abs(d+.87)*3.4)*lower;
 }
 float dist=length(p-float2(69.5,43.2));
 float on=meta.z;
 c=mix(c,float3(.19,.095,.055),1.-smoothstep(2.7,3.25,dist));
 c=mix(c,float3(.38,.062,.032)+on*float3(.77,.085,.021),1.-smoothstep(2.,2.55,dist));
 c+=float3(.5,.31,.19)*exp(-length(p-float2(68.9,42.3))*1.8);
 c+=on*float3(.85,.068,.014)*exp(-dist*.33);
 return float4(c,1);
}

)MSL";
@interface RubyVU:NSObject<MTKViewDelegate>
@property RubyGlass *v;
@property CADisplayLink *link;
@property id<MTLTexture> atlas;
@property id<MTLCommandQueue> queue;
@property id<MTLRenderPipelineState> pipeline;
@end
static RubyVU *vu;
@implementation RubyVU
-(void)build{
 id<MTLDevice> dev=MTLCreateSystemDefaultDevice();if(!dev)return;
 NSError *err=nil; id<MTLLibrary> lib=[dev newLibraryWithSource:dial options:nil error:&err];
 if(!lib){NSLog(@"Ruby VU %@",err);return;}
 self.queue=[dev newCommandQueue];self.atlas=artwork(dev);
 MTLRenderPipelineDescriptor *d=[MTLRenderPipelineDescriptor new];
 d.vertexFunction=[lib newFunctionWithName:@"face"];d.fragmentFunction=[lib newFunctionWithName:@"instrument"];
 d.colorAttachments[0].pixelFormat=MTLPixelFormatBGRA8Unorm;
 self.pipeline=[dev newRenderPipelineStateWithDescriptor:d error:&err];if(!self.pipeline)return;
 self.v=[[RubyGlass alloc]initWithFrame:NSMakeRect(0,0,150,72) device:dev];
 self.v.layer.opaque=NO;self.v.clearColor=MTLClearColorMake(0,0,0,0);
 self.v.paused=YES; self.v.delegate=self;
 auto ready=(void (*)(const char*,const char*,const char*,bool))getAPI("SetExtState");if(ready)ready("RubyBridge","ready","1",false);
}
-(void)frame:(CADisplayLink*)l{
 if(!self.v.hidden&&session==project(-1,nullptr,0)&&num)[self.v draw];
}
-(void)layout{
 if(!self.v)return;
 NSWindow *win=nil;
 if(enabled()&&vuMode())for(NSWindow *w in NSApp.windows)if(w.visible&&[w.title containsString:@" - REAPER v"]){win=w;break;}
 if(!win||win.miniaturized||!(win.occlusionState&NSWindowOcclusionStateVisible)){self.link.paused=YES;self.v.hidden=YES;num=0;return;}
 NSView *root=win.contentView;
 if(self.v.superview!=root){[self.v removeFromSuperview];[root addSubview:self.v positioned:NSWindowAbove relativeTo:nil];}
 if(project(-1,nullptr,0)!=session){session=project(-1,nullptr,0);num=0;self.v.hidden=YES;}
 int n=0;VUmeter next[66]={};NSRect total=NSZeroRect;
 int cnt=countTr(nullptr);
 for(int i=-2;i<cnt&&n<66;i++){
  void *t=i<0?masterTrack(nullptr):track(nullptr,i);
  if(!t||(i>=0&&getval(t,"B_SHOWINMIXER")==0))continue;
  int x,y,w,h;char buf[1024]={};
  if(!info(t,"P_UI_RECT:mcp.mute",buf,false)||sscanf(buf,"%d %d %d %d",&x,&y,&w,&h)!=4||h<=0)continue;
  double s=h/20.,H=getval(t,"I_MCPH");
  if(H<580*s)continue;
  double left=x-4*s+(i==-1?100*s:0);
  NSRect screen=NSMakeRect(left,y+H-(416+atoi(ext("RubyBridge","pad")))*s,(i<0?100:86)*s,82*s);
  NSRect local=[root convertRect:[win convertRectFromScreen:screen] fromView:nil];
  if(!NSContainsRect(root.bounds,local))continue;
  int slot=fxCount(t)-1;
  if(slot<0||!fxName(t,slot,buf,sizeof(buf))||!strstr(buf,"Ruby VU Probe"))slot=-1;
  next[n]={t,slot,i<0?i+2:1+int(getval(t,"IP_TRACKNUMBER")),local,(n<num&&meters[n].tr==t)?meters[n].value:0.f};
  total=NSUnionRect(total,local);n++;
 }
 static double missing=0;
 if(n<num){if(!missing)missing=CACurrentMediaTime();if(CACurrentMediaTime()-missing<.8)return;}else missing=0;
 num=n;if(!num){self.link.paused=YES;self.v.hidden=YES;return;}
 memcpy(meters,next,sizeof(next));
 if(!NSEqualRects(self.v.frame,total))self.v.frame=total;
 self.v.hidden=NO;
 if(!self.link){
  self.link=[self.v displayLinkWithTarget:self selector:@selector(frame:)];
  float hz=fmin(120,fmax(30,win.screen.maximumFramesPerSecond));
  self.link.preferredFrameRateRange=CAFrameRateRangeMake(hz,hz,hz);
  [self.link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
 }
 self.link.paused=NO;
}
-(void)mtkView:(MTKView*)v drawableSizeWillChange:(CGSize)s{}
-(void)drawInMTKView:(MTKView*)v{
 if(!num||v.hidden||![NSThread isMainThread]||session!=project(-1,nullptr,0))return;
 auto pass=v.currentRenderPassDescriptor;if(!pass)return;
 id<MTLCommandBuffer>b=[self.queue commandBuffer];id<MTLRenderCommandEncoder>e=[b renderCommandEncoderWithDescriptor:pass];
 [e setRenderPipelineState:self.pipeline];
 float batch[66][8]={};
 float size[2]={float(v.bounds.size.width),float(v.bounds.size.height)};
 static double last=0;double now=CACurrentMediaTime();float mix=1-exp(-fmin(.1,now-last)/.013);last=now;
 for(int i=0;i<num;i++){
  VUmeter &m=meters[i];float *p=batch[i];
  p[0]=NSMinX(m.frame)-NSMinX(v.frame);p[1]=NSMaxY(v.frame)-NSMaxY(m.frame);
  p[2]=m.frame.size.width;p[3]=m.frame.size.height;
  float val=0;
  if(m.slot>=0&&valid(session,m.tr,"MediaTrack*")){
   double lo,hi;
   double l=param(m.tr,m.slot,0,&lo,&hi),r=param(m.tr,m.slot,1,&lo,&hi);
   val=m.key==0?l:m.key==1?r:(l+r)*.5;
  }
  if(m.slot>=0&&valid(session,m.tr,"MediaTrack*")){
   double lo,hi;
   double pk=param(m.tr,m.slot,3,&lo,&hi);
   int flags=int(pk+.5);
   p[6]=(flags&(m.key==0?1:m.key==1?2:3))?1:0;
  }
  m.value+=mix*(std::clamp(val,0.f,1.48f)-m.value);
  p[4]=m.value;p[5]=std::clamp(m.key,0,65);
 }
 [e setVertexBytes:batch length:num*sizeof(batch[0]) atIndex:0];[e setVertexBytes:size length:sizeof size atIndex:1];
 [e setFragmentBytes:batch length:num*sizeof(batch[0]) atIndex:0];
 [e setFragmentTexture:self.atlas atIndex:0];
 [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:num];
 [e endEncoding];[b presentDrawable:v.currentDrawable];[b commit];
}
@end

@interface RubyPlasma:NSObject<MTKViewDelegate>
@property CADisplayLink *link;
@property RubyGlass *view;
@property id<MTLCommandQueue> queue;
@property id<MTLRenderPipelineState> pipeline;
@property NSMutableArray *marks;
@end
static RubyPlasma *scope;
@implementation RubyPlasma
-(void)build{
 id<MTLDevice> dev=MTLCreateSystemDefaultDevice();if(!dev)return;
 NSError *err=nil; id<MTLLibrary> lib=[dev newLibraryWithSource:shader options:nil error:&err];
 if(!lib){NSLog(@"Ruby Metal %@",err);return;}
 self.queue=[dev newCommandQueue];
 MTLRenderPipelineDescriptor *d=[MTLRenderPipelineDescriptor new];
 d.vertexFunction=[lib newFunctionWithName:@"rubyVertex"];d.fragmentFunction=[lib newFunctionWithName:@"plasma"];
 d.colorAttachments[0].pixelFormat=MTLPixelFormatBGRA8Unorm;
 self.pipeline=[dev newRenderPipelineStateWithDescriptor:d error:&err];if(!self.pipeline)return;
 self.view=[[RubyGlass alloc]initWithFrame:NSMakeRect(0,0,100,125) device:dev];
 self.view.layer.opaque=NO;
 self.view.clearColor=MTLClearColorMake(0,0,0,0);
 self.view.preferredFramesPerSecond=120;
 self.view.paused=YES;
 self.view.delegate=self;
 self.marks=[NSMutableArray array];
}
-(void)frame:(CADisplayLink*)link{
 if(!self.view.hidden && used && currentProject==project(-1,nullptr,0)){
 [self.view draw];amber();
 if(CACurrentMediaTime()<drawUntil)pullTick();
}
}
-(void)layout{
 if(!self.view)return;
 if(!enabled()||vuMode()){self.link.paused=YES;self.view.hidden=YES;used=0;return;}
 void *proj=project(-1,nullptr,0);
 if(proj!=currentProject){
  currentProject=proj;used=0;
  for(auto &strip:strips)strip={};
 }
 NSWindow *win=nil;
 for(NSWindow *w in NSApp.windows)if(w.visible && [w.title containsString:@" - REAPER v"]){win=w;break;}
 if(!win||win.miniaturized){self.link.paused=YES;self.view.hidden=YES;return;}
 NSView *root=win.contentView;
 if(self.view.superview!=root){[self.view removeFromSuperview];[root addSubview:self.view positioned:NSWindowAbove relativeTo:nil];}
 if(!(win.occlusionState & NSWindowOcclusionStateVisible)){self.link.paused=YES;return;}
 static double missingSince=0;
 static int lastHeight=0;
 int liveHeight=0;
 bool pending=false;
 int n=0;NSRect total=NSZeroRect;
 static NSRect frames[64];
 bool moved=self.view.hidden||self.link.paused;
 void *tracks[64]={};NSRect next[64];int cnt=countTr(nullptr);
 for(int i=-2;i<cnt&&n<64;i++){
  void *tr=i<0?masterTrack(nullptr):track(nullptr,i);char s[4096]={};int x,y,w,h;
  if(!tr||(i>=0&&getval(tr,"B_SHOWINMIXER")==0))continue;
  if(getval(tr,"I_MCPH")<=0||!info(tr,"P_UI_RECT:mcp.meter",s,false)||sscanf(s,"%d %d %d %d",&x,&y,&w,&h)!=4||w<22||h<90){
   if(n<used && strips[n].tr==tr){
    pending=true;
    liveHeight=std::max(liveHeight,int(getval(tr,"I_MCPH")));
   }
   continue;
  }
  NSRect frame=NSMakeRect(x,y-h,w,h-13.*w/32);
  if(i<0){
   if(w<60||getval(tr,"B_MUTE")>.5)continue;
   double inset=w*12./76.;
   frame=NSMakeRect(x+(i+2)*w*.5,y-h+inset,w*.5,h-2*inset-w/76.);
  }
  NSRect local=[root convertRect:[win convertRectFromScreen:frame] fromView:nil];
  if(!NSContainsRect(root.bounds,local))continue;
  tracks[n]=tr;
  next[n]=local;

  n++;total=NSUnionRect(total,local);
 }
 // During WALTER reflow REAPER temporarily reports empty rectangles.
 // Commit a complete snapshot only. Bound stale geometry and never retain across tabs.
 if(pending&&used>0&&n<used){
  double now=CACurrentMediaTime();
  if(!missingSince||lastHeight!=liveHeight)missingSince=now;
  lastHeight=liveHeight;
  if(now-missingSince<.85)return;
 }else missingSince=0;
 for(int j=0;j<n;j++){
  if(strips[j].tr!=tracks[j]){strips[j]={};strips[j].tr=tracks[j];moved=true;}
  if(!NSEqualRects(frames[j],next[j])){frames[j]=next[j];moved=true;}
 }
 if(!moved && used==n && n>0)return;
 used=n;
 if(n==0){self.view.hidden=YES;self.link.paused=YES;return;}
 self.view.frame=total;
 self.view.hidden=NO;
 if(!self.link){
  self.link=[self.view displayLinkWithTarget:self selector:@selector(frame:)];
  float hz=fmin(120,fmax(30,win.screen.maximumFramesPerSecond));
  self.link.preferredFrameRateRange=CAFrameRateRangeMake(hz,hz,hz);
  [self.link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
 }
 self.link.paused=NO;
 [CATransaction begin];[CATransaction setDisableActions:YES];
 for(int i=0;i<n;i++){
  NSRect f=[self.view convertRect:frames[i] fromView:root];
  strips[i].rect=f;
  for(int j=0;j<5;j++){
   int index=i*5+j;
   if(index>=self.marks.count){
    CATextLayer *l=[CATextLayer layer];l.alignmentMode=kCAAlignmentCenter;l.contentsScale=win.backingScaleFactor;
    l.foregroundColor=[NSColor colorWithSRGBRed:.77 green:.69 blue:.58 alpha:1].CGColor;
    [self.view.layer addSublayer:l];[self.marks addObject:l];
   }
   CATextLayer *l=self.marks[index];l.hidden=NO;
   CGFloat size=f.size.width/(strips[i].tr==masterTrack(nullptr)?38:32);
   // SSL-style unsigned scale, centered on the optical axis between the two bars.
   CGFloat px=win.backingScaleFactor;
   l.contentsScale=px;
   l.font=(__bridge CFTypeRef)[NSFont monospacedDigitSystemFontOfSize:8*size weight:NSFontWeightSemibold];
   l.fontSize=8*size;
   l.string=[NSString stringWithFormat:@"%d",6+j*12];
   CGFloat halfWidth=round(7*size*px)/px;
   CGFloat cy=f.size.height*(.9-j*.2);
   l.frame=NSMakeRect(NSMidX(f)-halfWidth,round((NSMinY(f)+cy-5*size)*px)/px,2*halfWidth,10*size);
  }
 }
 for(int j=n*5;j<self.marks.count;j++)[(CATextLayer*)self.marks[j] setHidden:YES];
 [CATransaction commit];
}
-(void)mtkView:(MTKView*)v drawableSizeWillChange:(CGSize)s{}
-(void)drawInMTKView:(MTKView*)v{
 if(!used||v.hidden||![NSThread isMainThread])return;
 double now=CACurrentMediaTime(),dt=fmin(.1,now-last);last=now;
 MTLRenderPassDescriptor *pass=v.currentRenderPassDescriptor;if(!pass)return;
 id<MTLCommandBuffer>b=[self.queue commandBuffer];id<MTLRenderCommandEncoder>e=[b renderCommandEncoderWithDescriptor:pass];
 [e setRenderPipelineState:self.pipeline];
 float k=v.drawableSize.width/v.bounds.size.width;
 // Eight strips fit below Metal's 4 KiB inline data limit.
 static_assert(sizeof(LightCell)==16);
 CellTiming timing(dt);
 LightCell lamps[8][2][50];
 float batch[8][16];int n=0;
 float size[2]={float(v.drawableSize.width),float(v.drawableSize.height)};
 for(int i=0;i<used;i++){
  Strip &s=strips[i];NSRect f=s.rect;
  float data[16]={float(f.origin.x*k),float((v.bounds.size.height-NSMaxY(f))*k),float(f.size.width*k),float(f.size.height*k),0,0,0,0,0};

  data[8]=size[0];
  if(!valid(currentProject,s.tr,"MediaTrack*"))continue;
  for(int j=0;j<2;j++){
   bool master=s.tr==masterTrack(nullptr);
   bool rms=master&&i!=j;
   data[11]=master?float(i+1):0;
   s.sample[j]=peak(s.tr,rms?1024+i:master?i:j);
   if(s.sample[j]>=1.)s.clipUntil[j]=now+.11;
   data[9+j]=float(exp(-fmax(0.,now-s.clipUntil[j])/.075));

   float p=fmin(1.,fmax(0.,1+20*log10(fmax(1e-9,s.sample[j]))/60));
   // Feed only the light model; never change the indicated level.
   float rise=fmax(0.f,p-s.level[j]);
   s.strike[j]=fmax(s.strike[j]*exp(-dt/.115),fmin(1.f,7.5f*rise));
   data[14+j]=s.strike[j];
   s.level[j]=fmax(p,s.level[j]-dt*.34);
   if(s.level[j]>=s.hold[j]){s.hold[j]=s.level[j];s.fall[j]=now+.24;}
   else if(now>s.fall[j])s.hold[j]=fmax(s.level[j],s.hold[j]-dt*.31);
   for(int row=0;row<50;++row)
    illuminate(s.lamps[j][row],s.level[j]*50.f-row,timing);
   data[4+j]=s.level[j];data[6+j]=s.hold[j];
  }
  // Warm just the nearest printed graduations on attack; cache colour steps.
  for(int mark=0;mark<5;mark++){
   float warmth=0;
   for(int side=0;side<2;side++){
    float delta=fabsf(s.level[side]*50.f-(45.f-10.f*mark));
    warmth=fmaxf(warmth,s.strike[side]*fmaxf(0.f,1.f-delta*.175f));
   }
   int shade=int(8*warmth+.5f);
   if(s.ink[mark]!=shade){
    s.ink[mark]=shade;
    CATextLayer *label=self.marks[i*5+mark];
    [CATransaction begin];[CATransaction setDisableActions:YES];
    label.foregroundColor=[NSColor colorWithSRGBRed:.77+.027*shade green:.69+.009*shade blue:.58-.012*shade alpha:1].CGColor;
    [CATransaction commit];
   }
  }
  memcpy(lamps[n],s.lamps,sizeof s.lamps);
  memcpy(batch[n++],data,sizeof data);
  if(n==8){
   [e setVertexBytes:batch length:sizeof batch atIndex:0];
   [e setVertexBytes:size length:sizeof size atIndex:1];
   [e setFragmentBytes:batch length:sizeof batch atIndex:0];
   [e setFragmentBytes:lamps length:sizeof lamps atIndex:1];
   [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:n];
   n=0;
  }
 }
 if(n){
  [e setFragmentBytes:lamps length:n*sizeof(lamps[0]) atIndex:1];
  [e setVertexBytes:batch length:n*sizeof(batch[0]) atIndex:0];
  [e setVertexBytes:size length:sizeof size atIndex:1];
  [e setFragmentBytes:batch length:n*sizeof(batch[0]) atIndex:0];
  [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:n];
 }
 [e endEncoding];
 id<CAMetalDrawable> surface=v.currentDrawable;
 [b presentDrawable:surface];[b commit];
}
@end
#include "side.h"
#include "pull.h"
#include "amber.h"
#include "live.h"
static Host *host;
static void tick(){
 if(!scope&&!enabled())return;
 if(!scope){scope=[RubyPlasma new];[scope build];}
 liveTick();insertTick();browserTick();
 [scope layout];if(scope.view.hidden||scope.link.paused)stopTube();
 if(!vu&&vuMode()){vu=[RubyVU new];[vu build];}
 [vu layout]; sideTick(); if(CACurrentMediaTime()>=drawUntil||scope.link.paused)pullTick();
}
extern "C" int ReaperPluginEntry(void*,Host *h){
#ifdef RUBY_LIVE
 if(!h&&liveBusy)dispatch_group_wait(liveGroup,DISPATCH_TIME_FOREVER);
#endif
 if(!h){if(browser)dismissBrowser();endInsert();stopTube();[tube removeFromSuperview];tube=nil;amberPS=nil;stopLid();if(pullMouse){[NSEvent removeMonitor:pullMouse];pullMouse=nil;}[rail removeFromSuperview];rail=nil;words=nil;railPS=nil;[side removeFromSuperview];side=nil;[vu.link invalidate];vu.v.delegate=nil;[vu.v removeFromSuperview];vu=nil;if(host)host->reg("-timer",(void*)tick);[scope.link invalidate];scope.view.paused=YES;scope.view.delegate=nil;[scope.view removeFromSuperview];scope=nil;return 0;}
 if(@available(macOS 14.0,*)){}else return 0;
 masterTrack=(decltype(masterTrack))h->get("GetMasterTrack");if(!masterTrack)return 0;
 theme=(decltype(theme))h->get("GetLastColorThemeFile");
 toggle=(decltype(toggle))h->get("GetToggleCommandState");
 project=(decltype(project))h->get("EnumProjects");
 if(!theme||!toggle||!project)return 0;
 countTr=(decltype(countTr))h->get("CountTracks");track=(decltype(track))h->get("GetTrack");
 info=(decltype(info))h->get("GetSetMediaTrackInfo_String");getval=(decltype(getval))h->get("GetMediaTrackInfo_Value");
 peak=(decltype(peak))h->get("Track_GetPeakInfo");
 valid=(decltype(valid))h->get("ValidatePtr2");
 if(!valid||!countTr||!track||!peak||!info||!getval)return 0;
 getAPI=h->get; ext=(decltype(ext))h->get("GetExtState");
 fxCount=(decltype(fxCount))h->get("TrackFX_GetCount");
 fxName=(decltype(fxName))h->get("TrackFX_GetFXName");
 param=(decltype(param))h->get("TrackFX_GetParam");
 if(!ext||!fxCount||!fxName||!param)return 0;
 host=h;return h->reg("timer",(void*)tick);
}
