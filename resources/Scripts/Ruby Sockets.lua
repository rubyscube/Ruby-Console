return function(project,E)
local r=reaper
local function get(k) return r.GetExtState('RubySide',k) end
local function put(k,v) r.SetExtState('RubySide',k,tostring(v),false) end
local function add(t,s) return r.TrackFX_AddByName(t,s,false,-1) end
local count=r.TrackFX_GetCount
local function name(t,i) return select(2,r.TrackFX_GetFXName(t,i,'')) end
local function socket(t) return add(t,'Ruby Socket.RfxChain') end
local function no(t) return math.floor(r.GetMediaTrackInfo_Value(t,'IP_TRACKNUMBER')) end
local master=r.GetMasterTrack(project)
local function track(n) if n==0 then return master end return r.GetTrack(project,n-1) end
local function attach() r.gmem_attach('RubySocket') end
local rd,wr=r.gmem_read,r.gmem_write
attach()
local last=rd(0)
local other,active={},nil
local function otherRows(t)
 local rows={}
 local first
 for i=0,count(t)-1 do
  local s=name(t,i)
  if s:find('Ruby Socket',1,true) and r.TrackFX_GetParam(t,i,0)>.5 then first=i
  elseif first and not s:match('^JS: Ruby ') then
   local used=false
   for _,L in ipairs(E.links) do if L.t==t and L.i==i and E.valid(L) then used=true break end end
   if not used and not s:find('EQ5500',1,true) and not s:find('UADx API 2500',1,true) and not s:find('UADx SSL G',1,true) then rows[#rows+1]=i end
  end
 end
 return rows
end
local function refresh(t)
 local b=256+no(t)*512
 local rows=otherRows(t)
 wr(b,#rows)
 for j=0,5 do
  local i=rows[1+j+math.floor(rd(b+1))*6]
  if i then
   local s=name(t,i):gsub('^[^:]+: ',''):gsub(' %([^()]+%)$',''):sub(1,37)
   local p=b+4+j*42
   for k=1,#s do wr(p+k-1,s:byte(k)) end
   wr(p+#s,0) wr(p+40,r.TrackFX_GetEnabled(t,i) and 1 or 0)
  end
 end
 return rows
end
local openFX=dofile(r.GetResourcePath()..'/Scripts/Ruby FX Browser.lua')
local choosing=false
local function newModule(t,f,k,raw)
 if not t or not r.ValidatePtr2(project,t,'MediaTrack*') or not name(t,f):find('Ruby Socket',1,true) then return end
 if k==99 and other[t] then return newModule(t,f,98) end
 if k==98 and not raw then
  if choosing then return end
  choosing=true
  local id=r.TrackFX_GetFXGUID(t,f)
  openFX(function(result)
   choosing=false
   if result and r.EnumProjects(-1,'')==project and r.ValidatePtr2(project,t,'MediaTrack*') and r.TrackFX_GetFXGUID(t,f)==id then newModule(t,f,k,result) end
  end)
  return
 end
 local n=count(t)
 if n>=31 or no(t)>128 then r.MB('This demo supports 31 FX per strip and 128 tracks.','Ruby Console',0) return end
 r.Undo_BeginBlock2(project)
 local ok=true
 local pairs={ [31]='Ruby Input',[32]='Ruby 388 EQ',[33]='Ruby 160',[34]='Ruby Bus Input',[35]='Ruby 5500',[36]='Ruby 2500',[37]='Ruby Master Input',[38]='Ruby SSL G' }
 local face
 if k==99 then
  r.TrackFX_SetParam(t,f,0,1)
  other[t]=true
  socket(t)
 elseif k==98 then ok=add(t,raw)>=0
 elseif pairs[k] then
  local s=pairs[k]
  if k==31 or k==32 or k==33 then
   local j=add(t,'Ruby Console.RfxChain')
   ok=j==n
   if ok then for i=2,0,-1 do if i~=k-31 then r.TrackFX_Delete(t,n+i) end end end
  else ok=add(t,s..'.RfxChain')==n end
 elseif E.cat[k] then
  face=add(t,'Ruby Mini.RfxChain')
  ok=face==n and add(t,E.cat[k][2])==n+1
 else ok=false end
 if k~=99 and ok then
  -- Only move the silent placeholder. All processing stays in insertion order.
  r.TrackFX_CopyToTrack(t,f,t,count(t),true)
  if face then ok=E.link(t,no(t),n-1,n,k)~=nil end
 end
 if not ok then
  local moved=not name(t,f):find('Ruby Socket',1,true)
  if moved then r.TrackFX_CopyToTrack(t,count(t)-1,t,f,true) end
  for i=count(t)-1,n,-1 do r.TrackFX_Delete(t,i) end
 end
 r.Undo_EndBlock2(project,'Ruby Console • Insert module',-1)
 if not ok then r.MB('This module could not be loaded or its controls did not match.','Ruby Console',0) end
end
local focus={}
local function page()
 local x,y=r.GetMousePosition()
 local t,w=r.GetThingFromPoint(x,y)
 if not t or not (w or ''):match('^mcp%.fx') then return end
 local _,box=r.GetSetMediaTrackInfo_String(t,'P_UI_RECT:mcp.mute','',false)
 local l,b,ww,hh=box:match('(-?%d+) (-?%d+) (%d+) (%d+)')
 if not hh or tonumber(hh)<10 then return end
 local h=hh/20
 local d=tonumber(r.GetExtState('RubyPull',t==master and 'master' or tostring(no(t))):match('^[%d%.]+')) or 0
 local px,py=math.floor(l+32*h),math.floor(b+(164+d)*h)
 local target,slot=r.GetThingFromPoint(px,py)
 if target~=t then return end
 local f=tonumber(slot:match('mcp%.fxembed (%d+)'))
 if f then focus[t]=f return end
 local n=tonumber(slot:match('mcp%.fxlist (%d+)'))
 if not focus[t] then return end
 if not n then
  if not slot:match('mcp%.fxlist') then return end
  n=count(t)
 end
 if n>=count(t) or n<0 then
  local win=r.JS_Window_FromPoint(px,py)
  if win and r.JS_Window_GetClassName(win)=='REAPERMCPDisplay' and name(t,count(t)-1):find("Ruby Socket",1,true) then
   r.JS_WindowMessage_Send(win,'WM_MOUSEWHEEL',0,120,px,py)
  end
  return
 end
 local diff=focus[t]<n and -120 or 120
 local win=r.JS_Window_FromPoint(px,py)
 if not win or r.JS_Window_GetClassName(win)~='REAPERMCPDisplay' then return end
 local i=n
 repeat
  i=i+(diff<0 and 1 or -1)
  if i<0 or i>=count(t) then return end
  local nm=name(t,i)
 until nm:match('^JS: Ruby ') and not nm:find('Tap') and not nm:find('Probe')
 for j=1,math.min(32,math.abs(i-n)) do
  local before=slot
  r.JS_WindowMessage_Send(win,'WM_MOUSEWHEEL',0,diff,px,py)
  target,slot=r.GetThingFromPoint(px,py)
  if target~=t or slot==before or slot:match('fxembed') then break end
 end
end
local nextRefresh=0
local function embeddedOnly(t)
 for i=0,count(t)-1 do
  if r.TrackFX_GetFloatingWindow(t,i) and name(t,i):match('^JS: Ruby ') then
   r.TrackFX_Show(t,i,2)
  end
 end
end
local function tick()
 if r.EnumProjects(-1,'')~=project then return end
 attach()
 page()
 if r.time_precise()>nextRefresh then
  nextRefresh=r.time_precise()+.09
  embeddedOnly(master)
  for j=0,r.CountTracks(project)-1 do
   local tr=r.GetTrack(project,j)
   if r.IsTrackVisible(tr,true) then embeddedOnly(tr) end
  end
  for t in pairs(other) do if r.ValidatePtr2(project,t,'MediaTrack*') then refresh(t) else other[t]=nil end end
 end
 local click=get('socketClick')
 if rd(0)~=last or click~='' then
  last=rd(0)
  local t,f,cmd=track(math.floor(rd(1))),math.floor(rd(2)),math.floor(rd(3))
  if click~='' then
   put('socketClick','')
   local n,fx,c=click:match('(%d+) (%d+) (%d+)')
   t,f,cmd=track(tonumber(n)),tonumber(fx),tonumber(c)
  end
  if t and name(t,f):find('Ruby Socket',1,true) then
   if cmd==1 then active={t,f,r.TrackFX_GetFXGUID(t,f)} put('moduleOpen',t==master and 'master' or 'channel')
   elseif cmd==3 then r.TrackFX_Show(t,f,1)
   elseif cmd==4 or cmd==5 then
    local b=256+no(t)*512
    wr(b+1,math.max(0,math.min(math.ceil(rd(b)/6)-1,rd(b+1)+(cmd==4 and -1 or 1))))
   elseif cmd==2 then newModule(t,count(t)-1,98)
   else
    local rows=refresh(t)
    local i=rows[1+cmd%10+6*math.floor(rd(257+no(t)*512))]
    if not i then newModule(t,count(t)-1,98) else
     if cmd>=30 then r.TrackFX_SetEnabled(t,i,not r.TrackFX_GetEnabled(t,i)) else r.TrackFX_Show(t,i,3) end
    end
   end
  end
 end
 local k=tonumber(get('modulePick'))
 if k then
  put('modulePick','')
  if k>0 and active and r.ValidatePtr2(project,active[1],'MediaTrack*') and r.TrackFX_GetFXGUID(active[1],active[2])==active[3] then newModule(active[1],active[2],k) end
  active=nil
 end
 r.defer(tick)
end
socket(master)
for i=0,r.CountTracks(project)-1 do
 local t=r.GetTrack(project,i)
 if r.IsTrackVisible(t,true) then socket(t) end
end
tick()
end
