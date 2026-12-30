-- Night bench only. Reads the visible console's real sends on every pass.
return function(tr,E,project,master)
local r=reaper
local function active() return r.EnumProjects(-1,'')==project and r.GetProjectName(0,'')=='' and r.ValidatePtr2(0,master,'MediaTrack*') end
local scales={0xe9ac63,0x7fc7c5}
local A,B=tr[9],tr[10]
local W,H=726,428
gfx.ext_retina=1
gfx.init('Ruby Console   /   AUX & FX',W,H,0,1090,716)
local focus=1
local current=E.links[1]
local lastDown,drag,knob,pg,prevX,prevN=false,nil,nil,0,nil,nil
local pending={}
local function send(t,target)
 for j=0,r.GetTrackNumSends(t,0)-1 do if r.GetTrackSendInfo_Value(t,0,j,'P_DESTTRACK')==target then return j end end
end
local function read(t,j)
 if j<0 then return r.GetMediaTrackInfo_Value(t,'D_VOL') end
 return r.GetTrackSendInfo_Value(t,0,j,'D_VOL')
end
local function write(t,j,v)
 if j<0 then r.SetMediaTrackInfo_Value(t,'D_VOL',v) else r.SetTrackSendInfo_Value(t,0,j,'D_VOL',v) end
end
local function level(n) return n<=.003 and 0 or 10^((n*66-60)/20) end
local function norm(v) return math.max(0,math.min(1,(60+20*math.log(math.max(1e-6,v),10))/66)) end
local function db(v) return v<.001 and '−∞' or string.format('%+.1f',20*math.log(v,10)) end
local function set(t,j,n)
 if not j or not r.ValidatePtr2(0,t,'MediaTrack*') then return end
 local k=tostring(t)..':'..j
 pending[k]={t=t,j=j,v=level(math.max(0,math.min(1,n))),dest=j>=0 and r.GetTrackSendInfo_Value(t,0,j,'P_DESTTRACK')}
end
local function process(f)
 for k,p in pairs(pending) do
  if r.ValidatePtr2(0,p.t,'MediaTrack*') and (p.j<0 or r.GetTrackSendInfo_Value(p.t,0,p.j,'P_DESTTRACK')==p.dest) then
   local v=read(p.t,p.j)
   if math.abs(p.v-v)<.0001 or f>=1 then write(p.t,p.j,p.v) pending[k]=nil
   else write(p.t,p.j,v+(p.v-v)*f) end
  else pending[k]=nil end
 end
end
local function add(i)
 local t=tr[focus]
 if not active() or not r.ValidatePtr2(0,t,'MediaTrack*') then return end
 for _,L in ipairs(E.links) do if L.t==t and L.model==i and E.valid(L) then current=L pg=0 return end end
 local n=r.TrackFX_GetCount(t)
 if n>=29 or not select(2,r.TrackFX_GetFXName(t,n-1,'')):find('Ruby VU Probe',1,true) then return end
 r.Undo_BeginBlock2(project)
 local a=r.TrackFX_AddByName(t,'Ruby Mini.RfxChain',false,-1)
 if a==n then
  local b=r.TrackFX_AddByName(t,E.cat[i][2],false,-1)
  if b==n+1 then
   r.TrackFX_CopyToTrack(t,n-1,t,n+2,true)
   local L=E.link(t,math.floor(r.GetMediaTrackInfo_Value(t,'IP_TRACKNUMBER')),n-1,n,i)
   if L then current=L pg=0 else r.TrackFX_Delete(t,n) r.TrackFX_Delete(t,n-1) end
  else r.TrackFX_Delete(t,n) end
 end
 r.Undo_EndBlock2(project,'Ruby • Insert '..E.cat[i][1],-1)
end
local function pick()
 local a={}
 for _,d in ipairs(E.cat) do a[#a+1]=d[1] end
 gfx.x=gfx.mouse_x gfx.y=gfx.mouse_y
 local i=gfx.showmenu(table.concat(a,'|'))
 if i>0 then add(i) end
end
local function choose(t)
 for _,L in ipairs(E.links) do if L.t==t and E.valid(L) then current=L pg=0 return end end
end
local function page() pg=(pg+1)%math.ceil(#E.cat[current.model][3]/4) end
local sa,dx,dy=1,0,0
local function col(c,alpha) gfx.set(((c>>16)&255)/255,((c>>8)&255)/255,(c&255)/255,alpha or 1) end
local function box(x,y,w,h,c,alpha) col(c,alpha) gfx.rect(dx+x*sa,dy+y*sa,w*sa,h*sa,1) end
local function text(x,y,v,c,sz,center,lim)
 v=tostring(v)
 gfx.setfont(1+sz%7,'Helvetica Neue',math.floor(sz*sa),'b')
 local w,h=gfx.measurestr(v)
 if lim and w>lim*sa then gfx.setfont(8,'Helvetica Neue',math.floor(sz*sa*lim*sa/w),'b') w,h=gfx.measurestr(v) end
 col(c) gfx.x=dx+x*sa-(center and w/2 or 0) gfx.y=dy+y*sa-h/2 gfx.drawstr(v)
end
local function circle(x,y,d,c) col(c) gfx.circle(dx+x*sa,dy+y*sa,d*sa,1,1) end
local function name(t) return select(2,r.GetTrackName(t)) end
local function over(x,y,w,h) return (gfx.mouse_x-dx)/sa>=x and (gfx.mouse_x-dx)/sa<x+w and (gfx.mouse_y-dy)/sa>=y and (gfx.mouse_y-dy)/sa<y+h end
local last=r.time_precise()
local function draw()
 if not active() then r.SetExtState('RubySide','grid','0',false) gfx.quit() return end
 for _,t in ipairs(tr) do if not r.ValidatePtr2(0,t,'MediaTrack*') then r.SetExtState('RubySide','grid','0',false) gfx.quit() return end end
 local now=r.time_precise()
 process(1-math.exp(-(now-last)/.038)) last=now
 local key=gfx.getchar()
 if key<0 or key==27 then process(1) r.SetExtState('RubySide','grid','0',false) gfx.quit() return end
 sa=math.min(gfx.w/W,gfx.h/H) dx=(gfx.w-W*sa)/2 dy=(gfx.h-H*sa)/2
 local mouseX,mouseY=(gfx.mouse_x-dx)/sa,(gfx.mouse_y-dy)/sa
 local down=gfx.mouse_cap&1==1
 local tap=down and not lastDown
 local wheel=gfx.mouse_wheel gfx.mouse_wheel=0
 if not down then
  if drag then process(1) r.Undo_OnStateChangeEx2(project,'Ruby • Paint sends',1,-1) end
  if knob and E.valid(knob.L) then r.TrackFX_EndParamEdit(knob.L.t,knob.L.i,knob.k) end
  drag=nil knob=nil prevX=nil
 end
 box(0,0,W,H,0x1c1e20)
 box(0,0,W,42,0x111315)
 box(0,41,W,1,0x474541)
 text(17,20,'RUBY',0xe19d5d,16) text(72,20,'AUXILIARY',0xefe1cc,16)
 text(232,20,'DRAG ACROSS CHANNELS TO SET SEND LEVELS',0xaa9e8d,10)
 box(562,8,147,25,0x373a3b)
 text(635,20,'+  INSERT  /  '..name(tr[focus]):upper(),0xf1dabb,11,true,135)
 if tap and over(562,8,147,25) then pick() end
 for i=1,8 do
  local x=95+(i-1)*68
  box(x,50,66,24,i==focus and 0xe8d7b7 or 0x303234)
  text(x+33,62,name(tr[i]),i==focus and 0x22201c or 0xe9dfcf,12,true,60)
  if tap and over(x,50,66,24) then focus=i choose(tr[i]) end
 end
 text(673,62,'RETURN',0xc7b59c,11,true)
 for j=1,2 do
  local t=tr[8+j]
  local c=scales[j]
  local y=80+(j-1)*104
  box(12,y,76,98,0x242526) box(12,y,3,98,c)
  text(50,y+25,j==1 and 'A' or 'B',c,24,true)
  text(50,y+52,name(t):upper(),0xf0e4d0,11,true,65)
  text(50,y+78,'EDIT',c,10,true)
  if tap and over(12,y,76,98) then choose(t) end
  if tap and over(95,y,544,98) then drag=j end
  if tap and over(645,y,64,98) then drag=j+2 end
  if down and drag==j then
   local idx=math.min(8,math.max(1,1+math.floor((mouseX-95)/68)))
   local a=math.min(1,math.max(0,(y+78-mouseY)/72))
   local old=prevX or idx
   for x=math.min(old,idx),math.max(old,idx) do
    local n=old==idx and a or prevN+(a-prevN)*(x-old)/(idx-old)
    set(tr[x],send(tr[x],t),n)
   end
   prevX=idx prevN=a
  elseif down and drag==j+2 then set(t,-1,(y+78-mouseY)/72) end
  for i=1,9 do
   local x=i==9 and 645 or 95+(i-1)*68
   local source=i==9 and t or tr[i]
   local idx=i==9 and -1 or send(source,t)
   local hot=over(x,y,66,98)
   box(x,y,66,98,i==9 and 0x373330 or hot and 0x313334 or 0x222426)
   if idx then
    local val=read(source,idx)
    local n=norm(val)
    if wheel~=0 and hot then set(source,idx,n+(wheel>0 and 1 or -1)/66) end
    for b=0,11 do box(x+11,y+73-6*b,44,4,c,b+.5<=n*12 and .75 or .09) end
    box(x+7,y+76-n*72,52,3,0xffeed6)
    text(x+33,y+89,db(val),c,12,true)
   else text(x+33,y+50,'—',0x857d74,12,true) end
  end
 end
 box(0,290,W,138,0x151719)
 if current and E.valid(current) then
  local L=current
  local model=E.cat[L.model] local d=model[3]
  local c=L.model==26 and 0xa6cacb or 0xe3ab6c
  text(19,314,model[1]:upper(),c,16,false,149)
  text(19,338,L.t==master and 'MASTER' or name(L.t):upper(),0xf3dec0,12)
  text(19,362,'OPEN FX',0xbdb6aa,11)
  if tap and over(12,300,150,73) then r.TrackFX_Show(L.t,L.i,3) end
  box(16,381,82,28,0x383b3c) text(57,395,(pg+1)..' / '..math.ceil(#d/4)..'   ›',0xffebcd,13,true)
  if tap and over(16,381,82,28) then page() end
  box(105,381,60,28,0x383b3c) text(135,395,'EQP',0xa6cacb,12,true)
  if tap and over(105,381,60,28) then choose(master) end
  for j=1,4 do
   local p=d[pg*4+j]
   if p then
    local x=243+(j-1)*130 local y=356
    local k=p[1]
    local v=r.TrackFX_GetParamNormalized(L.t,L.i,k)
    local _,val=r.TrackFX_GetFormattedParamValue(L.t,L.i,k,'')
    local hot=over(x-57,304,114,110)
    text(x,312,p[2]:upper(),hot and 0xffffff or c,12,true)
    for tick=0,10 do local a=tick*.46-2.3 circle(x+math.sin(a)*33,y-math.cos(a)*33,1.2,0x988d7b) end
    circle(x,y+3,28,0x040404) circle(x,y,27,hot and c or 0x77716b) circle(x,y,25,0x222322)
    circle(x,y-1,20,0xeadabe)
    local a=v*4.6-2.3
    for z=3,19 do circle(x+math.sin(a)*z,y-math.cos(a)*z,1.6,0x382e23) end
    text(x,405,val,0xf7e7ca,14,true,119)
    if hot and tap then knob={L=L,k=k,y=mouseY,v=v} end
    if hot and wheel~=0 then
     r.TrackFX_SetParamNormalized(L.t,L.i,k,math.max(0,math.min(1,v+(wheel>0 and 1 or -1)*E.step(L.t,L.i,k))))
     r.TrackFX_EndParamEdit(L.t,L.i,k)
    end
    if knob and knob.L==L and knob.k==k then r.TrackFX_SetParamNormalized(L.t,L.i,k,math.min(1,math.max(0,knob.v+(knob.y-mouseY)/130))) end
   end
  end
 end
 lastDown=down
 gfx.update() r.defer(draw)
end
draw()
end
