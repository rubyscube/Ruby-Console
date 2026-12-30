-- Ruby Trio 1.1.1
local r=reaper
if not r.APIExists('JS_WindowMessage_Intercept') then
  r.MB('This action needs js_ReaScriptAPI.', 'Ruby 388 EQ',0)
  return
end
local _,_,section,command=r.get_action_context()
local function state(n)
  if command and command>0 then
    r.SetToggleCommandState(section,command,n)
    r.RefreshToolbar2(section,command)
  end
end
r.gmem_attach('Ruby388Hover102')
local read=r.gmem_read
-- Embedded hints use reserved words 66..69 in this module's gmem.
local hints={[1]='Inner knob - band gain in dB',[2]='Outer ring - band frequency',[3]='Inner knob - band gain in dB',[4]='Outer ring - band frequency',[5]='Inner knob - band gain in dB',[6]='Outer ring - band frequency'}
hints[7]="Channel EQ model"
for k,hz in ipairs({"16k","8k","4k","2k","1k","500","250","125","63","31"}) do hints[7+k]=hz.." Hz - boost or cut" end
for i,b in ipairs({"HF","HMF","LMF","LF"}) do
 local k=15+3*i
 hints[k]=b.." - gain in dB"
 hints[k+1]=b.." Hz · click "..((i==1 or i==4) and "shelf/bell" or "wide/narrow").." · Shift+wheel "..((i==1 or i==4) and "shape" or "Q")
 hints[k+2]=(i==1 or i==4) and "Shelf / bell" or "Q - higher values narrow the band"
end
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
local msg='WM_MOUSEWHEEL'
local window,track,fx,zone,stamp
local horizontal='WM_MOUSEHWHEEL'
local extra,prevH
local function release()
  if window then
    if r.JS_Window_IsWindow(window) then if r.JS_WindowMessage_PassThrough then r.JS_WindowMessage_PassThrough(window,msg,true) end r.JS_WindowMessage_Release(window,msg) end
    if extra and r.JS_Window_IsWindow(window) then r.JS_WindowMessage_Release(window,horizontal) end
    extra=false
    window=nil
  end
end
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
  if not (ident or ''):find('Ruby 388 EQ.jsfx',1,true) or r.JS_Mouse_GetState(3)~=0 then return end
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
r.atexit(function() unhookPopup() hideHint() release() state(0) end)
state(1)
local lastx,lasty,lastframe
local function poll()
 if r.JS_Mouse_GetState and r.JS_Mouse_GetState(3)~=0 then return release() end
  local now=r.time_precise()
  local key=read(3)
  if key<1 or key>29 or now-read(0)>0.125 or now<read(0)-0.01 then return release() end
  local x,y=r.GetMousePosition()
  -- Drop an old hit if the cursor has moved before the next JSFX redraw.
  local frame=read(0)
  if lastframe==frame and (math.abs(x-lastx)>2 or math.abs(y-lasty)>2) then return release() end
  lastx,lasty,lastframe=x,y,frame
  local tr,where=r.GetThingFromPoint(x,y)
  if not tr or not where:match('^mcp%.fxembed') then return release() end
  local idx=read(2)
  if tonumber(where:match('^mcp%.fxembed (%d+)'))~=idx then return release() end
  if r.GetMediaTrackInfo_Value(tr,'IP_TRACKNUMBER')-1~=read(1) or idx<0 or idx>=r.TrackFX_GetCount(tr) then return release() end
  local _,name=r.TrackFX_GetNamedConfigParm(tr,idx,'fx_ident')
  if not name or not name:find('Ruby 388 EQ.jsfx',1,true) then return release() end
  local h=r.JS_Window_FromPoint(x,y)
  if not h or r.JS_Window_GetClassName(h)~='REAPERMCPDisplay' then return release() end
  if window~=h or track~=tr or fx~=idx or zone~=key then
    release()
    if r.JS_WindowMessage_Intercept(h,msg,false)~=1 then return end
    window,track,fx,zone=h,tr,idx,key
    local _,_,time=r.JS_WindowMessage_Peek(h,msg)
    stamp=time
    if key>=19 and key%3==1 then
      extra=r.JS_WindowMessage_Intercept(h,horizontal,false)==1
      if extra then prevH=select(3,r.JS_WindowMessage_Peek(h,horizontal)) end
    end
    return
  end
  local ok,pass,time,keys,delta=r.JS_WindowMessage_Peek(h,msg)
  local sideways=false
  if extra then
    local got,pas,ts,mods,d=r.JS_WindowMessage_Peek(h,horizontal)
    if got and not pas and ts~=prevH and d and d~=0 then
      prevH=ts
      sideways=true delta=d keys=mods
    end
  end
  if not sideways then
    if not ok or pass or time==stamp or not delta or delta==0 then return end
    stamp=time
  end
  hideHint()
  local fine=(math.floor(read(4))&8)~=0
  if (sideways or fine or (r.JS_Mouse_GetState(8)&8)~=0 or ((keys or 0)&4)~=0) and key>=19 and key%3==1 then key=key+1 fine=false end
  local param=key-1
  if r.TrackFX_GetNumParams(tr,idx)<30 then return release() end
  local value,lo,hi=r.TrackFX_GetParam(tr,idx,param)
  local dir=delta>0 and 1 or -1
  local steps=math.max(1,math.min(4,math.abs(delta)/120))
  local v
  if key==7 then v=value+dir
  elseif key==20 or key==29 then v=dir>0 and 1 or 0
  elseif key==23 or key==26 then v=math.floor((value+dir*steps*(fine and .01 or .1))*100+.5)/100
  elseif (key<=6 and key%2==0) or (key>=18 and key%3==1) then
    v=value+dir*steps*(hi-lo)/(fine and 300 or 60)
    
  else v=math.floor((value+dir*steps*(fine and .1 or .5))*10+.5)/10 end
  v=math.min(hi,math.max(lo,v))
  if v~=value then
    r.TrackFX_SetParam(tr,idx,param,v)
    r.TrackFX_EndParamEdit(tr,idx,param)
  end
end
local function tick() popupTick() poll() hint() r.defer(tick) end
tick()
