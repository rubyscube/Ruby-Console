-- Ruby Digital Auto Folder Tree 1.0. Run again to stop.
-- Uses the RD1..RD7 masks from Ruby Digital 0.9.15.
local r=reaper
local _,_,section,cmd=r.get_action_context()
local function toggle(v)
 if cmd and cmd>0 then r.SetToggleCommandState(section,cmd,v) r.RefreshToolbar2(section,cmd) end
end
local function supported(theme)
 if not theme:lower():match('ruby digital') then return false end
 local layouts={}
 for i=0,1023 do
  local ok,n=r.ThemeLayout_GetLayout('tcp',i)
  if not ok then break end
  layouts[n]=true
 end
 for i=1,7 do if not layouts['RD'..i] then return false end end
 return true
end
local function structure(p)
 local key={}
 for i=0,r.CountTracks(p)-1 do
  local t=r.GetTrack(p,i)
  key[i+1]=r.GetTrackGUID(t)..':'..r.GetMediaTrackInfo_Value(t,'I_FOLDERDEPTH')
 end
 return table.concat(key,'|')
end
local function refresh(p)
 local tracks,last,parent,masks,changes={},{},{},{},{}
 for i=0,r.CountTracks(p)-1 do
  local t=r.GetTrack(p,i)
  tracks[#tracks+1]=t
  parent[t]=r.GetParentTrack(t)
  if parent[t] then last[parent[t]]=t end
 end
 for _,t in ipairs(tracks) do
  local a=parent[t]
  local depth=r.GetTrackDepth(t)
  local mask=a and masks[a] or 0
  if depth<=4 and a and last[a]==t and last[t] then mask=mask+2^(depth-1) end
  masks[t]=mask
  local ok,old=r.GetSetMediaTrackInfo_String(t,'P_TCP_LAYOUT','',false)
  if ok and depth<=4 and mask<=7 then
   local ours=old:match('^RD[1-7]$')
   if ours or old=='' or old=='A' then
    local new=mask>0 and string.format('RD%d',mask) or (ours and '' or old)
    if new~=old then changes[#changes+1]={t,new} end
   end
  end
 end
 if #changes==0 then return end
 r.Undo_BeginBlock2(p)
 r.PreventUIRefresh(1)
 local ok,err=pcall(function()
  for _,ch in ipairs(changes) do
   assert(r.GetSetMediaTrackInfo_String(ch[1],'P_TCP_LAYOUT',ch[2],true))
  end
 end)
 r.PreventUIRefresh(-1)
 r.TrackList_AdjustWindows(false)
 r.UpdateArrange()
 r.Undo_EndBlock2(p,'Ruby Digital: refresh folder tree',-1)
 if not ok then error(err) end
end
local project,theme,revision,applied,pending,ready
local nextCheck=0
local function check(now)
 local p=r.EnumProjects(-1,'')
 local path=r.GetLastColorThemeFile() or ''
 if project~=p or theme~=path then
  project,theme,revision,applied,pending,ready=p,path,nil,nil,nil,nil
 end
 if not p or r.GetPlayState()~=0 or (r.JS_Mouse_GetState and r.JS_Mouse_GetState(3)~=0) then return end
 if not ready then
  ready=supported(path)
  if not ready then nextCheck=now+2 return end
 end
 local n=r.GetProjectStateChangeCount(p)
 if n==revision and not pending then return end
 local key=structure(p)
 revision=n
 if key==applied then pending=nil return end
 if key~=pending then pending=key return end
 refresh(p)
 applied,pending,revision=key,nil,r.GetProjectStateChangeCount(p)
end
local function tick()
 local now=r.time_precise()
 if now>=nextCheck then nextCheck=now+.25 check(now) end
 r.defer(tick)
end
r.atexit(function()toggle(0)end)
toggle(1)
tick()
