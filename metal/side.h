#include <vector>
#include <algorithm>
namespace cabinet {
using CabRect=NSRect;
static CabRect R(double x,double y,double w,double h){return NSMakeRect(x,y,w,h);}
static NSColor*C(int v){return [NSColor colorWithSRGBRed:(v>>16)/255. green:(v>>8&255)/255. blue:(v&255)/255. alpha:1];}
static void box(CabRect r,int v,double d=0,int b=-1){auto p=[NSBezierPath bezierPathWithRoundedRect:r xRadius:d yRadius:d];[C(v) setFill];[p fill];if(b>=0){[C(b)setStroke];[p stroke];}}
static void grad(CabRect r,int a,int b,double d,double angle=90){auto g=[[NSGradient alloc]initWithStartingColor:C(a) endingColor:C(b)];[g drawInBezierPath:[NSBezierPath bezierPathWithRoundedRect:r xRadius:d yRadius:d] angle:angle];}
static void txt(CabRect r,NSString*s,int c,double f,bool bold=true){
 if(!s.length)return;
 NSFont *font=[NSFont systemFontOfSize:f weight:bold?NSFontWeightBold:NSFontWeightMedium];
 NSDictionary *a=@{NSFontAttributeName:font,NSForegroundColorAttributeName:C(c)};
 auto z=[s sizeWithAttributes:a];
 if(z.width>r.size.width&&f>8){txt(r,s,c,f-1,bold);return;}
 if(z.width>r.size.width&&s.length>1){
  NSUInteger len=s.length;
  do{len--;if(len&&CFStringIsSurrogateHighCharacter([s characterAtIndex:len-1]))len--;
   NSString*shorter=[[s substringToIndex:len]stringByAppendingString:@"…"];
   z=[shorter sizeWithAttributes:a];if(z.width<=r.size.width||!len){s=shorter;break;}
  }while(len);
 }
 [NSGraphicsContext saveGraphicsState];NSRectClip(r);
 [s drawAtPoint:NSMakePoint(round(NSMidX(r)-z.width/2),round(NSMidY(r)-z.height/2)) withAttributes:a];[NSGraphicsContext restoreGraphicsState];
}
static void line(double x,double y,double u,double v,int c,double w=1){auto p=[NSBezierPath bezierPath];p.lineWidth=w;[p moveToPoint:NSMakePoint(x,y)];[p lineToPoint:NSMakePoint(u,v)];[C(c)setStroke];[p stroke];}
static void knob(double x,double y,double d,double v,int c,int cap){
 for(int k=0;k<=10;k++){double a=(k*.15-.75)*M_PI;double m=d+3;line(x+sin(a)*m,y-cos(a)*m,x+sin(a)*(m+2),y-cos(a)*(m+2),k==5?c:0x898475);}
 box(R(x-d-1,y-d+1,2*d+2,2*d+2),0x0b0a09,d+1);
 grad(R(x-d,y-d,d*2,d*2),0x99988e,0x141416,d);
 d-=2;grad(R(x-d,y-d,d*2,d*2),cap,0x242529,d);
 double a=(v*1.5-.75)*M_PI;line(x+sin(a)*2,y-cos(a)*2,x+sin(a)*d,y-cos(a)*d,0xffeac2,2);
}
static void put(const char*k,NSString*v){auto f=(void(*)(const char*,const char*,const char*,bool))getAPI("SetExtState");if(f)f("RubySide",k,v.UTF8String,false);}
static NSString*readKey(const char*k){return [NSString stringWithUTF8String:ext("RubySide",k)]?:@"";}
enum Action{CabHandle,Grid,Select,Page,Open,FX,Level,Pan,Mute,Solo,Send,Mode,Patch,Jack,Toggle,Insert,Pick};
struct Hit{CabRect r;Action a;int j,n;double val;};
static int colors[]={0,0xeab66b,0x72cbbb,0xb6addc,0xc7be90,0xe7966d,0x8dcbea};
static int panels[]={0,0x373940,0x19332f,0x363047,0x39423c,0x442d24,0x243544};
static NSString *names[]={@"MIX",@"PURE PLATE",@"GALAXY",@"STUDIO D",@"BRIGADE",@"ECHOBOY",@"LITTLE PLATE"};
static NSString *shorts[]={@"MIX",@"PLATE",@"GALAXY",@"STUDIO D",@"BRIGADE",@"ECHOBOY",@"L.PLATE"};
static NSString *letter(int j){return [NSString stringWithFormat:@"%c",'A'+j-1];}
}
using namespace cabinet;
@interface RubySide:NSView {
@public
 std::vector<Hit> hits;
 std::vector<CabRect> strips; double slide,offset,last,edge,floorY;
 int focus;bool opened,down;
 Hit held;NSPoint origin,tip;bool patch,chooser;
 NSString *snapshot;
 NSArray *rows;
}
@end
static RubySide *side;
@implementation RubySide
-(BOOL)isFlipped{return YES;}
-(BOOL)isOpaque{return NO;}
-(BOOL)acceptsFirstMouse:(NSEvent*)e{return YES;}
-(NSView*)hitTest:(NSPoint)p{
 if(self.hidden)return nil;
 auto q=[self convertPoint:p fromView:self.superview];
 if(!NSPointInRect(q,self.bounds))return nil;
 if(q.x>=edge)return self;
 if(focus)for(auto r:strips)if(NSPointInRect(q,r)||(!NSIsEmptyRect(r)&&NSPointInRect(q,R(NSMidX(r)-60,NSMaxY(r)-20,80,20))))return self;
 return nil;
}
-(void)selectBus:(int)j{
 focus=j;put("focus",@(j).stringValue);self.needsDisplay=YES;
}
-(void)performHit:(Hit)h value:(double)v end:(bool)end{
 static const char *ops[]={"","grid","","page","open","fx","level","pan","mute","solo","send","fx","patch"};
 auto s=readKey("commands");
 if(s.length<16000)put("commands",[s stringByAppendingFormat:@"%s %d %d %.7f;",end?"end":ops[h.a],h.j,h.n,std::clamp(v,0.,1.)]);
}
-(void)mouseDown:(NSEvent*)e{
 origin=[self convertPoint:e.locationInWindow fromView:nil];down=false;
 for(auto i=hits.rbegin();i!=hits.rend();++i)if(NSPointInRect(origin,i->r)){
  held=*i;auto h=held;
  if(h.a==Pick)put("commands",[readKey("commands") stringByAppendingFormat:@"pick %d 0 0;",h.j]);
  else if(h.a==Grid){opened=!opened;self.needsDisplay=YES;}
  else if(h.a==Page){int b=readKey("bank").intValue;put("bank",@(std::clamp(b+(h.n?1:-1),0,std::max(0,int(rows.count+3)/4-1))).stringValue);self.needsDisplay=YES;}
  else if(h.a==Insert||h.a==Jack||h.a==Patch){put("commands",[readKey("commands") stringByAppendingFormat:@"%s %d 0 0;",h.a==Insert?"more":h.a==Jack?"chain":"route",h.j]);}
  else if(h.a==Toggle){h.a=FX;[self performHit:h value:h.val>.5?0:1 end:false];[self performHit:h value:0 end:true];}
  else if(h.a==Select)[self selectBus:focus==h.j?0:h.j];
  else if(h.a==Mode){[self performHit:h value:((int(round(h.val*15))^(1<<int((origin.x-h.r.origin.x)/h.r.size.width*4)))/15.) end:false];[self performHit:h value:0 end:true];}
  else if(h.a==FX||h.a==Level||h.a==Pan||h.a==Send){down=true;if(e.clickCount==2){[self performHit:h value:h.a==Pan?.5:h.a==FX?h.val:60./66 end:false];[self mouseUp:e];}}
  else [self performHit:h value:0 end:false];
  break;
 }
}
-(void)mouseDragged:(NSEvent*)e{
 if(!down)return;
 auto p=[self convertPoint:e.locationInWindow fromView:nil];double d=held.a==Level?std::max(40.,held.r.size.height-42):130;
 [self performHit:held value:held.val+(origin.y-p.y)/d*((e.modifierFlags&NSEventModifierFlagShift)?.15:1) end:false];
}
-(void)mouseUp:(NSEvent*)e{if(down&&held.a==FX)[self performHit:held value:0 end:true];down=false;}
-(void)scrollWheel:(NSEvent*)e{
 auto q=[self convertPoint:e.locationInWindow fromView:nil];double delta=e.scrollingDeltaY*(e.hasPreciseScrollingDeltas?1:11);
 for(auto i=hits.rbegin();i!=hits.rend();++i)if(NSPointInRect(q,i->r)&&(i->a==Send||i->a==Level||i->a==Pan||i->a==FX)){
  [self performHit:*i value:i->val+delta/(i->a==FX?1100.:726.) end:false];if(i->a==FX)[self performHit:*i value:0 end:true];return;
 }
  if(!chooser&&q.x>edge&&q.y<floorY){offset=std::clamp(offset-delta,0.,std::max(0.,618-floorY));self.needsDisplay=YES;}
}
-(void)drawRect:(NSRect)dirty{
 hits.clear();double X=edge,H=NSHeight(self.bounds);
 auto hit=[&](CabRect r,Action a,int j=0,int n=0,double v=0){hits.push_back({r,a,j,n,v});};
 const int cream=0xf1dfbf,gold=0xf4b465;
 grad(R(X,0,22,H),0x37383a,0x131517,0,0);
 line(X,0,X,H,0x080909,2);
 auto handle=R(X,0,22,H);hit(handle,Grid);
 txt(R(X,H/2-25,22,20),@"FX",gold,11);
 txt(R(X,H/2,22,20),opened?@"›":@"‹",cream,18);
 if(slide<=0)return;
 X+=22;
 box(R(X,0,400,H),0x111213);
 grad(R(X,0,400,35),0x343536,0x1e1f20,0);
 txt(R(X+8,3,112,28),@"FX RETURNS",cream,13);
 int bank=readKey("bank").intValue;
 int pages=std::max(1,int(rows.count+3)/4);
 bank=std::clamp(bank,0,pages-1);
 for(int i=0;i<2;i++){
  auto b=R(X+134+i*75,5,27,24);
  txt(b,i?@"›":@"‹",gold,19);hit(b,Page,0,i);
 }
 txt(R(X+161,5,48,24),[NSString stringWithFormat:@"%d / %d",bank+1,pages],cream,11);
 auto add=R(X+258,5,132,24);grad(add,0x514e47,0x2e2c2a,2);txt(add,@"+   ADD RETURN",gold,11);hit(add,Insert);
 for(int i=0;i<4;i++){
  int j=bank*4+i+1;if(j>rows.count)break;
  NSArray*a=rows[j-1];if(a.count<13)continue;
  double x=X+i*100,y=H-78,h=y-230,v=[a[0]doubleValue],pan=[a[2]doubleValue];
  int accent=colors[i+1];
  box(R(x+1,36,98,H-38),0x232526,2);
  box(R(x+3,38,94,2),accent);
  txt(R(x+4,43,92,19),[NSString stringWithFormat:@"RETURN  %02d",j],accent,10);
  box(R(x+5,65,90,88),0x141516,2,0x080909);
  for(int k=0;k<4;k++){
   auto row=R(x+6,66+21*k,88,21);
   if([a[9+k]length]){txt(row,a[9+k],cream,11,false);hit(row,Open,j,k);}
   else if(k==0||[a[8+k]length]){txt(row,@"+",0xab9c87,14);hit(row,Pick,j);}
   line(x+8,NSMaxY(row),x+92,NSMaxY(row),0x272929);
  }
  for(int k=0;k<2;k++){
   auto r=R(x+6+k*45,161,43,22);bool on=[a[3+k]intValue];
   grad(r,on?(k?0xffdf74:0xff7960):0x515151,on?(k?0xe39725:0xbe2520):0x222324,2);
   txt(r,k?@"S":@"M",on?0x211910:cream,12);hit(r,k?Solo:Mute,j);
  }
  grad(R(x+2,189,96,H-239),0x3a3530,0x252423,0);
  box(R(x+7,197,46,19),0x141312,1);
  txt(R(x+7,197,46,19),fabs(pan-.5)<.005?@"center":[NSString stringWithFormat:@"%.0f%%%@",fabs(pan-.5)*200,pan<.5?@"L":@"R"],cream,10,false);
  knob(x+73,206,11,pan,cream,cream);hit(R(x+55,188,39,36),Pan,j,0,pan);
  box(R(x+8,228,43,h+4),0x12100f,2,0x080909);
  for(int l=0;l<2;l++)for(int s=0;s<int(h/4);s++){
    double u=s*4/h;bool on=u<[a[6+l]doubleValue];
    box(R(x+13+l*27,y-3-4*s,6,3),on?(u>.91?0xff5223:0xff922f):0x2a1c17);
    if(on)box(R(x+14+l*27,y-2-4*s,4,1),0xffde91);
  }
  for(int k=0;k<=4;k++)txt(R(x+18,224+k*(h-12)/4,23,16),@[@"6",@"18",@"30",@"42",@"54"][k],0xcbb89a,9);
  box(R(x+70,230,6,h),0x110f0e,3);
  double travel=h-30,fy=245+(1-v)*travel;
  line(x+56,245+travel/11,x+90,245+travel/11,cream);
  box(R(x+62,fy-14,22,34),0x121110,3);
  grad(R(x+63,fy-15,20,30),0xe1c9a1,0xffebc7,2);
  for(int z=-2;z<=2;z++)line(x+65,fy+z*5,x+81,fy+z*5,z?0xb29773:0x211a14,z?1:2);
  hit(R(x+54,224,40,h+12),Level,j,0,v);
  box(R(x+4,y+7,92,20),0x121212);
  txt(R(x+4,y+7,92,20),[a[1]stringByAppendingString:@" dB"],gold,12,false);
  auto ch=R(x+4,H-48,34,20),src=R(x+39,H-48,57,20);
  txt(ch,@"FX",gold,11);hit(ch,Jack,j);txt(src,[NSString stringWithFormat:@"+ IN  %@",a[8]],cream,10);hit(src,Patch,j);
  txt(R(x+4,H-26,92,22),a[5],accent,12);
 }
}
@end
static void sideTick(){
 if(!scope||!scope.view.window||scope.view.hidden||![readKey("ready")boolValue]){side.hidden=YES;return;}
 NSWindow *win=scope.view.window;NSView *root=win.contentView;
 if(!side){side=[RubySide new];side->opened=false;side->slide=0;}
 if(side.superview!=root){[side removeFromSuperview];[root addSubview:side positioned:NSWindowAbove relativeTo:nil];}
 char b0[128]={};int mx,my,mw,mh;
 auto m=masterTrack(nullptr);
 if(!m||!info(m,"P_UI_RECT:mcp.mute",b0,false)||sscanf(b0,"%d %d %d %d",&mx,&my,&mw,&mh)!=4)return;
 double height=getval(m,"I_MCPH")-9;
 NSRect f=[root convertRect:[win convertRectFromScreen:R(win.frame.origin.x,my-325,NSWidth(root.bounds),height)] fromView:nil];
 if(!NSEqualRects(f,side.frame)){side.frame=f;side.needsDisplay=YES;}
 side.hidden=NO;
 double now=CACurrentMediaTime(),dt=std::min(.055,now-side->last);side->last=now;
 double s=std::clamp(side->slide+dt*(side->opened?4.:-4.),0.,1.);
 double x=NSWidth(f)-22-400*s*s*(3-2*s);
 if(side->edge!=x){side->edge=x;side.needsDisplay=YES;}
 side->slide=s;side->floorY=height-114;
 NSString*data=readKey("returns");
 if(![data isEqual:side->snapshot]){
  NSMutableArray*a=[NSMutableArray array];
  for(NSString*row in [data componentsSeparatedByString:@";"])[a addObject:[row componentsSeparatedByString:@"|"]];
  side->rows=a;side->snapshot=data;
  if(s>0)side.needsDisplay=YES;
 }
}
