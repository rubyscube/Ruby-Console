#pragma once
#include <cmath>
#include <algorithm>
struct LightCell {
 float charge=0, ignition=0, memory=0, drive=0;
};
struct CellTiming {
 float excite,quench,flash,tail,warm;
 explicit CellTiming(double dt):excite(exp(-dt/.004)),quench(exp(-dt/.022)),flash(exp(-dt/.048)),tail(exp(-dt/.124)),warm(exp(-dt/.23)){}
};
inline void illuminate(LightCell &c,float target,const CellTiming &t){
 // Weight only the transient by distance below the leading electrode.
 float depth=std::max(0.f,target-.65f);
 target=std::clamp(target,0.f,1.f);
 float rise=std::max(0.f,target-c.drive);
 c.ignition=std::min(1.f,c.ignition*t.flash+rise*std::exp(-.64f*depth)*(1.f-.65f*c.charge));
 c.charge=target+(c.charge-target)*(target>c.charge?t.excite:t.quench);
 // Accumulate exposure separately from the instantaneous gas emission.
 c.memory=target>c.memory ? target+(c.memory-target)*t.warm : c.memory*t.tail;
 c.drive=target;
 if(c.memory<.0001f && c.charge<.0001f && target==0)c={};
}
