end
local function receive()
 local path=root..'/RubyWindow.request'
 local data=file(path)
 if data=='' then return false end
 os.remove(path)
 local t,i,name=data:match('^(%d+) ([12])\n([^\n\r]*)$')
 if not t or math.abs(os.time()-tonumber(t))>120 then return false end
 i=tonumber(i)
 r.SetExtState('RubySide','raiseWorkspace','1',false)
 if mode==i and name=='' then return true end
 if mode and mode~=i then return false end
 if name~='' and (not name:match('^/') or not name:lower():match('%.rpp$')) then return false end
 welcome(i,name~='' and name or nil)
 return true
end
r.atexit(function() os.remove(root..'/RubyWindow.state') end)
publish()
local tickAt,heartbeat=0,0
local function service()
 local now=r.time_precise()
 if now>=tickAt then
  tickAt=now+.18
  if now>=heartbeat then heartbeat=now+1 publish() end
  receive()
  if r.GetExtState('RubyWorkspace','show')=='1' then
   r.DeleteExtState('RubyWorkspace','show',false)
   if not mode then mode=r.GetLastColorThemeFile():find('Reapertips',1,true) and 2 or 1 publish() end
   welcome()
  end
 end
 r.defer(service)
end
if not receive() then welcome() end
service()
