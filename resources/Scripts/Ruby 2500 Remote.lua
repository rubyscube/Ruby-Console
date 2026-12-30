-- Ruby 2500 1.2.0
-- Ruby 2500 | UADx API 2500 | Main action
local r=reaper
local _,_,sec,id=r.get_action_context()
r.gmem_attach("RubyAPIremote1")
local read,put=r.gmem_read,r.gmem_write
local function toggle(x)
 if id and id>0 then r.SetToggleCommandState(sec,id,x) r.RefreshToolbar2(sec,id) end
end
local targets={0,13,1,3,2,15,10,5,6,7,12,4}
local names={'Threshold','Gain','Attack','Release','Ratio','Mix','Comp In','Knee','Thrust','Type','Gain Enable','Release Vari'}
local increments={1/100,1/100,1/6,1/6,1/6,1/100,[12]=1/100}
local function ident(t,i)
 return select(2,r.TrackFX_GetNamedConfigParm(t,i,'fx_ident')) or ''
end
local function remote(t,i)
 return ident(t,i):match('Ruby 2500%.jsfx$')
end
local function matches(t,i)
 return ident(t,i):find('uaudio_api_2500.vst3<1995020622{ABCDEF019182FAEB5541447855334255',1,true)
end
local list,project,nextscan={},nil,0
local serial=math.floor(r.time_precise()*10000)
-- Embedded hints use reserved words 66..69 in this module's gmem.
local hints={[1]='Threshold - level where compression starts',[2]='Makeup - output gain in dB',[3]='Attack - response in ms',[4]='Release - recovery in seconds',[5]='Ratio - compression strength',[6]='Mix - blend compressed and dry',[7]='IN - toggle compression',[8]='Knee - how gradually compression starts',[9]='Thrust - reduces bass influence on detection',[10]='Type - OLD feedback, NEW feed-forward',[11]='Makeup - switch auto or manual',[12]='Variable release - seconds, ring selects mode',[14]='Gain reduction - click to open UADx'}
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
    and r.TrackFX_GetFXGUID(p.t,p.j)==p.front and r.TrackFX_GetFXGUID(p.t,p.i)==p.guid
    and r.TrackFX_GetEnabled(p.t,p.j) and not r.TrackFX_GetOffline(p.t,p.j)
    and not r.TrackFX_GetOffline(p.t,p.i)
end
local function finish(p)
 if p.edit and valid(p) then r.TrackFX_EndParamEdit(p.t,p.i,p.edit) end
 p.edit=nil
end
local function detach(p)
 if owner==p then drop() end
 finish(p)
 if p.pre then put(p.pre+31,0) end
 put(p.b+31,0) put(p.b,0)
end
local function scan()
 local new={}
 local function track(t,n)
  local count=r.TrackFX_GetCount(t)
  local paletteFX
  local fronts,devices,used,pair={},{},{},{}
  for j=0,count-1 do
   if ident(t,j):match('Ruby Bus Input%.jsfx$') then
    paletteFX=paletteFX==nil and j or -1
   end
   if j<96 and remote(t,j) then fronts[#fronts+1]=j
   elseif matches(t,j) then devices[#devices+1]=j end
  end
  -- Respect explicitly adjacent pairs. Only infer a unique remaining pair.
  for _,j in ipairs(fronts) do
   if j+1<count and matches(t,j+1) then pair[j]=j+1 used[j+1]=true end
  end
  local nf,nd,last,target=0,0
  for _,j in ipairs(fronts) do if not pair[j] then nf=nf+1 last=j end end
  for _,i in ipairs(devices) do if not used[i] then nd=nd+1 target=i end end
  if nf==1 and nd==1 then pair[last]=target end
  for _,j in ipairs(fronts) do
   local idx=pair[j]
   if idx then
    local b=128+(n*96+j)*64
    local old=list[b]
    if old and old.i==idx and valid(old) then new[b]=old
    else
     local ok=true
     for k,param in ipairs(targets) do
      if select(2,r.TrackFX_GetParamName(t,idx,param,''))~=names[k] then ok=false end
     end
     if ok then
      serial=serial+1
      new[b]={t=t,i=idx,j=j,number=n,b=b,guid=r.TrackFX_GetFXGUID(t,idx),front=r.TrackFX_GetFXGUID(t,j),token=serial,last=read(b+16)}
     end
    end
    if new[b] then
     new[b].paletteFX=paletteFX and paletteFX>=0 and paletteFX or nil
     new[b].paletteID=new[b].paletteFX and r.TrackFX_GetFXGUID(t,paletteFX)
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
 if not param or not valid(p) or not matches(p.t,p.i) or not remote(p.t,p.j) then return end
 if k==12 and r.TrackFX_GetParamNormalized(p.t,p.i,3)<0.92 then finish(p) return end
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
 if t~=p.t or tonumber((where or ''):match('^mcp%.fxembed (%d+)'))~=p.j then return drop() end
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
 if read(5)==1 and (k<=2 or k==12) then step=step/5 end
 change(p,k,r.TrackFX_GetParamNormalized(t,p.i,targets[k])+(delta>0 and step or -step),true,now)
end
local lastchange=-1
-- Read-only check for a blocked wheel over a native channel control.
-- Record only the last abnormal state. Never release another script's hook.
local nextCheck,blockedAt,logged=0,nil,false
local function observe(now)
 if now<nextCheck or not r.JS_WindowMessage_Peek then return end
 nextCheck=now+.25
 local x,y=r.GetMousePosition()
 local tr,w=r.GetThingFromPoint(x,y)
 if not tr or (w~='mcp.volume' and w~='mcp.pan') then blockedAt=nil return end
 local h=r.JS_Window_FromPoint(x,y)
 if not h or r.JS_Window_GetClassName(h)~='REAPERMCPDisplay' then blockedAt=nil return end
 local intercepted,pass=r.JS_WindowMessage_Peek(h,msg)
 if not intercepted or pass then blockedAt=nil return end
 blockedAt=blockedAt or now
 if not logged and now-blockedAt>.45 then
  local f=io.open(r.GetResourcePath()..'/Ruby-wheel-diagnostic.txt','w')
  if f then
   f:write(os.date('%Y-%m-%d %H:%M:%S'),' ',w,' wheel blocked, 2500 owns hook = ',tostring(hook==h),'\n')
   f:close()
  end
  logged=true
 end
end
-- Only touch the existing visual parameter on an unambiguous same-track input.
local function syncPalette(p,b,now)
 local i=p.paletteFX
 if not i or r.TrackFX_GetFXGUID(p.t,i)~=p.paletteID or r.TrackFX_GetOffline(p.t,i)
  or select(2,r.TrackFX_GetParamName(p.t,i,12,''))~='Panel palette' then
  put(b+56,0) return
 end
 local stamp=read(b+61)
 if stamp>0 then
  put(b+61,0)
  local choice=read(b+60)
  if read(b+59)==p.token and now>=stamp and now-stamp<.35 and choice>=0 and choice<=2 and choice%1==0 then
   r.TrackFX_SetParam(p.t,i,12,choice)
   r.TrackFX_EndParamEdit(p.t,i,12)
  end
 end
 put(b+58,math.max(0,math.min(2,math.floor(r.TrackFX_GetParam(p.t,i,12)+.5))))
 put(b+56,p.token)
 put(b+57,now)
end
-- Neutral MCP surface: leave wheel messages alone. Only bridge right clicks.
local rd,ru='WM_RBUTTONDOWN','WM_RBUTTONUP'
local rh,rt,ri,rs,pressedAt
local function unhookPopup()
 if rh and r.JS_Window_IsWindow(rh) then
  r.JS_WindowMessage_Release(rh,rd)
  r.JS_WindowMessage_Release(rh,ru)
 end
 rh,pressedAt=nil,nil
end
local function popupTick()
 local now=r.time_precise()
 if not r.JS_WindowMessage_Intercept then return end
 if pressedAt then
  if now-pressedAt>.8 or r.JS_Mouse_GetState(2)==0 then unhookPopup() end
  return
 end
 if read(72)<=0 or math.abs(now-read(72))>.125 then return unhookPopup() end
 local x,y=r.GetMousePosition()
 local t,c=r.GetThingFromPoint(x,y)
 local i=tonumber((c or ''):match('^mcp%.fxembed (%d+)'))
 if not t or i~=read(74) or (t==r.GetMasterTrack(0) and 0 or r.GetMediaTrackInfo_Value(t,'IP_TRACKNUMBER'))~=read(73) then return unhookPopup() end
 local h=r.JS_Window_FromPoint(x,y)
 if not h or r.JS_Window_GetClassName(h)~='REAPERMCPDisplay' then return unhookPopup() end
 if rh~=h or rt~=t or ri~=i then
  unhookPopup()
  local _,ident=r.TrackFX_GetNamedConfigParm(t,i,'fx_ident')
  if not (ident or ''):find('Ruby 2500.jsfx',1,true) or r.JS_Mouse_GetState(3)~=0 then return end
  if r.JS_WindowMessage_Intercept(h,rd,false)~=1 then return end
  if r.JS_WindowMessage_Intercept(h,ru,false)~=1 then r.JS_WindowMessage_Release(h,rd) return end
  rh,rt,ri=h,t,i
  rs=select(3,r.JS_WindowMessage_Peek(h,rd))
  return
 end
 local got,pass,time=r.JS_WindowMessage_Peek(h,rd)
 if got and not pass and time and time~=rs then
  rs,pressedAt=time,now
  r.gmem_write(76,read(73)) r.gmem_write(77,i) r.gmem_write(75,now)
 end
end
local function tick()
 local now=r.time_precise()
 local proj=r.EnumProjects(-1)
 if project~=proj then
  drop()
  for b,p in pairs(list) do if p.pre then put(p.pre+31,0) end put(b+31,0) put(b,0) end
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
     if k==14 then
      r.TrackFX_Show(p.t,p.i,r.TrackFX_GetFloatingWindow(p.t,p.i) and 2 or 3)
     elseif k==15 then finish(p)
     else change(p,k,read(b+19),read(b+20)==1,now) end
    end
   end
   if p.edit and now-p.at>0.3 then finish(p) end
   for k,param in ipairs(targets) do put(b+(k>7 and k+2 or k),r.TrackFX_GetParamNormalized(p.t,p.i,param)) end
   for k=1,2 do
    local _,str=r.TrackFX_GetFormattedParamValue(p.t,p.i,targets[k],'')
    put(b+39+k,tonumber(str:gsub(',','.'):match('[-+%d%.]+')) or 0)
   end
   if read(b+4)>0.92 then
    local ok,str=r.TrackFX_GetFormattedParamValue(p.t,p.i,4,'')
    local v=ok and str:gsub(',','.'):match('([%d%.]+)%s*s')
    put(b+42,tonumber(v) or -1)
    put(b+43,v and #(v:match('%.(%d+)') or '') or 0)
   end
   put(b+44,p.token)
   put(b+8,r.TrackFX_GetEnabled(p.t,p.i) and 1 or 0)
   local has,tapname=r.TrackFX_GetNamedConfigParm(p.t,p.i+1,'fx_ident')
   local _,lag=r.TrackFX_GetNamedConfigParm(p.t,p.i,'pdc')
   lag=tonumber(lag)
   local linked=has and tapname:match('Ruby 2500 Tap%.jsfx$') and lag and lag>=0 and lag<65536 and r.TrackFX_GetEnabled(p.t,p.i+1) and not r.TrackFX_GetOffline(p.t,p.i+1)
   local direct=p.i==p.j+1
   local pre=linked and not direct and p.i>0 and p.i<=96 and
     ident(p.t,p.i-1):match('Ruby 2500 Input Tap%.jsfx$') and
     r.TrackFX_GetEnabled(p.t,p.i-1) and not r.TrackFX_GetOffline(p.t,p.i-1)
     and b+64*(p.i-1-p.j) or nil
   if p.pre and p.pre~=pre then put(p.pre+31,0) end
   p.pre=pre
   put(b+30,lag or 0)
   if pre then
    put(pre+30,lag) put(pre+31,1)
    for k=34,36 do put(b+k,read(pre+k)) end
   end
   put(b+31,pre and 2 or (direct and linked and 1 or 0))
   put(b+37,math.max(r.TrackFX_GetParamNormalized(p.t,p.i,11),r.TrackFX_GetParamNormalized(p.t,p.i,18)))
   put(b+38,1-r.TrackFX_GetParamNormalized(p.t,p.i,17))
   put(b+39,r.TrackFX_GetParamNormalized(p.t,p.i,r.TrackFX_GetNumParams(p.t,p.i)-2))
   syncPalette(p,b,now)
   put(b+9,p.token)
   put(b,now)
  end
 end
 wheel(now)
 observe(now)
 hint()
 popupTick()
 r.defer(tick)
end
r.atexit(function() unhookPopup()  hideHint() drop() for _,p in pairs(list) do detach(p) end toggle(0) end)
toggle(1)
tick()

