// Bench only. Recompile MSL literals off the host thread, publish on the UI timer.
#ifdef RUBY_LIVE
static dispatch_group_t liveGroup;
static bool liveBusy;
static id<MTLRenderPipelineState> readyPS[5];
static void liveTick(){
 auto dev=scope.queue.device;
 if(!dev)return;
 static double next=0;
 if(liveBusy){
  if(dispatch_group_wait(liveGroup,DISPATCH_TIME_NOW))return;
  liveBusy=false;
  if(readyPS[0]){
   railPS=readyPS[0];releaseStill();rowChanged=true;
   drawUntil=CACurrentMediaTime()+.24;
  }
  if(readyPS[1])scope.pipeline=readyPS[1];
  if(readyPS[2])vu.pipeline=readyPS[2];
  if(readyPS[3]&&readyPS[4]){stopTube();amberPS=readyPS[3];glassPS=readyPS[4];}
  for(auto &s:readyPS)s=nil;
 }
 if(CACurrentMediaTime()<next)return;
 next=CACurrentMediaTime()+.55;
 if(!liveGroup)liveGroup=dispatch_group_create();
 liveBusy=true;
 unsigned mask=(railPS?1:0)|(scope.pipeline?2:0)|(vu.pipeline?4:0)|(tube?8:0);
 dispatch_group_async(liveGroup,dispatch_get_global_queue(QOS_CLASS_UTILITY,0),^{
 @autoreleasepool{
  static NSString *seen[4];
  static NSDate *stamp[4];
  NSString *root=@RUBY_LIVE;
  NSArray *files=@[@"pull.h",@"plasma.mm",@"plasma.mm",@"amber.h"];
  NSArray *markers=@[@"pullShader=@R\"MTL(",@"shader=@R\"MSL(",@"dial=@R\"MSL(",@"src=@R\"AM("];
  NSArray *ends=@[@")MTL\"",@")MSL\"",@")MSL\"",@")AM\""];
  NSArray *verts=@[@"pulls",@"rubyVertex",@"face",@"xy",@"face"];
  NSArray *frags=@[@"finish",@"plasma",@"instrument",@"phosphor",@"lens"];
  for(int i=0;i<4;i++){
   if(!(mask&(1<<i)))continue;
   NSString *path=[root stringByAppendingPathComponent:files[i]];
   NSDate *date=[[[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil] fileModificationDate];
   if(!date||[date isEqual:stamp[i]])continue;
   NSString *str=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
   if(!str)continue;
   NSRange a=[str rangeOfString:markers[i]];
   if(a.location==NSNotFound)continue;
   NSString *tail=[str substringFromIndex:NSMaxRange(a)];
   NSRange b=[tail rangeOfString:ends[i]];
   if(b.location==NSNotFound)continue;
   NSString *src=[tail substringToIndex:b.location];
   stamp[i]=date;
   if([seen[i] isEqualToString:src])continue;
   seen[i]=src;
   NSError *err=nil;
   auto lib=[dev newLibraryWithSource:src options:nil error:&err];
   bool ok=lib!=nil;
   for(int j=i;ok&&j<=(i==3?4:i);j++){
    auto d=[MTLRenderPipelineDescriptor new];
    d.vertexFunction=[lib newFunctionWithName:verts[j]];
    d.fragmentFunction=[lib newFunctionWithName:frags[j]];
    if(!d.vertexFunction||!d.fragmentFunction){ok=false;break;}
    auto c=d.colorAttachments[0];c.pixelFormat=MTLPixelFormatBGRA8Unorm;
    if(j==3){
     c.pixelFormat=MTLPixelFormatR16Float;c.blendingEnabled=YES;
     c.destinationAlphaBlendFactor=c.sourceRGBBlendFactor=c.destinationRGBBlendFactor=MTLBlendFactorOne;
    }
    readyPS[j]=[dev newRenderPipelineStateWithDescriptor:d error:&err];
    ok=readyPS[j]!=nil;
   }
   NSString *status=[NSString stringWithFormat:@"%@ %@ %@ %@",date,frags[i],ok?@"compiled":@"rejected",err.localizedDescription?:@""];
   [status writeToFile:[root stringByAppendingPathComponent:[frags[i] stringByAppendingString:@".live.log"]] atomically:YES encoding:NSUTF8StringEncoding error:nil];
  }
 }
 });
}
#else
static void liveTick(){}
#endif
