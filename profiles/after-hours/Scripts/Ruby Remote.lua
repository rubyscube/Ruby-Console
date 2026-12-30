-- Ruby Remote 1.1 | UADx SSL G | Main action
local r=reaper
local _,_,sec,id=r.get_action_context()
r.gmem_attach("RubySSLremote1")
local read,put=r.gmem_read,r.gmem_write
local function toggle(x)
 if id and id>0 then r.SetToggleCommandState(sec,id,x) r.RefreshToolbar2(sec,id) end
end
local targets={0,1,2,3,4,7,10}
local names={'Thresh','Make Up','Attack','Release','Ratio','Mix','Power'}
local increments={1/60,1/30,1/5,1/4,1/2,1/100}
local function ident(t,i)
 return select(2,r.TrackFX_GetNamedConfigParm(t,i,'fx_ident')) or ''
end
local function remote(t,i)
 return ident(t,i):match('Ruby SSL G%.jsfx$')
end
local function matches(t,i)
 return ident(t,i):find('uaudio_ssl_g_bus_compressor.vst3<1927910146{ABCDEF019182FAEB5541447855334259',1,true)
end
local list,project,nextscan={},nil,0
local serial=math.floor(r.time_precise()*10000)
-- Embedded hints use reserved words 66..69 in this module's gmem.
local hints={[1]='Threshold - level where compression starts',[2]='Makeup - output gain in dB',[3]='Attack - response in ms',[4]='Release - recovery in seconds',[5]='Ratio - compression strength',[6]='Mix - blend compressed and dry',[7]='IN - toggle compression',[8]='Gain reduction - click to open UADx'}
local tx,ty,tk,tt,visible
local function hideHint()
 if visible then r.TrackCtl_SetToolTip('',0,0,false) visible=nil end
 tk=nil
end
local function hint()
 local now=r.time_precise()
 local k=read(66)
 if not hints[k] or math.abs(now-read(69))>.14 then return hideHint() end
 local x,y=r.GetMousePosition()
 if tk~=k or math.abs(tx-x)>2 or math.abs(ty-y)>2 then
  hideHint() tx,ty,tk,tt=x,y,k,now return
 end
 if now-tt<.55 then return end
 if now-tt>3 then
  if visible then r.TrackCtl_SetToolTip('',0,0,false) visible=nil end
  return
 end
 local tr,where=r.GetThingFromPoint(x,y)
 if not tr or tonumber((where or ''):match('^mcp%.fxembed (%d+)'))~=read(68)
  or (tr==r.GetMasterTrack(0) and 0 or r.GetMediaTrackInfo_Value(tr,'IP_TRACKNUMBER'))~=read(67)
  or (r.JS_Mouse_GetState and r.JS_Mouse_GetState(3)~=0) then return hideHint() end
 if not visible then
  r.TrackCtl_SetToolTip(hints[k],x+15,y+(r.GetOS():match('OSX') and 18 or -18),false)
  visible=true
 end
end
local msg="WM_MOUSEWHEEL"
local hook,oldtime,key,owner
local function drop()
 if hook and r.JS_Window_IsWindow(hook) then if r.JS_WindowMessage_PassThrough then r.JS_WindowMessage_PassThrough(hook,msg,true) end r.JS_WindowMessage_Release(hook,msg) end
 hook=nil
end
local function valid(p)
 return r.ValidatePtr2(0,p.t,"MediaTrack*") and ((p.number==0 and p.t==r.GetMasterTrack(0)) or r.GetMediaTrackInfo_Value(p.t,"IP_TRACKNUMBER")==p.number)
    and r.TrackFX_GetFXGUID(p.t,p.f)==p.front and r.TrackFX_GetFXGUID(p.t,p.i)==p.guid
    and r.TrackFX_GetEnabled(p.t,p.f) and not r.TrackFX_GetOffline(p.t,p.f)
    and not r.TrackFX_GetOffline(p.t,p.i)
end
local function finish(p)
 if p.edit and valid(p) then r.TrackFX_EndParamEdit(p.t,p.i,p.edit) end
 p.edit=nil
end
local function detach(p)
 if owner==p then drop() end
 finish(p)
 put(p.b+31,0) put(p.b,0)
end
local function scan()
 local new={}
 local function track(t,n)
  local count=r.TrackFX_GetCount(t)
  for j=0,math.min(count-2,95) do
   local i=j+1
   if n==0 and remote(t,j) and ident(t,i):match('Ruby Master Input%.jsfx$') then i=i+1 end
   if n==0 and i+1<count and ident(t,i):match('Ruby Mini%.jsfx$') then i=i+1 end
   if n==0 and remote(t,j) and ident(t,i):match('Ruby GR Reference%.jsfx$') then i=i+1 end
   if remote(t,j) and matches(t,i) then
    local b=128+(n*96+j)*64
    local old=list[b]
    if old and valid(old) then new[b]=old
    else
     local ok=true
     for k,param in ipairs(targets) do
      if select(2,r.TrackFX_GetParamName(t,i,param,''))~=names[k] then ok=false end
     end
     if ok then
      serial=serial+1
      new[b]={t=t,i=i,f=j,number=n,b=b,guid=r.TrackFX_GetFXGUID(t,i),front=r.TrackFX_GetFXGUID(t,j),token=serial,last=read(b+16)}
     end
    end
   end
  end
 end
 track(r.GetMasterTrack(0),0)
 for n=1,math.min(1300,r.CountTracks(0)) do track(r.GetTrack(0,n-1),n) end
 for b,p in pairs(list) do if p~=new[b] then detach(p) end end
 list=new
end
local function change(p,k,v,done,now)
 local param=targets[k]
 if not param or not valid(p) or not matches(p.t,p.i) or not remote(p.t,p.f) then return end
 if p.edit and p.edit~=param then finish(p) end
 v=math.min(1,math.max(0,v))
 if k>=3 and k<=5 then v=math.floor(v/increments[k]+0.5)*increments[k] end
 if math.abs(r.TrackFX_GetParamNormalized(p.t,p.i,param)-v)>0.0000001 then
  r.TrackFX_SetParamNormalized(p.t,p.i,param,v)
  p.edit=param
 end
 p.at=now
 if done then finish(p) end
end
local function wheel(now)
 if r.JS_Mouse_GetState and r.JS_Mouse_GetState(3)~=0 then return drop() end
 if not r.APIExists("JS_WindowMessage_Intercept") then return end
 local b=read(1)
 local p=list[b]
 local k=read(2)
 if not p or not increments[k] or read(3)~=p.token or math.abs(now-read(4))>0.12 then return drop() end
 local x,y=r.GetMousePosition()
 local t,where=r.GetThingFromPoint(x,y)
 if t~=p.t or tonumber((where or ''):match('^mcp%.fxembed (%d+)'))~=p.f then return drop() end
 local h=r.JS_Window_FromPoint(x,y)
 if not h or r.JS_Window_GetClassName(h)~='REAPERMCPDisplay' then return drop() end
 if hook~=h or owner~=p or key~=k then
  drop()
  if r.JS_WindowMessage_Intercept(h,msg,false)~=1 then return end
  hook,owner,key=h,p,k
  oldtime=select(3,r.JS_WindowMessage_Peek(h,msg))
  return
 end
 local ok,pass,stamp,_,delta=r.JS_WindowMessage_Peek(h,msg)
 if not ok or pass or stamp==oldtime or not delta or delta==0 then return end
 oldtime=stamp
 hideHint()
 local step=increments[k]
 if read(5)==1 and k<=2 then step=step/5 end
 change(p,k,r.TrackFX_GetParamNormalized(t,p.i,targets[k])+(delta>0 and step or -step),true,now)
end
local lastchange=-1
local function tick()
 local now=r.time_precise()
 local proj=r.EnumProjects(-1)
 if project~=proj then
  drop()
  for b in pairs(list) do put(b+31,0) put(b,0) end
  project,list,nextscan=proj,{},0
 end
 if now>=nextscan then
  local changeID=r.GetProjectStateChangeCount(0)
  if nextscan==0 or lastchange~=changeID then scan() lastchange=changeID end
  nextscan=now+0.45
 end
 for b,p in pairs(list) do
  if not valid(p) then
   detach(p) list[b]=nil nextscan=0
  else
   local seq=read(b+16)
   if seq~=p.last then
    p.last=seq
    if read(b+17)==p.token and math.abs(now-read(b+21))<0.25 then
     local k=read(b+18)
     if k==8 then
      r.TrackFX_Show(p.t,p.i,r.TrackFX_GetFloatingWindow(p.t,p.i) and 2 or 3)
     elseif k==9 then finish(p)
     else change(p,k,read(b+19),read(b+20)==1,now) end
    end
   end
   if p.edit and now-p.at>0.3 then finish(p) end
   for k,param in ipairs(targets) do put(b+k,r.TrackFX_GetParamNormalized(p.t,p.i,param)) end
   put(b+8,r.TrackFX_GetEnabled(p.t,p.i) and 1 or 0)
   local has,tapname=r.TrackFX_GetNamedConfigParm(p.t,p.i+1,'fx_ident')
   local _,lag=r.TrackFX_GetNamedConfigParm(p.t,p.i,'pdc')
   lag=tonumber(lag)
   local linked=has and tapname:match('Ruby GR Tap%.jsfx$') and lag and lag>=0 and lag<65536 and r.TrackFX_GetEnabled(p.t,p.i+1) and not r.TrackFX_GetOffline(p.t,p.i+1)
   put(b+30,lag or 0)
   put(b+31,linked and 1 or 0)
   put(b+40,p.i+1)
   put(b+37,r.TrackFX_GetParamNormalized(p.t,p.i,9))
   put(b+38,r.TrackFX_GetParamNormalized(p.t,p.i,11))
   put(b+39,r.TrackFX_GetParamNormalized(p.t,p.i,r.TrackFX_GetNumParams(p.t,p.i)-2))
   put(b+9,p.token)
   put(b,now)
  end
 end
 wheel(now)
 hint()
 r.defer(tick)
end
r.atexit(function() hideHint() drop() for _,p in pairs(list) do detach(p) end toggle(0) end)
toggle(1)
tick()

