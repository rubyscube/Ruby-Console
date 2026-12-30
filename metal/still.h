#import <ScreenCaptureKit/ScreenCaptureKit.h>
@interface RubyRowStill : NSView
@end
@implementation RubyRowStill
-(NSView*)hitTest:(NSPoint)p{return nil;}
-(BOOL)isOpaque{return YES;}
@end
static RubyRowStill *idlePanel;
static bool rowChanged=false;
static NSRect idleRect;
static double idleAfter;
static unsigned idleEpoch;
static bool pendingStill;
static size_t idleKey;
static void releaseStill(){
 if(idlePanel){[idlePanel removeFromSuperview];idlePanel=nil;rowChanged=true;}
 if(pendingStill){idleEpoch++;pendingStill=false;}
 idleAfter=CACurrentMediaTime()+.20;
}
static void steadyRow(NSWindow *window,NSRect rect,bool stable,size_t key){
 if(@available(macOS 14.4,*)){
  if(!stable||!window.visible||window.miniaturized||!NSContainsRect(window.frame,rect)||NSPointInRect(NSEvent.mouseLocation,NSInsetRect(rect,-2,-2))||!NSEqualRects(rect,idleRect)||key!=idleKey){
   idleRect=rect;idleKey=key;releaseStill();return;
  }
  if(pendingStill||idlePanel||CACurrentMediaTime()<idleAfter)return;
  unsigned ticket=++idleEpoch;pendingStill=true;
  NSInteger wid=window.windowNumber;
  CGFloat k=window.backingScaleFactor;
  NSRect src=NSMakeRect(rect.origin.x-window.frame.origin.x,NSMaxY(window.frame)-NSMaxY(rect),rect.size.width,rect.size.height);
  idleAfter=CACurrentMediaTime()+5.;
  [SCShareableContent getCurrentProcessShareableContentWithCompletionHandler:^(SCShareableContent *c,NSError *err){
   SCWindow *match=nil;for(SCWindow *v in c.windows)if(v.windowID==wid){match=v;break;}
   if(!match){dispatch_async(dispatch_get_main_queue(),^{if(ticket==idleEpoch)pendingStill=false;});return;}
   SCContentFilter *filter=[[SCContentFilter alloc]initWithDesktopIndependentWindow:match];
   SCStreamConfiguration *conf=[SCStreamConfiguration new];conf.ignoreShadowsSingleWindow=YES;conf.showsCursor=NO;conf.sourceRect=src;
   conf.width=round(src.size.width*k);conf.height=round(src.size.height*k);
   [SCScreenshotManager captureImageWithFilter:filter configuration:conf completionHandler:^(CGImageRef image,NSError *error){
    if(image)CGImageRetain(image);
    dispatch_async(dispatch_get_main_queue(),^{
     if(ticket==idleEpoch){
      pendingStill=false;
      if(image&&window.visible&&!window.miniaturized&&!NSPointInRect(NSEvent.mouseLocation,rect)){
       NSView *root=window.contentView;
       NSRect local=[root convertRect:[window convertRectFromScreen:rect] fromView:nil];
       local=[root backingAlignedRect:local options:NSAlignAllEdgesNearest];
       [CATransaction begin];[CATransaction setDisableActions:YES];
       idlePanel=[[RubyRowStill alloc]initWithFrame:local];
       CALayer *face=[CALayer layer];
       face.opaque=YES;face.contentsScale=k;face.contentsGravity=kCAGravityResize;
       face.magnificationFilter=kCAFilterNearest;face.minificationFilter=kCAFilterNearest;
       face.contents=(__bridge id)image;
       idlePanel.layer=face;idlePanel.wantsLayer=YES;
       [root addSubview:idlePanel positioned:NSWindowAbove relativeTo:nil];
       rowChanged=true;
       [CATransaction commit];
      }
     }
     if(image)CGImageRelease(image);
    });
   }];
  }];
 }
}
