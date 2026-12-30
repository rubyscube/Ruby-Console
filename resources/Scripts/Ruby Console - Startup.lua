-- Ruby Digital Loop Focus 0.9.52
do
  local file=reaper.GetResourcePath()..'/Scripts/Ruby Digital - Loop Focus.lua'
  if reaper.file_exists(file) and reaper.APIExists('JS_Mouse_GetState') then
    local cmd=reaper.AddRemoveReaScript(true,0,file,true)
    if cmd and cmd>0 and reaper.GetToggleCommandStateEx(0,cmd)~=1 then
      reaper.Main_OnCommand(cmd,0)
    end
  end
end

-- Ruby 388 mixer helpers
do
 local r=reaper
 for _,name in ipairs({'Ruby 388 EQ - Hover wheel.lua','Ruby Digital - Record Cue.lua'}) do
  local file=r.GetResourcePath()..'/Scripts/'..name
  if r.file_exists(file) and r.APIExists('JS_Composite') then
   local id=r.AddRemoveReaScript(true,0,file,true)
   if id and id>0 and r.GetToggleCommandStateEx(0,id)~=1 then r.Main_OnCommand(id,0) end
  end
 end
end

-- Ruby Input hover control
do
 local r=reaper
 local path=r.GetResourcePath()..'/Scripts/Ruby Input - Hover wheel.lua'
 if r.file_exists(path) and r.APIExists('JS_WindowMessage_Intercept') then
  local cmd=r.AddRemoveReaScript(true,0,path,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end

-- Ruby 160 hover control
do
 local r=reaper
 local path=r.GetResourcePath()..'/Scripts/Ruby 160 - Hover wheel.lua'
 if r.file_exists(path) and r.APIExists('JS_WindowMessage_Intercept') then
  local cmd=r.AddRemoveReaScript(true,0,path,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end

-- Ruby Remote SSL G
do
 local r=reaper
 local file=r.GetResourcePath()..'/Scripts/Ruby Remote.lua'
 if r.file_exists(file) then
  local cmd=r.AddRemoveReaScript(true,0,file,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end

-- Ruby 2500 Remote
do
 local r=reaper
 local file=r.GetResourcePath()..'/Scripts/Ruby 2500 Remote.lua'
 if r.file_exists(file) then
  local cmd=r.AddRemoveReaScript(true,0,file,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end

-- Ruby 5500 Remote begin
do
 local r=reaper
 local file=r.GetResourcePath()..'/Scripts/Ruby 5500 Remote.lua'
 if r.file_exists(file) then
  local cmd=r.AddRemoveReaScript(true,0,file,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end
-- Ruby 5500 Remote end

-- Ruby Mixer First begin
do
 local r=reaper
 local file=r.GetResourcePath()..'/Scripts/Ruby Mixer First.lua'
 if r.file_exists(file) then
  local cmd=r.AddRemoveReaScript(true,0,file,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end
-- Ruby Mixer First end

-- Ruby Bus Input hover control
do
 local r=reaper
 local path=r.GetResourcePath()..'/Scripts/Ruby Bus Input - Hover wheel.lua'
 if r.file_exists(path) and r.APIExists('JS_WindowMessage_Intercept') then
  local cmd=r.AddRemoveReaScript(true,0,path,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end


-- Ruby Mixer Folders
do
 local r=reaper
 local file=r.GetResourcePath()..'/Scripts/Ruby Mixer Folders.lua'
 if r.file_exists(file) and r.APIExists('JS_WindowMessage_Intercept') then
  local cmd=r.AddRemoveReaScript(true,0,file,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end

-- Ruby Digital Auto Folder Tree
do
 local r=reaper
 local path=r.GetResourcePath()..'/Scripts/Ruby Digital - Auto Folder Tree.lua'
 if r.file_exists(path) then
  local cmd=r.AddRemoveReaScript(true,0,path,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end

-- Ruby Digital Trim Glow
do
 local r=reaper
 local file=r.GetResourcePath()..'/Scripts/Ruby Digital - Trim Glow.lua'
 if r.file_exists(file) and r.APIExists('JS_LICE_LoadPNG') then
  local id=r.AddRemoveReaScript(true,0,file,true)
  if id and id>0 and r.GetToggleCommandStateEx(0,id)~=1 then r.Main_OnCommand(id,0) end
 end
end

-- Ruby Digital Input Drawer
do
 local r=reaper
 local file=r.GetResourcePath()..'/Scripts/Ruby Digital - Input Drawer.lua'
 if r.file_exists(file) and r.APIExists('JS_Mouse_GetState') then
  local cmd=r.AddRemoveReaScript(true,0,file,true)
  if cmd and cmd>0 and r.GetToggleCommandStateEx(0,cmd)~=1 then r.Main_OnCommand(cmd,0) end
 end
end
