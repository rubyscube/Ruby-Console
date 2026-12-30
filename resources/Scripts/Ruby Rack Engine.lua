local r=reaper
local D=r.GetResourcePath()..'/Scripts/'
local cat=dofile(D..'Ruby Catalog.lua')
local bank='RubyStdRack'
local links={}
local id=0
local function attach() r.gmem_attach(bank) end
local put,get=r.gmem_write,r.gmem_read
local function str(pos,s,max)
 s=s:sub(1,max-1)
 for j=1,#s do put(pos+j-1,s:byte(j)) end
 put(pos+#s,0)
end
local function step(t,i,k)
 local _,a,_,_,toggle=r.TrackFX_GetParameterStepSizes(t,i,k)
 if toggle then return 1 end
 local _,lo,hi=r.TrackFX_GetParam(t,i,k)
 return a and a>0 and hi>lo and a/(hi-lo) or .01
end
local function valid(L)
 return r.ValidatePtr2(0,L.t,'MediaTrack*') and r.TrackFX_GetFXGUID(L.t,L.i)==L.guid and r.TrackFX_GetFXGUID(L.t,L.f)==L.front
end
local function link(t,no,f,i,model)
 local d=cat[model]
 if not d or f>=32 or no>=129 then return end
 local _,n=r.TrackFX_GetFXName(t,i,'')
 local _,ident=r.TrackFX_GetNamedConfigParm(t,i,'fx_ident')
 if not (n=='AU: '..d[1]..' (Soundtoys)' or n:find(d[2],1,true) or ident:find(d[2],1,true) or n:find('Soundtoys: '..d[1],1,true)) then return end
 for _,p in ipairs(d[3]) do if select(2,r.TrackFX_GetParamName(t,i,p[1],''))~=p[3] then return end end
 id=id+1
 local b=256+(no*32+f)*256
 attach()
 local L={t=t,i=i,f=f,guid=r.TrackFX_GetFXGUID(t,i),front=r.TrackFX_GetFXGUID(t,f),model=model,b=b,id=id,last=get(b+6)}
 links[#links+1]=L
 put(b+50,model) put(b+1,id) put(b+7,#d[3]) put(b+8,model==26 and 0xa2d1db or model>=24 and 0xefbc72 or 0xf7a35b)
 str(b+10,d[1],20)
 return L
end
local function update(L)
 if not valid(L) then return end
 local b,t,i=L.b,L.t,L.i
 local d=cat[L.model][3]
 local seq=get(b+6)
 if seq~=L.last and get(b+5)==L.id then
  local p=d[1+get(b+2)]
  local cmd,x=get(b+4),get(b+3)
  if cmd==3 then r.TrackFX_Show(t,i,3)
  elseif p then
   local k=p[1]
   if cmd==4 then r.TrackFX_EndParamEdit(t,i,k)
   elseif cmd==1 or cmd==2 or cmd==5 then
    if cmd==2 then x=r.TrackFX_GetParamNormalized(t,i,k)+x*step(t,i,k) end
    r.TrackFX_SetParamNormalized(t,i,k,math.min(1,math.max(0,x)))
    if cmd==2 or cmd==5 then r.TrackFX_EndParamEdit(t,i,k) end
   end
  end
  L.last=seq
 end
 if L.model==26 and L.b<256+32*256 then
  for idx,p in ipairs(d) do
   put(b+31+idx,r.TrackFX_GetParamNormalized(t,i,p[1]))
   local _,s=r.TrackFX_GetFormattedParamValue(t,i,p[1],'')
   str(b+104+(idx-1)*13,s,13)
  end
  put(b,r.time_precise()) return
 end
 local pg=get(b+9)
 for j=0,3 do
  local idx=pg*4+j
  local p=d[1+idx]
  if p then
   local k=p[1]
   local v=r.TrackFX_GetParamNormalized(t,i,k)
   local _,s=r.TrackFX_GetFormattedParamValue(t,i,k,'')
   put(b+32+idx,v)
   str(b+104+j*34,p[2]:upper(),14)
   str(b+118+j*34,(s:match('^%s*(.-)%s*$'):gsub(' semitones',' st'):gsub(' msec',' ms'):gsub(' cents',' ct')),20)
  end
 end
 put(b,r.time_precise())
end
-- Embedded controls publish their hit and parameter index from the drawing code.
local hook,owner,lastTime,lastFrame,px,py
local msg="WM_MOUSEWHEEL"
local function release()
 if hook and r.JS_Window_IsWindow(hook) then
  r.JS_WindowMessage_PassThrough(hook,msg,true)
  r.JS_WindowMessage_Release(hook,msg)
 end
 hook,owner=nil,nil
end
r.atexit(release)
local function adjust(L,idx,delta)
 local p=cat[L.model][3][idx+1]
 if not p or not valid(L) then return end
 local t,i,k=L.t,L.i,p[1]
 local old=r.TrackFX_GetParamNormalized(t,i,k)
 local amount=step(t,i,k)
 if L.model==2 and idx==2 then amount=.25
 elseif L.model==24 and idx==0 then amount=1/15
 elseif L.model==26 and t==r.GetMasterTrack(0) then
  amount=({[0]=1/3,[4]=1/6,[3]=.5,[9]=1,[10]=1})[idx] or amount
 elseif amount<=.01 and (math.floor(get(L.b+91))&8)~=0 then amount=amount*.1 end
 local value=math.min(1,math.max(0,old+(delta>0 and amount or -amount)))
 if old~=value then
  r.TrackFX_SetParamNormalized(t,i,k,value)
  r.TrackFX_EndParamEdit(t,i,k)
 end
end
local masterPanel={}
local function masterAdjust(t,f,idx,delta,keys)
 local dir=delta>0 and 1 or -1
 local function set(k,value)
  local old,lo,hi=r.TrackFX_GetParam(t,f,k)
  value=math.max(lo,math.min(hi,value))
  if math.abs(value-old)>1e-6 then
   r.TrackFX_SetParam(t,f,k,value)
   r.TrackFX_EndParamEdit(t,f,k)
  end
 end
 if idx==6 then
  local db=r.TrackFX_GetParam(t,f,6)+r.TrackFX_GetParam(t,f,7)+dir*((keys&8)~=0 and .1 or .5)
  set(6,math.max(-24,db))
  set(7,math.min(0,db+24))
 else
  local step=({.2,1,1,.2,5})[idx+1]
  if step then set(idx,r.TrackFX_GetParam(t,f,idx)+dir*step) end
 end
end
local function poll()
 if not r.JS_WindowMessage_Intercept or r.JS_Mouse_GetState(3)~=0 then return release() end
 local x,y=r.GetMousePosition()
 local t,where=r.GetThingFromPoint(x,y)
 local f=tonumber((where or ""):match("^mcp%.fxembed (%d+)"))
 if not t or not f then return release() end
 local L
 for _,v in ipairs(links) do if v.t==t and v.f==f then L=v break end end
 local frame,idx,cap
 if not L and t==r.GetMasterTrack(0) and select(2,r.TrackFX_GetFXName(t,f,'')):find('Ruby Master Input',1,true) then
  L=masterPanel
  r.gmem_attach('RubyBPhase')
  frame,idx,cap=get(7),math.floor(get(6))-1,math.floor(get(8))
  attach()
 else
  if not L or not valid(L) or get(L.b+1)~=L.id then return release() end
  frame,idx=get(L.b+92),math.floor(get(L.b+90))-1
 end
 if idx<0 or math.abs(r.time_precise()-frame)>.14 then return release() end
 if frame==lastFrame and (math.abs(x-px)>2 or math.abs(y-py)>2) then return release() end
 lastFrame,px,py=frame,x,y
 local h=r.JS_Window_FromPoint(x,y)
 if not h or r.JS_Window_GetClassName(h)~="REAPERMCPDisplay" then return release() end
 if hook~=h or owner~=L then
  release()
  if r.JS_WindowMessage_Intercept(h,msg,false)~=1 then return end
  hook,owner=h,L
  lastTime=select(3,r.JS_WindowMessage_Peek(h,msg))
  return
 end
 local ok,pass,time,keys,delta=r.JS_WindowMessage_Peek(h,msg)
 if ok and not pass and time~=lastTime and delta and delta~=0 then
  lastTime=time
  if L==masterPanel then masterAdjust(t,f,idx,delta,cap) else adjust(L,idx,delta) end
 end
end
return {valid=valid,link=link,cat=cat,links=links,step=step,refresh=function() attach() poll() for _,L in ipairs(links) do update(L) end end}
