return function(tr,E,project,m)
local r=reaper
local function get(k) return r.GetExtState('RubySide',k) end
local function put(k,v) r.SetExtState('RubySide',k,tostring(v),false) end
local function valid(t) return t and r.ValidatePtr2(project,t,'MediaTrack*') end
local function set(t,k,v) r.SetMediaTrackInfo_Value(t,k,v) end
local function val(t,k) return r.GetMediaTrackInfo_Value(t,k) end
local function gain(x) return x<=.001 and 0 or 10^((x*66-60)/20) end
local function db(x) return 20*math.log(math.max(x,1e-7),10) end
local function norm(x) return math.max(0,math.min(1,(db(x)+60)/66)) end
local function clean(s)
 if s:find('Pure Plate',1,true) then return 'Pure Plate' end
 return (s:gsub('[|;]',' '):gsub('^%w+: ',''):gsub(' %b()$',''):gsub('^UADx ',''))
end
local slots={tr[17],tr[18],tr[19],tr[20]}
local function add()
 r.InsertTrackAtIndex(r.CountTracks(project),false)
 local t=r.GetTrack(project,r.CountTracks(project)-1)
 if not t then return end
 for _,k in ipairs({'B_SHOWINTCP','B_SHOWINMIXER','I_RECMON','B_MAINSEND'}) do set(t,k,0) end
 local id=#slots+1
 r.GetSetMediaTrackInfo_String(t,'P_NAME','FX Return '..id,true)
 slots[id]=t
 put('bank',math.floor((id-1)/4))
 r.TrackList_AdjustWindows(false)
end
local browser=dofile(r.GetResourcePath()..'/Scripts/Ruby FX Browser.lua')
local choosing=false
local function command(c)
 local op,j,n,v=c:match('^(%w+) (%d+) (%d+) ([%d%.]+)')
 if not op then return end
 if op=='more' then add() return end
 j,n,v=tonumber(j),tonumber(n),math.max(0,math.min(1,tonumber(v)))
 local t=slots[j]
 if not valid(t) then return end
 if op=='level' then set(t,'D_VOL',gain(v))
 elseif op=='pan' then set(t,'D_PAN',2*v-1)
 elseif op=='mute' or op=='solo' then
  local k=op=='mute' and 'B_MUTE' or 'I_SOLO'
  set(t,k,val(t,k)>0 and 0 or (op=='mute' and 1 or 2))
 elseif op=='open' and n<r.TrackFX_GetCount(t) then r.TrackFX_Show(t,n,3)
 elseif op=='pick' and not choosing then
  choosing=true
  browser(function(s)
   choosing=false
   if s and project==r.EnumProjects(-1,'') and valid(t) then
    local fx=r.TrackFX_AddByName(t,s,false,-1)
    if fx>=0 then r.TrackFX_SetWetDryMix(t,fx,1,0,0) end
   end
  end)
 elseif op=='chain' then r.TrackFX_Show(t,0,1)
 elseif op=='route' then
  for k=0,r.CountSelectedTracks(project)-1 do
   local src=r.GetSelectedTrack(project,k)
   if src~=t and r.IsTrackVisible(src,true) and val(src,'I_FOLDERDEPTH')<=0 then
    local found=false
    for i=0,r.GetTrackNumSends(src,0)-1 do if r.GetTrackSendInfo_Value(src,0,i,'P_DESTTRACK')==t then found=true end end
    if not found then local i=r.CreateTrackSend(src,t) if i>=0 then r.SetTrackSendInfo_Value(src,0,i,'D_VOL',0) end end
   end
  end
 end
end
local last,prev=0,''
put('bank',0) put('commands','')
local function loop()
 if project~=r.EnumProjects(-1,'') then put('ready',0) return end
 local commands=get('commands')
 if commands~='' then put('commands','') for c in commands:gmatch('[^;]+') do command(c) end end
 if r.time_precise()-last>.025 or commands~='' then
  last=r.time_precise()
  local all={}
  for j,t in ipairs(slots) do
   if valid(t) then
    if j>4 and r.TrackFX_GetCount(t)>0 and not tr[16+j] then set(t,'B_MAINSEND',1) tr[16+j]=t end
    local v=val(t,'D_VOL')
    local row={norm(v),v<.000001 and '−∞' or string.format('%+.1f',db(v)),(val(t,'D_PAN')+1)/2,val(t,'B_MUTE'),val(t,'I_SOLO'),clean(select(2,r.GetTrackName(t,''))),norm(r.Track_GetPeakInfo(t,0)),norm(r.Track_GetPeakInfo(t,1)),r.GetTrackNumSends(t,-1)}
    for i=0,3 do row[10+i]=i<r.TrackFX_GetCount(t) and clean(select(2,r.TrackFX_GetFXName(t,i,''))) or '' end
    all[j]=table.concat(row,'|')
   else all[j]='0|−∞|.5|0|0|Removed|0|0|0||||' end
  end
  local s=table.concat(all,';')
  if s~=prev then put('returns',s) prev=s end
  put('ready',1)
 end
 r.defer(loop)
end
loop()
end
