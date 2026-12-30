local r=reaper; local dir=r.GetResourcePath()..'/Scripts/Ruby Trim Glow/'
local modes={'read','touch','write','latch','preview'}
local widths={[58]='',[70]='mid_',[76]='wide_',[79]='master_'}
local pressed,bright,held=false,false,false
local layers,cache,cachePath={},{},{}
local function clear(k)
 local p=layers[k]; if not p then return end
 if r.JS_Window_IsWindow(p.h) then
  r.JS_Composite_Unlink(p.h,p.b,true)
  r.JS_Window_InvalidateRect(p.h,p.x,p.y,p.x+p.w,p.y+p.ht,false)
 end
 layers[k]=nil
end
local function cap(t,k,m,live)
 local ok,a=r.GetSetMediaTrackInfo_String(t,'P_UI_RECT:mcp.env','',false)
 if not ok then return end
 local x,y,w,h=a:match('(-?%d+) (-?%d+) (%d+) (%d+)')
 if not x then return end
 x,y,w,h=tonumber(x),tonumber(y),tonumber(w),tonumber(h)
 if h<10 then return end
 local width=math.floor(w*20/h+0.5)
 if not widths[width] then return end
 local cx,cy=x+w//2,y-h//2
 local tr,what=r.GetThingFromPoint(cx,cy)
 if tr~=t or what~='mcp.env' then return end
 local hwnd=r.JS_Window_FromPoint(cx,cy)
 if not hwnd or r.JS_Window_GetClassName(hwnd)~='REAPERMCPDisplay' then return end
 local u,v=r.JS_Window_ScreenToClient(hwnd,cx,cy)
 u,v=u-w//2,v-h//2
 local mx,my=r.GetMousePosition()
 local frame=held and 2 or (mx>=x and mx<x+w and my<=y and my>y-h) and (r.JS_Mouse_GetState(1)==1 and 2 or 1) or 0
 local p=layers[k]
 live[k]=true
 if p and p.x==u and p.y==v and p.h==hwnd and p.m==m and p.w==w and p.ht==h and p.frame==frame then return end
 clear(k)
 local path=dir..(bright and 'Bright/' or pressed and 'Pressed/' or '')..'mcp_'..widths[width]..'env_'..modes[m]..'.png'
 local b=cache[k]

 if b and cachePath[k]~=path then r.JS_LICE_DestroyBitmap(b);cache[k]=nil;b=nil end
 if not b then b=r.JS_LICE_LoadPNG(path);cache[k]=b;cachePath[k]=path end
 if not b then return end
 layers[k]={h=hwnd,b=b,x=u,y=v,w=w,ht=h,m=m,frame=frame}
 r.JS_Composite(hwnd,u,v,w,h,b,frame*width*2,0,width*2,40,true)
end
local function clean()
 for k in pairs(layers) do clear(k) end
 for _,p in pairs(cache) do r.JS_LICE_DestroyBitmap(p.b) end
end
local function update(dark)
  local live={}
  local theme=r.GetLastColorThemeFile()
  pressed=theme:find('/Prism Trim Press - ',1,true)~=nil
  bright=theme:find("/Prism Trim Bright - ",1,true)~=nil
  held=theme:find("/Prism Sync - ",1,true)~=nil or theme:find("/Prism Trim Held - ",1,true)~=nil
  local enabled=held or bright or pressed or theme:find('/Prism Trim Glow - ',1,true)
  if enabled and dark then
   local override=r.GetGlobalAutomationOverride()
   for i=-1,r.CountTracks(0)-1 do
    local t=i==-1 and r.GetMasterTrack(0) or r.GetTrack(0,i)
    local m=override>=0 and override or r.GetTrackAutomationMode(t)
    if modes[m] and (i==-1 or r.IsTrackVisible(t,true)) then cap(t,i,m,live) end
   end
  end
  for k in pairs(layers) do if not live[k] then clear(k) end end
end
return update,clean
