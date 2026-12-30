-- Ruby 160 1.0.0 | Run again to stop.
local r=reaper
if not r.APIExists('JS_WindowMessage_Intercept') then
  r.MB('This action needs js_ReaScriptAPI.', 'Ruby 160',0)
  return
end
local _,_,section,command=r.get_action_context()
local function state(n)
  if command and command>0 then
    r.SetToggleCommandState(section,command,n)
    r.RefreshToolbar2(section,command)
  end
end
r.gmem_attach('Ruby160v1')
local read=r.gmem_read
-- Embedded hints use reserved words 66..69 in this module's gmem.
local hints={[1]='Threshold - level where compression starts',[2]='Ratio - compression strength',[3]='Output - level after compression',[4]='Knee - EASY gradual, HARD abrupt'}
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
local function release()
  if window then
    if r.JS_Window_IsWindow(window) then if r.JS_WindowMessage_PassThrough then r.JS_WindowMessage_PassThrough(window,msg,true) end r.JS_WindowMessage_Release(window,msg) end
    window=nil
  end
end
r.atexit(function() hideHint() release() state(0) end)
state(1)
local lastx,lasty,lastframe
local function poll()
 if r.JS_Mouse_GetState and r.JS_Mouse_GetState(3)~=0 then return release() end
  local now=r.time_precise()
  local key=read(3)
  if key<1 or key>3 or now-read(0)>0.125 or now<read(0)-0.01 then return release() end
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
  if not name or not name:find('Ruby 160.jsfx',1,true) then return release() end
  local h=r.JS_Window_FromPoint(x,y)
  if not h or r.JS_Window_GetClassName(h)~='REAPERMCPDisplay' then return release() end
  if window~=h or track~=tr or fx~=idx or zone~=key then
    release()
    if r.JS_WindowMessage_Intercept(h,msg,false)~=1 then return end
    window,track,fx,zone=h,tr,idx,key
    local _,_,time=r.JS_WindowMessage_Peek(h,msg)
    stamp=time
    return
  end
  local ok,pass,time,keys,delta=r.JS_WindowMessage_Peek(h,msg)
  if not ok or pass or time==stamp or not delta or delta==0 then return end
  stamp=time
  hideHint()
  local param=key-1
  local fine=(math.floor(read(4))&8)~=0
  local value=r.TrackFX_GetParamNormalized(tr,idx,param)
  local direction=delta>0 and 1 or -1
  local v
  if key==2 then
    local slope=value*2
    local angle=slope<=1 and slope*0.75 or 0.75+(slope-1)*0.25
    angle=angle+direction/(fine and 480 or 48)
    if math.abs(angle-0.75)<0.001 then angle=0.75 end
    v=(angle<=0.75 and angle/0.75 or 1+4*(angle-0.75))/2
  else
    local ticks=key==1 and 600 or 400
    v=(math.floor(value*ticks+0.5)+direction*(fine and 1 or 5))/ticks
  end
  v=math.min(1,math.max(0,v))
  if v~=value then
    r.TrackFX_SetParamNormalized(tr,idx,param,v)
    r.TrackFX_EndParamEdit(tr,idx,param)
  end
end
local function tick() poll() hint() r.defer(tick) end
tick()
