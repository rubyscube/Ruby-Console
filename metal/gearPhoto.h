static NSString* gearCaption(int item){
 switch(item){
case 1: return @"HARDWARE   /   Eventide H3000";
case 2: return @"PLUG-IN   /   Soundtoys";
case 3: return @"HARDWARE   /   Shure Level-Loc";
case 4: return @"HARDWARE   /   Shure Level-Loc";
case 5: return @"PLUG-IN   /   Soundtoys";
case 6: return @"PLUG-IN   /   Soundtoys";
case 7: return @"PLUG-IN   /   Soundtoys";
case 8: return @"PLUG-IN   /   Soundtoys";
case 9: return @"PLUG-IN   /   Soundtoys";
case 10: return @"PLUG-IN   /   Soundtoys";
case 11: return @"PLUG-IN   /   Soundtoys";
case 12: return @"HARDWARE   /   EMT 140";
case 13: return @"HARDWARE   /   Lexicon Prime Time";
case 14: return @"HARDWARE   /   Altec 1566A";
case 15: return @"PLUG-IN   /   Soundtoys";
case 16: return @"HARDWARE   /   ADR PanScan";
case 17: return @"PLUG-IN   /   Soundtoys";
case 18: return @"HARDWARE   /   Lexicon Prime Time";
case 19: return @"HARDWARE   /   Altec 1567A";
case 20: return @"HARDWARE   /   Siemens W295b";
case 21: return @"PLUG-IN   /   Soundtoys";
case 22: return @"PLUG-IN   /   Soundtoys";
case 23: return @"PLUG-IN   /   Soundtoys";
case 24: return @"HARDWARE   /   Roland Dimension D";
case 25: return @"HARDWARE   /   Boss CE-1";
case 26: return @"HARDWARE   /   Pultec EQP-1A";
case 27: return @"PLUG-IN   /   Universal Audio";
case 28: return @"HARDWARE   /   Roland RE-201";
case 31: return @"RUBY   /   MODULE";
case 32: return @"Tascam 388   /   API 560   /   SSL E-Series";
case 33: return @"HARDWARE   /   dbx 160 VU";
case 34: return @"RUBY   /   MODULE";
case 35: return @"HARDWARE   /   API 5500";
case 36: return @"HARDWARE   /   API 2500";
case 37: return @"RUBY   /   MODULE";
case 38: return @"HARDWARE   /   SSL FX G384";
case 99: return @"RUBY   /   MODULE";
 default:return @"";
 }
}
static NSImage* gearPhoto(int item){
 static NSImage* photos[100];
 if(item<1||item>=100)return nil;
 if(!photos[item]){
  NSString*base=[NSString stringWithUTF8String:((const char*(*)())getAPI("GetResourcePath"))()];
  NSString*path=[base stringByAppendingPathComponent:[NSString stringWithFormat:@"Data/RubyGear/%d.png",item]];
  photos[item]=[[NSImage alloc]initWithContentsOfFile:path];
 }
 return photos[item];
}
