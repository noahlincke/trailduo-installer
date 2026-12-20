-- Run with Lua 5.1 from the repository root.
local frames, buttons, strings = {},{},{}
local noop=function() end
local methods={Show=function(s)s.visible=true end, Hide=function(s)s.visible=false end,
 IsShown=function(s)return s.visible end,SetText=function(s,t)s.text=t end,
 SetScript=function(s,k,f)s[k]=f end,CreateTexture=function(s)return s end}
function CreateFrame(t)
 local f=setmetatable({visible=true},{__index=function(_,k)if k=="timer" then return nil end;return methods[k] or noop end})
 frames[#frames+1]=f
 if t=="Button" then buttons[#buttons+1]=f end
 return f
end
function methods:CreateFontString()
 local f=CreateFrame("Font")
 strings[#strings+1]=f
 return f
end
local combat,now,rest,level=false,1000,false,10
function UnitClass()return "Warlock","WARLOCK" end
function UnitFactionGroup()return "Alliance" end
function UnitLevel()return level end
function UnitIsDeadOrGhost()return false end
function InCombatLockdown()return combat end
function IsResting()return rest end
function time()return now end
function GetMoney()return 12345 end
function GetProfessions()return 1,2 end
function GetProfessionInfo(i)return i==1 and "Skinning" or "Leatherworking",22 end
C_Timer={After=function(_,fn)fn()end,NewTimer=function()return {Cancel=noop}end}
local order,loads={},0
Wowdee={LEVEL_BUILDS={WARLOCK={{name="Affliction leveling"}}},
 CurrentPlan=function()return {class="WARLOCK",order=order} end,
 ReadTalentLayout=function()return {} end,PlanFromBuild=function()return {},51,51,{} end,
 LoadBuild=function()loads=loads+1;return 51 end}
local old=false
SlashCmdList={TRAILDUO=function()old=true end}
assert(loadfile("TrailDuo/Guide.lua"))("TrailDuo",{say=noop})
local function fire(e)frames[1]:OnEvent(e) end
local function login()
 TrailDuoChar={}
 fire("PLAYER_LOGIN");fire("PLAYER_ENTERING_WORLD")
end
login()
assert(loads==1 and frames[2].visible)
buttons[3]:OnClick()
assert(strings[2].text:find("Affliction"))
combat=true;fire("PLAYER_REGEN_DISABLED");assert(not frames[2].visible)
combat=false;fire("PLAYER_REGEN_ENABLED");assert(frames[2].visible)
buttons[3]:OnClick()
assert(strings[2].text:find("Skinning + Leatherworking",1,true))
assert(strings[4].text:find("Nissa"))
buttons[3]:OnClick();buttons[3]:OnClick()
assert(TrailDuoChar.guide.done and not frames[2].visible)
fire("PLAYER_LOGIN");fire("PLAYER_ENTERING_WORLD");assert(not frames[2].visible)
rest=true;fire("PLAYER_UPDATE_RESTING");assert(strings[5].text:find("1g 23s 45c"))
now=1050;fire("MERCHANT_SHOW");assert(TrailDuoChar.guide.lastTown==1000)
now=1650;fire("MERCHANT_SHOW");assert(TrailDuoChar.guide.lastTown==1650)
SlashCmdList.TRAILDUO("binds");assert(old)
order={44};login();assert(loads==1 and frames[2].visible)
order={};level=9;login();assert(loads==1)
Wowdee.PlanFromBuild=function()return {},3,51,{"missing"} end
level=10;fire("PLAYER_LEVEL_UP");assert(loads==1)
print("Guide smoke tests passed")
