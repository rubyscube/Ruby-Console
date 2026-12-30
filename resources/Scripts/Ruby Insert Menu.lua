return function(project)
 local r=reaper
 local function put(k,v) r.SetExtState('RubySide',k,v,false) end
 local function insert(choice)
  if choice=='Instrument' then
   local known={}
   for i=0,r.CountTracks(project)-1 do known[r.GetTrack(project,i)]=true end
   r.Main_OnCommandEx(40701,0,project)
   local start=r.time_precise()
   local function pending()
    if r.EnumProjects(-1,'')~=project or r.time_precise()-start>120 then return end
    local t=r.GetSelectedTrack(project,0)
    if t and not known[t] and r.TrackFX_GetInstrument(t)>=0 then
     for i=0,r.TrackFX_GetCount(t)-1 do
      if select(2,r.TrackFX_GetFXName(t,i,'')):find('Ruby Socket',1,true) then return end
     end
     r.TrackFX_AddByName(t,'Ruby Socket.RfxChain',false,-1)
     return
    end
    r.defer(pending)
   end
   r.defer(pending)
   return
  end
  if choice~='Channel' and choice~='Bus' then return end
  local chain=choice=='Bus' and 'Ruby Bus Console.RfxChain' or 'Ruby Console.RfxChain'
  r.Undo_BeginBlock2(project)
  local i=r.CountTracks(project)
  r.InsertTrackAtIndex(i,false)
  local t=r.GetTrack(project,i)
  if t then
   r.SetMediaTrackInfo_Value(t,'I_RECMON',0)
   r.GetSetMediaTrackInfo_String(t,'P_NAME',choice,true)
   r.TrackFX_AddByName(t,chain,false,-1)
   r.TrackFX_AddByName(t,'Ruby Socket.RfxChain',false,-1)
   r.SetOnlyTrackSelected(t)
   r.TrackList_AdjustWindows(false)
   r.SetMixerScroll(t)
  end
  r.Undo_EndBlock2(project,'Ruby Console - Insert '..choice,-1)
 end
 put('insertChoice','')
 local keys={27,13,38,40}
 local active,stamp=false,0
 local function capture(want)
  if active==want then return end
  active=want
  stamp=r.time_precise()
  for _,k in ipairs(keys) do r.JS_VKeys_Intercept(k,want and 1 or -1) end
 end
 r.atexit(function() capture(false) put('insertReady','0') end)
 local function poll()
  if r.EnumProjects(-1,'')~=project then capture(false) put('insertReady','0') return end
  capture(r.GetExtState('RubySide','menuOpen')=='1')
  if active then
   local now=r.time_precise()
   local down=r.JS_VKeys_GetDown(stamp)
   stamp=now
   for _,k in ipairs(keys) do if down:byte(k)==1 then put('menuKey',tostring(k)) break end end
  end
  local choice=r.GetExtState('RubySide','insertChoice')
  if choice~='' then put('insertChoice','') insert(choice) end
  r.defer(poll)
 end
 put('insertReady','1')
 poll()
end
