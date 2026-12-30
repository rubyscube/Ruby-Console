-- Ruby Bus Input 1.2.1 | Run again to stop.
local r=reaper
if not r.APIExists('JS_WindowMessage_Intercept') then
  r.MB('This action needs js_ReaScriptAPI.', 'Ruby Bus Input',0)
  return
end
local _,_,section,command=r.get_action_context()
local function state(n)
  if command and command>0 then
    r.SetToggleCommandState(section,command,n)
    r.RefreshToolbar2(section,command)
  end
end
r.gmem_attach('RubyBusInput100')
local read=r.gmem_read
-- Embedded hints use reserved words 66..69 in this module's gmem.
local hints={'Trim - level before processing','High-pass - cut lows, minimum is off','Width - 100% is unchanged','Mono low - narrow bass below this Hz','Drive - transformer color, auto level','FLIP - swap L/R. Right-click for pinball','Threshold','MONO active - click to return to stereo','Auto Gain - click GR to match level'}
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
 if now-tt<.7 then return end
 if now-tt>3 then
  if visible then r.TrackCtl_SetToolTip('',0,0,false) visible=nil end
  return
 end
 local tr,where=r.GetThingFromPoint(x,y)
 if not tr or tonumber((where or ''):match('^mcp%.fxembed (%d+)'))~=read(68)
  or (tr==r.GetMasterTrack(0) and 0 or r.GetMediaTrackInfo_Value(tr,'IP_TRACKNUMBER'))~=read(67)
  or (r.JS_Mouse_GetState and r.JS_Mouse_GetState(3)~=0) then return hideHint() end
 if not visible then
  r.TrackCtl_SetToolTip(k==7 and string.format("Threshold %.1f dBFS",read(70)) or hints[k],x+15,y+(r.GetOS():match('OSX') and 18 or -18),false)
  visible=true
 end
end
local function step(tr,idx,d)
 local hi=r.TrackFX_GetParam(tr,idx,8)
 local lo=r.TrackFX_GetParam(tr,idx,9)
 local v=math.max(-48,math.min(0,math.floor((hi+lo+d)*10+.5)/10))
 for i=8,9 do
  local target=i==8 and math.max(-24,v) or math.min(0,v+24)
  if math.abs(target-r.TrackFX_GetParam(tr,idx,i))>.00001 then
   r.TrackFX_SetParam(tr,idx,i,target)
   r.TrackFX_EndParamEdit(tr,idx,i)
  end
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
-- The 255-byte array begins with VK 1 at Lua index 1.
local keys={37,39,32,27}
local blocked={37,39,32,27,38,40}
local previous,spaceUntil,escUntil=0,0,0
local active=false
local function capture(on)
 if on==active then return end
 for _,key in ipairs(blocked) do r.JS_VKeys_Intercept(key,on and 1 or -1) end
 active=on
 previous,spaceUntil,escUntil=r.time_precise(),0,0
 if not on then r.gmem_write(61203,0) r.gmem_write(61204,0) end
end

local function updateKeys()
 local now=r.time_precise()
 local age=now-r.gmem_read(61200)
 local play=age>=0 and age<.15 and r.gmem_read(61200)>0
 if play then
  local fg=r.JS_Window_GetForeground()
  local focus=r.JS_Window_GetFocus()
  play=fg~=nil and focus~=nil and (fg==r.GetMainHwnd() or r.JS_Window_GetTitle(fg)=='Mixer')
  if play then
   local cls=r.JS_Window_GetClassName(focus) or ''
   if cls:lower():find('edit') then play=false end
  end
 end
 capture(play)
 if active then
  local mask=0
  local pressed=r.JS_VKeys_GetState(0)
  local down=r.JS_VKeys_GetDown and r.JS_VKeys_GetDown(previous) or pressed
  previous=now
  if down:byte(32)==1 then spaceUntil=now+.075 end
  if down:byte(27)==1 then escUntil=now+.075 end
  for i,k in ipairs(keys) do
   if (pressed:byte(k) or 0)>0 then mask=mask|(1<<(i-1)) end
  end
  if now<spaceUntil then mask=mask|4 end
  if now<escUntil then mask=mask|8 end
  r.gmem_write(61203,mask) r.gmem_write(61204,now)
 end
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
  if not (ident or ''):find('Ruby Bus Input.jsfx',1,true) or r.JS_Mouse_GetState(3)~=0 then return end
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
r.atexit(function() unhookPopup()  capture(false) hideHint() release() state(0) end)
state(1)
local lastx,lasty,lastframe
local function poll()
 if r.JS_Mouse_GetState and r.JS_Mouse_GetState(3)~=0 then return release() end
  local now=r.time_precise()
  local key=read(3)
  if key<1 or key>7 or now-read(0)>0.125 or now<read(0)-0.01 then return release() end
  local x,y=r.GetMousePosition()
  -- Drop an old hit if the cursor has moved before the next JSFX redraw.
  local frame=read(0)
  if lastframe==frame and (math.abs(x-lastx)>2 or math.abs(y-lasty)>2) then return release() end
  lastx,lasty,lastframe=x,y,frame
  local tr,where=r.GetThingFromPoint(x,y)
  if not tr or not where:match('^mcp%.fxembed') then return release() end
  local idx=read(2)
  if tonumber(where:match('^mcp%.fxembed (%d+)'))~=idx then return release() end
  if (tr==r.GetMasterTrack(0) and 0 or r.GetMediaTrackInfo_Value(tr,'IP_TRACKNUMBER'))-1~=read(1) or idx<0 or idx>=r.TrackFX_GetCount(tr) then return release() end
  local _,name=r.TrackFX_GetNamedConfigParm(tr,idx,'fx_ident')
  if not name or not name:find('Ruby Bus Input.jsfx',1,true) then return release() end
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
  if key==7 then
    local fine=(math.floor(read(4))&8)~=0
    step(tr,idx,(delta>0 and 1 or -1)*math.max(1,math.min(4,math.abs(delta)/120))*(fine and .1 or .5))
    return
  end
  local param=key==6 and 8 or key-1
  local fine=(math.floor(read(4))&8)~=0
  local value=r.TrackFX_GetParamNormalized(tr,idx,param)
  local steps=math.max(1,math.min(4,math.abs(delta)/120))
  local range=({240,136,150,211,100,240})[key]
  local inc=fine and 1 or ({5,2,2,5,2,5})[key]
  local v=math.min(1,math.max(0,(math.floor(value*range+.5)+(delta>0 and 1 or -1)*steps*inc)/range))
  if v~=value then
    r.TrackFX_SetParamNormalized(tr,idx,param,v)
    r.TrackFX_EndParamEdit(tr,idx,param)
  end
end
-- Accelerate only visible Ruby clip meters while running. Native refresh is the fallback.
local targets,nextScan={},0
local function scanMeters(now)
 local found={}
 local game=math.abs(now-read(61200))<.18
 local function scan(parent)
  local _,windows=r.JS_Window_ListAllChild(parent)
  for addr in (windows or ''):gmatch('[^,]+') do
   local h=r.JS_Window_HandleFromAddress(tonumber(addr))
   if h and r.JS_Window_GetClassName(h)=='REAPERMCPDisplay' and r.JS_Window_IsVisible(h) then
    local _,w,height=r.JS_Window_GetClientSize(h)
    local seen={}
    for x=16,w-1,32 do
     local sx,sy=r.JS_Window_ClientToScreen(h,x,18)
     local tr=r.GetThingFromPoint(sx,sy)
     if tr and not seen[tr] then
      local id=tr==r.GetMasterTrack(0) and 0 or r.GetMediaTrackInfo_Value(tr,'IP_TRACKNUMBER')
      if math.abs(now-read(200+id))<.32 then
       local top,bottom,fx
       for y=10,height-1,18 do
        local ax,ay=r.JS_Window_ClientToScreen(h,x,y)
        local t,c=r.GetThingFromPoint(ax,ay)
        local slot=t==tr and tonumber((c or ''):match('^mcp%.fxembed (%d+)'))
        if slot and (slot==fx or (not fx and select(2,r.TrackFX_GetNamedConfigParm(tr,slot,'fx_ident')):find('Ruby Bus Input.jsfx',1,true) and r.TrackFX_GetEnabled(tr,slot) and (r.TrackFX_GetParam(tr,slot,7)>.5 or (game and id==read(61205) and slot==read(61206))))) then
         top=top or y;bottom=y;fx=slot
        elseif top then break end
       end
       if top then
        seen[tr]=true
        local width=math.max(80,r.GetMediaTrackInfo_Value(tr,'I_MCPW'))
        found[#found+1]={h,math.max(0,x-32),math.max(0,(game and id==read(61205)) and top-18 or bottom-30),math.min(w,x+width),math.min(height,bottom+18),id}
       end
      end
     end
    end
   end
  end
 end
 scan(r.GetMainHwnd())
 local mix=r.JS_Window_Find('Mixer',true)
 if mix and not r.JS_Window_GetParent(mix) then scan(mix) end
 return found
end
local function meters()
 local now=r.time_precise()
 if ((r.GetPlayState()&1)==0 and math.abs(now-read(61200))>.18) or math.abs(now-read(99))>.35 then nextScan=0;return end
 if now>=nextScan then
  targets=scanMeters(now)
  nextScan=now+.40
 end
 for _,a in ipairs(targets) do
  if math.abs(now-read(200+a[6]))<.32 and r.JS_Window_IsWindow(a[1]) then
   r.JS_Window_InvalidateRect(a[1],a[2],a[3],a[4],a[5],false)
  end
 end
end

local meterOK=true
local lastGame=false
local function tick()
 if r.JS_VKeys_Intercept and r.JS_VKeys_GetState then updateKeys() end
 poll()
 hint()
 local playing=math.abs(r.time_precise()-read(61200))<.18
 if lastGame~=playing then nextScan=0 lastGame=playing end
 if meterOK then meterOK=pcall(meters) end
 popupTick()
 r.defer(tick)
end
tick()
