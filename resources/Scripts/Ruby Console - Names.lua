local function loadNames(r,p,master,s,rect,tracks)
 local buffers={}
 local paper=r.JS_LICE_LoadPNG(r.GetResourcePath()..'/Scripts/Ruby Paper.png')
 local src=r.GetResourcePath()..'/Scripts/Ruby Console - Ink'
 local glyph=dofile(src..'.lua')
 local atlas=r.JS_LICE_LoadPNG(src..'.png')

 local function erase(t)
  local o=buffers[t]
  if not o then return end
  if r.JS_Window_IsWindow(o.h) then r.JS_Composite_Unlink(o.h,o.b,true) end
  r.JS_LICE_DestroyBitmap(o.b) buffers[t]=nil
 end
 local function clean()
  for t in pairs(buffers) do erase(t) end
  if paper then r.JS_LICE_DestroyBitmap(paper) paper=nil end
  if atlas then r.JS_LICE_DestroyBitmap(atlas) atlas=nil end
 end
 local nextTime=0
 local function paint(rows,tape,force)
  local now=r.time_precise()
  if not force and now<nextTime then return end
  nextTime=now+.12
  local last
  for j=r.CountTracks(p)-1,0,-1 do
   local tr=r.GetTrack(p,j)
   if r.IsTrackVisible(tr,true) and r.GetMediaTrackInfo_Value(tr,'I_MCPW')>0 then last=tr break end
  end
  local groups,active,visible={}, {},0
  if tape then
   for i=0,r.CountTracks(p)-1 do
    local tr=r.GetTrack(p,i)
    local delta=math.floor(r.GetMediaTrackInfo_Value(tr,'I_FOLDERDEPTH'))
    if delta>0 then active[#active+1]={} end
    if r.IsTrackVisible(tr,true) and r.GetMediaTrackInfo_Value(tr,'I_MCPW')>0 then
     visible=visible+1
     local item={number=visible}
     groups[tr]=item
     for j,g in ipairs(active) do
      g.start=g.start or visible
      g.stop=visible
      item[j]=g
     end
    end
    for j=1,-delta do if #active>0 then table.remove(active) end end
   end
  end
  local previous
  tracks(function(t,m)
   local left=previous
   if not m and r.IsTrackVisible(t,true) and r.GetMediaTrackInfo_Value(t,'I_MCPW')>0 then previous=t end
   if not tape then erase(t) return end
   local a,b,w=rect(t)
   if not a or not w or w<1 or not r.IsTrackVisible(t,true) and not m then erase(t) return end
   local cx=math.floor(a+(m and 60 or 39)*s)
   local cy=math.floor(b-(314+(tape and 8 or 0)+rows*8)*s)
   local h=r.JS_Window_FromPoint(cx,cy)
   if not h or r.JS_Window_GetClassName(h)~='REAPERMCPDisplay' then erase(t) return end
   local x,y=r.JS_Window_ScreenToClient(h,cx,cy)
   local width=math.floor((m and 118 or 86)*s)
   local height=math.floor((24+(tape and 16 or 0)+rows*16)*s)
   x,y=x-width//2,y-height//2
   local lines={}
   if m then
    local _,path=r.EnumProjects(-1,'')
    lines[1]=path:match('([^/]+)$') or 'Untitled'
    lines[1]=lines[1]:gsub('%.[Rr][Pp][Pp]$','')
   else
    lines[1]=select(2,r.GetSetMediaTrackInfo_String(t,'P_NAME','',false))
   end
   local idx=math.floor(r.GetMediaTrackInfo_Value(t,'IP_TRACKNUMBER'))
   local color=r.GetTrackColor(t)
   local prior=left and r.GetTrackColor(left) or -1
   local item=groups[t]
   local sig=''
   if item then
    sig=tostring(item.number)
    for j,g in ipairs(item) do sig=sig..'/'..g.start..'-'..g.stop end
   end
   local key=sig..':'..tostring(t==last)..idx..':'..color..':'..prior..':'..table.concat(lines,'\n')..tostring(tape)..rows
   local o=buffers[t]
   if o and o.key==key and o.h==h and o.x==x and o.y==y then return end
   if o and o.key==key and o.h==h then
    o.x,o.y=x,y
    r.JS_Composite(h,x,y,width,height,o.b,0,0,width*2,height*2,true)
    return
   end
   erase(t)
   local W,H=width*2,height*2
   local bmp=r.JS_LICE_CreateBitmap(true,W,H)
   r.JS_LICE_Clear(bmp,0)
   local pen=tape and not m
   local startX=2+idx%5
   local endX=2+(idx*11+1)%7
   local top=10+rows*2+idx%3
   local bot=H-10-rows*2-idx%3
   if pen then
    local function ink(c)
     if c<=0 then return 0 end
     local red,green,blue=r.ColorFromNative(c)
     return 0xFF000000|(red<<16)|(green<<8)|blue
    end
    local current,previousColor=ink(color),ink(prior)
    local inset=math.floor((8+2*rows)*s)
    r.JS_LICE_ScaledBlit(bmp,0,inset,W,H-2*inset,paper,0,0,344,224,1,'COPY')
    local firstEnd={5,7,9,8,13,16,24,15,12,9,4,3,7,13,14,19,18,20,26,27,31}
    local lastEnd={29,25,23,18,19,15,14,7,4,3,8,11,24,21,18,22,16,15,14,10,8}
    local function rip(right,v)
     local points=right and lastEnd or firstEnd
     local i=math.min(19,math.floor(v*20))
     local u=v*20-i
     local n=points[i+1]*(1-u)+points[i+2]*u
     local seed=math.sin((v*421+(right and 47 or 3))*113.21)*8349
     local noise=seed-math.floor(seed)
     return math.floor(s*math.max(1,n+(noise-.5)*4)),noise
    end
    local function cut(right,row,v)
     local n,z=rip(right,v)
     local a=right and W-n or n
     r.JS_LICE_FillRect(bmp,right and a or 0,row,n,1,0,1,'COPY')
     local width=math.floor(s*(1+z*3+5*math.exp(-((v-(right and .65 or .26))^2)*110)))
     r.JS_LICE_FillRect(bmp,right and a-width or a,row,width,1,0xFFFFF2CE,.24+z*.44,'COPY')
     if z>.65 then
      local l=math.min(n,math.ceil((z-.6)*17*s))
      r.JS_LICE_FillRect(bmp,right and a or a-l,row,l,1,0xCFE6D5AE,1,'COPY')
     end
    end
    for row=inset,H-1-inset do
     local u=math.min(1,math.max(0,(row-top)/(bot-top)))
     local edge=left and math.floor(startX+(endX-startX)*u+1.5) or 0
     if row>inset and row<H-inset-2 then
     if edge>0 and previousColor~=0 then r.JS_LICE_FillRect(bmp,0,row,edge,1,previousColor,.31,'COPY') end
     if current~=0 then r.JS_LICE_FillRect(bmp,edge,row,W-edge,1,current,.31,'COPY') end
     end
     local v=(row-inset)/(H-2*inset)
     if not left then cut(false,row,v) end
     if t==last then cut(true,row,v) end
    end
    local function tuft(right,v,len,dy)
     local y=inset+math.floor(v*(H-2*inset))
     local n=rip(right,v)
     local d=right and 1 or -1
     local x=right and W-n or n
     local tip=x+d*math.min(n-1,len*s)
     r.JS_LICE_Line(bmp,x-d*4,y,tip,y+dy*s,0xFFE6D3A9,1,'COPY',true)
     r.JS_LICE_Line(bmp,x-d*3,y+1,tip-d*3,y+dy*s+1,0xCCA99468,1,'COPY',true)
    end
    if not left then
     tuft(false,.28,14,-3) tuft(false,.31,10,-2) tuft(false,.78,13,4) tuft(false,.92,9,2)
    end
    if t==last then
     tuft(true,.08,14,2) tuft(true,.61,16,4) tuft(true,.65,11,4) tuft(true,.81,9,-2)
    end
   end
   local size=math.floor((pen and 35 or 25)*s)
   local limit=W-(m and 8 or 20)-(pen and ((not left and 27 or 0)+(t==last and 27 or 0)) or 0)
   local shift=0
   if item then
    for j,g0 in ipairs(item) do
     if g0.start==item.number then shift=shift+6 limit=limit-12 end
     if g0.stop==item.number then shift=shift-6 limit=limit-12 end
    end
   end
   local g=glyph[pen and 2 or 1]
   local function lettering(str,y)
    local scale=size/(pen and 30 or 25)
    local x=0
    for _,c in utf8.codes(str) do
     local ch=g[c] or g[63]
     local adv=ch[3]*scale*(pen and .89 or 1)
     if y then
      local dst=math.floor((W-y.width)/2+shift+(pen and ((not left and 10 or 0)-(t==last and 10 or 0)) or 0)+x+.5)
      local jitter=pen and math.sin(idx*13+x*.4)*.86 or 0
      local slope=pen and math.sin(idx*7+2)*.042 or 0
      local offset=(jitter+(x-y.width/2)*slope)*(#lines>1 and .52 or 1)
      local vs=pen and math.min(scale,(rows==0 and 1.03 or #lines==rows+1 and .91 or 1.22)*s) or scale
      r.JS_LICE_ScaledBlit(bmp,dst-math.floor(3*scale),math.floor(y.center-22*vs+offset-1),math.ceil(adv+6*scale),math.floor(44*vs),atlas,ch[1]-3,ch[2],ch[3]+6,44,pen and (.94+.04*math.sin(x*5)) or 1,'COPY,ALPHA')
     end
     x=x+adv
    end
    return x
   end
   local measure=lettering
   local source=lines[1]
   if not utf8.len(source) then source=source:gsub('[\128-\255]','?') end
   local function pop(str)
    local pos=utf8.offset(str,-1)
    return pos and str:sub(1,pos-1) or ''
   end
   local function wrap()
    local left=source:gsub('%s+',' '):match('^%s*(.-)%s*$')
    lines={}
    while left~='' and #lines<=rows do
     local line=''
     for word in left:gmatch('%S+') do
      local test=line=='' and word or line..' '..word
      if measure(test)>limit then break end
      line=test
     end
     if line=='' then
      local first=left:match('^%S+')
      local lo,hi=1,math.min(45,utf8.len(first) or 1)
      while lo<hi do
       local n=(lo+hi+1)//2
       if measure(first:sub(1,(utf8.offset(first,n+1) or #first+1)-1))<=limit then lo=n else hi=n-1 end
      end
      line=first:sub(1,(utf8.offset(first,lo+1) or #first+1)-1)
     end
     lines[#lines+1]=line
     left=left:sub(#line+1):gsub('^ +','')
    end
    return left==''
   end
   while not wrap() do
    if size<=math.floor(19*s) then
     local v=lines[#lines]
     while #v>0 and measure(v..'…')>limit do v=pop(v) end
     lines[#lines]=v..'…'
     break
    end
    size=size-3
   end
   for i,text in ipairs(lines) do
    lettering(text,{width=measure(text),center=H/2+(i-(#lines+1)/2 )*27*s})
   end
   if pen and left then
    local a,b=startX,endX
    for j=0,2 do
     r.JS_LICE_Line(bmp,a+j,top,b+j,bot,0xFF192133,1,'COPY',true)
    end
   end
   if pen and item then
    for level=1,math.min(4,#item) do
     local group=item[level]
     local first=group.start==item.number
     local final=group.stop==item.number
     local depth=level-1
     local c=({0xFF80231B,0xFF182F5A,0xFF125039,0xFF4B214F})[level]
     local pad=(18+rows*2+depth*8)*s
     local x0=first and (left and 14+depth*7 or 35+depth*5)*s or -3
     local x1=final and W-(t==last and 34+depth*5 or 9+depth*7)*s or W+3
     local y0,y1=pad,H-pad
     local radius=math.min((y1-y0)*.28,(((group.start*27+level*43)%8)+10)*s)
     local seed=group.start*27+level*43
     local function dab(x,y,weight)
      local gx=x+(item.number-1)*W
      local k=gx*.024+y*.017+seed
      local r0=(2.05+.30*math.sin(k*2)+.17*math.sin(k*9))*s*weight
      r.JS_LICE_FillCircle(bmp,x,y,r0,c,.89,'COPY',true)
     end
     for side=0,1 do
      local topY=side==0 and y0 or y1
      local dir=side==0 and 1 or -1
      local l=x0+(first and radius or 0)
      local h=x1-(final and radius or 0)
      for x=l,h,1 do
       local gx=x+(item.number-1)*W
       local k=gx/s+seed+side*128
       local dy=(1.48*math.sin(k*.024)+.48*math.sin(k*.071)+.16*math.sin(k*.37))*s
       local fade=math.min(1,first and (x-l)/16 or 1,final and (h-x)/16 or 1)
       dab(x,topY+dy*fade,1)
       if side==1 and math.sin(k*.013)>.53 then dab(x,topY+dy*fade-2*s,.44) end
      end
      for j=0,1 do
       if (j==0 and first) or (j==1 and final) then
        local sign=j==0 and 1 or -1
        local x=j==0 and x0 or x1
        for i=0,24 do
         local a=i*math.pi/48
         dab(x+sign*radius*(1-math.sin(a)),topY+dir*radius*(1-math.cos(a))+.8*math.sin(2*a),1.09)
        end
        if side==0 then
         for yy=y0+radius,y1-radius do
          local u=(yy-y0-radius)/(y1-y0-2*radius)
          dab(x+s*math.sin(u*math.pi)*(2.2*math.sin(seed+j*4)+.85*math.sin(8*u)),yy,1.12)
         end
         if j==0 then
          for i=0,18 do dab(x+radius+i,y0+math.sin(i*.17)*1.2+i*.17,.73) end
         end
        end
       end
      end
     end
    end
   end
   buffers[t]={h=h,x=x,y=y,b=bmp,key=key}
   r.JS_Composite(h,x,y,width,height,bmp,0,0,W,H,true)
  end)
 end
 return clean,paint
end
return loadNames
