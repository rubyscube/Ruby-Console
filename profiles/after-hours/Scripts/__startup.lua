local r=reaper
local root=r.GetResourcePath()
if not root:match('/VU388/Night/ConsoleB/comparison/Ruby$') or r.GetProjectName(0,'')~='' or r.CountTracks(0)~=0 then return end
local project=r.EnumProjects(-1,'')
local m=r.GetMasterTrack(0)
for i=r.GetTrackNumSends(m,1)-1,0,-1 do r.RemoveTrackSend(m,1,i) end
if r.GetTrackNumSends(m,1)~=0 then return end
local log=io.open(root..'/report','w')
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
r.TrackFX_SetParam(m,0,0,2)
r.TrackFX_SetParam(m,0,1,8)
r.TrackFX_SetParam(m,0,2,104)
r.TrackFX_SetParam(m,0,4,65)
r.TrackFX_SetParamNormalized(m,2,0,.22)
local ruby=root:match('/Ruby$')
r.TrackFX_CopyToTrack(m,1,m,0,true)
-- Front panels stay contiguous. Only the native SSL, detector tap and native EQ process after the input.
local mini=fx(m,'Ruby Mini.RfxChain')
if mini==4 then
 r.TrackFX_CopyToTrack(m,mini,m,2,true)
 local ref=fx(m,'Ruby GR Reference.RfxChain')
 assert(ref==5)
 r.TrackFX_CopyToTrack(m,ref,m,3,true)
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
local function set(t,k,v) r.SetMediaTrackInfo_Value(t,k,v) end
local function db(x) return 10^(x/20) end
local function color(h) return r.ColorToNative(h>>16,h>>8&255,h&255)|0x1000000 end
local rows={
{'Drums',0,-2,0,1,0xda813b},
{'Kick',2,-4,0,0,0xcf8635,2,-2},
{'Overheads',0,-2,0,1,0xc4a441},
{'OH L',4,-6,-1,0,0xc8ab51,1,4},
{'OH R',5,-6,1,-1,0xc8ab51,1,4},
{'Rooms',0,-4,0,1,0xb09647},
{'Room L',7,-8,-.82,0,0xa6aa5a,0,5},
{'Room R',8,-8,.82,-2,0xa6aa5a,0,5},
{'Bass',10,-6,0,0,0x40af9f,2,4},
{'Bass Grit',10,-17,0,0,0x45988d,12,4},
{'Guitar',11,-6,-.30,0,0x498ecb,3,1},
{'Gtr Wide',11,-13,.34,0,0x5979bb,25,1},
{'Vocals',0,-1,0,1,0xcb5683},
{'Lead',12,-4,0,0,0xd75e79,4,1},
{'Parallel',12,-12,0,0,0xba5075,2,1},
{'Double',12,-17,.1,-1,0x9a5683,20,1}}
for i,v in ipairs(rows) do
 local t=channel(v[1],false) tr[i]=t
 set(t,'D_VOL',db(v[3])) set(t,'D_PAN',v[4]) set(t,'I_HEIGHTOVERRIDE',35)
 r.SetTrackColor(t,color(v[6]))
 if v[2]==0 then fx(t,'Ruby Bus Input.RfxChain')
 else
  local item=r.AddMediaItemToTrack(t)
  local tk=r.AddTakeToMediaItem(item)
  r.SetMediaItemTake_Source(tk,assert(r.PCM_Source_CreateFromFile(root..('/../Media/%02d.wav'):format(v[2]))))
  r.SetMediaItemInfo_Value(item,'D_LENGTH',96)
  r.SetMediaItemTakeInfo_Value(tk,'D_VOL',db(v[8]))
  r.GetSetMediaItemTakeInfo_String(tk,'P_NAME',v[1],true)
  local face=v[7]
  if face>=10 then install(t,face-10) end
  local a=fx(t,'Ruby Console.RfxChain')
  local function par(j,k,x) r.TrackFX_SetParam(t,a+j,k,x) end
  par(0,3,14+i) r.TrackFX_SetParamNormalized(t,a,1,i>10 and .39 or .17)
  par(1,0,1.5) par(1,2,-2) par(1,4,1)
  par(2,0,i==15 and -32 or -24) par(2,2,2) par(2,3,i>10 and 1 or 0)
  if face==3 then par(1,6,1) for j,x in ipairs({0,1,2,1,-1,-2,-1,1,0,-2}) do par(1,6+j,x) end end
  if face==4 then par(1,6,2) end
  if face==2 then r.TrackFX_CopyToTrack(t,2,t,0,true)
  elseif face==1 or face==3 or face==4 then r.TrackFX_CopyToTrack(t,1,t,0,true) end
 end
end
for i,v in ipairs(rows) do set(tr[i],'I_FOLDERDEPTH',v[5]) end
for j,k in ipairs({15,5,22,12}) do
 local label=({'Mod','Delay','Plate','Little Plate'})[j]
 local t=channel('FX '..label,true) tr[16+j]=t
 local u=fx(t,E.cat[k][2])
 if u>=0 then r.TrackFX_SetParamNormalized(t,u,({1,3,7,1})[j],1) end
 r.SetMediaTrackInfo_Value(t,'D_VOL',.38)
 if u>=0 then r.SetMediaTrackInfo_Value(t,'B_MAINSEND',1) end
 for i=1,16 do
  local idx=r.CreateTrackSend(tr[i],t)
  if idx>=0 then r.SetTrackSendInfo_Value(tr[i],0,idx,'D_VOL',({[1]=3,[9]=1,[11]=2,[13]=4})[i]==j and .25 or 0) end
 end
end

for i=17,20 do
 r.SetTrackColor(tr[i],color(0x856fc7))
 if not ruby then set(tr[i],'B_SHOWINMIXER',1) end
end
if not ruby then
 for i=0,20 do
  local t=tr[i] or m
  local ok,s=r.GetTrackStateChunk(t,'',false)
  if ok then r.SetTrackStateChunk(t,(s:gsub('WAK 0 2','WAK 0 0')),false) end
 end
end
for i,v in ipairs({{0,16,'A',0x985431},{16,40,'B',0x237d75},{40,64,'C',0x416fa2},{64,80,'D',0x97526d},{80,96,'E',0x935439}}) do
 r.AddProjectMarker2(project,true,v[1],v[2],v[3],i,color(v[4]))
end
r.SetOnlyTrackSelected(tr[1])
r.TrackList_AdjustWindows(false)
r.UpdateArrange()
local function frame()
 r.GetSet_ArrangeView2(0,true,0,0,0,97)
 r.SetEditCurPos(38,false,false)
end
frame()
local path=root..'/../After Hours - '..(ruby and 'Ruby Console' or 'Reapertips')..'.RPP'
local start=r.time_precise()
local last=0
local untilTime
local function poll()
 if project~=r.EnumProjects(-1,'') then return end
 r.defer(poll)
 local now=r.time_precise()
 if now-last<.08 then return end
 last=now
 if start and now-start>4 then
  start=nil frame()
  r.Main_SaveProjectEx(project,path,8)
  log:write('Ready ',r.GetTrackNumSends(m,1),' outputs ',r.GetProjectName(0,''),'\n') log:flush()
 end
 if untilTime then r.gmem_attach('RubySSLremote1') log:write(r.gmem_read(162),' ',r.gmem_read(163),' ',now,' ',r.GetPlayPosition(),' ',r.Track_GetPeakInfo(m,0),' ',r.Track_GetPeakInfo(m,1),'\n') log:flush() end
 if untilTime and now>untilTime then r.OnStopButtonEx(project) untilTime=nil end
 local f=io.open(root..'/cue','r')
 if not f then return end
 local cmd=f:read('*l') f:close() os.remove(root..'/cue')
 if cmd:match('^thr%d+$') then
  local v=tonumber(cmd:sub(4))
  if v<=60 and select(2,r.TrackFX_GetFXName(m,4,'')):find('UADx SSL G',1,true) then r.TrackFX_SetParamNormalized(m,4,0,v/60) r.Main_SaveProject(project,false) end
 elseif cmd=='save' then r.Main_SaveProject(project,false)
 elseif cmd=='play' and r.GetTrackNumSends(m,1)==0 then
  frame() r.OnPlayButtonEx(project) untilTime=now+24
 elseif cmd=='stop' then r.OnStopButtonEx(project) untilTime=nil
 elseif cmd=='render' and not ruby then
  r.GetSetProjectInfo_String(project,'RENDER_FILE',root..'/../',true)
  r.GetSetProjectInfo_String(project,'RENDER_PATTERN','After Hours Final',true)
  r.GetSetProjectInfo(project,'RENDER_BOUNDSFLAG',0,true)
  r.GetSetProjectInfo(project,'RENDER_STARTPOS',34,true)
  r.GetSetProjectInfo(project,'RENDER_ENDPOS',62,true)
  r.GetSetProjectInfo(project,'RENDER_SRATE',48000,true)
  r.GetSetProjectInfo(project,'RENDER_CHANNELS',2,true)
  r.GetSetProjectInfo(project,'RENDER_TAILFLAG',0,true)
  r.Main_OnCommand(42230,0)
 elseif cmd=='fx' then r.SetExtState('RubySide','open','1',false)
 end
 log:write(cmd,' ',r.GetPlayState(),' ',r.GetPlayPosition(),'\n') log:flush()
end
r.defer(poll)
if not ruby then return end
r.defer(function() dofile(root..'/Scripts/Ruby Console - Startup.lua') end)
local function remote()
 if project~=r.EnumProjects(-1,'') then return end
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
