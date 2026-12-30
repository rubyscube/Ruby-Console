#include <vector>
#include <string>
static RubyGlass *tube;
static id<MTLRenderPipelineState> glassPS;
static id<MTLRenderPipelineState> amberPS;
static dispatch_source_t tubeTimer;
static dispatch_queue_t tubeWork;
static id<MTLBuffer> phaseData;
static void stopTube(){
 if(tubeTimer){dispatch_source_cancel(tubeTimer);tubeTimer=nil;}
 tube.hidden=YES;
}
static void amber(){
 const char *raw=ext("RubyXY","beam");
 if(!side||side.hidden||!side.window||!raw||!*raw||!scope.queue||!enabled()){stopTube();return;}
 static std::string last;
 static double t0=0;
 static std::vector<std::array<float,4>> pts;
 double now=CACurrentMediaTime();if(!t0)t0=now;
 float t=now-t0;
 if(tube.hidden&&last!=raw){pts.clear();last.clear();}
 bool fresh=last!=raw;
 if(fresh){
  last=raw;
  int count=(last.size()-1)/2;
  float span=count/24000.f;
  float first=pts.empty()?t-span:std::clamp(pts.back()[2],t-span-.026f,t-span+.026f);
  float end=first+span+.15f*(t-span-first);
  for(int j=0;j<count;j++){
   float x=(int((unsigned char)raw[1+j*2])-128)/124.f;
   float y=(int((unsigned char)raw[2+j*2])-128)/124.f;
   if((unsigned char)raw[1+j*2]==1)continue;
   bool blank=j==0||(unsigned char)raw[1+(j-1)*2]==1;
   pts.push_back({x,y,first+(end-first)*(j+1)/count,blank?0.f:1.f});
  }
 }
 auto it=pts.begin();while(it!=pts.end()&&t-(*it)[2]>.27)++it;
 pts.erase(pts.begin(),it);
 if(pts.size()<2){stopTube();return;}
 int x,y,w,h;char buf[128]={};
 if(!info(masterTrack(nullptr),"P_UI_RECT:mcp.mute",buf,false)||sscanf(buf,"%d %d %d %d",&x,&y,&w,&h)!=4||h<10){stopTube();return;}
 auto win=side.window;auto root=side.superview;
 double k=h/20.,d=atof(ext("RubyPull","master"));
 NSRect rect=[root convertRect:[win convertRectFromScreen:NSMakeRect(x+11.5*k,y+(45.5+d)*k,97*k,97*k)] fromView:nil];
 auto dev=scope.queue.device;
 if(!tube){
  NSString*src=@R"AM(
#include <metal_stdlib>
using namespace metal;
struct V{float4 p[[position]];float2 d;float len;float glow;};
vertex V xy(uint i[[vertex_id]],uint j[[instance_id]],device const float4 *a[[buffer(0)]],constant float &t[[buffer(1)]]){
 float4 l=a[j],r=a[j+1];float2 v=r.xy-l.xy;
 float len=length(v);float2 u=len>.00001?v/len:float2(1,0);
 float2 q=float2((i&1)?len+.039:-.039,(i&2)?.039:-.039);
 float2 p=l.xy+q.x*u+q.y*float2(-u.y,u.x);
 float age=max(0.f,t-r.z);
 float g=smoothstep(0.f,.005f,age)*(.85f*exp(-age*23.f)+.15f*exp(-age*11.f))*(1.f-smoothstep(.155f,.215f,age))*r.w*step(.0001f,dot(l.xy,l.xy)+dot(r.xy,r.xy));
 return {float4(p,0.,1.),q,len,g};
}
fragment float4 phosphor(V a[[stage_in]]){
 float2 z=a.d;z.x-=clamp(z.x,0.f,a.len);float d=dot(z,z);
 float power=.33*exp(-d*14900.f)+.009*exp(-d*2400.f);
 return float4(power*a.glow,0.,0.,0.);
}
struct Glass{float4 p[[position]];float2 uv;};
vertex Glass face(uint v[[vertex_id]]){
 float2 uv=float2(v&1,v>>1);
 return {float4(2*uv.x-1,1-2*uv.y,0,1),uv};
}
fragment float4 lens(Glass i[[stage_in]],texture2d<float> tube[[texture(0)]]){
 constexpr sampler readout(coord::normalized,address::clamp_to_edge,filter::linear,mip_filter::linear);
 float2 uv=i.uv,p=uv*2.-1.;
 float radius=length(p);
 if(radius>1.)return float4(0.);
 float energy=tube.sample(readout,uv,level(0.)).r;
 float bloom=tube.sample(readout,uv,level(2.3)).r;
 float haze=tube.sample(readout,uv,level(4.25)).r;
 float beam=energy*1.42/(1.+.30*bloom)+.105*bloom+.018*haze;
 float3 light=1.-exp(-float3(1.93,.65,.101)*beam);
 float3 halo=float3(.94,.28,.046)*(1.-exp(-.105*bloom-.035*haze));
 light+=(1.-light)*halo;
 float incidence=clamp(.53-.37*p.y-.24*p.x,0.,1.);
 float rim=exp(-abs(radius-.983)*132.)*incidence;
 float glass=powr(max(0.,1.-length((p+float2(.27,.91))*float2(.78,2.45))),2.);
 float spec=.145*rim+.078*glass+.038*incidence*exp(-abs(radius-.91)*21.);
 float edge=smoothstep(.73,1.,radius);
 float fade=1.-smoothstep(.974,1.,radius);
 light*=fade;
 float alpha=max(light.r,.47*edge+.05);
 return float4(light*(1.-.31*edge)+float3(.98,.91,.78)*spec,clamp(alpha+spec,0.,1.));
}
)AM";
  NSError*err=nil;auto lib=[dev newLibraryWithSource:src options:nil error:&err];
  if(!lib){NSLog(@"Ruby phase %@",err);return;}
  auto p=[MTLRenderPipelineDescriptor new];p.vertexFunction=[lib newFunctionWithName:@"xy"];p.fragmentFunction=[lib newFunctionWithName:@"phosphor"];
  auto c=p.colorAttachments[0];c.pixelFormat=MTLPixelFormatR16Float;c.blendingEnabled=YES;
  c.destinationAlphaBlendFactor=MTLBlendFactorOne;c.sourceRGBBlendFactor=MTLBlendFactorOne;c.destinationRGBBlendFactor=MTLBlendFactorOne;
  amberPS=[dev newRenderPipelineStateWithDescriptor:p error:&err];if(!amberPS){NSLog(@"Ruby phase %@",err);return;}
  p.vertexFunction=[lib newFunctionWithName:@"face"];p.fragmentFunction=[lib newFunctionWithName:@"lens"];
  c.pixelFormat=MTLPixelFormatBGRA8Unorm;c.blendingEnabled=NO;
  glassPS=[dev newRenderPipelineStateWithDescriptor:p error:&err];if(!glassPS){NSLog(@"Ruby glass %@",err);return;}
  tube=[[RubyGlass alloc]initWithFrame:rect device:dev];tube.paused=YES;tube.layer.opaque=NO;tube.clearColor=MTLClearColorMake(0,0,0,0);
 }
 if(tube.superview!=root){[tube removeFromSuperview];[root addSubview:tube positioned:NSWindowBelow relativeTo:side];}
 if(!NSEqualRects(tube.frame,rect))tube.frame=rect;tube.hidden=NO;
 if(!tubeWork)tubeWork=dispatch_queue_create("Ruby.Console.XY",dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL,QOS_CLASS_USER_INTERACTIVE,0));
 if(fresh||!tubeTimer){
  auto v=[dev newBufferWithBytes:pts.data() length:pts.size()*sizeof(pts[0]) options:MTLResourceStorageModeShared];
  dispatch_async(tubeWork,^{phaseData=v;});
 }
 if(tubeTimer)return;
 CAMetalLayer*surface=(CAMetalLayer*)tube.layer;surface.presentsWithTransaction=NO;
 auto queue=[dev newCommandQueue];auto ps=amberPS;double base=t0;
 double hz=std::min(120.,std::max(30.,double(win.screen.maximumFramesPerSecond)));
 auto td=[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatR16Float width:320 height:320 mipmapped:YES];
 td.storageMode=MTLStorageModePrivate;td.usage=MTLTextureUsageShaderRead|MTLTextureUsageRenderTarget;
 auto energy=[dev newTextureWithDescriptor:td];auto glass=glassPS;
 auto timer=dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,0,DISPATCH_TIMER_STRICT,tubeWork);
 tubeTimer=timer;dispatch_source_set_timer(timer,DISPATCH_TIME_NOW,NSEC_PER_SEC/hz,100000);
 __block int frames=0;auto shown=std::make_shared<std::atomic<int>>(0);double start=now;
 dispatch_source_set_event_handler(timer,^{@autoreleasepool{
  auto v=phaseData;if(v.length<32)return;
  auto draw=[surface nextDrawable];if(!draw)return;
  float tm=CACurrentMediaTime()-base-.047;
  auto pass=[MTLRenderPassDescriptor renderPassDescriptor];auto ca=pass.colorAttachments[0];
  ca.texture=energy;ca.loadAction=MTLLoadActionClear;ca.storeAction=MTLStoreActionStore;ca.clearColor=MTLClearColorMake(0,0,0,0);
  auto b=[queue commandBuffer];auto e=[b renderCommandEncoderWithDescriptor:pass];
  [e setRenderPipelineState:ps];[e setVertexBuffer:v offset:0 atIndex:0];[e setVertexBytes:&tm length:4 atIndex:1];
  [e drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:v.length/16-1];
  [e endEncoding];
  auto blit=[b blitCommandEncoder];[blit generateMipmapsForTexture:energy];[blit endEncoding];
  ca.texture=draw.texture;
  auto lens=[b renderCommandEncoderWithDescriptor:pass];
  [lens setRenderPipelineState:glass];[lens setFragmentTexture:energy atIndex:0];
  [lens drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4];[lens endEncoding];
  if(++frames<=480)[draw addPresentedHandler:^(id<MTLDrawable>d){if(d.presentedTime>0)(*shown)++;}];
  [b presentDrawable:draw];[b commit];
  if(frames==480){
   double duration=CACurrentMediaTime()-start;
   dispatch_after(dispatch_time(DISPATCH_TIME_NOW,120000000),dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
    [[NSString stringWithFormat:@"%.1fHz target, %d presented / %.3fs = %.2f fps",hz,shown->load(),duration,shown->load()/duration] writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:@"ruby-xy-rate.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
   });
  }
 }});
 dispatch_resume(timer);
}
