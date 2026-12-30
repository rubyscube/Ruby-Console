-- Ruby Mixer First 1.0.0. Match new FX against local Ruby chain definitions.
local r=reaper
local _,_,sec,id=r.get_action_context()
local function toggle(v)
 if id and id>0 then r.SetToggleCommandState(sec,id,v) r.RefreshToolbar2(sec,id) end
end
local root=r.GetResourcePath()..'/FXChains'
local function signatures()
 local defs={}
 local function visit(dir,depth)
  if depth>6 then return end
  local n=0
  while true do
   local name=r.EnumerateFiles(dir,n)
   if not name then break end
   n=n+1
   if name:lower():match('^ruby.*%.rfxchain$') then
    local f=io.open(dir..'/'..name,'r')
    if f then
     local sig,slots,hasPanel={},0,false
     for line in f:lines() do
      if line:match('^BYPASS ') then slots=slots+1 end
      local js=line:match('^<JS "([^"]+)"') or line:match('^<JS ([^ ]+) ')
      local vst=line:match('^<VST ".-" ([^ ]+%.vst3) ')
      if js or vst then sig[#sig+1]=(js or vst):lower() end
      if line:match('^WAK %d+ 2%s*$') then hasPanel=true end
     end
     f:close()
     if hasPanel and slots==#sig and slots>0 and sig[1]:find('ruby',1,true) then defs[#defs+1]=sig end
    end
   end
  end
  n=0
  while true do
   local sub=r.EnumerateSubdirectories(dir,n)
   if not sub then break end
   n=n+1
   if sub:sub(1,1)~='.' then visit(dir..'/'..sub,depth+1) end
  end
 end
 visit(root,0)
 table.sort(defs,function(a,b) return #a>#b end)
 return defs
end
local defs=signatures()
local project,last,nextCheck,tracks=nil,nil,0,{}
local function inspect(t,prior,first)
 local count=r.TrackFX_GetCount(t)
 local visible=r.TrackFX_GetChainVisible(t)
 if prior and count==prior.count then prior.visible=visible return prior end
 local state={count=count,visible=visible,ids={}}
 local fresh={}
 for j=0,count-1 do
  local guid=r.TrackFX_GetFXGUID(t,j)
  if guid then
   state.ids[guid]=true
   if not first and (not prior or not prior.ids[guid]) then
    local ok,ident=r.TrackFX_GetNamedConfigParm(t,j,'fx_ident')
    if ok then fresh[j]=ident:lower():gsub('<.*$',''):gsub('\\','/') end
   end
  end
 end
 for j=0,count-1 do
  if fresh[j] and fresh[j]:find('ruby',1,true) then
   for _,sig in ipairs(defs) do
    local match=true
    for k,part in ipairs(sig) do
     local item=fresh[j+k-1]
     if not item or item:sub(-#part)~=part then match=false break end
    end
    if match then
     for k=j,j+#sig-1 do
      fresh[k]=nil
      if r.TrackFX_GetFloatingWindow(t,k) then r.TrackFX_Show(t,k,2) end
     end
     if visible>=j and visible<j+#sig and (not prior or prior.visible<0) then
      r.TrackFX_Show(t,visible,0)
      state.visible=-1
     end
     break
    end
   end
  end
 end
 return state
end
local function tick()
 local now=r.time_precise()
 if now>=nextCheck then
  nextCheck=now+.085
  local proj=r.EnumProjects(-1)
  local change=r.GetProjectStateChangeCount(0)
  local first=proj~=project
  if first or last~=change then
   local new={}
   for i=-1,r.CountTracks(0)-1 do
    local t=i<0 and r.GetMasterTrack(0) or r.GetTrack(0,i)
    new[t]=inspect(t,tracks[t],first)
   end
   tracks,project,last=new,proj,change
  end
 end
 r.defer(tick)
end
toggle(1)
r.atexit(function() toggle(0) end)
tick()

