#import <AppKit/AppKit.h>
#include <cmath>
#include <algorithm>
#include <cstring>
using namespace std;
using I=int;
const I K=0x0d0b18,B=0x1b192a,P=0x302c40,E=0x52485a,H=0xa99792,W=0xffedc2,F=0xfff8df,A=0xffbc49,O=0xff7328,R=0xef3741,L=0x98ed52,T=0x43e4c7,U=0x439cef,V=0xaa6bff,M=0xff5999,G=0x206061,N=0x1d3d70,S=0xadc3cc,D=0x594454;
I pix[80][160];
void p(int x,int y,I c){if(x>=0&&x<160&&y>=0&&y<80)pix[y][x]=c;}
void box(int x,int y,int w,int h,I c){for(int j=0;j<h;j++)for(int i=0;i<w;i++)p(x+i,y+j,c);}
I tone(I c,double v){int t=0;for(int i:{0,8,16})t|=min(255,int(((c>>i)&255)*v))<<i;return t;}
void line(int x,int y,int a,int b,I c){int n=max(1,max(abs(a-x),abs(b-y)));for(int j=0;j<=n;j++)p(x+round((a-x)*j/double(n)),y+round((b-y)*j/double(n)),c);}
void text(int x,int y,const char*s,I c=W,int size=1,bool center=true){
const char*alpha="ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-+/ ";
const char*f[]={"25755","65656","34443","65556","74647","74644","34553","55755","72227","11152","55655","44447","57755","57775","25552","65644","25573","65655","34216","72222","55557","55552","55775","55255","55222","71247","75557","26227","71247","71217","55711","74617","34757","71122","75757","75716","00002","00700","02720","11244","00000"};
if(center)x-=(strlen(s)*4-1)*size/2;
for(;*s;s++,x+=4*size){auto pos=strchr(alpha,*s);if(!pos)continue;for(int j=0;j<5;j++)for(int i=0;i<3;i++)if((f[pos-alpha][j]-48)&(4>>i))box(x+i*size,y+j*size,size,size,c);}
}
void plate(int x,int y,int w,int h,I c){
 box(x-1,y,w+2,h+2,K);box(x,y-1,w,h+1,K);
 box(x,y,w,h,c);box(x,y,w,1,tone(c,1.7));box(x,y+1,1,h-2,tone(c,1.3));box(x,y+h-2,w,2,tone(c,.54));
}
void screw(int x,int y){box(x-1,y-1,3,3,K);p(x-1,y-1,H);p(x,y,S);p(x+1,y+1,H);}
void panel(int w,int h,I c,bool wood=false){
 int x=80-w/2,y=40-h/2;
 box(x-1,y+4,w+3,h,K);plate(x,y,w,h,c);
 if(wood)for(int a:{x-4,x+w}){plate(a,y-1,5,h+2,0x854131);box(a+1,y,1,h-1,0xc66a36);box(a+3,y+5,1,h/2,0x502331);}
 for(int a:{x+3,x+w-4})for(int b:{y+3,y+h-5})screw(a,b);
}
void led(int x,int y,I c=R){box(x-2,y-2,5,5,tone(c,.36));box(x-1,y-1,3,3,c);p(x-1,y-1,F);p(x,y,W);}
void key(int x,int y,I c,int w=6,int h=5){box(x-1,y-1,w+2,h+3,K);box(x,y,w,h,c);box(x,y,w,1,tone(c,1.5));box(x,y+h-1,w,1,tone(c,.56));}
void circle(int x,int y,int r,I c){for(int j=-r;j<=r;j++)for(int i=-r;i<=r;i++)if(j*j+i*i<=r*r+r/2)p(x+i,y+j,c);}
void knob(int x,int y,int r=5,I c=E,int tilt=0,bool ticks=true){
 if(ticks&&r>=4)for(int i=-4;i<=4;i++){double a=i*.59;p(x+round((r+3)*sin(a)),y-round((r+3)*cos(a)),H);}
 circle(x+1,y+2,r+1,K);circle(x,y,r+1,K);circle(x,y,r,tone(c,.48));
 circle(x,y-1,r-1,tone(c,1.55));circle(x,y,r-1,c);
 if(r>=5){box(x-r+2,y-r+2,2,1,tone(c,2));p(x-r+1,y-1,tone(c,1.8));}
 double a=tilt*.55;line(x,y,x+round((r-1)*sin(a)),y-round((r-1)*cos(a)),(c==W||c==S||c==A)?K:F);
}
void vu(int x,int y,int w,int h,bool black=false){
 plate(x-2,y-2,w+4,h+4,K);box(x,y,w,h,black?B:0xe5933d);box(x+1,y+1,w-2,h-3,black?P:0xffdf88);
 for(int j=0;j<13;j++){int z=x+2+j*(w-5)/12;int t=y+2+(j-6)*(j-6)/14;box(z,t,1,j%3?2:3,j>=10?R:black?W:K);}
 line(x+w/2,y+h-1,x+w*2/3,y+2,black?F:R);
 if(h>=18)text(x+w/2-3,y+h-8,"VU",black?W:D);
 box(x+w/2-2,y+h-2,5,2,K);box(x+1,y+1,w/3,1,black?E:F);
}
void screen(int x,int y,int w,const char*s,I c){plate(x,y,w,9,K);text(x+w/2,y+2,s,c);}
void bank(int x,int y,int n,int step,int r,I c){for(int i=0;i<n;i++)knob(x+i*step,y,r,c,(i*5+1)%7-3);}
void wave(int x,int y,int w,int h,I c,int kind=0){
 plate(x,y,w,h,K);
 for(int i=1;i<w-1;i++){double a=6.283*i/w;
 if(i%6==0)box(x+i,y+1,1,h-2,P);
 int k=(h-4)*(.23+.19*cos(a*3))*abs(sin(19*a));
 if(kind==1)box(x+i,y+h/2-k,1,1+k*2,i<w/2?M:T);
 else if(kind==2)box(x+i,y+h-3-k,1,1+k,c);
 else {int b=y+h/2+round(sin(a*2)*(h-5)*.37);p(x+i,b,c);p(x+i,b+1,tone(c,.46));}}
}
void fader(int x,int y,int w,I c){box(x,y,w,3,K);box(x,y+3,w,1,E);key(x+w/2-2,y-1,c,5,4);}
void title(const char*s,I c=A){text(80,17,s,c);box(17,19,58-2*strlen(s),1,E);box(85+2*strlen(s),19,58-2*strlen(s),1,E);}
void front(int id){
 for(int j=0;j<80;j++)for(int i=0;i<160;i++){
 int v=(i-50)*(i-50)/6+(j-20)*(j-20)+((i+j)%2)*110;
 p(i,j,v<310?0x553040:v<610?0x412639:v<1200?0x332137:v<2300?0x251c32:0x191529);}
 switch(id){
 case 31:case 34:{
 panel(48,72,B);key(60,8,E,18,8);key(81,8,E,18,8);text(69,9,"FLIP");text(90,9,"CLIP");
 if(id==31){const char*names[]={"GAIN","HP-LP","TAPE"};for(int i=0;i<3;i++){int y=25+18*i;text(69,y-2,names[i],A);knob(90,y,6,R,i==2?-3:i);}}
 else{const char*names[]={"TRIM","HPF","WIDTH","MONO","DRIVE"};for(int i=0;i<5;i++){int y=21+10*i;text(69,y,names[i],i==4?O:T);plate(82,y,16,6,E);for(int k=0;k<7;k++)box(83+k*2,y+1,1,4,i==4?A:S);}}break;}
 case 32:{
 for(int j=0;j<3;j++){int x=15+j*45;plate(x,5,40,69,j==1?N:B);text(x+20,8,j==0?"RUBY 388":j==1?"560":"SOL",j==0?O:W);}
 for(int i=0;i<3;i++){int y=24+i*19;text(25,y-2,i==0?"6K":i==1?"1.5K":"220",A);knob(44,y,6,O,0);}
 for(int i=0;i<10;i++){int y=16+5*i;fader(72,y,24,i==5?R:F);box(64,y+1,5,1,S);}
 key(65,66,W,6,4);led(91,68,L);
 for(int i=0;i<4;i++){int y=21+i*14;int c=i==0?R:i==1?L:i==2?U:E;knob(113,y,5,c,0,false);knob(136,y,5,c,i-2,false);box(122,y-1,6,2,W);}break;}
 case 33:panel(136,56,P,true);text(45,18,"DBX 160",W,2);vu(93,23,47,29);bank(29,42,3,23,8,S);text(29,55,"THR");text(52,55,"RATIO");text(75,55,"OUT");led(84,22);break;
 case 35:panel(148,32,N);for(int i=0;i<8;i++){int x=17+i*15;knob(x,41,5,U,i%3-1);box(x-4,28,9,1,S);p(x,50,W);}text(141,34,"API",T);text(141,43,"5500");break;
 case 36:panel(148,32,N);for(int i=0;i<4;i++){knob(16+i*11,40,4,S,i-2,false);key(61+i*6,33,i==2?O:S,4,4);key(61+i*6,42,i==0?R:S,4,4);}vu(90,32,19,14);vu(114,32,19,14);text(143,34,"API",T);text(143,43,"2500");break;
 case 37:panel(70,72,B);key(52,8,E,20,8);key(75,8,E,32,8);text(62,9,"FLIP");text(91,9,"CLIP");for(int i=0;i<4;i++){int x=57+i%2*30,y=26+i/2*18;knob(x,y,6,i==1?R:W,i==1?-3:0);text(x+15,y-2,i==0?"TRM":i==1?"DRV":i==2?"WID":"OUT",A);}text(80,55,"LF  MONO  SIDE");screen(54,64,52,"-    +",A);box(79,64,2,8,O);break;
 case 38:panel(148,34,0x59616b);text(18,37,"SSL");vu(29,30,25,19,true);bank(66,40,6,12,4,W);key(135,36,A);key(144,36,S);break;
 case 99:panel(90,66,B,true);text(80,11,"OTHER FX",A);for(int j=0;j<5;j++){plate(42,20+j*8,76,6,P);box(44,22+j*8,2,2,H);}text(80,62,"+",A);break;
 case 1:panel(148,36,B);text(37,27,"EVENTIDE",S);screen(16,36,44,"H3000",L);for(int i=0;i<4;i++)key(19+i*10,48,A,6,3);for(int j=0;j<3;j++)for(int i=0;i<4;i++)key(99+9*i,30+j*7,j==0?S:j==1?U:A,6,4);knob(78,40,10,E,2);knob(141,40,6,E);break;
 case 2:panel(140,58,P,true);text(40,17,"DECAPITATOR",W);led(43,28);text(26,26,"PUNISH",R);vu(64,15,32,18);text(123,17,"DRIVE",A);knob(27,45,9,E,2);bank(54,47,3,25,6,E);knob(132,45,9,E,3);for(int i=0;i<5;i++)key(60+i*9,60,i==1?O:H,6,4);break;
 case 3:panel(142,38,S);knob(28,40,11,P,-2);text(82,26,"SHURE",K);text(82,34,"LEVEL-LOC",K);key(72,45,P,19,4);box(81,43,4,7,K);led(135,32);key(133,42,B,5,8);break;
 case 4:panel(140,48,0x812c29,true);text(80,20,"DEVIL-LOC DELUXE");bank(33,42,2,25,8,P);bank(102,42,2,25,8,P);key(77,40,H,6,4);text(33,55,"CRUSH");text(58,55,"CRUNCH");text(102,55,"DARK");text(127,55,"MIX");break;
 case 5:panel(140,62,B,true);text(36,14,"ECHOBOY",O);screen(19,23,37,"1/8",A);screen(62,23,37,"1/4",A);bank(26,44,4,21,6,E);knob(122,43,10,E,2);text(122,18,"STYLE");for(int i=0;i<12;i++)box(30+i*6,63-(i%4),3,2+i%4,i<8?L:A);key(119,59,O,10,4);break;
 case 6:panel(140,48,0x32384b,true);text(80,20,"ECHOBOY JR",A);screen(18,34,38,"375",O);bank(73,42,4,20,6,E);text(36,50,"DELAY");break;
 case 7:panel(100,72,P,true);text(80,8,"EFFECT RACK");for(int j=0;j<3;j++){int y=17+j*18;plate(36,y,88,16,j==0?N:j==1?0x762837:G);led(41,y+7,j?O:T);screen(48,y+3,22,j==0?"TAP":j==1?"LOC":"MOD",W);bank(79,y+7,4,12,4,E);}break;
 case 8:case 9:case 17:case 23:{
 panel(140,56,B,true);bool dual=id==9||id==17;I c=id==17?R:id==8?O:L;
 title(id==17?"PHASEMISTRESS":id==23?"TREMOLATOR":id==8?"FILTERFREAK 1":"FILTERFREAK 2",c);
 if(dual){for(int j=0;j<2;j++){int x=30+j*38;knob(x,38,8,E,2-j*3);knob(x+18,38,5,E,1);box(x-8,54,29,2,c);}}
 else{knob(43,41,12,E,2);knob(70,33,5,E,-2);knob(70,51,5,E,2);led(19,41,c);}
 wave(98,27,42,20,c);bank(104,56,3,15,4,E);break;}
 case 10:panel(140,48,0xbb6324,true);box(82,18,61,42,0x9d292a);box(61,18,19,42,G);text(36,21,"PITCH",F);text(112,21,"ALTERBOY",F);bank(25,41,2,23,8,P);bank(100,41,2,27,8,P);for(int j=0;j<3;j++)key(67,26+10*j,j==1?A:B,7,5);break;
 case 11:case 15:panel(140,44,B,true);text(42,23,id==11?"LITTLE":"MICROSHIFT",R);knob(31,43,8,E,1);for(int i=0;i<3;i++)key(51+11*i,38,i==1?O:W,8,9);if(id==15)bank(92,42,3,19,6,E);else text(112,40,"MICROSHIFT",W);break;
 case 12:panel(136,48,P,true);text(37,36,"LITTLE",W);text(37,44,"PLATE",A);knob(79,39,14,E,-1);knob(108,32,5,E,2);knob(108,50,5,E,-2);led(129,39);break;
 case 13:panel(138,50,N,true);text(80,20,"LITTLE PRIMALTAP",W);screen(18,32,27,"93",R);key(26,46,R,10,7);bank(62,41,2,25,8,U);for(int i=0;i<3;i++){box(107+i*9,30,3,22,K);key(106+i*9,34+i*5,S,5,3);}led(136,40,L);break;
 case 14:panel(134,44,G,true);text(55,23,"LITTLE RADIATOR",W);led(28,41,A);knob(52,42,9,P,2);knob(84,42,9,P,-2);text(121,39,"1566A",W);break;
 case 16:panel(148,32,B);plate(15,30,44,18,P);bank(23,40,3,14,4,U);text(80,33,"PANSCAN",A);box(65,42,31,2,R);led(105,41,R);knob(119,40,5,R);knob(135,40,5,A);break;
 case 18:panel(148,38,0x515263);text(31,25,"LEXICON",W);screen(18,33,36,"125.6",R);knob(26,49,4,R);knob(43,49,4,A);for(int i=0;i<2;i++){int x=63+i*38;knob(x,34,4,S);knob(x,47,4,U);for(int j=0;j<4;j++){box(x+9+j*5,32,2,17,K);box(x+8+j*5,35+j*3,4,3,W);}}led(135,36,L);led(135,45,O);break;
 case 19:panel(146,48,G);text(32,23,"ALTEC");text(32,31,"1567A",S);bank(58,29,3,16,5,P);vu(102,22,23,13);knob(136,27,4,P);bank(24,49,6,19,6,P);key(133,46,S,5,7);break;
 case 20:panel(64,70,W,true);for(int j=0;j<2;j++){int x=65+j*29;text(x,10,"W295",K);for(int i=0;i<4;i++)knob(x,21+14*i,5,P,i-2);}box(79,7,1,63,H);break;
 case 21:panel(146,58,B);text(80,16,"SPACEBLENDER",T);wave(16,24,128,20,V,1);bank(27,55,5,26,6,0x33677b);break;
 case 22:panel(140,52,P,true);text(37,20,"SUPERPLATE",W);key(21,32,R,8,5);knob(43,38,6,E);knob(77,39,13,E,1);bank(105,30,3,15,4,E);bank(105,48,3,15,4,E);text(35,52,"PLATE",R);break;
 case 24:panel(148,32,0x454050);box(21,26,1,27,H);box(118,26,1,27,H);for(int i=0;i<5;i++)key(29+9*i,34,i==0?R:i==3?A:W,7,7);text(51,46,"DIMENSION D",W);for(int j=0;j<7;j++)box(109,31+3*j,3,2,j<2?R:O);text(135,35,"ROLAND",A);key(134,44,P);break;
 case 25:panel(86,64,0x606258);plate(43,14,74,26,W);text(80,16,"CHORUS ENSEMBLE",K);led(50,29);bank(62,30,4,15,5,P);for(int x:{58,101}){circle(x,56,9,E);circle(x,55,7,H);circle(x,54,5,S);box(x-3,51,6,2,F);}text(80,44,"CE-1",W);break;
 case 26:panel(148,46,0x426478);text(24,28,"PULTEC",W);text(24,38,"EQP-1A");bank(49,30,4,19,6,P);bank(60,48,3,23,5,P);led(134,32);knob(131,49,4,P);break;
 case 27:panel(48,72,0xa96c45,true);text(80,10,"PURE PLATE");vu(65,17,30,17);fader(67,39,26,F);bank(71,51,2,18,5,P);bank(71,65,2,18,5,P);break;
 case 28:panel(144,64,B);box(14,14,132,52,0x557b30);box(14,14,132,8,W);text(54,16,"SPACE ECHO RE-201",K);text(126,16,"ROLAND",K);box(14,23,54,30,P);box(93,23,53,30,P);vu(31,27,23,12);led(21,31,R);bank(22,46,3,18,4,S);knob(80,39,10,S,1);bank(101,30,3,15,4,S);bank(101,46,3,15,4,S);led(141,46,R);box(14,55,132,10,W);for(int j=0;j<8;j++)circle(21+16*j,60,3,K);break;
 default:abort();}
}
int main(){for(int id=1;id<=99;id++)if(id<=28||(id>=31&&id<=38)||id==99)@autoreleasepool{
 front(id);
 auto dst=[[NSBitmapImageRep alloc]initWithBitmapDataPlanes:nil pixelsWide:480 pixelsHigh:242 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:1920 bitsPerPixel:32];
 for(int y=0;y<242;y++)for(int x=0;x<480;x++){int c=pix[clamp((y-1)/3,0,79)][x/3];auto q=dst.bitmapData+4*(480*y+x);q[0]=c>>16;q[1]=c>>8;q[2]=c;q[3]=255;}
 auto out=[NSString stringWithFormat:@"gear/lofi/drawn/%d.png",id];
 if(![[dst representationUsingType:NSBitmapImageFileTypePNG properties:@{}]writeToFile:out atomically:YES])abort();
}}

