-- Ruby Mixer Folders 1.2. Run again to stop.
local r=reaper
local _,_,sec,id=r.get_action_context()
local function toggle(v)
 if id and id>0 then r.SetToggleCommandState(sec,id,v) r.RefreshToolbar2(sec,id) end
end
if not r.JS_WindowMessage_Intercept then return end
local down,up='WM_LBUTTONDOWN','WM_LBUTTONUP'
local hooks={}
local function clear()
 for h in pairs(hooks) do
  if r.JS_Window_IsWindow(h) then
   r.JS_WindowMessage_Release(h,down)
   r.JS_WindowMessage_Release(h,up)
  end
 end
 hooks={}
end
local function scan(parent)
 local _,list=r.JS_Window_ListAllChild(parent)
 for a in list:gmatch('[^,]+') do
  local h=r.JS_Window_HandleFromAddress(tonumber(a))
  if h and not hooks[h] and r.JS_Window_GetClassName(h)=='REAPERMCPDisplay' and r.JS_Window_IsVisible(h) then
   if r.JS_WindowMessage_Intercept(h,down,true)==1 then
    if r.JS_WindowMessage_Intercept(h,up,true)==1 then
     hooks[h]={start=r.time_precise()}
    else r.JS_WindowMessage_Release(h,down) end
   end
  end
 end
end
local function at(h,x,y)
 local sx,sy=r.JS_Window_ClientToScreen(h,x,y)
 local t,c=r.GetThingFromPoint(sx,sy)
 if t and (c=='mcp.label' or c=='mcp.trackidx') and t~=r.GetMasterTrack(0) then return t end
end
local setup=dofile(r.GetResourcePath()..'/Scripts/Ruby Console - Projects.lua')
local function finish(h,s,x,y)
 local g=s.gesture
 s.gesture=nil
 if not g or math.abs(x-g.x)<15 or r.time_precise()-g.time>10 then return end
 if r.GetPlayState()&4~=0 or r.JS_Mouse_GetState(60)~=0 or r.EnumProjects(-1)~=g.proj then return end
 local target
 for _,a in ipairs(g.columns) do
  if x>a.x+.16*a.w and x<a.x+.84*a.w and y>=a.y and y<a.y+a.h then target=a.t break end
 end
 if not target or g.set[target] or not r.ValidatePtr2(0,target,'MediaTrack*') then return end
 local hit=at(h,x,y)
 if not hit or (hit~=target and not g.set[hit]) or r.CountTracks(0)~=g.count then return end
 -- Carry complete subtrees. The destination cannot be inside any of them.
 local moving,rest,group,parents={},{},{},{}
 for _,t in ipairs(g.order) do
  if not r.ValidatePtr2(0,t,'MediaTrack*') then return end
  local parent=g.parents[t]
  if g.set[t] or moving[parent] then
   moving[t]=true
   group[#group+1]=t
   parents[t]=moving[parent] and parent or target
  else
   rest[#rest+1]=t
   parents[t]=parent
  end
 end
 if moving[target] or #group==0 then return end
 local order,depth={},{}
 for _,t in ipairs(rest) do
  order[#order+1]=t
  if t==target then for _,child in ipairs(group) do order[#order+1]=child end end
 end
 -- Refuse unrelated reorder or replacement during the drag.
 local j,k=0,0
 for i=0,g.count-1 do
  local t=r.GetTrack(0,i)
  if moving[t] then k=k+1 if group[k]~=t then return end
  else j=j+1 if rest[j]~=t then return end end
 end
 for _,t in ipairs(order) do
  local parent=parents[t]
  if parent and not depth[parent] then return end
  depth[t]=parent and depth[parent]+1 or 0
 end
 local wasFolder=false
 for _,parent in pairs(g.parents) do if parent==target then wasFolder=true break end end
 local idx=r.GetMediaTrackInfo_Value(target,'IP_TRACKNUMBER')
 r.Undo_BeginBlock2(0)
 r.PreventUIRefresh(1)
 for _,t in ipairs(order) do r.SetTrackSelected(t,moving[t]==true) end
 r.ReorderSelectedTracks(idx,1)
 -- Only apply planned folder boundaries if REAPER produced the exact order.
 local matched=true
 for i,t in ipairs(order) do if r.GetTrack(0,i-1)~=t then matched=false break end end
 if matched then
  for i,t in ipairs(order) do
   local delta=(depth[order[i+1]] or 0)-depth[t]
   if r.GetMediaTrackInfo_Value(t,'I_FOLDERDEPTH')~=delta then
    r.SetMediaTrackInfo_Value(t,'I_FOLDERDEPTH',delta)
   end
   r.SetTrackSelected(t,g.set[t]==true)
  end
 end
 local ok,err=true,nil
 if matched and not wasFolder and r.GetMediaTrackInfo_Value(target,'I_FOLDERDEPTH')>0 then
  ok,err=pcall(setup.folder,target)
 end
 r.PreventUIRefresh(-1)
 r.TrackList_AdjustWindows(false)
 r.UpdateArrange()
 r.Undo_EndBlock2(0,'Ruby: move selected mixer channels into folder',-1)
 if not ok then r.MB(tostring(err)..' — previous FX kept.','Ruby Console',0) end
end
local nextScan,project,prior=0,nil,nil
-- Cache the strip positions before the button goes down. A native
-- drag can move strips before the next deferred Lua callback runs.
local function snapshot(p)
 local n=r.CountTracks(p)
 local g={proj=p,count=n,columns={},set={},order={},parents={}}
 for i=0,n-1 do
  local t=r.GetTrack(p,i)
  g.order[i+1]=t
  g.parents[t]=r.GetParentTrack(t)
  if r.IsTrackVisible(t,true) then
   local a={t=t,x=r.GetMediaTrackInfo_Value(t,'I_MCPX'),w=r.GetMediaTrackInfo_Value(t,'I_MCPW'),y=r.GetMediaTrackInfo_Value(t,'I_MCPY'),h=r.GetMediaTrackInfo_Value(t,'I_MCPH')}
   g.columns[#g.columns+1]=a
   if r.IsTrackSelected(t) then g.set[t]=true end
  end
 end
 return g
end
local function begin(h,x,y,now,p)
 if not at(h,x,y) or r.GetPlayState()&4~=0 then return end
 local g=prior
 if not g or g.proj~=p or now-g.when>10 or g.count~=r.CountTracks(p) then return end
 for _,a in ipairs(g.columns) do
  if x>=a.x and x<a.x+a.w and y>=a.y and y<a.y+a.h then
   if not r.ValidatePtr2(p,a.t,'MediaTrack*') then return end
   if not g.set[a.t] then g.set={[a.t]=true} end
   g.x=x g.y=y g.time=now
   prior=nil
   return g
  end
 end
end
local function tick()
 local now=r.time_precise()
 local p=r.EnumProjects(-1)
 if p~=project then clear() nextScan=0 project=p prior=nil end
 if now>=nextScan then
  scan(r.GetMainHwnd())
  local m=r.JS_Window_Find('Mixer',true)
  if m and not r.JS_Window_GetParent(m) then scan(m) end
  nextScan=now+1
 end
 for h,s in pairs(hooks) do
  if not r.JS_Window_IsWindow(h) then hooks[h]=nil else
   local ok,_,stamp,keys,_,x,y=r.JS_WindowMessage_Peek(h,down)
   if ok and stamp~=s.press then
    s.press=stamp s.gesture=nil
    if stamp>=s.start and (keys&12)==0 and r.JS_Mouse_GetState(60)==0 then
     s.gesture=begin(h,x,y,now,p)
    end
   end
   local got,_,release,mods,_,ex,ey=r.JS_WindowMessage_Peek(h,up)
   if got and release~=s.release then
    s.release=release
    if s.gesture and release>=s.press and (mods&12)==0 then finish(h,s,ex,ey) end
    s.gesture=nil
   end
  end
 end
 local count=r.CountSelectedTracks(p)
 if r.JS_Mouse_GetState(1)==0 then
  if not prior or prior.sel~=count or prior.rev~=r.GetProjectStateChangeCount(p) or now-prior.when>.3 then
   prior=snapshot(p) prior.when=now prior.sel=count prior.rev=r.GetProjectStateChangeCount(p)
  end
 end
 r.defer(tick)
end
r.atexit(function() clear() toggle(0) end)
toggle(1)
tick()
