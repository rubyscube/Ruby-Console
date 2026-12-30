// Capture only the local SWELL insert view. No desktop capture or audio hooks.
@interface RubyPageCover : NSView
@end
@implementation RubyPageCover
-(NSView*)hitTest:(NSPoint)p{return nil;}
@end
static CALayer* captureFace(NSView*v,NSRect r){
 NSBitmapImageRep *b=[v bitmapImageRepForCachingDisplayInRect:r];if(!b)return nil;
 [v cacheDisplayInRect:r toBitmapImageRep:b];
 CALayer*l=CALayer.layer;l.contents=(__bridge id)b.CGImage;l.frame=NSMakeRect(0,0,r.size.width,r.size.height);return l;
}
static RubyPageCover*pageCover;
static void clearPage(){[pageCover removeFromSuperview];pageCover=nil;}
static void pageTick(){
 static int shown=-1,pending=-1;
 static void*owner;
 static double updated,settle,until,when;
 static CALayer*face;
 double now=CACurrentMediaTime();
 if(now-when<.008)return;
 when=now;
 NSWindow*win=side.window;
 if(!win||side.hidden||!NSApp.isActive||browser||insertBox||NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion){clearPage();return;}
 auto loc=win.mouseLocationOutsideOfEventStream;
 auto hit=(void*(*)(int,int,char*,int))getAPI("GetThingFromPoint");
 NSPoint p=[win convertPointToScreen:loc];char desc[512]={},buf[256]={};int a,x,y,w,h;
 void*t=hit?hit(p.x,p.y,desc,sizeof desc):nullptr;
 if(!t||strncmp(desc,"mcp.fx",6)||!info(t,"P_UI_RECT:mcp.mute",buf,false)||sscanf(buf,"%d %d %d %d",&x,&y,&w,&h)!=4||h<10){
  if(now>=until)clearPage();
  return;
 }
 int n=t==masterTrack(nullptr)?0:int(getval(t,"IP_TRACKNUMBER"));
 double d=atof(ext("RubyPull",n?@(n).stringValue.UTF8String:"master")),k=h/20.;
 NSRect screen=NSMakeRect(x+5*k,y+(21+d)*k,(n?68:110)*k,140*k);
 NSView*root=win.contentView;
 NSRect frame=[root convertRect:[win convertRectFromScreen:screen] fromView:nil];
 if(pageCover&&(owner!=t||pageCover.window!=win||!NSEqualRects(pageCover.frame,frame)))clearPage();
 if(pageCover&&now<until)return;
 // Only accept a complete page. A native title may temporarily displace its neighbour.
 if(hit(x+32*k,y+(164+d)*k,desc,sizeof desc)!=t||sscanf(desc,"mcp.fxembed %d",&a)!=1){
  pending=-1;if(now-updated>.8)clearPage();return;
 }
 if(pageCover&&a!=shown){
  if(pending!=a){pending=a;settle=now+.035;return;}
  if(now<settle)return;
 }else{pending=-1;if(pageCover&&now-updated<.025)return;}
 NSView*v=[root hitTest:[root.superview convertPoint:loc fromView:nil]];
 if(!v){clearPage();return;}
 NSRect rect=[v convertRect:frame fromView:root];
 while(v.superview&&!NSContainsRect(v.bounds,rect)){v=v.superview;rect=[v convertRect:frame fromView:root];}
 if(!NSContainsRect(v.bounds,rect)||v==root){clearPage();return;}
 CALayer*fresh=captureFace(v,rect);
 if(!fresh){clearPage();return;}
 [CATransaction begin];[CATransaction setDisableActions:YES];
 if(!pageCover){
  pageCover=[[RubyPageCover alloc]initWithFrame:frame];
  pageCover.wantsLayer=YES;pageCover.layer.masksToBounds=YES;
  pageCover.layer.backgroundColor=[NSColor colorWithWhite:.12 alpha:1].CGColor;
  [root addSubview:pageCover];shown=a;owner=t;
 }
 CALayer*clip=pageCover.layer;
 clip.sublayers=nil;
 if(a==shown){[clip addSublayer:fresh];}
 else{
  // One transform keeps the seam pixel-locked. Both faces are opaque throughout.
  CGFloat dy=(a>shown?-1:1)*rect.size.height*(clip.geometryFlipped?-1:1);
  CALayer*strip=CALayer.layer;strip.frame=clip.bounds;
  [face removeFromSuperlayer];face.frame=clip.bounds;fresh.frame=CGRectOffset(clip.bounds,0,-dy);
  [strip addSublayer:face];[strip addSublayer:fresh];[clip addSublayer:strip];
  strip.transform=CATransform3DMakeTranslation(0,dy,0);
  CABasicAnimation*move=[CABasicAnimation animationWithKeyPath:@"transform.translation.y"];
  move.fromValue=@0;move.toValue=@(dy);move.duration=.39;
  move.timingFunction=[CAMediaTimingFunction functionWithControlPoints:.32 :.04 :.18 :1];
  [strip addAnimation:move forKey:@"page"];until=now+.41;
 }
 [CATransaction commit];face=fresh;shown=a;pending=-1;updated=now;
}
