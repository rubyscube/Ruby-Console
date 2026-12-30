local r=reaper
local root=r.GetResourcePath()
local home=os.getenv('HOME')..'/Library/Application Support/'
local main=home..'REAPER'
local alt=home..'Ruby Console Companion'
local peer=root==main and alt or main
local function file(path)
 local f=io.open(path,'r')
 if not f then return '' end
 local s=f:read('*a') f:close() return s
end
local function write(path,s)
 local f=assert(io.open(path..'.tmp','w'))
 assert(f:write(s)) f:close() assert(os.rename(path..'.tmp',path))
end
local function live()
 local time,mode=file(peer..'/RubyWindow.state'):match('^(%d+) (%d)')
 return time and math.abs(os.time()-tonumber(time))<6 and tonumber(mode) or nil
end
local mode,visible=nil,false
local function publish()
 write(root..'/RubyWindow.state',os.time()..' '..(mode or 0))
end
local function request(i,path)
 local status=live()
 local cmd=peer..'/RubyWindow.request'
 write(cmd,os.time()..' '..i..'\n'..(path or ''))
 if not status then
  local code=r.ExecProcess('/usr/bin/open -n -a /Applications/REAPER.app --args -newinst -nosplash -cfgfile "'..peer..'/reaper.ini" -new',5000)
  if not code or not code:match('^0') then os.remove(cmd) r.MB('Could not open the other REAPER window.','Ruby Console',0) return false end
 end
 return true
end
local function welcome(auto,filename)
 if visible and not auto then return end
 if visible then gfx.quit() end
 visible=true
