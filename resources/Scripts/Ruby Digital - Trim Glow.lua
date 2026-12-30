-- Both LEDs are drawn in the Record Cue callback.
local r=reaper
local id=r.NamedCommandLookup('_RS62212ca249b8aa222417cd4b94697d6cbd73b46f')
if id>0 and r.GetToggleCommandStateEx(0,id)~=1 then r.Main_OnCommand(id,0) end
