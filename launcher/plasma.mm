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
 float ignition=lamp.y*hot;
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
 float bloom=.68*strike*head*hot*cathode;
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
@interface RubyGlass: MTKView
@end
@implementation RubyGlass
-(NSView*)hitTest:(NSPoint)p{return nil;}
-(BOOL)isOpaque{return NO;}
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
 if(!self.view.hidden && used && currentProject==project(-1,nullptr,0))[self.view draw];
}
-(void)layout{
 if(!self.view)return;
 if(!enabled()){self.link.paused=YES;self.view.hidden=YES;used=0;return;}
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

#include <algorithm>
static Host *host;
static void *getAPI(const char*k){return host->get(k);}
static void put(const char*k,NSString*v){auto f=(void(*)(const char*,const char*,const char*,bool))getAPI("SetExtState");if(f)f("RubySide",k,v.UTF8String,false);}
static NSString*readKey(const char*k){auto f=(const char*(*)(const char*,const char*))getAPI("GetExtState");return f?[NSString stringWithUTF8String:f("RubySide",k)]?:@"":@"";}
static NSRect R(double x,double y,double w,double h){return NSMakeRect(x,y,w,h);}
static NSColor*C(int v){return [NSColor colorWithSRGBRed:(v>>16)/255. green:(v>>8&255)/255. blue:(v&255)/255. alpha:1];}
static void box(NSRect r,int v,double d=0,int b=-1){auto p=[NSBezierPath bezierPathWithRoundedRect:r xRadius:d yRadius:d];[C(v) setFill];[p fill];if(b>=0){[C(b)setStroke];[p stroke];}}
static void line(double x,double y,double u,double v,int c,double w=1){auto p=[NSBezierPath bezierPath];p.lineWidth=w;[p moveToPoint:NSMakePoint(x,y)];[p lineToPoint:NSMakePoint(u,v)];[C(c)setStroke];[p stroke];}
@interface RubyMenuPlane:NSView { @public double edge; }
@end
@implementation RubyMenuPlane
-(BOOL)isFlipped{return YES;}
-(NSView*)hitTest:(NSPoint)p{return nil;}
@end
static RubyMenuPlane *side;
static id<MTLRenderPipelineState> railPS;
static id menuMonitor;
static NSString *pullShader=@R"MTL(
#include <metal_stdlib>
using namespace metal;
struct Out{float4 p[[position]]; float2 uv; float4 cfg; float2 sz;};
vertex Out pulls(uint v[[vertex_id]],uint n[[instance_id]],constant float4 *r[[buffer(0)]],constant float2&s[[buffer(1)]]){
 float2 uv=float2(v&1,v>>1);
 float4 f=r[n*2];float2 t=(f.xy+uv*f.zw)/s;
 return {float4(2*t.x-1,1-2*t.y,0,1),uv,r[n*2+1],f.zw};
}
float3 molded(float y,float h,float angle,float x,float width,bool panel){
 float u=saturate((y-1.)/(h-2.));
 float3 body=float3(.206,.205,.195)+.044*(1.-u)-.075*u*u;
 body+=.134*exp(-abs(y-1.52)*2.45)-.102*exp(-abs(h-y-1.61)*1.88);
 body+=float3(.105,.088,.059)*sin(angle*3.141593)*exp(-abs(u-.15-.70*angle)*5.);
 if(panel){
   body-=.034*exp(-abs(y-h+2.5)*1.9);
 }else{
   float d=width*.5-x;
   float ridge=exp(-abs(fract((d-3.)/2.15)-.27)*6.)-.95*exp(-abs(fract((d-3.)/2.15)-.64)*6.);
   body+=.102*ridge*step(3.,d)*step(d,11.4)*smoothstep(1.5,3.,min(y,h-y));
 }
 return mix(float3(.051,.05,.048),body,smoothstep(.48,1.16,min(y,h-y)));
}
fragment float4 finish(Out i[[stage_in]]){
 float2 size=i.sz/i.cfg.z;
 float2 p=(i.uv-.5)*size;
 float a=i.cfg.x,kind=i.cfg.y;
 float hot=i.cfg.w; if(kind==9.){
   float2 delta=float2(abs(p.x)-(size.x*.5-5.),i.uv.y*size.y-4.95);
   float r=length(max(float2(delta.x,-delta.y),0.))+min(max(delta.x,-delta.y),0.);
   float mask=1.-smoothstep(.28,.64,abs(r-4.));
   float outer=smoothstep(4.28,4.96,r);
   if(mask+outer<.001)discard_fragment();
   return float4(float3(.968,.861,.672)*mask+float3(.078)*outer,min(1.,mask+outer));
 }
 if(kind==15.){
   float2 q=i.uv*size;
   float2 d=abs(p)-size*.5+5.;
   float rim=5.-length(max(d,0.))-min(max(d.x,d.y),0.);
   if(rim<0.)return float4(0.);
   float3 c=float3(.094,.098,.101);
   if(q.y<26.)c=molded(q.y,26.,0.,abs(p.x),size.x,true);
   float row=floor((q.y-30.)/35.);
   float y=q.y-30.-row*35.;
   float x=min(q.x,size.x-q.x);
   if(row>=0.&&row<3.&&x>6.){
     bool on=row==a;
     float t=y/35.;
     float edge=min(min(x-6.,y),35.-y);
     c=float3(.195,.198,.199)-t*.061;
     c+=.062*exp(-abs(y-1.65)*2.8)-.047*exp(-abs(y-33.)*2.);
     float3 amber=float3(1.,.53,.13);
     if(on)c+=amber*(.069+.062*exp(-t*3.));
     if(hot==row)c*=.76;
     if(edge<1.)c=float3(.055);
     if(abs(q.x-40.)<.4)c*=.64;
     float r=length(q-float2(162.,47.5+row*35.));
     if(r<3.65)c=float3(.047);
     if(r<2.6)c=on?float3(1.,.76,.31):float3(.245,.224,.18);
     if(on)c+=amber*(.38*exp(-r*.29)+.38*exp(-r*r*.23));
   }
   if(rim<1.75)c=float3(q.y<3.?.342:.175);
   if(rim<.95)c=float3(.034);
   return float4(c,1.);
 }
 return float4(0.);
}
)MTL";
static bool rubyEmptyMixer(NSPoint q,NSEvent *event){
 if(!NSPointInRect(q,side.bounds)||q.x<125||q.x>=side->edge||q.y<1||q.y>NSHeight(side.bounds)-9)return false;
 if(event.modifierFlags&(NSEventModifierFlagControl|NSEventModifierFlagShift|NSEventModifierFlagCommand|NSEventModifierFlagOption))return false;
 if(![readKey("insertReady") boolValue]||event.window.attachedSheet)return false;
 auto pos=[event.window convertPointToScreen:event.locationInWindow];
 auto fromPoint=(void*(*)(int,int,int*))getAPI("GetTrackFromPoint");
 int detail=0;
 if(!fromPoint||fromPoint(pos.x,pos.y,&detail))return false;
 // Guard the full strip even where REAPER reports no named control.
 double right=0;
 for(int i=-1;i<countTr(nullptr);i++){
  auto t=i<0?masterTrack(nullptr):track(nullptr,i);
  if(!t||getval(t,"I_MCPH")<=0||(!getval(t,"B_SHOWINMIXER")&&i>=0))continue;
  char b[128]={};int x,y,w,h;
  if(info(t,"P_UI_RECT:mcp.mute",b,false)&&sscanf(b,"%d %d %d %d",&x,&y,&w,&h)==4&&h>0)
   right=std::max(right,x+(i<0?124.:82.)*h/20.);
 }
 return right>0&&pos.x>=right;
}
static NSString *insertLabels[]={@"Channel",@"Bus",@"Instrument"};
@interface RubyInsertPrint:NSView
@property int active;
@end
@implementation RubyInsertPrint
-(BOOL)isFlipped{return YES;}
-(void)drawRect:(NSRect)rect{
 auto label=[](NSString *s,double x,double y,double fs,int color,double spacing){
  NSFont *font=[NSFont systemFontOfSize:fs weight:NSFontWeightSemibold];
  [s drawAtPoint:NSMakePoint(x,y) withAttributes:@{NSFontAttributeName:font,NSForegroundColorAttributeName:C(color),NSKernAttributeName:@(spacing)}];
 };
 label(@"INSERT",15,8,10,0xe1c9a4,1.6);
 label(@"RUBY",132,8,10,0xd9694c,.9);
 for(int j=0;j<3;j++){
  double y=47+j*35;
  int ink=self.active==j?0xffcc7d:0xbfb4a1;
  label(insertLabels[j],47,y-8.5,13,self.active==j?0xffe2ae:0xebe5d9,.18);
  if(j==0){
   for(int k=0;k<3;k++){
    double x=20+6*k;
    line(x,y-6,x,y+6,ink,1);
    box(R(x-2,y+(k==1?-4:k?0:2),4,3),ink,.5);
   }
  }else if(j==1){
   for(int k=-1;k<=1;k++){
    line(19,y+5*k,24,y+5*k,ink,1.4);
    line(24,y+5*k,28,y,ink,1.4);
   }
   line(28,y,34,y,ink,1.4);
   box(R(32,y-1.5,3,3),ink,.6);
  }else{
   for(int k=0;k<5;k++)box(R(18+3.5*k,y-5,3,10),ink,.3);
   for(int k:{1,2,4})box(R(17+3.5*k,y-5,2,6),0x171818,.25);
  }
 }
}
@end
static NSView *insertBox;
static RubyGlass *insertMetal;
static RubyInsertPrint *insertPrint;
static int selectedInsert=-1,pressedInsert=-1;
static NSPoint oldPos;
static void endInsert(int choice=-1){
 put("menuOpen",@"0");
 [insertBox removeFromSuperview];insertBox=nil;insertMetal=nil;insertPrint=nil;
 selectedInsert=pressedInsert=-1;
 if(choice>=0&&choice<3)put("insertChoice",insertLabels[choice]);
}
static int insertAt(NSPoint q){
 if(q.x<6||q.x>178||q.y<30||q.y>=135)return -1;
 return int((q.y-30)/35);
}
static void paintInsert(){
 if(!insertBox)return;
 insertPrint.active=selectedInsert;insertPrint.needsDisplay=YES;
 auto surface=(CAMetalLayer*)insertMetal.layer;
 double k=side.window.backingScaleFactor;
 insertMetal.drawableSize=CGSizeMake(184*k,142*k);
 auto draw=[surface nextDrawable];if(!draw)return;
 auto pass=[MTLRenderPassDescriptor renderPassDescriptor];auto ca=pass.colorAttachments[0];
 ca.texture=draw.texture;ca.loadAction=MTLLoadActionClear;ca.storeAction=MTLStoreActionStore;
 auto cmd=[scope.queue commandBuffer];auto enc=[cmd renderCommandEncoderWithDescriptor:pass];
 float sz[]={184,142},data[]={0,0,184,142,float(selectedInsert),15,1,float(pressedInsert)};
 [enc setRenderPipelineState:railPS];[enc setVertexBytes:data length:sizeof(data) atIndex:0];
 [enc setVertexBytes:sz length:sizeof(sz) atIndex:1];
 [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];
 [enc endEncoding];[cmd presentDrawable:draw];[cmd commit];
}
static void insertTick(){
 if(!insertBox)return;
 if(!NSApp.active||side.hidden||!railPS||![readKey("insertReady")boolValue]){endInsert();return;}
 NSPoint pos=side.window.mouseLocationOutsideOfEventStream;
 static __weak id lastPipe;
 bool dirty=lastPipe!=railPS;lastPipe=railPS;
 if(!NSEqualPoints(pos,oldPos)){
  oldPos=pos;
  int idx=insertAt([insertPrint convertPoint:pos fromView:nil]);
  dirty|=idx!=selectedInsert;selectedInsert=idx;
 }
 int key=readKey("menuKey").intValue;
 if(key){
  put("menuKey",@"");
  if(key==27){endInsert();return;}
  if(key==13&&selectedInsert>=0){endInsert(selectedInsert);return;}
  if(key==40)selectedInsert=(selectedInsert+1)%3;
  if(key==38)selectedInsert=selectedInsert<=0?2:selectedInsert-1;
  dirty=true;
 }
 if(dirty)paintInsert();
}
static void rubyInsertMenu(NSPoint q){
 endInsert();
 q.x=std::clamp(q.x-9.,0.,std::max(0.,side->edge-184.));
 q.y=std::clamp(q.y-10.,0.,std::max(0.,NSHeight(side.bounds)-142.));
 insertBox=[[NSView alloc]initWithFrame:R(round(q.x),round(q.y),184,142)];
 insertBox.wantsLayer=YES;
 auto layer=insertBox.layer;layer.shadowColor=NSColor.blackColor.CGColor;layer.shadowOpacity=.85;
 layer.shadowRadius=9;layer.shadowOffset=CGSizeMake(0,-4);
 [side addSubview:insertBox];
 insertMetal=[[RubyGlass alloc]initWithFrame:insertBox.bounds device:scope.queue.device];
 insertMetal.paused=YES;insertMetal.autoResizeDrawable=NO;insertMetal.layer.opaque=NO;
 [insertBox addSubview:insertMetal];
 insertPrint=[[RubyInsertPrint alloc]initWithFrame:insertBox.bounds];insertPrint.wantsLayer=YES;
 [insertBox addSubview:insertPrint];
 put("menuKey",@"");put("menuOpen",@"1");
 oldPos=side.window.mouseLocationOutsideOfEventStream;
 paintInsert();
}
static bool insertEvent(NSEvent *e){
 if(!insertBox)return false;
 if(e.window!=side.window){endInsert();return false;}
 if(e.type==NSEventTypeKeyDown){
  if(e.modifierFlags&NSEventModifierFlagCommand){endInsert();return false;}
  if(e.keyCode!=53&&e.keyCode!=125&&e.keyCode!=126&&e.keyCode!=36){endInsert();return false;}
  return false; // js_ReaScriptAPI intercepts these before REAPER's actions.

 }
 if(e.type==NSEventTypeRightMouseDown||e.type==NSEventTypeScrollWheel){endInsert();return false;}
 NSPoint q=[insertPrint convertPoint:e.locationInWindow fromView:nil];
 int idx=insertAt(q);
 if(e.type==NSEventTypeLeftMouseDown){
  if(!NSPointInRect(q,insertPrint.bounds)){endInsert();return !rubyEmptyMixer([side convertPoint:e.locationInWindow fromView:nil],e);}
  pressedInsert=selectedInsert=idx;paintInsert();
 }else if(e.type==NSEventTypeLeftMouseUp&&pressedInsert>=0){
  endInsert(idx==pressedInsert?idx:-1);
 }
 return true;
}

static void watchMixer(){
 auto win=scope.view.window;
 if(!enabled()||!win||!scope.queue||![readKey("insertReady") boolValue]){
   if(insertBox)endInsert();side.hidden=YES;return;
 }
 if(!side){
   side=[RubyMenuPlane new];auto dev=scope.queue.device;
   auto lib=[dev newLibraryWithSource:pullShader options:nil error:nil];
   if(!lib)return;
   auto desc=[MTLRenderPipelineDescriptor new];
   desc.vertexFunction=[lib newFunctionWithName:@"pulls"];
   desc.fragmentFunction=[lib newFunctionWithName:@"finish"];
   desc.colorAttachments[0].pixelFormat=MTLPixelFormatBGRA8Unorm;
   railPS=[dev newRenderPipelineStateWithDescriptor:desc error:nil];
 }
 if(!railPS)return;
 NSView *root=win.contentView;
 if(side.superview!=root){[side removeFromSuperview];[root addSubview:side positioned:NSWindowAbove relativeTo:nil];}
 auto m=masterTrack(nullptr);char b[128]={};int x,y,w,h;
 if(!m||!info(m,"P_UI_RECT:mcp.mute",b,false)||sscanf(b,"%d %d %d %d",&x,&y,&w,&h)!=4||h<=0||getval(m,"I_MCPH")<=0){side.hidden=YES;if(insertBox)endInsert();return;}
 NSRect area=[root convertRect:[win convertRectFromScreen:R(win.frame.origin.x,y-325.*h/20.,NSWidth(root.bounds),getval(m,"I_MCPH")-9)] fromView:nil];
 side.hidden=NO;if(!NSEqualRects(side.frame,area))side.frame=area;
 side->edge=NSWidth(area)-12;
 insertTick();
 if(!menuMonitor)menuMonitor=[NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown|NSEventMaskLeftMouseUp|NSEventMaskRightMouseDown|NSEventMaskRightMouseUp|NSEventMaskKeyDown|NSEventMaskScrollWheel handler:^NSEvent*(NSEvent*e){
   static bool right=false;
   if(e.type==NSEventTypeRightMouseUp){bool ours=right;right=false;return ours?nil:e;}
   if(e.type==NSEventTypeRightMouseDown)right=false;
   if(insertEvent(e))return nil;
   if((e.type!=NSEventTypeRightMouseDown&&e.type!=NSEventTypeLeftMouseDown)||side.hidden||e.window!=side.window||!enabled())return e;
   NSPoint q=[side convertPoint:e.locationInWindow fromView:nil];
   if(!rubyEmptyMixer(q,e))return e;
   if(e.type==NSEventTypeRightMouseDown){right=true;rubyInsertMenu(q);return nil;}
   auto sel=(void(*)(void*,bool))getAPI("SetTrackSelected");
   if(sel)for(int i=-1;i<countTr(nullptr);i++){
    auto t=i<0?masterTrack(nullptr):track(nullptr,i);
    if(t&&getval(t,"I_SELECTED")>0)sel(t,false);
   }
   return e;
 }];
}

static void tick(){
 static double check=0;
 if(CACurrentMediaTime()>check){
   check=CACurrentMediaTime()+.15;
   if([readKey("raiseWorkspace")boolValue]){
    put("raiseWorkspace",@"0");
    for(NSWindow *w in NSApp.windows)if([w.title containsString:@" - REAPER v"]){[w deminiaturize:nil];[w makeKeyAndOrderFront:nil];break;}
    [NSApp activateIgnoringOtherApps:YES];
   }
 }
 if(!scope&&!enabled())return;
 if(!scope){scope=[RubyPlasma new];[scope build];}
 [scope layout];watchMixer();
}
extern "C" int ReaperPluginEntry(void*,Host *h){
 if(!h){if(menuMonitor)[NSEvent removeMonitor:menuMonitor];menuMonitor=nil;if(insertBox)endInsert();[side removeFromSuperview];side=nil;railPS=nil;if(host)host->reg("-timer",(void*)tick);[scope.link invalidate];scope.view.paused=YES;scope.view.delegate=nil;[scope.view removeFromSuperview];scope=nil;return 0;}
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
 host=h;return h->reg("timer",(void*)tick);
}
