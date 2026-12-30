-- Ruby Console 1.1 | new sessions and mixer-folder conversion
local r=reaper
local M={}
local marker='P_EXT:RubyConsoleChannel1'
local channel={'Ruby Input','Ruby 388 EQ','Ruby 160'}
local master={'Ruby SSL G','UADx SSL G Bus Compressor','Ruby GR Tap'}
local bus={'Ruby Bus Input','Ruby 5500','Ruby 2500','EQ5500','Ruby 2500 Input Tap','UADx API 2500 Bus Compressor','Ruby 2500 Tap'}
local function append(t,name,expected)
 local first=r.TrackFX_GetCount(t)
 local k=r.TrackFX_AddByName(t,name..'.RfxChain',false,-1)
 local err
 if k<0 or r.TrackFX_GetCount(t)~=first+#expected then err=name end
 for offset,label in ipairs(expected) do
  if err then break end
  local i=first+offset-1
  local _,text=r.TrackFX_GetFXName(t,i,'')
  if not text:find(label,1,true) or r.TrackFX_GetOffline(t,i) or not r.TrackFX_GetEnabled(t,i)
   or (text:match('^VST') and r.TrackFX_GetNumParams(t,i)<5) then err=label end
 end
 if err then
  for i=r.TrackFX_GetCount(t)-1,first,-1 do r.TrackFX_Delete(t,i) end
  error('Could not load '..err,0)
 end
end
local function identity(t)
 local a={}
 for i=0,2 do a[#a+1]=r.TrackFX_GetFXGUID(t,i) or '-' end
 return table.concat(a,'|')
end
function M.folder(t)
 local count=r.TrackFX_GetCount(t)
 local _,tag=r.GetSetMediaTrackInfo_String(t,marker,'',false)
 if count~=0 and (count<3 or tag=='' or identity(t)~=tag) then return end
 if count==0 and select(2,r.GetProjExtState(0,'RubyConsole','Session'))~='1' then return end
 for i=3,count-1 do
  local _,name=r.TrackFX_GetFXName(t,i,'')
  if name:find('Ruby Bus Input',1,true) or name:find('EQ5500',1,true) or name:find('UADx API 2500',1,true) then return end
 end
 append(t,'Ruby Bus Console',bus)
 if count>0 then
  for i=2,0,-1 do r.TrackFX_Delete(t,i) end
  if count>3 then
   for i=0,#bus-1 do r.TrackFX_CopyToTrack(t,count-3+i,t,i,true) end
  end
 end
 r.GetSetMediaTrackInfo_String(t,marker,'bus',true)
end
local function empty(p)
 return r.CountTracks(p)==0 and r.CountMediaItems(p)==0 and r.TrackFX_GetCount(r.GetMasterTrack(p))==0 and r.CountProjectMarkers(p)==0
end
function M.start(ruby)
 local p,path=r.EnumProjects(-1,'')
 if path~='' or r.IsProjectDirty(p)~=0 or not empty(p) then
  r.Main_OnCommand(40859,0)
  local q,name=r.EnumProjects(-1,'')
  if q==p or name~='' or not empty(q) then error('REAPER did not create an empty project. No tracks were replaced.') end
  p=q
 end
 if not ruby then return end
 r.PreventUIRefresh(1)
 r.Undo_BeginBlock2(p)
 local ok,msg=pcall(function()
  append(r.GetMasterTrack(p),'Ruby SSL G',master)
  for i=0,7 do
   r.InsertTrackAtIndex(i,false)
   local t=r.GetTrack(p,i)
   append(t,'Ruby Console',channel)
   r.GetSetMediaTrackInfo_String(t,marker,identity(t),true)
  end
  r.SetProjExtState(p,'RubyConsole','Session','1')
 end)
 r.Undo_EndBlock2(p,'Ruby Console: eight channels and master',-1)
 r.PreventUIRefresh(-1)
 r.TrackList_AdjustWindows(false)
 r.UpdateArrange()
 if not ok then error(msg,0) end
end
return M
