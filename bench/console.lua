local r=reaper
local root=r.GetResourcePath()
if not root:match('/VU388/Night/ConsoleB/demo$') or r.GetProjectName(0,'')~='' or r.CountTracks(0)~=0 then return end
local project=r.EnumProjects(-1,'')
local m=r.GetMasterTrack(0)
for i=r.GetTrackNumSends(m,1)-1,0,-1 do r.RemoveTrackSend(m,1,i) end
if r.GetTrackNumSends(m,1)~=0 then return end
local log=io.open(root..'/../report','w')
local function fx(t,name)
 local i=r.TrackFX_AddByName(t,name,false,-1)
 log:write(name,' ',i,'\n') log:flush()
 return i
end
r.SetExtState('RubyBridge','mode','plasma',false)
r.SetExtState('RubyWorkspace','tapeMode','0',false)
local tr={}
local E=dofile(root..'/Scripts/Ruby Rack Engine.lua')
local function install(t,k)
 local no=t==m and 0 or math.floor(r.GetMediaTrackInfo_Value(t,'IP_TRACKNUMBER'))
 local f=fx(t,'Ruby Mini.RfxChain')
 local i=fx(t,E.cat[k][2])
 if not E.link(t,no,f,i,k) then log:write('LINK ERROR ',k,'\n') end
 return i
end
local masterin=fx(m,'Ruby Master Input.RfxChain')
fx(m,'Ruby SSL G.RfxChain')
-- Front panels stay contiguous. Only the native SSL, detector tap and native EQ process after the input.
local mini=fx(m,'Ruby Mini.RfxChain')
if mini==4 then
 r.TrackFX_CopyToTrack(m,mini,m,2,true)
 local eq=fx(m,E.cat[26][2])
 assert(E.link(m,0,2,eq,26),'Check master panel mapping')
end
for i=0,r.TrackFX_GetCount(m)-1 do log:write('Master ',i,' ',select(2,r.TrackFX_GetFXName(m,i,'')),'\n') end
local function addProbe(t,k)
 local i=fx(t,'JS: Ruby VU Probe')
 if i>=0 then r.TrackFX_SetParam(t,i,2,k) end
end

local function channel(name,hide)
 local i=r.CountTracks(0)
 r.InsertTrackAtIndex(i,false)
 local t=r.GetTrack(0,i)
 r.SetMediaTrackInfo_Value(t,"I_RECMON",0)
 r.GetSetMediaTrackInfo_String(t,'P_NAME',name,true)
 if hide then
  for _,f in ipairs({'B_MAINSEND','B_SHOWINTCP','B_SHOWINMIXER'}) do r.SetMediaTrackInfo_Value(t,f,0) end
 end
 return t
end
local names={'Kick','Snare','OH L','OH R','Bass','Guitar','Rhodes','Vox','Floor','Room','Keys','Lead','Synth','B Vox','Perc','Spare'}
for i,n in ipairs(names) do
 if i>8 then break end
 local t=channel(n,false) tr[i]=t
 r.SetMediaTrackInfo_Value(t,'D_VOL',i>8 and 1 or .29)
 if i>4 then install(t,({2,24,25,10})[i-4]) end
 fx(t,'Ruby Console.RfxChain')
 if i==2 or i==4 then r.TrackFX_CopyToTrack(t,2,t,0,true) end
 if i==3 then r.TrackFX_CopyToTrack(t,1,t,0,true) end
 
end
for j,k in ipairs({15,5,27,12}) do
 local label=({'Mod','Delay','Plate','Little Plate'})[j]
 local t=channel('FX '..label,true) tr[16+j]=t
 local u=fx(t,E.cat[k][2])
 if u>=0 then r.TrackFX_SetParamNormalized(t,u,({1,3,7,1})[j],1) end
 r.SetMediaTrackInfo_Value(t,'D_VOL',.38)
 if u>=0 then r.SetMediaTrackInfo_Value(t,'B_MAINSEND',1) end
 for i=1,8 do
  local idx=r.CreateTrackSend(tr[i],t)
  if idx>=0 then r.SetTrackSendInfo_Value(tr[i],0,idx,'D_VOL',0) end
 end
end
for i=1,8 do
 local t=channel('QA '..i,true)
 local src=fx(t,'JS: Ruby QA Signal')
 if src>=0 then r.TrackFX_SetParam(t,src,0,i) r.CreateTrackSend(t,tr[i]) end
end
r.SetOnlyTrackSelected(tr[2])
r.TrackList_AdjustWindows(false)
r.defer(function() dofile(root..'/Scripts/Ruby Console - Startup.lua') end)
local ts=r.time_precise()
local function test()
 if r.EnumProjects(-1,'')~=project or r.GetProjectName(0,'')~='' then return end
 if r.time_precise()-ts<3 then return r.defer(test) end
 for _,t in ipairs({m,tr[1]}) do
  for _,k in ipairs({'mcp.mute','mcp.meter','mcp.volume'}) do
   local _,s=r.GetSetMediaTrackInfo_String(t,'P_UI_RECT:'..k,'',false)
   log:write(k,' ',s,' H ',r.GetMediaTrackInfo_Value(t,'I_MCPH'),'\n')
  end
 end
 log:write('hardware outs ',r.GetTrackNumSends(m,1),'\n')
 log:close()
end
r.defer(test)
if r.GetTrackNumSends(m,1)==0 then
 r.OnPlayButtonEx(project)
 local function stop()
  if r.EnumProjects(-1,'')~=project or r.GetProjectName(0,'')~='' then return end
  if r.GetPlayPosition()>18 then r.OnStopButtonEx(project) else r.defer(stop) end
 end
 r.defer(stop)
end


local function remote()
 if project~=r.EnumProjects(-1,'') or r.GetProjectName(0,'')~='' then return end
 E.refresh()
 r.defer(remote)
end
r.defer(remote)
dofile(root..'/Scripts/Side.lua')(tr,E,project,m)

local phaseLast,seen,at
local shapes,mode,lastSample={},0,0
for i,name in ipairs({'RubyRC','Torus'}) do
 local f=assert(io.open(root..'/Scripts/'..name..'.xy','rb'))
 shapes[i]=f:read('*a') f:close()
end
local function phaseLink()
 if project~=r.EnumProjects(-1,'') then r.SetExtState('RubyXY','beam','',false) return end
 r.gmem_attach('RubyBPhase')
 local read=r.gmem_read
 local pos=read(1)
 if seen~=read(0) then at=r.time_precise() seen=read(0) end
 if read(4)==1 and r.time_precise()-at<.16 then
  local choice=read(5)
  if shapes[choice] then
   local now=math.floor(r.time_precise()*24000)
   if mode~=choice then mode=choice lastSample=now-768 end
   local wave=shapes[mode]
   local n=math.min(2400,now-lastSample)
   local start=((now-n)*2)%#wave
   local data=wave:sub(start+1,start+n*2)
   if #data<n*2 then data=data..wave:sub(1,n*2-#data) end
   r.SetExtState('RubyXY','beam',string.char(33+now%90)..data,false)
   lastSample=now phaseLast=nil
  elseif pos~=phaseLast then
   mode=0
   local step=math.max(1,math.floor(read(3)/24000+.5))
   local n=math.min(1536,((pos-(phaseLast or pos-step*512))&16383)//step)
   local gain=read(2)*124
   local data={}
   for i=1,n do
    local j=(pos-1-(n-i)*step)&16383
    local x,y=read(16+j)*gain,read(16400+j)*gain
    local k=124/math.max(124,math.sqrt(x*x+y*y))
    data[i]=string.char(math.floor(128.5+x*k),math.floor(128.5+y*k))
   end
   r.SetExtState('RubyXY','beam',string.char(33+(pos%90))..table.concat(data),false)
   phaseLast=pos
  end
 elseif phaseLast or mode~=0 then
  mode=0
  phaseLast=nil
  r.SetExtState('RubyXY','beam','',false)
 end
 r.defer(phaseLink)
end
r.defer(phaseLink)
dofile(root..'/Scripts/Ruby Insert Menu.lua')(project)
dofile(root..'/Scripts/Ruby Sockets.lua')(project,E)
