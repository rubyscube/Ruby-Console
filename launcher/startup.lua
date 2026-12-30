-- Start script: REAPER Update Utility (check for new versions)
local update_utility_cmd = '_RS852f0872789b997921f7f9d40e6f997553bd5147'
local update=reaper.NamedCommandLookup(update_utility_cmd)
if update>0 then reaper.Main_OnCommand(update,0) end


local rubyStarted=false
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
local choices={
 {name="Ruby Console",file="Drawer - Prism Sync - Copper - REC Rim - Prism Rec Lift Ring - Ruby Digital 0.9.52.ReaperThemeZip",sub="Luddites rejoice!",accent=0xF3B568},
 {name="Reapertips",file="Reapertips Theme.ReaperThemeZip",sub="Classic setup",accent=0x89C8DD}
}
local last=tonumber(r.GetExtState("RubyWorkspace","last"))==2 and 2 or 1
local focus=mode and 3-mode or last
local title="REAPER  ·  Workspace"
local w,h=700,610
local x,y=0,0
if r.JS_Window_GetRect then
 local ok,a,b,c,d=r.JS_Window_GetRect(r.GetMainHwnd())
 if ok then x=math.floor((a+c-w)/2) y=math.floor((b+d-h)/2) end
else
 local a,b,c,d=r.my_getViewport(0,0,0,0,0,0,0,0,true)
 x=math.floor((a+c-w)/2) y=math.floor((b+d-h)/2)
end
if not auto then
gfx.ext_retina=1
gfx.init(title,w,h,0,x,y)
local win=r.JS_Window_Find and r.JS_Window_Find(title,true)
if win then r.JS_Window_SetForeground(win) end
end
local registry=main..'/Ruby Workspaces.tsv'
local catalog,seen,ordered={},{},{}
local function add(path)
 if path and path:match('^/') and not path:find('[\r\n\t]') and path:lower():match('%.rpp$') and not seen[path] and r.file_exists(path) then
  seen[path]=true ordered[#ordered+1]=path
 end
end
local f=io.open(registry,'r')
if f then
 for line in f:lines() do local k,p=line:match('^([12])\t(.+)$') if p then catalog[p]=tonumber(k) add(p) end end
 f:close()
end
local ini=io.open(r.get_ini_file(),'r')
local history={}
if ini then
 for l in ini:lines() do local p=l:match('^recent%d+=(/.+)$') if p and not p:find("/Ruby-Digital/",1,true) then history[#history+1]=p end end
 ini:close()
end
for i=#history,1,-1 do add(history[i]) end
local function classify(p)
 if catalog[p] then return catalog[p] end
 local stream=io.open(p,'rb')
 if not stream then return 2 end
 local k=2
 local prev=''
 while true do
  local chunk=stream:read(65536)
  if not chunk then break end
  local text=prev..chunk
  if text:match('<JS "?Ruby [^\n]-%.jsfx') or text:find('P_EXT:RubyConsoleChannel1',1,true) or text:find('<RubyConsole',1,true) then k=1 break end
  prev=text:sub(-80)
 end
 stream:close()
 catalog[p]=k
 return k
end
local function remember(p,i)
 if not p or p=='' or p:find('[\r\n\t]') or not r.file_exists(p) then return end
 local latest=io.open(registry,'r')
 if latest then
  for line in latest:lines() do local n,v=line:match('^([12])\t(.+)$') if v then add(v) catalog[v]=tonumber(n) end end
  latest:close()
 end
 local tmp=registry..'.new'
 local out=io.open(tmp,'w')
 if not out then return end
 out:write(i,'\t',p,'\n')
 for _,v in ipairs(ordered) do if v~=p and catalog[v] then out:write(catalog[v],'\t',v,'\n') end end
 out:close()
 os.rename(tmp,registry)
 catalog[p]=i
 for j,v in ipairs(ordered) do if v==p then table.remove(ordered,j) break end end
 table.insert(ordered,1,p)
end
local function follow(p,i)
 local nextTime,lastName=0,''
 local function tick()
  if r.time_precise()>=nextTime then
   nextTime=r.time_precise()+1
   local j=0
   while true do
    local q,name=r.EnumProjects(j,'')
    if not q then return end
    if q==p then
     if name~='' and lastName~=name and r.file_exists(name) then remember(name,i) lastName=name end
     break
    end
    j=j+1
   end
  end
  r.defer(tick)
 end
 tick()
end
local function choose(i,project)
 if not auto and ((mode and i~=mode) or (not mode and live()==i)) then
  if request(i,project) then visible=false gfx.quit() return true end
  return false
 end
 local path=root..'/ColorThemes/'..choices[i].file
 if project and not r.file_exists(project) then r.MB('Project not found.','REAPER',0) return end
 if not r.file_exists(path) then r.MB('Missing theme\n'..path,title,0) return end
 if r.GetLastColorThemeFile()~=path then r.OpenColorThemeFile(path) end
 if r.GetLastColorThemeFile()~=path then r.MB('Could not load '..choices[i].name,title,0) return end
 visible=false if not auto then gfx.quit() end
 mode=i publish()
 r.SetExtState("RubyWorkspace","last",tostring(i),true)
 r.defer(function()
  local ok,err=pcall(function()
   if project then
    local j,found=0,false
    while true do
     local q,name=r.EnumProjects(j,'')
     if not q then break end
     if name==project then r.SelectProjectInstance(q) found=true break end
     j=j+1
    end
    if not found then
     local q,name=r.EnumProjects(-1,'')
     if name~='' or r.IsProjectDirty(q)~=0 or r.CountTracks(q)>0 or r.TrackFX_GetCount(r.GetMasterTrack(q))>0 then
      r.Main_OnCommand(40859,0)
      if r.EnumProjects(-1)==q then error('Could not open a new project tab') end
     end
     r.Main_openProject(project)
     if select(2,r.EnumProjects(-1,''))~=project then return end
    end
   else dofile(root..'/Scripts/Ruby Console - Projects.lua').start(i==1) end
   follow(r.EnumProjects(-1),i)
   if i==1 and not rubyStarted then rubyStarted=true r.defer(function() dofile(root..'/Scripts/Ruby Console - Startup.lua') end) end
  end)
  if not ok then r.MB(tostring(err),title,0) end
 end)
 return true
end
if auto then visible=false choose(auto,filename) return end
local scale
local function color(c,a) gfx.set((c>>16)/255,((c>>8)&255)/255,(c&255)/255,a or 1) end
local function box(x,y,w,h,c,a) color(c,a) gfx.rect(x*scale,y*scale,w*scale,h*scale) end
local function line(x,y,u,v,c) color(c) gfx.line(x*scale,y*scale,u*scale,v*scale,1) end
local function txt(x,y,size,str,c,bold)
 gfx.setfont(1,'Helvetica Neue',math.floor(size*scale),bold and 98 or 0)
 color(c) gfx.x=x*scale gfx.y=y*scale gfx.drawstr(str)
end
local function vu(x,y)
 box(x-3,y-3,132,62,0x0C0E10)
 for i=0,55 do
  local t=math.abs(i-23)/34
  gfx.set(1-.19*t,.89-.27*t,.66-.35*t,1)
  gfx.rect(x*scale,(y+i)*scale,126*scale,math.ceil(scale))
 end
 local cx,cy=x+63,y+56
 local function at(t,d) return cx+d*math.sin(t),cy-d*math.cos(t) end
 for k=0,32 do
  local a=(k-16)*.059
  local xx,yy=at(a,48)
  local u,v=at(a,k%4==0 and 39 or 44)
  local c=k>23 and 0xB9361D or 0x342B20
  line(xx,yy,u,v,c)
  if k<32 then local bx,by=at(a+.059,48) line(xx,yy,bx,by,c) end
 end
 txt(x+81,y+29,10,'VU',0x62341D,true)
 local u,v=at(-.4,53)
 line(cx,cy,u,v,0x582313) line(cx+1,cy,u+1,v,0x582313)
 color(0x302923) gfx.circle(cx*scale,(cy-1)*scale,5*scale,1,1)
end
local function timeline(x,y)
 box(x-3,y-3,132,62,0x101419)
 for k=0,8 do box(x+k*15,y,1,56,0x212C34) end
 for row=0,3 do
  local a=x+({0,15,0,30})[row+1]
  local len=({90,110,60,80})[row+1]
  local c=({0x84C3E2,0x9F9EE2,0x73D4BB,0x90B9D4})[row+1]
  box(a,y+row*14,len,12,c,.35)
  for k=0,len-2,2 do
   local t=1+math.abs(math.sin(k*1.75+row)*math.cos(k*.085))*4
   box(a+k,y+row*14+6-t,1,2*t,c)
  end
 end
 box(x+47,y-3,1,62,0xFFF3DC)
end
local offset,down,press=0,false,nil
local function fit(str,size,width,bold)
 gfx.setfont(1,'Helvetica Neue',math.floor(size*scale),bold and 98 or 0)
 if gfx.measurestr(str)<=width*scale then return str end
 while #str>0 and gfx.measurestr(str..'…')>width*scale do str=str:sub(1,(utf8.offset(str,-1) or 1)-1) end
 return str..'…'
end
local function draw()
 if not visible then return end
 scale=math.min(gfx.w/w,gfx.h/h)
 if scale<=0 then visible=false return end
 local key=gfx.getchar()
 if key<0 or key==27 then visible=false gfx.quit() return end
 if key==9 or key==1818584692 or key==1919379572 then focus=3-focus offset=0 end
 if key==49 or key==50 then focus=key-48 offset=0 end
 local mx,my=gfx.mouse_x/scale,gfx.mouse_y/scale
 local hit=nil
 local function area(k,x,y,a,b)
  if mx>=x and mx<x+a and my>=y and my<y+b then hit=k return true end
 end
 box(0,0,w,h,0x151719)
 txt(25,19,23,'Choose your workspace',0xF2EDE4,true)
 for i,c in ipairs(choices) do
  local l=i==1 and 24 or 358
  local hover=area(i,l,64,318,98)
  local active=focus==i
  box(l,64,318,98,active and c.accent or hover and 0x888B8C or 0x424547)
  box(l+1,65,316,96,active and 0x272A2C or 0x1D2022)
  if i==1 then vu(l+15,85) else timeline(l+15,85) end
  txt(l+156,82,19,c.name,0xF7F2E9,true)
  txt(l+156,112,13,i==1 and '8 channels  ·  SSL G' or 'Blank project',c.accent)
  txt(l+156,131,12,i==1 and 'Ruby Console FX' or 'No track or master FX',0xAFB2B2)
 end
 local c=choices[focus]
 local list={}
 for _,p in ipairs(ordered) do if classify(p)==focus then list[#list+1]=p end end
 local scroll=gfx.mouse_wheel
 gfx.mouse_wheel=0
 offset=math.max(0,math.min(math.max(0,#list-6),offset+(scroll==0 and 0 or scroll<0 and 1 or -1)))
 local hover=area('new',24,180,318,41)
 box(24,180,318,41,c.accent)
 if hover then box(24,180,318,41,0xffffff,.16) end
 local action=focus==1 and '+   New 8-channel project' or '+   New empty project'
 if mode and focus~=mode then action=live()==focus and 'Show other window' or 'Open in separate window' end
 txt(42,190,16,action,0x191B1C,true)
 local browse=area('open',358,180,318,41)
 box(358,180,318,41,browse and 0x484D50 or 0x303437)
 txt(376,190,16,'Open project…',0xF3F1E9,true)
 txt(25,245,14,c.name..'   /   Recent projects',c.accent,true)
 if #list>0 then txt(581,245,13,string.format('%d–%d  /  %d',offset+1,math.min(#list,offset+6),#list),0xAFB2B2) end
 if #list==0 then txt(26,294,15,'Open or save a project to add it here.',0xB5B8B9) end
 for j=1,math.min(6,#list-offset) do
  local p=list[offset+j]
  local y=274+(j-1)*47
  local name=p:match('([^/]+)$'):sub(1,-5)
  local dir=p:match('^(.+)/[^/]+$') or ''
  dir=dir:gsub('^/Users/[^/]+/','~/')
  local hi=area(p,24,y,652,46)
  box(24,y,652,46,hi and 0x34393B or 0x202325)
  txt(39,y+4,15,fit(name,15,571,true),0xF4F0E7,true)
  txt(39,y+25,12,fit(dir,12,590),0xA6ADB1)
  txt(650,y+9,20,'›',hi and c.accent or 0x899197,true)
 end
 txt(25,573,12,'1 / 2   Workspace      ·      Return   Select      ·      Right-click a project to move it',0xB1B6B9)
 local buttons=gfx.mouse_cap&3
 if buttons>0 and not down then press=hit down=buttons
 elseif buttons==0 and down then
  local btn=down down=false
  if press and press==hit then
   if type(hit)=='number' then focus=hit offset=0
   elseif hit=='new' then if choose(focus) then return end
   elseif hit=='open' then
    local ok,p=r.GetUserFileNameForRead('','Open in '..c.name,'rpp')
    if ok and p:lower():match('%.rpp$') and (classify(p)==focus or r.MB('Move this project to '..c.name..' and open it?',title,4)==6) then if choose(focus,p) then return end end
   elseif btn==2 then
    if r.MB('Move '..hit:match('[^/]+$')..' to '..choices[3-focus].name..'?\nOnly the list changes.',title,4)==6 then remember(hit,3-focus) end
   elseif choose(focus,hit) then return end
  end
 end
 if key==13 and choose(focus) then return end
 gfx.update()
 r.defer(draw)
end
r.defer(draw)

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

dofile(root..'/Scripts/Ruby Insert Menu.lua')()
