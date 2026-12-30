#include "gearPhoto.h"
// Compact three-column browser. Keep typography native at the screen scale.
struct RubyCard{int id;NSString *title,*summary;};
static RubyCard cards[]={
{31,@"Ruby Input",@"Trim, filter and saturate a channel before the rest of the chain."},
{32,@"Ruby EQ",@"388 · 3 sweepable bands, ±15 dB\n560 · 10-band graphic, ±12 dB\nSØL · 4 bands, mid Q and bell/shelf"},
{33,@"Ruby 160",@"Control drum and bass peaks with a punchy VCA compressor."},
{34,@"Bus Input",@"Shape stereo width, low end and transformer drive."},
{35,@"Ruby 5500",@"Stepped stereo equalization for broad tonal moves."},
{36,@"Ruby 2500",@"Shape the attack and movement of a whole group."},
{37,@"Master Input",@"Valve drive, clipping and stereo phase monitoring."},
{38,@"Ruby G",@"Glue a mix together with stereo bus compression."},
{2,@"Decapitator",@"Blend five analog drive styles with the original signal."},
{3,@"Devil-Loc",@"Crush transients and bring up the room around a drum kit."},
{4,@"Devil-Loc Deluxe",@"Shape crushed ambience with darkness, release and mix."},
{14,@"Little Radiator",@"Add tube heat and grain to a thin source."},
{19,@"Radiator",@"Push a tube mixer stage and shape the bass and treble."},
{20,@"Sie-Q",@"Smooth high boosts and broad midrange shaping."},
{26,@"EQP-1A",@"Boost and attenuate the low end with a passive-style EQ."},
{5,@"EchoBoy",@"Tape, analog and digital echo with adjustable groove."},
{6,@"EchoBoy Jr",@"Set a repeat time, style and feedback in a few moves."},
{28,@"Galaxy",@"Tape echoes with feedback and spring reverb."},
{12,@"Little Plate",@"A compact plate reverb for vocals and percussion."},
{13,@"Little PrimalTap",@"Create grainy repeats and pitch jumps."},
{18,@"PrimalTap",@"Play with dual delays, time changes and frozen loops."},
{27,@"Pure Plate",@"Give a vocal or snare a smooth plate tail."},
{21,@"SpaceBlender",@"Build evolving clouds of ambience from short sounds."},
{22,@"SuperPlate",@"Choose a plate character and shape its decay."},
{25,@"Brigade",@"Add analog chorus or vibrato to keys and guitar."},
{8,@"FilterFreak 1",@"Sweep a resonant filter in sync with the track."},
{9,@"FilterFreak 2",@"Combine two animated filters for more complex movement."},
{16,@"PanMan",@"Inspired by Spanner and PanScan. Set how many hits it takes to move the sound across the stereo field."},
{17,@"PhaseMistress",@"Sweep phase notches from subtle to psychedelic."},
{24,@"Studio D",@"Widen a source with a restrained stereo chorus."},
{23,@"Tremolator",@"Pulse the level with vintage tremolo or rhythmic gating."},
{1,@"Crystallizer",@"Turn a phrase into reverse, pitch-shifted echoes."},
{10,@"Little AlterBoy",@"Shift pitch and formants independently on a single voice."},
{11,@"Little MicroShift",@"Add width with a small pitch and delay offset."},
{15,@"MicroShift",@"Thicken a source with detuning and stereo delay."},
{7,@"EffectRack",@"Build a chain inside Soundtoys Effect Rack."},
{99,@"Other Insert FX",@"Use conventional plug-in rows. Click to open, Shift-click to bypass."}};
// Use stable socket IDs. Channel-only and master-only cards stay separate.
struct ModuleFamily {NSString *title; int ids[10];};
static ModuleFamily families[]={
 {@"Inputs",{31,34,37}},
 {@"EQ",{32,35,26,20}},
 {@"Dynamics",{33,36,38,3,4}},
 {@"Saturation",{2,19,14}},
 {@"Delay",{5,6,28,18,13}},
 {@"Reverb",{12,27,22,21}},
 {@"Modulation",{25,24,8,9,16,17,23}},
 {@"Pitch",{1,10,15,11}},
 {@"Rack",{7}}
};
static constexpr int familyCount=sizeof(families)/sizeof(*families), familyY=34, familyPitch=23;
static constexpr int otherCard=sizeof(cards)/sizeof(*cards)-1;
static_assert(familyY+familyCount*familyPitch<=245);
static int groupNo,cardNo;
static int visibleCards[otherCard],cuts[familyCount+1];
static double fadeStart;
static bool illustrated;
static double styleStart;
static NSRect styleKeys(){return R(410,3,102,24);}
static NSImage* studioView(int id){
 static NSImage *cache[100];
 if(id<1||id>=100)return nil;
 if(!cache[id]){
  NSString*base=[NSString stringWithUTF8String:((const char*(*)())getAPI("GetResourcePath"))()];
  NSString*path=[base stringByAppendingPathComponent:[NSString stringWithFormat:@"Data/RubyLoFi/%d.png",id]];
  NSImage *im=[[NSImage alloc]initWithContentsOfFile:path];
  if(im.valid)cache[id]=im;
 }
 return cache[id];
}
static void chooseStyle(bool next){
 if(illustrated==next)return;
 illustrated=next;styleStart=CACurrentMediaTime();
 auto set=(void(*)(const char*,const char*,const char*,bool))getAPI("SetExtState");
 if(set)set("RubySide","illustrations",next?"1":"0",true);
}
static void indexFamilies(bool master){
 int n=0;
 for(int g=0;g<familyCount;g++){
  cuts[g]=n;
  for(int id:families[g].ids){
   if(!id)break;
   if(master?(id>=31&&id<=36):(id==37||id==38))continue;
   for(int i=0;i<otherCard;i++)if(cards[i].id==id){visibleCards[n++]=i;break;}
  }
 }
 cuts[familyCount]=n;
}
static int firstCard(){return cuts[groupNo];}
static int lastCard(){return cuts[groupNo+1];}
static RubyCard& currentCard(){return cards[cardNo==otherCard?otherCard:visibleCards[cardNo]];}
static void selectCard(int n){if(n!=cardNo){cardNo=n;fadeStart=CACurrentMediaTime();}}
@interface RubyBrowser:NSView
@end
static RubyBrowser *browser;
@implementation RubyBrowser
-(BOOL)isFlipped{return YES;}
-(void)drawRect:(NSRect)dirty{
 auto label=[](double x,double y,NSString *s,double sz,int c,bool heavy=true){
  [s drawAtPoint:NSMakePoint(x,y) withAttributes:@{NSForegroundColorAttributeName:C(c),NSFontAttributeName:[NSFont systemFontOfSize:sz weight:heavy?NSFontWeightSemibold:NSFontWeightRegular]}];
 };
 box(self.bounds,0x0e0f10,5);
 box(R(1,1,548,280),0x242526,4,0x484846);
 grad(R(2,2,546,27),0x1e1e1c,0x42413e,3);
 label(14,8,@"RUBY",11,0xe16a4c);label(57,8,@"MODULES",11,0xe9d7b9);
 box(R(410,5,102,20),0x10100f,3,0x544e46);
 for(int j=0;j<2;j++){
  bool on=j==int(illustrated);
  double x=412+50*j;
  grad(R(x,7,48,16),on?0x4d301a:0x575652,on?0x9a5b24:0x272829,2);
  line(x+2,7.5,x+46,7.5,on?0xd89548:0x73736b);
  box(R(x+5,13,4,4),on?0xffce73:0x22211f,2);
  if(on)box(R(x+6,14,2,2),0xfff1c5,1);
  txt(R(x+10,7,36,16),j?@"LO-FI":@"PHOTO",on?0xffe8b9:0xd1ccc1,9);
 }
 label(528,5,@"×",15,0xccc0ad);
 box(R(120,31,159,247),0x151617,2);
 for(int j=0;j<familyCount;j++){
  double y=familyY+j*familyPitch;
  if(j==groupNo)grad(R(6,y,110,familyPitch-1),0x42382e,0x584732,2);
  label(15,y+3,families[j].title,12,j==groupNo?0xffcf86:0xd9d5ca);
 }
 for(int j=firstCard();j<lastCard();j++){
  int y=35+(j-firstCard())*26;
  bool hi=j==cardNo;
  grad(R(124,y,151,24),hi?0x3e3125:0x242627,hi?0x5a4834:0x343536,2);
  label(132,y+5,cards[visibleCards[j]].title,11.5,hi?0xffdc9b:0xe7e3da);
  if(hi)box(R(262,y+10,4,4),0xffbd56,2);
 }
 line(11,244,109,244,0x484440,1);
 label(12,252,@"Other Insert FX",11.5,cardNo==otherCard?0xffc378:0xdeceb4);
 double k=std::clamp((CACurrentMediaTime()-fadeStart)/.19,0.,1.);
 CGContextRef g=NSGraphicsContext.currentContext.CGContext;
 CGContextSaveGState(g);CGContextSetAlpha(g,k*k*(3-2*k));
 auto &entry=currentCard();
 NSImage *original=gearPhoto(entry.id);
 double t=std::clamp((CACurrentMediaTime()-styleStart)/.22,0.,1.);
 double blend=illustrated?t:1.-t;
 NSImage *art=blend>0?studioView(entry.id):nil;
 if(!art)blend=0;
 box(R(291,40,246,129),0x111213,3,0x444240);
 auto paint=[&](NSImage*photo,double opacity){
  if(!photo||opacity<=0||photo.size.width<=0||photo.size.height<=0)return;
  double scale=std::min(238./photo.size.width,121./photo.size.height);
  double w=round(photo.size.width*scale),h=round(photo.size.height*scale);
  NSGraphicsContext.currentContext.imageInterpolation=NSImageInterpolationHigh;
  [photo drawInRect:R(round(414-w/2),round(104-h/2),w,h) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:opacity respectFlipped:YES hints:nil];
 };
 if(blend<1)paint(original,1.);
 NSGraphicsContext.currentContext.imageInterpolation=NSImageInterpolationNone;
 paint(art,blend*blend*(3.-2.*blend));
 NSGraphicsContext.currentContext.imageInterpolation=NSImageInterpolationHigh;
 NSString *caption=gearCaption(entry.id);
 if(illustrated&&art){
  NSString *name=[caption componentsSeparatedByString:@"   /   "].lastObject;
  if(entry.id==4||entry.id==12||entry.id==13||entry.id==14)name=@"Soundtoys";
  if(entry.id==32)name=@"388   /   560   /   SØL";
  caption=[@"LO-FI   /   " stringByAppendingString:name];
 }
 label(292,175,caption,10,0xb2a58e);
 label(292,194,entry.title,15,0xffc476);
 [entry.summary drawInRect:R(292,217,242,57) withAttributes:@{NSFontAttributeName:[NSFont systemFontOfSize:12],NSForegroundColorAttributeName:C(0xddd7cc)}];
 CGContextRestoreGState(g);
}
@end
static void dismissBrowser(int choice=-1){
 [browser removeFromSuperview];browser=nil;
 put("menuOpen",@"0");put("modulePick",@(choice).stringValue);
}
static int browserHover(NSPoint q){
 if(q.x>=6&&q.x<117&&q.y>=familyY&&q.y<familyY+familyPitch*familyCount){
  int j=(q.y-familyY)/familyPitch;
  if(j!=groupNo||cardNo==otherCard){groupNo=j;selectCard(firstCard());browser.needsDisplay=YES;}
  return -1;
 }
 if(q.x>=6&&q.x<117&&q.y>=246&&q.y<278){selectCard(otherCard);return otherCard;}
 if(q.x>=121&&q.x<279&&q.y>=35){
  int j=firstCard()+int((q.y-35)/26);
  if(j<lastCard()){selectCard(j);return j;}
 }
 return -1;
}
static NSPoint lastBrowserPoint;
static void browserTick(){
 NSString *request=readKey("moduleOpen");
 if(request.length&&side&&side.window){
  put("moduleOpen",@"");put("menuKey",@"");put("menuOpen",@"1");
  illustrated=readKey("illustrations").boolValue;styleStart=0;indexFamilies([request isEqual:@"master"]);groupNo=0;cardNo=firstCard();fadeStart=CACurrentMediaTime();
  lastBrowserPoint=side.window.mouseLocationOutsideOfEventStream;
  auto q=[side convertPoint:lastBrowserPoint fromView:nil];
  double x=q.x+14+550<side->edge?q.x+14:q.x-564;
  [browser removeFromSuperview];
  browser=[[RubyBrowser alloc]initWithFrame:R(round(std::max(1.,x)),round(std::clamp(q.y-58.,1.,std::max(1.,NSHeight(side.bounds)-283.))),550,282)];
  browser.wantsLayer=YES;browser.layer.shadowRadius=12;browser.layer.shadowOpacity=.8;
  [side addSubview:browser];
 }
 if(!browser)return;
 if(!NSApp.active||side.hidden){dismissBrowser();return;}
 auto point=side.window.mouseLocationOutsideOfEventStream;
 if(!NSEqualPoints(point,lastBrowserPoint)){
  lastBrowserPoint=point;browserHover([browser convertPoint:point fromView:nil]);
 }
 int key=readKey("menuKey").intValue;
 if(key){
  put("menuKey",@"");
  if(key==27||key==13){dismissBrowser(key==13?currentCard().id:-1);return;}
  if(key==40)selectCard(cardNo==otherCard?firstCard():cardNo+1>=lastCard()?otherCard:cardNo+1);
  if(key==38)selectCard(cardNo==otherCard?lastCard()-1:cardNo==firstCard()?otherCard:cardNo-1);
 }
 if(CACurrentMediaTime()-std::max(fadeStart,styleStart)<.27)browser.needsDisplay=YES;
}
static bool browserEvent(NSEvent *e){
 if(!browser)return false;
 if(e.window!=side.window){if(e.type==NSEventTypeLeftMouseDown)dismissBrowser();return false;}
 if(e.type==NSEventTypeKeyDown)return false;
 if(e.type==NSEventTypeRightMouseDown){dismissBrowser();return true;}
 if(e.type==NSEventTypeLeftMouseDown){
  auto q=[browser convertPoint:e.locationInWindow fromView:nil];
  if(!NSPointInRect(q,browser.bounds)||(q.x>513&&q.y<31)){dismissBrowser();return true;}
  if(NSPointInRect(q,styleKeys())){chooseStyle(q.x>=461);browser.needsDisplay=YES;return true;}
  int j=browserHover(q);if(j>=0)dismissBrowser(currentCard().id);
 }
 return true;
}
static bool rubySocketClick(NSEvent *e){
 NSPoint q=[side convertPoint:e.locationInWindow fromView:nil];
 if(q.x>=side->edge||!NSPointInRect(q,side.bounds))return false;
 auto pos=[e.window convertPointToScreen:e.locationInWindow];
 auto hit=(void*(*)(int,int,char*,int))getAPI("GetThingFromPoint");
 char desc[512]={},name[512]={};int f=-1;
 void *t=hit?hit(pos.x,pos.y,desc,sizeof(desc)):nullptr;
 if(!t||sscanf(desc,"mcp.fxembed %d",&f)!=1||!fxName(t,f,name,sizeof(name))||!strstr(name,"Ruby Socket"))return false;
 char b[128]={};int x,y,w,h;
 if(!info(t,"P_UI_RECT:mcp.mute",b,false)||sscanf(b,"%d %d %d %d",&x,&y,&w,&h)!=4||h<=0)return false;
 int n=t==masterTrack(nullptr)?0:int(getval(t,"IP_TRACKNUMBER"));
 int action=1;
 double lo=0,hi=0;if(param(t,f,0,&lo,&hi)>.5){
  double open=atof(ext("RubyPull",n?@(n).stringValue.UTF8String:"master"));
  double k=h/20.;
  double ry=164.+open-(pos.y-y)/k;
  double rx=((pos.x-x)/k-(n?39.:60.))/(n?68.:110.)+.5;
  if(ry<20.)action=3;
  else if(ry<122.)action=((e.modifierFlags&NSEventModifierFlagShift)?30:10)+int((ry-20.)/17.);
  else action=rx<.3?4:rx>.7?5:2;
 }
 put("socketClick",[NSString stringWithFormat:@"%d %d %d",n,f,action]);
 return true;
}
