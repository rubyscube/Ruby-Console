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
 [enc setVertexBytes:sz length:sizeof(sz) atIndex:1];[enc setFragmentTexture:words atIndex:0];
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
