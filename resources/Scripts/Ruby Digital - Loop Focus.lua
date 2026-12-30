-- @description Ruby Digital - Loop Focus (toggle)
-- @version 0.9.52.2
-- Read-only drag feedback. No project edits, mouse interception or theme writes.
local r = reaper
local _,_,section,command = r.get_action_context()
if not r.APIExists('JS_Mouse_GetState') or not r.APIExists('JS_Composite') then
  r.ShowConsoleMsg('Ruby Digital Loop Focus requires js_ReaScriptAPI.\n')
  return
end
local function toggle(state)
  if command and command > 0 then
    r.SetToggleCommandState(section,command,state)
    r.RefreshToolbar2(section,command)
  end
end
local layers,view={},nil
-- Batch all three layers. On macOS JS_Composite autoUpdate can report
-- ERR_INVALIDATE after linking a bitmap inside an already dirty rectangle.
local dirty
local function refresh()
  if not dirty then return end
  dirty=false
  r.UpdateArrange()
end
local function erase(id)
  local entry=layers[id]
  if entry and entry.x then
    if view and r.JS_Window_IsWindow(view) then
      r.JS_Composite_Unlink(view,entry.bmp,false)
      dirty=true
    end
    entry.x=nil
  end
end
local function clear()
  for i=1,3 do erase(i) end
end
r.atexit(function()
  clear()
  refresh()
  for _,entry in pairs(layers) do r.JS_LICE_DestroyBitmap(entry.bmp) end
  toggle(0)
end)
local function paint(id,x,w,h,color)
  if w<=0 or h<=0 then erase(id) return true end
  local entry=layers[id]
  if not entry then
    entry={bmp=r.JS_LICE_CreateBitmap(true,1,1)}
    if not entry.bmp then return false end
    layers[id]=entry
    r.JS_LICE_Clear(entry.bmp,color)
  end
  if x==entry.x and w==entry.w and h==entry.h then return true end
  entry.x,entry.w,entry.h=x,w,h
  dirty=true
  local ok,result=pcall(r.JS_Composite,view,x,0,w,h,entry.bmp,0,0,1,1,false)
  return ok and (result==1 or result==true)
end
local failed=false
local function recover()
  clear()
  view=nil
  failed=true
end
local function draw(project,a,b)
  if not view or not r.JS_Window_IsWindow(view) then
    clear()
    view=r.JS_Window_FindChildByID(r.GetMainHwnd(),1000)
  end
  if not view then return end
  local ok,w,h=r.JS_Window_GetClientSize(view)
  -- The reported time span includes the vertical scrollbar. Use the
  -- native ruler scale for positioning and the client size only for clipping.
  local t0=r.GetSet_ArrangeView2(project,false,0,0,0,0)
  local zoom=r.GetHZoomLevel()
  if not ok or w<=0 or h<=0 or zoom<=0 or b<=a then clear() return end
  local function px(t) return math.floor((t-t0)*zoom+0.5) end
  local left,right=px(a),px(b)
  local x=math.max(left,0)
  if not paint(1,x,math.min(w,right)-x,h,0x23FFD68B) then return recover() end
  for i,v in ipairs({left,right}) do
    if v>=0 and v<w then
      if not paint(i+1,v,1,h,0xD9F5AD4D) then return recover() end
    else erase(i+1) end
  end
end
local prev,drag,project
local nextCheck=0
local function tick()
  local now=r.time_precise()
  if now<nextCheck then return end
  local path=(r.GetLastColorThemeFile() or ''):lower()
  if not path:find('ruby digital 0.9.52.reapertheme',1,true) then
    clear()
    prev,drag=nil,nil
    nextCheck=now+0.5
    return
  end
  local p=r.EnumProjects(-1,'')
  if p~=project then clear() prev,drag,project=nil,nil,p end
  local held=r.JS_Mouse_GetState(1)==1
  if not held then failed=false end
  if not held and drag then clear() drag=nil end
  local a,b=r.GetSet_LoopTimeRange2(p,false,false,0,0,false)
  local c,d=r.GetSet_LoopTimeRange2(p,false,true,0,0,false)
  if held and prev and not failed then
    local timeChanged=a~=prev[1] or b~=prev[2]
    local loopChanged=c~=prev[3] or d~=prev[4]
    if loopChanged and d>c then drag='loop'
    elseif timeChanged and b>a then drag='time' end
    if drag=='loop' then draw(p,c,d)
    elseif drag=='time' then draw(p,a,b) end
  end
  prev={a,b,c,d}
end
local function run()
  tick()
  refresh()
  r.defer(run)
end
toggle(1)
run()
