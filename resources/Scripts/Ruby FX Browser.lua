-- Non-modal FX picker. The rest of the console keeps its defer loop.
return function(done)
 local r=reaper
 local entries={}
 for i=0,50000 do
  local ok,s=r.EnumInstalledFX(i)
  if not ok then break end
  if not s:find('JS: Ruby ',1,true) and not s:match('^FXCHAIN:') then
   local fmt,display=s:match('^([^:]+): (.*)$')
   entries[#entries+1]={s,fmt or 'FX',display or s,s:lower()}
  end
 end
 table.sort(entries,function(a,b)return a[3]:lower()<b[3]:lower() end)
 local x,y=r.GetMousePosition()
 gfx.init('Ruby Console • Other Insert FX',386,366,0,math.max(0,x-130),math.max(0,y-155))
 gfx.ext_retina=1
 local filter,old,items='',nil,{}
 local top,sel,was=0,1,true
 local function close(i) gfx.quit() done(i and items[i] and items[i][1]) end
 local function color(n) gfx.set(((n>>16)&255)/255,((n>>8)&255)/255,(n&255)/255,1) end
 local function step()
  local key=gfx.getchar()
  if key<0 or key==27 then return close() end
  if key==13 and items[sel] then return close(sel) end
  if key==8 then filter=filter:sub(1,-2)
  elseif key>=32 and key<127 then filter=filter..string.char(key)
  elseif key==1685026670 then sel=math.min(#items,sel+1)
  elseif key==30064 then sel=math.max(1,sel-1) end
  if old~=filter then
   old=filter items={} top=0 sel=1
   for _,entry in ipairs(entries) do
    if entry[4]:find(filter:lower(),1,true) then items[#items+1]=entry end
   end
  end
  local k=gfx.ext_retina
  local h=26*k
  local rows=math.max(1,math.floor((gfx.h-68*k)/h))
  local function txt(x,y,s,c,sz)
   gfx.setfont(1,'Helvetica Neue',math.floor(sz*k),98)
   gfx.x=x*k gfx.y=y*k color(c) gfx.drawstr(s,0,gfx.w-10*k,gfx.h)
  end
  if key~=0 then top=math.max(0,math.min(sel-1,math.max(top,sel-rows))) end
  if gfx.mouse_wheel~=0 then top=math.max(0,math.min(#items-rows,top+(gfx.mouse_wheel>0 and -3 or 3))) gfx.mouse_wheel=0 end
  color(0x1b1c1d) gfx.rect(0,0,gfx.w,gfx.h)
  txt(11,8,'RUBY',0xe2694c,12) txt(57,8,'OTHER INSERT FX',0xe6d5b8,12)
  color(0x101111) gfx.rect(8*k,28*k,gfx.w-16*k,29*k)
  txt(15,34,filter=='' and 'Type to search…' or filter..'|',filter=='' and 0xa49b8a or 0xffcb81,14)
  local press=gfx.mouse_cap&1~=0
  if #items==0 then txt(16,73,'No matches',0xbdb6ae,13) end
  for j=1,math.min(rows,#items-top) do
   local y=63+(j-1)*26
   local hit=gfx.mouse_x>=0 and gfx.mouse_x<gfx.w and gfx.mouse_y>=y*k and gfx.mouse_y<(y+26)*k
   if hit and press and not was then return close(top+j) end
   local ent=items[top+j]
   color(hit and 0x50402e or top+j==sel and 0x3e3830 or 0x282a2b)
   gfx.rect(8*k,y*k,gfx.w-16*k,25*k)
   txt(15,y+6,ent[2]:sub(1,6),0xd9a860,11)
   txt(68,y+4,ent[3],0xece5d8,13)
  end
  was=press gfx.update() r.defer(step)
 end
 step()
end
