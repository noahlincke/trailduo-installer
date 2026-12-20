local _, T = ...
local builds = {
    WARRIOR={"Arms","Mining","Blacksmithing","two-handed weapon","Pull one enemy. Keep an escape path open."},
    PALADIN={"Retribution","Mining","Blacksmithing","two-handed weapon","Keep mana for a heal. Use your stun to buy time."},
    HUNTER={"Beast Mastery","Skinning","Leatherworking","ranged weapon","Feed your pet and check ammo. Let the pet land hits before shooting."},
    ROGUE={"Combat","Skinning","Leatherworking","main-hand weapon","Open from stealth. Keep an interrupt ready for casters."},
    PRIEST={"Shadow","Herbalism","Alchemy","wand","Shield before a risky pull. Finish with your wand to conserve mana."},
    SHAMAN={"Enhancement","Mining","Blacksmithing","melee weapon","Keep healing mana in reserve. Watch for extra pulls near totems."},
    MAGE={"Frost","Tailoring","Enchanting","wand","Open at range. Frost Nova, step away, then cast again."},
    WARLOCK={"Affliction","Tailoring","Enchanting","wand","At 10, check the Voidwalker quest and train Create Healthstone. Keep shards. Let the Voidwalker hit first, then Corruption and wand."},
    DRUID={"Feral","Skinning","Leatherworking","weapon with useful stats","Use Bear Form under pressure. Heal between pulls."},
}
local function professions(b)
    local names, aid = {}, false
    local function add(name, primary)
        if name == "First Aid" then aid = true
        elseif primary and name then names[#names+1] = name end
    end
    if GetProfessions and GetProfessionInfo then
        local indices = {GetProfessions()}
        for i=1,7 do
            if indices[i] then add(GetProfessionInfo(indices[i]), i<=2) end
        end
    elseif GetNumSkillLines and GetSkillLineInfo then
        local primary = {Engineering=true, Inscription=true, Jewelcrafting=true}
        for _,v in pairs(builds) do primary[v[2]],primary[v[3]]=true,true end
        for i=1,GetNumSkillLines() do
            local name, header = GetSkillLineInfo(i)
            if not header then add(name,primary[name]) end
        end
    end
    local mate = {Skinning="Leatherworking",Leatherworking="Skinning",Mining="Blacksmithing",Blacksmithing="Mining",
        Engineering="Mining",Tailoring="Enchanting",Enchanting="Tailoring",Herbalism="Alchemy",Alchemy="Herbalism"}
    local first = names[1] or b[2]
    local second = names[2] or mate[first] or b[3]
    return first.." + "..second, aid, first=="Leatherworking" or second=="Leatherworking"
end

-- Only fill an empty active plan, and only after Wowdee maps every point.
local function plan(class, b)
    local w = Wowdee
    if not w or w.DBReadOnly or not w.LEVEL_BUILDS then return end
    local build = w.LEVEL_BUILDS[class] and w.LEVEL_BUILDS[class][1]
    if not build or build.name ~= b[1].." leveling" then return end
    local p = w.CurrentPlan()
    if not p or p.class~=class or type(p.order)~="table" then return end
    if next(p.order) then return "Existing plan kept. Check /wowdee talents before spending." end
    local layout = w.ReadTalentLayout()
    if not layout then return end
    local _, loaded, total, missing = w.PlanFromBuild(layout,build)
    if not total or total<=0 or loaded~=total or #missing>0 then return end
    if w.LoadBuild(build)==total then return b[1].." loaded into Wowdee. Open /wowdee talents for the next point." end
end

local function wallet()
    local c = GetMoney()
    return ("|cffffd27a%dg %ds %dc|r"):format(math.floor(c/10000),math.floor(c/100)%100,c%100)
end
local function town(b)
    return "Repair first. Reserve trainer and supply money. Compare a |cffffd27a"..b[4].."|r, then replace weak or empty armor slots. Favor Stamina. Keep your coins if gear is worse."
end
local function pages(db)
    local label,class=UnitClass("player")
    local b=builds[class]
    local ok,pair,aid,leather=pcall(professions,b)
    if not ok then pair=b[2].." + "..b[3]; aid=false; leather=false end
    local city=UnitFactionGroup("player")=="Alliance"
    local level=UnitLevel("player")
    local talent=level<10 and "Your Wowdee plan starts at level 10." or db.plan or "Open /wowdee builds at 10. Check your current plan before loading."
    local craft=leather and "Use spare Light Leather for Light Armor Kits when trained. Apply to eligible gear. Bank excess." or "Open your professions once, then /wowdee professions for materials and training goals."
    return {
        {"Your route", label.."   /   Level "..level, "Open /bqf and click Build My Route. Make your navigator party leader. Both players should check Share My Progress With My Party in /bqf options.",
         "Use /trail view for both counters. Keep Questie for map pins and Wowdee for gear and plans. Wait until both logs are ready."},
        {"Your build",b[1].."   /   "..label,talent.." Spend points yourself in the game talent window.",
         b[5]},
        {"Your trades",pair,craft.." Keep learned skills. Visit trainers for missing ones.",
         (aid and "First Aid learned. " or "Check First Aid at the trainer. ").."Save Linen Cloth for Linen Bandages."..(city and " Ironforge: Nissa Firestone (55, 58)."..(leather and " Leatherworking: Gretta (39, 33)." or "") or "")},
        {"Town stop",wallet().."   /   Gear check",town(b),
         (city and class=="WARLOCK" and "Ironforge: warlock trainers near 51, 6. " or "").."Restock food, water and bandages. Pull one target together. Recover before the next pull. /trail town repeats this reminder."},
    }
end

local frame,db,step,inside,pending,paused
local function text(parent,font,x,y,width)
    local s=parent:CreateFontString(nil,"OVERLAY",font)
    s:SetPoint("TOPLEFT",x,y)
    s:SetWidth(width)
    s:SetJustifyH("LEFT")
    s:SetSpacing(4)
    return s
end
local function panel(w,h)
    local f=CreateFrame("Frame",nil,UIParent)
    f:SetSize(w,h)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.035,.09,.12,.97)
    local line=f:CreateTexture(nil,"ARTWORK")
    line:SetPoint("TOPLEFT")
    line:SetSize(w,3)
    line:SetColorTexture(.45,.86,.72,1)
    return f
end
local function button(label,x,fn)
    local b=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate")
    b:SetSize(104,26)
    b:SetPoint("BOTTOMLEFT",x,16)
    b:SetText(label)
    b:SetScript("OnClick",fn)
    return b
end
local function show(n)
    if InCombatLockdown() or UnitIsDeadOrGhost("player") then return end
    if not frame then
        frame=panel(446,342)
        frame:SetPoint("CENTER")
        frame:EnableMouse(true)
        frame:SetMovable(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart",frame.StartMoving)
        frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
        frame.head=text(frame,"GameFontNormalLarge",22,-22,402)
        frame.sub=text(frame,"GameFontHighlightLarge",22,-62,402)
        frame.a=text(frame,"GameFontHighlight",22,-104,402)
        frame.b=text(frame,"GameFontHighlight",22,-197,402)
        frame.back=button("Back",20,function() show(step-1) end)
        button("Later",172,function() frame:Hide(); T.say("Resume with /trail setup.") end)
        frame.next=button("Next",320,function()
            if step<4 then show(step+1)
            else db.done=true; db.step=nil; frame:Hide(); T.say("Ready. /trail setup reopens your guide. /trail town checks gear.") end
        end)
    end
    step=n
    if not db.done then db.step=n end
    local p=pages(db)[n]
    frame.head:SetText("TRAILDUO   /   "..n.." of 4     "..p[1])
    frame.sub:SetText("|cff85e1bf"..p[2].."|r")
    frame.a:SetText(p[3])
    frame.b:SetText(p[4])
    frame.back:SetEnabled(n>1)
    frame.next:SetText(n==4 and "Finish" or "Next")
    frame:Show()
end
local toast
local function remind()
    local b=builds[select(2,UnitClass("player"))]
    if not toast then
        toast=panel(384,132)
        toast:SetPoint("TOP",0,-95)
        toast.head=text(toast,"GameFontNormal",16,-14,352)
        toast.body=text(toast,"GameFontHighlight",16,-42,352)
    end
    toast.head:SetText("TOWN STOP     "..wallet())
    toast.body:SetText(town(b))
    toast:Show()
    if toast.timer then toast.timer:Cancel() end
    toast.timer=C_Timer.NewTimer(14,function() toast:Hide() end)
    T.say(wallet().."   "..town(b))
end
local old=SlashCmdList.TRAILDUO
SlashCmdList.TRAILDUO=function(input)
    local cmd=(input or ""):lower():match("^%s*(.-)%s*$")
    if cmd=="setup" or cmd=="town" then
        if not db or InCombatLockdown() or UnitIsDeadOrGhost("player") then return T.say("Try again when alive and out of combat.") end
        if cmd=="setup" then show(db.step or 1) else remind() end
        return
    end
    old(input)
    if cmd=="" or cmd=="help" then T.say("/trail setup - character guide   /trail town - spending reminder") end
end
local function update()
    if not db or InCombatLockdown() or UnitIsDeadOrGhost("player") then return end
    if not db.plan and UnitLevel("player")>=10 then
        local class=select(2,UnitClass("player"))
        local ok,result=pcall(plan,class,builds[class])
        if ok and result then db.plan=result; T.say(result) end
    end
    if paused then show(paused); paused=nil end
    if pending and frame and frame:IsShown() then pending=nil end
    if pending then
        pending=nil
        if time()-(db.lastTown or 0)>=600 then db.lastTown=time(); remind() end
    end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_UPDATE_RESTING","MERCHANT_SHOW","PLAYER_LEVEL_UP","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ALIVE","PLAYER_UNGHOST"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" then
        TrailDuoChar=TrailDuoChar or {}
        TrailDuoChar.guide=TrailDuoChar.guide or {}
        db=TrailDuoChar.guide
        if not db.done then paused=db.step or 1 end
        return
    elseif event=="PLAYER_REGEN_DISABLED" then
        if frame and frame:IsShown() then paused=step; frame:Hide() end
        if toast then toast:Hide() end
        return
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_UPDATE_RESTING" then
        local rest=IsResting()
        if rest and not inside and db and (db.done or inside~=nil) then pending=true end
        inside=rest
    elseif event=="MERCHANT_SHOW" then pending=true end
    C_Timer.After(1,update)
end)
