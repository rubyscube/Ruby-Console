#include "still.h"
#include <array>
#include <atomic>
#include <memory>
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
fragment float4 finish(Out i[[stage_in]],texture2d<float> atlas[[texture(0)]]){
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
 if(kind==13.){
   float dx=size.x*.5-abs(p.x);
   if(dx>2.95) discard_fragment();
   float v=i.uv.y*size.y;
   float b=size.y-v;
   float y=291.-b;
   if(a>.5 && dx>.48 && dx<1.53 && b>0.)return float4(.968,.861,.672,1.);
   if(a>.5 && dx<=.48)return float4(.068,.069,.07,1.);
   float3 base=float3(.151,.157,.159);
   if(y<0. && a<.5)discard_fragment();
   if(y>=50.&&y<250.)base=float3(.205,.194,.181);
   if(y>=250.&&y<271.)base=float3(.067,.069,.071);
   if(y>=271.)base=float3(.102,.109,.112);
   float rim=smoothstep(.65,1.31,dx);
   float3 finish=mix(float3(.061,.062,.063),base+.021*exp(-abs(dx-1.38)*3.),rim);
   if(y>=0. && (y<1.||abs(y-50.5)<.65||abs(y-250.5)<.6||abs(y-271.5)<.6))finish=float3(.065);
   return float4(finish,1.);
 }
 if(kind==12.){
   float y=i.uv.y*size.y;
   float v=smoothstep(0.,1.,a);
   // Underside of the overhang. The emitter sits behind this edge.
   float edge=smoothstep(.28,1.42,y);
   return float4(float3(.044,.043,.041)+edge*(float3(.041)+v*float3(.109,.089,.062)),1.);
 }
 if(kind==10.){
   float2 local=i.uv*size;
   float x=min(local.x,size.x-local.x),y=min(local.y,size.y-local.y);
   float2 d=abs(p)-(size*.5-float2(size.x>100.?6.:6.,7.)-2.);
   float r=length(max(d,0.))+min(max(d.x,d.y),0.)-2.;
   if(r<-.55)discard_fragment();
   float wall=min(x+1.,y);
   float shade=.038*exp(-wall*.8)+.06*exp(-abs(r-1.)*.72)*(local.y<size.y*.5?.53:1.);
   float3 bed=float3(.178,.181,.183)-shade+.017*(1.-i.uv.y);
   bed+=.024*exp(-abs(r-2.3)*2.)*smoothstep(0.,5.,p.y);
   bed+=.024*exp(-abs(x-1.2)*2.5)-.052*exp(-x*2.);
   if(r>1.2)return float4(bed,1.);
   if(r>.22)return float4(.042,.044,.046,1.);
   float edge=local.y<7.5?.246:local.y>size.y-7.5?.077:.164;
   return float4(float3(edge),1.);
 }
 if(kind==8.){
  float z=i.uv.y*size.y;
  float b=size.y-z;
  float line=exp(-min(z,b)*.18);
  return float4(float3(.077,.081,.085)-line*.035,1.);
 }
 bool allInputs=kind>6.5;
 if(allInputs)kind=2.;
 float u=i.uv.y;
 float y=i.uv.y*size.y;
 float x=abs(p.x);
 if(allInputs||kind==1.){
   y-=3.; if(y<0.)return float4(.068,.070,.072,1.);
   float phase=allInputs?saturate((size.y-18.)/18.):a;
   float tilt=sin(phase*3.14159265);
   float3 base=float3(.153,.158,.161);
   float z=y/15.;
   if(y>=15.){
     float v=y-15.;
     // Two unlabelled XLR sockets in the same 18 pt bay as the inputs.
     float floorY=size.y-y-3.;
     if(floorY<1.5)return float4(float3(floorY<.55?.057:.207),1.);
     float2 j=float2(p.x-(p.x<0.?-31.:31.),9.-floorY);
     float r=length(j);
     float2 d=j/max(.001,r);
     float3 warm=float3(1.,.814,.571)*smoothstep(0.,1.,hot);
     float3 N=float3(0.,0.,1.);
     float2 box=abs(j)-float2(10.8,5.75);
     float plate=length(max(box,0.))+min(0.,max(box.x,box.y))-1.6;
     bool ring=r<7.&&r>5.34;
     if(ring)N=normalize(float3(d*(r-6.18)*1.95,1.));
     float diff=0.,shine=0.;
     for(int i=-3;i<=3;i++){
       float3 ray=float3(float(i)*3.4-1.25,-v-.45,ring?3.5:6.2);
       float3 L=normalize(ray);
       float e=smoothstep(.85,ring?2.65:4.2,v)*130./(75.+dot(ray,ray))/7.;
       diff+=saturate(dot(N,L))*e;
       shine+=pow(saturate(dot(N,normalize(L+float3(0,0,1)))),44.)*e;
     }
     float shadow=1.-smoothstep(6.,9.,length(j-float2(.65,1.6)));
     float wash=.038+.19*exp(-max(0.,v-1.5)/5.8);
     float3 c=float3(.147,.15,.15)+warm*wash;
     if(plate<0.)c=c*.63+.035;
     c+=exp(-abs(plate)*3.)*(j.y<0.?.12:-.08);
     c*=1.-.68*shadow;
     if(r<7.25)c=float3(.055);
     if(ring)c=float3(1.,.97,.91)*(.38-.23*N.y+.13*abs(N.x))+warm*(.57*diff+3.*shine);
     if(r<5.34)c=float3(.048+.075*saturate(d.y)*smoothstep(4.,5.3,r));
     float2 holes=float2(abs(j.x)-2.48,j.y+1.22);
     float bore=min(length(holes),length(j-float2(0.,2.32)));
     if(bore<1.48)c=(float3(.21,.193,.149)+warm*.18)*(1.-smoothstep(1.12,1.48,bore));
     if(bore<.94)c=float3(.012);
     float2 screw=float2(abs(j.x)-9.55,j.y);
     if(length(screw)<1.26)c=float3(.33-.14*screw.y)+warm*.14;
     if(abs(screw.x+.45*screw.y)<.22&&length(screw)<.94)c=float3(.048);
     c*=1.-.68*exp(-v*1.14);
     return float4(c,1.);
   }
   float3 c=molded(y,15.,phase,x,size.x,!allInputs);
   if(allInputs){
     float edge=size.x*.5-x;
     float cut=smoothstep(1.,2.5,min(y,15.-y));
     c+=cut*(.055*exp(-abs(edge-1.45)*3.)-.162*exp(-edge*1.6));
     constexpr sampler smp(coord::normalized,filter::linear,address::clamp_to_edge);
     float2 t=(p-float2(0.,10.04-size.y*.5))/float2(56.,12.)+.5;
     if(all(t>=0.)&&all(t<=1.)){
       float mask=atlas.sample(smp,float2(t.x,(t.y+3.)/4.)).r;
       c=mix(c,mix(float3(.888,.841,.736),float3(1.,.842,.49),a),min(1.,mask*1.19));
     }
   }
   return float4(c,1.);
 }
 if(kind>3.5){
   // A light source hidden behind the lower lip and a recessed, stationary tray.
   float halfw=size.x*.5;
   float wall=halfw-x;
   float bottom=size.y-y;
   bool input=kind==5.;
   float light=smoothstep(0.,1.,a);
   // One continuous recessed fixture. Retain the native REAPER text on the glass.
   float3 color;
   float opacity;
   float X=i.uv.x*size.x;
   float railWidth=kind==6.?5.:3.;
   float2 j=input?float2(X-13.2,9.-bottom):
     float2(X-size.x+(kind==6.?14.5:13.),fmod(y,18.)-(kind==6.?11.:10.5));
   {
     float r=length(j);
     float2 radial=j/max(r,.001);
     float angle=atan2(j.y,j.x);
     float3 warm=float3(1.,.814,.571);
     float3 view=float3(0.,0.,1.);
     // Local coordinates in points. Integrate a recessed linear source across the bay.
     float3 N=float3(0.,0.,1.);
     float facet=floor((angle+6.80678)/1.04719755)*1.04719755;
     float nut=r*cos(fmod(angle+6.80678,1.04719755)-.5235988);
     float field=input?min(X-21.,size.x-X-5.):wall-railWidth;
     float rimDist=min(field,bottom-1.65);
     bool hardware=input?nut<5.9:r<7.25;
     float height=hardware?2.7:(field>0.?-1.25:0.);
     if(hardware&&!input){
       N=normalize(float3(radial*(.14+.98*smoothstep(4.8,7.3,r)),1.));
     }else if(hardware){
       N=normalize(float3(cos(facet),sin(facet),nut>5.25?.95:3.8));
       if(r<5.04)N=normalize(float3(radial*clamp((r-4.27)*1.7,-1.4,1.4),1.));
       if(r<3.88)N=normalize(float3(-radial,.38));
     }else if(abs(rimDist)<.84){
       N=normalize(float3(field<bottom-1.1?(X<halfw?1.:-1.):0.,field<bottom-1.1?0.:-1.,.68));
     }
     float diffuse=0.,spec=0.;
     for(int k=-3;k<=3;++k){
       float dx=float(k)*3.4-1.25;
       float3 ray=float3(dx,-y-.45,6.2-height);
       float3 L=normalize(ray);
       float3 H=normalize(L+view);
       float attenuation=130./(75.+dot(ray,ray));
       float shadow=1.;
       if(!hardware && j.y>0.){
         float t=clamp(-dot(j,ray.xy)/max(1.,dot(ray.xy,ray.xy)),0.,.48);
         shadow=.16+.84*smoothstep(input?4.8:6.2,input?6.7:8.6,length(j+t*ray.xy));
       }
       float visible=smoothstep(.85,hardware?2.65:4.2,y)*shadow;
       diffuse+=visible*attenuation*saturate(dot(N,L))/7.;
       spec+=visible*attenuation*pow(saturate(dot(N,H)),hardware?52.:18.)/7.;
     }
     float contact=1.-smoothstep(5.55,8.2,length(j-float2(.32,1.05)));
     float hood=exp(-max(0.,y-1.)*.67);
     float split=1.-smoothstep(.28,.85,wall);
     float3 lit=warm*light;
     // Broad bounce from the tray floor, with the same falloff on all three bays.
     float bounce=.117*smoothstep(.8,4.,y)*exp(-y/23.);
     float panelLight=.57*diffuse+.13*spec+bounce;
     if(!input){
       float edge=exp(-max(0.,field)*.69);
       float occl=.59*hood+.39*edge+.47*exp(-bottom*.84);
       float shadow=(1.-smoothstep(6.5,9.,length(j-float2(.45,2.3))))*smoothstep(6.,7.6,r);
       if(field<0.){
         color=float3(.134-.049*split-.047*hood)+lit*(.64*diffuse+.4*spec+bounce)*(1.-.72*split);
         opacity=1.;
       }else if(hardware){
         float rim=smoothstep(4.4,6.9,r);
         color=lit*(.28*diffuse+.55*bounce+rim*(2.15*spec+.33*diffuse));
         opacity=saturate(max(color.r,occl*.5));
       }else{
         color=lit*panelLight*(1.-.59*edge)*(1.-.72*shadow);
         opacity=saturate(max(color.r,occl+.49*shadow));
       }
       return float4(color,opacity);
     }
     // Matte input backplane. Keep specular reflections on the fittings only.
     float wash=.038+.19*exp(-max(0.,y-1.5)/5.8);
     if(bottom<1.5)return float4(float3(bottom<.55?.057:.207),1.);
     if(hardware){
       float env=.21+.36*saturate(dot(N,normalize(float3(-.65,-.6,.42))));
       env+=.25*pow(abs(N.x),5.)-.15*smoothstep(.15,.65,N.y);
       color=float3(1.,.975,.936)*env+lit*(.54*diffuse+3.2*spec);
       if(r<5.22&&r>=4.91)color*=.24;
       if(r<3.88)color*=.51;
       if(r<3.1)color=float3(.031,.029,.026)+lit*.022;
       opacity=1.;
     }else if(field<.1||bottom<1.45){
       float base=.15-.094*contact-.08*hood;

       color=float3(base)+lit*wash*(1.-.55*contact);
       if(abs(rimDist)<.56)color*=.65;
       opacity=1.;
     }else{
       float ao=.62*hood+.52*exp(-max(0.,rimDist)*.85)+.24*exp(-bottom*.45);
       float shade=1.-.6*exp(-field*.48);
       color=lit*wash*shade;
       opacity=saturate(max(color.r,ao));
     }
   }
   return float4(color,opacity);
 }
 if(kind>2.5){
   float3 seam=y<.55?float3(.052,.053,.055):y<1.08?float3(.306,.303,.286):y<2.08?float3(.158,.16,.158):float3(.061,.065,.067);
   return float4(seam,1.);
 }
 
 float rim=min(size.x*.5-x,min(y,size.y-y));
 float lit=smoothstep(.06,.86,a);
 if(kind==0.||kind==2.){
   float2 q=p+float2(0.,.49-.29*lit);
   float3 c=molded(y,size.y,0.,x,size.x,false);
   c+=.042*exp(-abs(size.x*.5-x-1.4)*2.8);
   c=mix(float3(.058,.061,.064),c,smoothstep(.48,1.18,size.x*.5-x));
   float2 uv=(q/float2(56.,12.)+.5)*float2(1.,.25);uv.y+=kind*.25;
   if(abs(q.x)<26.&&abs(q.y)<5.4){
     constexpr sampler smp(coord::normalized,filter::linear,address::clamp_to_edge);
     float2 dy=float2(0,.009);
     float mask=atlas.sample(smp,uv).r;
     float up=atlas.sample(smp,uv+dy).r;
     float dn=atlas.sample(smp,uv-dy).r;
     c+=.072*dn-.085*up;
     float blur=up+dn+atlas.sample(smp,uv+float2(.015,0)).r+atlas.sample(smp,uv-float2(.015,0)).r;
     c+=hot*float3(.135,.061,.017)*blur;
     c=mix(c,mix(float3(.888,.841,.736),float3(1.,.842,.49),hot),min(1.,mask*1.19));
   }
   return float4(c,1.);
 }
 float drop=.65*(1.-lit);
 float h=size.y-drop;
 float v=y/h;
 float3 dark=float3(.056,.057,.06);
 float grain=fract(sin(dot(floor(float2(p.x*.23,y*2.)),float2(12.9898,78.233)))*43758.545);
 float3 c=float3(.224,.23,.23)+.042*hot+.026*(grain-.5)-v*.091;
 float bevel=min(size.x*.5-x-.8,min(y-.66,h-y-.61));
 float z=(v-.24)*8.;
 c+=.063*exp(-z*z);
 c+=float3(.19,.18,.16)*exp(-abs(y-1.23)*2.7)*(1.-lit*.66);
 c+=.065*exp(-abs(size.x*.5-x-1.42)*2.);
 c-=.07*exp(-abs(h-y-1.28)*1.63);
 c=mix(dark,c,smoothstep(-.27,.59,bevel));
 float d=max(0.,h-y);
 c+=float3(.13,.069,.02)*lit*exp(-d*.62);
 c=mix(dark,c,smoothstep(.38,.96,rim));
 p.y+=.22-.52*lit;
 float2 wh=kind>1.5?(allInputs?float2(61,12):float2(57,12)):float2(54,12);
 float2 t=p/wh+.5;
 constexpr sampler smp(coord::normalized,filter::linear,address::clamp_to_edge);
 if(all(t>=0.)&&all(t<=1.)){
  float mask=atlas.sample(smp,float2(t.x,(t.y+(allInputs?3.:kind))/4.)).r;
  c=mix(c,mix(float3(.84,.802,.729)+hot*.13,float3(1.,.929,.757),lit),mask);
 }
 return float4(c,1.);
}
)MTL";
using PullData=std::array<float,8>;
static std::vector<PullData> pullsCache;
static RubyGlass* rail;
static id<MTLTexture> words;
static id<MTLRenderPipelineState> railPS;
#include "insertMenu.h"
#include "moduleMenu.h"
#include "slide.h"
static bool railFailed;
static std::vector<int> pullTracks;
struct DrawerLight{
 double change=0,from=0,value=0;bool on=false;
 double update(bool target,double now){
  if(target!=on){change=now;from=value;on=target;drawUntil=std::max(drawUntil,now+.86);}
  double t=std::clamp((now-change)/(on?.78:.17),0.,1.);
  return value=from+((on?1.:0.)-from)*t;
 }
};
static std::vector<DrawerLight> bulbs;
static void stopLid(){clearPage();releaseStill();bulbs.clear();}
static id pullMouse;
static bool pressHeld;
static void pullTick(){
 if(!side||side.hidden||!scope.queue||railFailed){clearPage();releaseStill();rail.hidden=YES;return;}
 auto dev=scope.queue.device;
 if(!rail){
  NSError*err=nil;
  auto lib=[dev newLibraryWithSource:pullShader options:nil error:&err];
  auto d=[MTLRenderPipelineDescriptor new];d.vertexFunction=[lib newFunctionWithName:@"pulls"];d.fragmentFunction=[lib newFunctionWithName:@"finish"];d.colorAttachments[0].pixelFormat=MTLPixelFormatBGRA8Unorm;
  if(lib)railPS=[dev newRenderPipelineStateWithDescriptor:d error:&err];
  if(!railPS){NSLog(@"Ruby pulls %@",err);railFailed=true;return;}
  int w=336,h=288;
  auto bm=[[NSBitmapImageRep alloc]initWithBitmapDataPlanes:nil pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:w*4 bitsPerPixel:32];
  [NSGraphicsContext saveGraphicsState];[NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:bm]];
  [[NSColor blackColor]setFill];NSRectFill(NSMakeRect(0,0,w,h));
  int idx=0;
  for(NSString *s in @[@"SENDS",@"INPUT",@"OUTPUTS",@"INPUTS"]){
    NSDictionary *a=@{NSFontAttributeName:[NSFont systemFontOfSize:idx==1?46:40 weight:NSFontWeightSemibold],NSForegroundColorAttributeName:NSColor.whiteColor,NSKernAttributeName:@3};
    NSSize z=[s sizeWithAttributes:a];[s drawAtPoint:NSMakePoint((w-z.width)*.5,h-(idx+.5)*72-z.height*.5) withAttributes:a];idx++;
  }
  [NSGraphicsContext restoreGraphicsState];
  words=[dev newTextureWithDescriptor:[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:w height:h mipmapped:NO]];
  [words replaceRegion:MTLRegionMake2D(0,0,w,h) mipmapLevel:0 withBytes:bm.bitmapData bytesPerRow:w*4];
  rail=[[RubyGlass alloc]initWithFrame:NSMakeRect(0,0,10,10) device:dev];rail.layer.opaque=NO;((CAMetalLayer*)rail.layer).presentsWithTransaction=NO;rail.clearColor=MTLClearColorMake(0,0,0,0);rail.paused=YES;
 }
 auto win=side.window;auto root=side.superview;
 if(!win||!root)return;
 pageTick();
 if(!pullMouse){
   put("pullCapture",@"1");
   pullMouse=[NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskLeftMouseDown|NSEventMaskLeftMouseUp|NSEventMaskLeftMouseDragged|NSEventMaskKeyDown|NSEventMaskRightMouseDown|NSEventMaskRightMouseUp|NSEventMaskScrollWheel handler:^NSEvent*(NSEvent*e){
    static bool rubyRight=false;
    if(e.type==NSEventTypeRightMouseUp){
      bool owned=rubyRight;rubyRight=false;return owned?nil:e;
    }
    if(e.type==NSEventTypeRightMouseDown)rubyRight=false;
    if(browserEvent(e)||insertEvent(e))return nil;
    if(e.type==NSEventTypeRightMouseDown&&rail&&!rail.hidden&&side&&!side.hidden&&e.window==rail.window){
      NSPoint at=[side convertPoint:e.locationInWindow fromView:nil];
      if(rubyEmptyMixer(at,e)){rubyRight=true;rubyInsertMenu(at);return nil;}
    }
    if(e.type==NSEventTypeKeyDown||e.type==NSEventTypeRightMouseDown||e.type==NSEventTypeScrollWheel)return e;
    if(pressHeld&&e.type!=NSEventTypeLeftMouseDown){
      if(e.type==NSEventTypeLeftMouseUp){pressHeld=false;put("pullHeld",@"0");}
      return nil;
    }
    if(e.type!=NSEventTypeLeftMouseDown||!rail||rail.hidden||!side||side.hidden||e.window!=rail.window)return e;
    NSPoint q=[side convertPoint:e.locationInWindow fromView:nil];
    if(q.x>=side->edge)return e;
    if(rubySocketClick(e))return nil;
    if(rubyEmptyMixer(q,e)){
      auto select=(void(*)(void*,bool))getAPI("SetTrackSelected");
      if(!select)return e;
      for(int i=-1;i<countTr(nullptr);i++){
       void *t=i<0?masterTrack(nullptr):track(nullptr,i);
       if(t&&getval(t,"I_SELECTED")>0)select(t,false);
      }
      return e;
    }
    static NSPoint previous;static double lastPress;
    bool hit=e.clickCount==2&&e.timestamp-lastPress<.4&&hypot(q.x-previous.x,q.y-previous.y)<5.;
    static int kind=0,no=0;
    for(const auto& f:pullsCache)if(f[5]!=1&&(f[5]<2.5||f[5]==7)&&NSPointInRect(q,NSMakeRect(f[0],f[1],f[2],f[3]))){hit=true;kind=int(f[5]);
     if(kind==7 && q.y>=f[1]+18*f[6]){
      if(f[3]<35.9*f[6] || fabs(fabs(q.x-f[0]-f[2]*.5)/f[6]-31.)>14.)return nil;
      kind=14;
     }
     no=pullTracks[&f-pullsCache.data()];break;}
    if(!hit)return e;
    previous=q;lastPress=e.timestamp;
    NSPoint pos=[e.window convertPointToScreen:e.locationInWindow];
    pressHeld=true;put("pullHeld",@"1");
    put("pullEvent",[NSString stringWithFormat:@"%.6f %.0f %.0f %d %d",e.timestamp,pos.x,pos.y,kind,no]);
    return nil;
   }];
 }

 if(rail.superview!=root){[rail removeFromSuperview];[root addSubview:rail positioned:NSWindowBelow relativeTo:side];}
 std::vector<PullData> next;std::vector<int> owners;
 NSPoint mouse=[side convertPoint:win.mouseLocationOutsideOfEventStream fromView:nil];
 double top=1e6,low=0;
 static double lastPull=0;
 double now=CACurrentMediaTime(),dt=std::clamp(now-lastPull,.001,.05);lastPull=now;
 double rise=atof(ext("RubyPull","rise")),unfold=atof(ext("RubyPull","unfold"));
 bulbs.resize(countTr(nullptr)+2);
 bool opening=atof(ext("RubyPull","all"))>0;
 double lamp=bulbs[0].update(opening&&unfold>=18&&atoi(ext("RubyPull","ready")),now);
 static double bolt=0,lastExtent=-1;
 if(rise!=lastExtent){drawUntil=std::max(drawUntil,now+.86);lastExtent=rise;}
 bolt=std::clamp(bolt+(opening?1.:-1.)*dt/.135,0.,1.);
 static double lid=0,origin=0,started=0;
 static bool wanted=false;
 if(wanted!=opening){
   wanted=opening;origin=lid;started=now;drawUntil=std::max(drawUntil,now+1.65);
 }
 double progress=std::clamp((now-started)/.72,0.,1.);
 lid=origin+((opening?1.:0.)-origin)*progress*progress*(3.-2.*progress);
 size_t rowKey=(size_t)currentProject;
 double stripX=1e8,stripR=0,stripY=0,stripK=1;
 for(int i=-1;i<countTr(nullptr);i++){
  void*t=i<0?masterTrack(nullptr):track(nullptr,i);char buf[256]={};int x,y,w,h;
  if(!t||(i>=0&&!getval(t,"B_SHOWINMIXER"))||!info(t,"P_UI_RECT:mcp.mute",buf,false)||sscanf(buf,"%d %d %d %d",&x,&y,&w,&h)!=4||h<10)continue;
  double k=h/20.;
  double ease=lid;
  double drawerLamp=0;
  double liftPx=18.*ease;
  double roof=rise-unfold+liftPx;
  auto add=[&](int type,double pos,double amt,double travel=0.){
   double wid=(type==7?128:type==2?128:type>=2?119:type==1?86:84)*k,hei=(type==3?2:type==7?15+liftPx:type==1?15:12)*k;
   NSRect f=[side convertRect:[win convertRectFromScreen:NSMakeRect(x+((type==7||type==2)?60:type>=2?59:39)*k-wid/2,y+(pos+((type==7||type==1)?1.5:0.))*k-hei/2,wid,hei)] fromView:nil];
   if(NSMinX(f)<(type>=2?0:120*k)||NSMaxX(f)>NSWidth(side.bounds)||NSMinY(f)<-7)return;
   if(type==1||type==7){f.origin.y-=3*k;f.size.height+=3*k;hei+=3*k;}
   top=std::min(top,double(floor(NSMinY(f))));low=std::max(low,double(ceil(NSMaxY(f)+(type==2||type==0?travel*k:0.))));
   if(next.size()<pullsCache.size()){
    const auto& prior=pullsCache[next.size()];
    if(prior[5]==type && prior[0]==float(NSMinX(f))){
     double delta=prior[4]-amt;
     if(delta<0.)amt=std::min(amt,double(prior[4])+dt/1.22);
     else if(delta>.002)amt+=delta*exp(-dt/.12);
    }
   }
   if((type==0||type==2)&&next.size()<pullsCache.size()){
     auto& f0=pullsCache[next.size()];
     if(f0[5]==type&&f0[0]==float(NSMinX(f))){
       double target=NSPointInRect(mouse,f)?1.:0.;
       if(std::abs(f0[7]-target)>.002)drawUntil=std::max(drawUntil,now+.10);
     }
   }
   double illum=type==1?lamp:drawerLamp;
   if(type==1)amt=lid;
   if(type==7)amt=bolt;
   owners.push_back(i+1);next.push_back({float(NSMinX(f)),float(NSMinY(f)),float(wid),float(hei),float(amt),float(type),float(k),type==7?float(lamp):NSPointInRect(mouse,f)?1.f:0.f});
   if((type==0||type==2)&&next.size()<=pullsCache.size()){
     const auto& prior=pullsCache[next.size()-1];
     if(prior[5]==type&&prior[0]==next.back()[0]){
       float target=next.back()[7];
       if(std::abs(prior[7]-target)>.002)next.back()[7]=target+(prior[7]-target)*exp(-dt/.055);
     }
   }
   if(type==0||type==2){
     double width=(type==0?84.:126.)*k;
     double cx=NSMidX(f);
     owners.push_back(i+1);next.push_back({float(cx-width*.5),float(NSMinY(f)-154*k),float(width),float(154*k),0,10,float(k),0});
   }
   if(type<3){
    double width=(type==2?126:type==1?86:84)*k,height=std::max(0.,travel)*k;
    owners.push_back(i+1);next.push_back({float(NSMidX(f)-width*.5),float(NSMaxY(f)),float(width),float(height),float(illum),float(type+4),float(k),0.f});
   }
   if(type==7||type==1){
    double gap=std::max(0.,rise-unfold-(type==7?travel:atoi(ext("RubyPull",@(i+1).stringValue.UTF8String))));
    double width=(type==7?125:83)*k;
    owners.push_back(i+1);next.push_back({float(NSMidX(f)-width*.5-1.5*k),float(NSMaxY(f)+(type==1?travel*k:0)),float(width+3*k),float(gap*k),0,8,float(k),0});
   }
  };
  if(i<0){
    double depth=0;int ready=1;sscanf(ext("RubyPull","master"),"%lf %d",&depth,&ready);
    drawerLamp=bulbs[1].update(ready&&depth>0,now);
    add(2,8+depth,std::min(1.,depth/38.),depth);
    add(3,14.+depth,1.);add(7,174+roof-liftPx*.5,bolt,depth);
   }
  else{
   int n=0,q=18,ready=1;
   if(sscanf(ext("RubyPull",@(i+1).stringValue.UTF8String),"%d %d %d",&n,&q,&ready)<2)continue;
   drawerLamp=bulbs[i+2].update(ready&&n>0,now);
   add(0,8+n,std::min(1.,n/32.),n);add(1,174+roof,1.-q/18.,liftPx);
   if(next.size()>=3&&owners.back()==i+1&&next[next.size()-3][5]==1){
    auto f=next[next.size()-3];

    rowKey=rowKey*16777619u ^ (size_t)t ^ (size_t)getval(t,"I_RECINPUT") ^ (size_t)getval(t,"I_RECARM")*8192u ^ (size_t)(f[0]*4.);
    stripX=std::min(stripX,double(f[0]));stripR=std::max(stripR,double(f[0]+f[2]));stripK=k;stripY=f[1]+18*k;
    double edge=f[1]+18*k+liftPx*k+(rise-unfold-n)*k;
    double end=edge+(154+12+n+291)*k;
    low=std::max(low,ceil(end));
    owners.push_back(i+1);next.push_back({f[0],float(edge+7*k),float(86*k),float(end-edge-7*k),float(getval(t,"I_SELECTED")?1:0),13,float(k),0});
    owners.push_back(i+1);next.push_back({f[0],float(edge),float(86*k),float(getval(t,"I_SELECTED")?7*k:0),0,9,float(k),0});
   }
  }
 }
 if(stripR>stripX&&lid*18>=3){
  owners.push_back(0);next.push_back({float(stripX),float(stripY),float(stripR-stripX),float(1.5*stripK),float(lamp),12,float(stripK),0});
 }
 if(next.empty()){releaseStill();return;}
 if(stripR>stripX&&lid==1.&&lamp==1.&&side->slide==0){
  NSRect row=[win convertRectToScreen:[side convertRect:NSMakeRect(0,stripY-16*stripK,stripR,34*stripK) toView:nil]];
  steadyRow(win,row,unfold==18&&opening,rowKey);
 }else releaseStill();
 top=low-std::max(570.,std::ceil((low-top)/48.)*48.);
 NSRect frame=[side convertRect:NSMakeRect(0,top,NSWidth(side.bounds),low-top) toView:root];
 static int settle=0;
 bool dirty=rail.hidden||!NSEqualRects(frame,rail.frame);
 if(rowChanged||dirty||next!=pullsCache)settle=4;
 rowChanged=false;
 if(!settle)return;
 settle--;
 rail.frame=frame;rail.hidden=NO;
 rail.autoResizeDrawable=NO;
 CGSize ds=CGSizeMake(NSWidth(frame)*win.backingScaleFactor,NSHeight(frame)*win.backingScaleFactor);
 if(!CGSizeEqualToSize(ds,rail.drawableSize))rail.drawableSize=ds;
 for(auto&f:next)f[1]-=top;
 CAMetalLayer*surface=(CAMetalLayer*)rail.layer;
 auto queue=scope.queue;
 using Counter=std::shared_ptr<std::atomic<int>>;
 auto emit=[](CAMetalLayer*surface,id<MTLCommandQueue>queue,NSRect frame,const std::vector<PullData>&next,Counter meter){
 auto draw=[surface nextDrawable];if(!draw)return;
 auto pass=[MTLRenderPassDescriptor renderPassDescriptor];
 pass.colorAttachments[0].texture=draw.texture;
 pass.colorAttachments[0].loadAction=MTLLoadActionClear;
 pass.colorAttachments[0].storeAction=MTLStoreActionStore;
 pass.colorAttachments[0].clearColor=MTLClearColorMake(0,0,0,0);
 auto command=[queue commandBuffer];auto enc=[command renderCommandEncoderWithDescriptor:pass];[enc setRenderPipelineState:railPS];
 float sz[2]={float(NSWidth(frame)),float(NSHeight(frame))};
 [enc setVertexBytes:sz length:sizeof(sz) atIndex:1];[enc setFragmentTexture:words atIndex:0];
 for(size_t a=0;a<next.size();a+=96){
  size_t n=std::min(size_t(96),next.size()-a);
  [enc setVertexBytes:next.data()+a length:n*sizeof(PullData) atIndex:0];
  [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:n];
 }
 [enc endEncoding];
 if(meter)[draw addPresentedHandler:^(id<MTLDrawable>d){if(d.presentedTime>0)(*meter)++;}];
 [command presentDrawable:draw];[command commit];
 };
 // Submit current drawer geometry on every display callback, even during group moves.
 if(idlePanel){
  // The opaque row owns these pixels until the next interaction.
  auto underneath=next;
  for(auto &f:underneath)if(f[5]==1||f[5]==5||f[5]==7||f[5]==12)f[3]=0;
  emit(surface,queue,frame,underneath,nullptr);
 }else emit(surface,queue,frame,next,nullptr);
 for(auto&f:next)f[1]+=top;pullsCache=next;pullTracks=owners;
}
