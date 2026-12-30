-- Ruby Console drawers 1.0.0 | macOS
local r=reaper
if not r.APIExists('JS_WindowMessage_Intercept') then return end
local _,_,sec,cmd=r.get_action_context()
local theme=r.GetResourcePath()..'/ColorThemes/Drawer - Prism Sync - Copper - REC Rim - Prism Rec Lift Ring - Ruby Digital 0.9.52.ReaperThemeZip'
local clean
if cmd and cmd>0 then r.SetToggleCommandState(sec,cmd,1) end
r.atexit(function()
 if clean then clean() end
 if cmd and cmd>0 then r.SetToggleCommandState(sec,cmd,0) end
end)
local function wait() r.defer(function() startRubyDrawers() end) end
function startRubyDrawers()
local p=r.EnumProjects(-1,'')
if not p or r.GetLastColorThemeFile()~=theme or r.CountTracks(p)==0 or r.GetToggleCommandStateEx(0,40078)==0 then return wait() end
local dock=r.JS_Window_FindChild(r.GetMainHwnd(),'REAPER_dock',true)
local master=r.GetMasterTrack(p)
local first=r.GetTrack(p,0)
local function tracks(fn)
 fn(master,true)
 for i=0,r.CountTracks(p)-1 do fn(r.GetTrack(p,i),false) end
end
local function rect(t)
 local _,v=r.GetSetMediaTrackInfo_String(t,'P_UI_RECT:mcp.mute','',false)
 local x,y,w,h=v:match('(-?%d+) (-?%d+) (%d+) (%d+)')
 if x then return tonumber(x),tonumber(y),tonumber(w),tonumber(h) end
end
local _,_,_,hh=rect(first)
if not dock or not hh or hh<10 or r.GetMediaTrackInfo_Value(first,'I_MCPH')<=0 then return wait() end
local s=hh/20
local function round(v) return math.floor(v+.5) end
local function H() return r.GetMediaTrackInfo_Value(first,'I_MCPH') end
local locked=false
local function unlock()
 if locked then r.JS_WindowMessage_Release(dock,'WM_LBUTTONDOWN') locked=false end
end
local function guard(x,y)
 local _,a,b=r.JS_Window_GetClientRect(dock)
 local here=b and math.abs(y-b)<=7*s and r.JS_Window_FromPoint(x,y)==dock
 if here and not locked then locked=r.JS_WindowMessage_Intercept(dock,'WM_LBUTTONDOWN',false)==1
 elseif not here then unlock() end
end
local function resize(h)
 local diff=H()-round(h*s)
 if diff==0 then return end
 local function msg(name,key,y) r.JS_WindowMessage_Send(dock,name,key,0,180,y) end
 unlock()
 msg('WM_LBUTTONDOWN',1,2)
 msg('WM_MOUSEMOVE',1,2+diff)
 msg('WM_LBUTTONUP',0,2)
end
local phase={0,1,4,7,10,13,15,17,18}
local n,j=0,0
local out=0
local lidStep,lidTarget,lidMotion=8,8,nil
local memory=tonumber(r.GetExtState('RubyConsoleDrawers','rows')) or 2
local rows=math.min(2,math.max(0,tonumber(r.GetExtState('RubyWorkspace','nameRows')) or 1))
local tape=r.GetExtState('RubyWorkspace','tapeMode')=='1'
local function limit()
 local _,l,t,a,b=r.JS_Window_GetClientRect(r.GetMainHwnd())
 return math.max(0,math.floor((math.abs(t-b)/s-542-235-16*(tape and rows+1 or 0))/18))
end
local ids={}
for k=0,4096 do
 local name,desc=r.ThemeLayout_GetParameter(k)
 if not name then break end
 ids[name]=k
end
local lift=ids.rubyMG
if not lift or not ids.rubyAll or not ids.rubyGap6 then return wait() end
local state,high={},0
local countAtStart=r.CountTracks(p)
local function eligible(t)
 local _,v=r.GetSetMediaTrackInfo_String(t,'P_MCP_LAYOUT','',false)
 return v=='' or v=='A' or v:match('^Slide[0-8]$') or v:match('^Bank%d+Slide[0-8]$')
end
tracks(function(t,m) if not m and eligible(t) then state[t]={n=0,j=8} end end)
local function expanded()
 if out==0 then return false end
 for _,v in pairs(state) do if v.j~=0 or v.n~=math.min(memory,limit())*18 then return false end end
 return true
end
local function apply()
 high=out
 for _,v in pairs(state) do high=math.max(high,v.n) end
 high=high+18-phase[lidStep+1]
 r.SetExtState('RubyPull','rise',tostring(high),false)
 r.SetExtState('RubyPull','unfold',tostring(18-phase[lidStep+1]),false)
  resize(521+high+16*(tape and rows+1 or 0))
 r.ThemeLayout_SetParameter(ids.rubyLines,tape and rows+1 or 0,false)
 r.ThemeLayout_SetParameter(ids.rubyTape,tape and 1 or 0,false)
 local bank,count={},0
 r.ThemeLayout_SetParameter(ids.rubyAll,expanded() and 1 or 0,false)
 r.ThemeLayout_SetParameter(lift,high-out,false)
 r.ThemeLayout_SetParameter(ids.rubySpin,round(out*.4)%16,false)
 tracks(function(t,m)
  local layout,ratio='',math.max(0,out-.5)/(165+out)
  if not m then
   local v=state[t]
   if not v then return end
   local gap=high-v.n-18+phase[v.j+1]
   if not bank[gap] and count>=6 then
    local delta,best=math.huge,1
    for g,id in pairs(bank) do if math.abs(g-gap)<delta then delta,best=math.abs(g-gap),id end end
    bank[gap]=best
   end
   if not bank[gap] then
    count=count+1
    bank[gap]=count
    r.ThemeLayout_SetParameter(ids['rubyGap'..count],gap,false)
   end
   layout='Bank'..bank[gap]..'Slide'..v.j
   ratio=v.n/(165+v.n)
  end
  local _,old=r.GetSetMediaTrackInfo_String(t,'P_MCP_LAYOUT','',false)
  if m and old~="" and old~="A" then return end
  if old~=layout then r.GetSetMediaTrackInfo_String(t,'P_MCP_LAYOUT',layout,true) end
  r.SetMediaTrackInfo_Value(t,'F_MCP_FXSEND_SCALE',1)
  r.SetMediaTrackInfo_Value(t,'F_MCP_SENDRGN_SCALE',ratio)
 end)
 r.ThemeLayout_RefreshAll()
 r.TrackList_AdjustWindows(false)

end
local drag,anim,prev,motion
local function setLid(step,stamp)
 lidTarget=step
 r.SetExtState("RubyPull","all",step==0 and "1" or "0",false)
 lidMotion={a=lidStep,b=step,t=stamp or r.time_precise()}
end
local function inputsUp() return lidTarget==0 end
local function paint()
 r.SetExtState('RubyPull','all',inputsUp() and '1' or '0',false)
 r.SetExtState('RubyPull','master',out..' '..(motion and 0 or 1),false)
 r.SetExtState('RubyPull','ready',lidMotion and '0' or '1',false)
 for t,v in pairs(state) do
  if r.ValidatePtr2(p,t,'MediaTrack*') then
   r.SetExtState('RubyPull',tostring(math.floor(r.GetMediaTrackInfo_Value(t,'IP_TRACKNUMBER'))),v.n..' '..phase[v.j+1]..' '..((v.anim or (drag and drag.moved and (drag.all or drag.track==t))) and 0 or 1),false)
  end
 end
 for _,bank in ipairs({'RubyInput100','Ruby160v1','Ruby388Hover102','RubySSLremote1','RubyBusInput100'}) do
  r.gmem_attach(bank)
  for t,v in pairs(state) do r.gmem_write(890099+r.GetMediaTrackInfo_Value(t,"IP_TRACKNUMBER"),math.floor(v.n/2)%9) end
 end
end
local saved,rev={},-1
local function snapshot()
 if rev==r.GetProjectStateChangeCount(p) then return end
 rev=r.GetProjectStateChangeCount(p)
 saved={}
 tracks(function(t) saved[t]=r.IsTrackSelected(t) end)
end
local function preserve()
 for t,v in pairs(saved) do if r.ValidatePtr2(p,t,'MediaTrack*') and r.IsTrackSelected(t)~=v then r.SetTrackSelected(t,v) end end
end
local targetTrack
local clearNames,paintNames=dofile(r.GetResourcePath()..'/Scripts/Ruby Console - Names.lua')(r,p,master,s,rect,tracks)
local function hit(x,y)
 local t=r.GetThingFromPoint(x,y)
 if not t then
  local w=r.JS_Window_FromPoint(x,y)
  if not w or r.JS_Window_GetClassName(w)~="REAPERMCPDisplay" then return end
  local _,by=rect(first)
  if not by or y<by or y>by+(190+high)*s then return end
  for i=0,r.CountTracks(p)-1 do
   local tr=r.GetTrack(p,i)
   local ax,_,width=rect(tr)
   if ax and width>0 and x>=ax and x<ax+78*s then t=tr break end
  end
  if not t then return end
 end
 local a,b,w,h=rect(t)
 if not a or w==0 then return end
 local m=t==master
 local iy=(b-y)/s
 if tape and iy>=296 and iy<302 then targetTrack=t return 'height' end
 if iy>=302 and iy<=326+16*(tape and rows+1 or 0) then
  if m or not tape then return end
  if r.JS_Mouse_GetState(8)&8~=0 then targetTrack=t return 'editname' end
 end
 if m then
  if (x-a)/s>=82 and (x-a)/s<120 and y<=b and y>b-h then return 'all' end
  if math.abs((x-a)/s-60)<51 then
    if math.abs((y-b)/s-8-out)<=6 then return 'output' end
    if math.abs((y-b)/s-174-high)<=6 then return 'allinputs' end
  end
  return
 end
 if not state[t] then return end
 targetTrack=t
 local n,j=state[t].n,state[t].j
 local dist=(y-b)/s
 if math.abs((x-a)/s-(m and 60 or 39))>40 then return end
 -- y grows upward on macOS. Reserve the lip above the send roller.
 local lip=dist-(8+n)
 if lip>=-5.5 and lip<=9.5 then return 'send' end

end
local function launch(g,value)
 for t,v in pairs(state) do
  if g.all or t==g.track then
   local key=g.k=='send' and 'n' or 'j'
   v.anim={key=key,a=v[key],b=value,start=r.time_precise()}
  end
 end
end
-- While over a roller, reserve the press before REAPER can open its FX.
local recent
-- The first click moves the roller. Keep its original screen position for the second.
local function match(x,y)
 if recent and r.time_precise()-recent.when<=.40 and math.abs(x-recent.x)<=5*s and math.abs(y-recent.y)<=5*s then
  local w=r.JS_Window_FromPoint(x,y)
  if w and r.JS_Window_GetClassName(w)=='REAPERMCPDisplay' then
   targetTrack=recent.track
   return recent.k
  end
 end
end
local function roller(x,y) return match(x,y) or hit(x,y) end
local function click(g,value)
 if not g.all then recent={x=g.x,y=g.y,when=r.time_precise(),track=g.track,k=g.k,value=value} end
 launch(g,g.value or value)
end
local hook,stamp,dbl,ds
local function drop()
 if hook and r.JS_Window_IsWindow(hook) then
  r.JS_WindowMessage_Release(hook,'WM_LBUTTONDOWN')
  if dbl then r.JS_WindowMessage_Release(hook,'WM_LBUTTONDBLCLK') end
 end
 hook=nil
end
local menuHook,stampRight
local function unmenu()
 if menuHook and r.JS_Window_IsWindow(menuHook) then
  for _,msg in ipairs({'WM_RBUTTONDOWN','WM_RBUTTONUP','WM_CONTEXTMENU'}) do r.JS_WindowMessage_Release(menuHook,msg) end
 end
 menuHook=nil
end
local function labelSwitch(x,y)
 local w=r.JS_Window_FromPoint(x,y)
 if menuHook and w==menuHook then
  local ok,_,ts=r.JS_WindowMessage_Peek(w,'WM_RBUTTONUP')
  if ok and ts~=stampRight then
   stampRight=ts
   tape=not tape
   r.SetExtState('RubyWorkspace','tapeMode',tape and '1' or '0',true)
   return true
  end
 end
 if r.JS_Mouse_GetState(3)~=0 then return false end
 local t=r.GetThingFromPoint(x,y)
 local valid=false
 if t and w and r.JS_Window_GetClassName(w)=='REAPERMCPDisplay' then
  local a,b,width=rect(t)
  if b and width>0 then
   local iy=(b-y)/s
   valid=iy>=302 and iy<=326+16*(tape and rows+1 or 0)
  end
 end
 if not valid or w~=menuHook then unmenu() end
 if valid and not menuHook then
  if r.JS_WindowMessage_Intercept(w,'WM_RBUTTONUP',false)==1 then
   menuHook=w
   r.JS_WindowMessage_Intercept(w,'WM_RBUTTONDOWN',false)
   r.JS_WindowMessage_Intercept(w,'WM_CONTEXTMENU',false)
   local _,_,ts=r.JS_WindowMessage_Peek(w,'WM_RBUTTONUP')
   stampRight=ts
  end
 end
 return false
end

clean=function() unmenu() unlock() drop() clearNames() end
local function latch(x,y,down)
 if hook then
  local ok,pass,ts=r.JS_WindowMessage_Peek(hook,'WM_LBUTTONDOWN')
  local got,through,ts2
  if dbl then got,through,ts2=r.JS_WindowMessage_Peek(hook,'WM_LBUTTONDBLCLK') end
  if (ok and not pass and ts~=stamp) or (got and not through and ts2~=ds) then
   stamp,ds=ts,ts2
   return roller(x,y)
  end
 end
 if down then return end
 if hook and match(x,y) then return end
 local k=roller(x,y)
 if not k then if hook then drop() end return end
 local w=r.JS_Window_FromPoint(x,y)
 if not w or r.JS_Window_GetClassName(w)~='REAPERMCPDisplay' then drop() return end
 if w~=hook then
  drop()
  if r.JS_WindowMessage_Intercept(w,'WM_LBUTTONDOWN',false)~=1 then return end
  hook=w
  dbl=r.JS_WindowMessage_Intercept(w,'WM_LBUTTONDBLCLK',false)==1
  if dbl then ds=select(3,r.JS_WindowMessage_Peek(w,'WM_LBUTTONDBLCLK')) end
  stamp=select(3,r.JS_WindowMessage_Peek(w,'WM_LBUTTONDOWN'))
 end

end
local previousPress=r.GetExtState('RubySide','pullEvent')
local function loop()
 
 if r.EnumProjects(-1,'')~=p or r.GetLastColorThemeFile()~=theme or not r.JS_Window_IsWindow(dock) or r.CountTracks(p)~=countAtStart or not r.ValidatePtr2(p,first,'MediaTrack*') or r.GetToggleCommandStateEx(0,40078)==0 then
  clean() clean=nil return wait()
 end
 if rev~=r.GetProjectStateChangeCount(p) then
  for t in pairs(state) do if not r.ValidatePtr2(p,t,'MediaTrack*') then clean() clean=nil return wait() end end
 end
 local down=r.JS_Mouse_GetState(1)==1
 local x,y=r.GetMousePosition()
 guard(x,y)
 local k
 local ev=r.GetExtState('RubySide','pullEvent')
 local newPress=ev~=previousPress
 local captured=r.GetExtState('RubySide','pullCapture')=='1'
 if captured and (newPress or drag and drag.native) then
  down=r.GetExtState('RubySide','pullHeld')=='1'
 end
 if newPress then
  previousPress=ev
  local a,b,kind,no=ev:match(' (%-?%d+) (%-?%d+) (%d+) (%d+)$')
  if a then x,y=tonumber(a),tonumber(b) end
  targetTrack=tonumber(no)==0 and master or r.GetTrack(p,tonumber(no)-1)
  if targetTrack==master or state[targetTrack] then k=({[0]='send',[1]='input',[2]='output',[7]='allinputs',[14]='xlr'})[tonumber(kind)] end
 elseif not drag then k=latch(x,y,down) end
 if captured and not newPress and not drag and (k or down and not prev) then
  local region=k or roller(x,y)
  if region=='input' or region=='send' or region=='output' or region=='allinputs' then k=nil prev=down end
 end
 if k or (down and not prev) then
  local twice=match(x,y) and recent
  k=k or roller(x,y)
  recent=nil
  if k then
   local v=state[targetTrack]
   drag={native=newPress,rows=rows,x=x,y=y,k=k,n=v and v.n or 0,track=targetTrack,all=twice~=nil,value=twice and twice.value}
  end
 end
 local dirty,done=labelSwitch(x,y),false
 if drag then
  if not drag.native then preserve() end
  local delta=(y-drag.y)/s
  if drag.k=='height' then
   local new=math.min(2,math.max(0,round(drag.rows+delta/16)))
   if new~=rows then rows=new dirty=true end
  end
  if drag.k=='send' and (drag.moved or math.abs(delta)>=4) then
   drag.moved=true
   local d=math.min(limit()*18,math.max(0,round(drag.n+delta)))
   for t,v in pairs(state) do
    if drag.all or t==drag.track then v.anim=nil if v.n~=d then v.n=d dirty=true end end
   end
  end
  if not down then
   local v=state[drag.track]
   if drag.k=='height' then
    r.SetExtState('RubyWorkspace','nameRows',tostring(rows),true)
   elseif drag.k=='editname' then
    local _,old=r.GetSetMediaTrackInfo_String(drag.track,'P_NAME','',false)
    local ok,val=r.GetUserInputs('Ruby Console',1,'Track name,extrawidth=180',old)
    if ok and val~=old and r.ValidatePtr2(p,drag.track,'MediaTrack*') then
     r.GetSetMediaTrackInfo_String(drag.track,'P_NAME',val,true)
     r.Undo_OnStateChangeEx2(p,'Ruby: rename channel',1,-1)
     r.UpdateArrange()
    end
   elseif drag.k=='all' then
    local close=expanded() or (motion and motion.all and motion.b>0)
    local rows=close and 0 or 18*math.min(memory,limit())
    local now=r.time_precise()
    motion={a=out,b=close and 0 or rows,t=now,all=true}
    setLid(close and 8 or 0,now)
    for _,q in pairs(state) do
     q.anim={key='n',a=q.n,b=rows,start=now}
    end
   elseif drag.k=='xlr' then
    if drag.track==master and inputsUp() and not lidMotion then
     r.Main_OnCommandEx(42235,0,p) -- Track: View routing and I/O for master track
    end
   elseif drag.k=='allinputs' then
    setLid(inputsUp() and 8 or 0)
   elseif drag.k=='output' then
    motion={a=out,b=(motion and motion.b or out)>0 and 0 or 38,t=r.time_precise()}
   elseif drag.k=='input' then click(drag,v.j>=4 and 0 or 8)
   elseif drag.moved then
    local nr=v.n<9 and 0 or math.min(limit(),math.max(2,round(v.n/18)))
    if nr>0 then memory=nr r.SetExtState('RubyConsoleDrawers','rows',tostring(memory),true) end
    launch(drag,18*nr)
   else click(drag,v.n>0 and 0 or math.min(limit(),memory)*18) end
   drag=nil
  end
 elseif not down then snapshot() end
 local clock=r.time_precise()
 if lidMotion then
  local u=math.min(1,math.max(0,(clock-lidMotion.t)/.72))
  local j=round(lidMotion.a+(lidMotion.b-lidMotion.a)*u*u*(3-2*u))
  if j~=lidStep then
   lidStep=j
   for _,q in pairs(state) do q.j=j end
   dirty=true
  end
  if u>=1 then lidMotion=nil done=true end
 end
 if motion then
  local u=math.min(1,(clock-motion.t)/.72)
  out=round(motion.a+(motion.b-motion.a)*u*u*(3-2*u))
  dirty=true
  if u==1 then motion=nil done=true end
 end
 for _,v in pairs(state) do
  local a=v.anim
  if a then
   local u=math.min(1,(clock-a.start)/.72)
   if a.j0 then v.j=round(a.j0+(a.j1-a.j0)*u*u*(3-2*u)) end
   local z=round(a.a+(a.b-a.a)*u*u*(3-2*u))
   dirty=dirty or a.j0 or v[a.key]~=z
   v[a.key]=z
   if u==1 then v.anim=nil done=true end
  end
 end
 if dirty or done then paint() apply() end

 paintNames(tape and rows or 0,tape,dirty)
 prev=down
 r.defer(loop)
end
apply()
r.defer(function() paint() snapshot() loop() end)

end
wait()
