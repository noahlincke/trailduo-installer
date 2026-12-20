local _, T = ...
local say = T.say

BINDING_HEADER_TRAILDUO = "TrailDuo"
BINDING_NAME_TRAILDUO_VIEW = "Switch mini / full party tracker"
BINDING_NAME_TRAILDUO_ROAM = "Hide / restore route and arrow"
BINDING_NAME_TRAILDUO_BOOK = "Dungeon plans / current dungeon quests"

-- Character macros can be dragged to a native gamepad bar. Creating them never
-- binds a key, overwrites a slot or targets anything.
local macros = {
    { "TrailView", "INV_Misc_Map_01", "/trail view" },
    { "TrailRoam", "Ability_Stealth", "/trail roam" },
    { "TrailBook", "INV_Misc_Book_09", "/trail book" },
    { "TrailVoice", "INV_Misc_Ear_Human_01", "/sp" },
    { "TrailAssist", "Ability_Hunter_SniperShot", "/target [@focustarget,harm,nodead]" },
}
local function makeMacros()
    if not (GetMacroInfo and GetNumMacros and CreateMacro) then
        say("Macro API unavailable. Use the manual recipes in the guide.")
        return
    end
    local made, existing, bodies = 0, 0, {}
    local account, character = GetNumMacros()
    local limits = Constants and Constants.MacroConsts or {}
    local offset = limits.MAX_ACCOUNT_MACROS or 120
    for i = 1, account + character do
        local name, _, body = GetMacroInfo(i <= account and i or offset + i - account)
        if name then bodies[name] = body or "" end
    end
    for _, m in ipairs(macros) do
        if bodies[m[1]] then
            existing = existing + 1
            if bodies[m[1]] ~= m[3] then say("Name in use, left alone: " .. m[1]) end
        elseif character + made >= (limits.MAX_CHARACTER_MACROS or 30) then
            say("Character macro slots full. Free space and run /trail macros again.")
            break
        else
            local ok, index = pcall(CreateMacro, m[1], "Interface\\Icons\\" .. m[2], m[3], true)
            if ok and index and index > 0 then
                made = made + 1
            else
                say("Could not create " .. m[1] .. ". Check free character macro slots.")
            end
        end
    end
    say(made .. " created, " .. existing .. " existing. Open /macro and drag your picks to the bar.")
end

local function routeAction(cmd)
    local bqf, db = SlashCmdList.BUDDIESQUESTFOREVER, BuddiesQuestForeverDB
    if not (bqf and db and db.opt) then return say("Enable BuddiesQuestForever and run /bqf.") end
    local inside, kind = IsInInstance()
    if cmd == "book" then
        local dungeon = inside and (kind == "party" or kind == "raid")
        return bqf(dungeon and "panel" or "dungeons")
    end
    if cmd == "roam" then
        local state = TrailDuoChar.roam
        if state then
            if not state.paused then bqf("arrow on") end
            if not state.hidden then bqf("show") end
            TrailDuoChar.roam = nil
        else
            TrailDuoChar.roam = { hidden = db.hidden, paused = db.paused }
            if not db.paused then bqf("arrow off") end
            if not db.hidden then bqf("hide") end
        end
        return
    end
    -- The compact title line omits buddy rows. Cycle the mini and full views only.
    if TrailDuoChar.roam then routeAction("roam") end
    if db.hidden then bqf("show") end
    if db.opt.compact then
        bqf("compact")
        if db.opt.mini then bqf("mini") end
    else
        bqf("mini")
    end
end

local function check()
    local db = BuddiesQuestForeverDB
    if db and db.opt then
        if type(db.route) ~= "table" or not next(db.route) then say("No route yet. Use /bqf to build yours.") end
        if not db.opt.share then say("Buddies party progress sharing is off.") end
        if db.hidden or db.paused then say("Route hidden or paused. Check /trail roam or /bqf show.") end
    end
    T.preset("check")
    local metadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    if not metadata then return say("Check audio packs on the AddOns screen.") end
    local faction = UnitFactionGroup("player")
    local packs = { "SpokenQuestsAudioShared", "SpokenQuestsAudioGossip", "SpokenPlacesAudio", "SpokenReadablesAudio" }
    if faction == "Alliance" or faction == "Horde" then
        packs[#packs+1] = "SpokenQuestsAudio" .. faction
    end
    local function missingFiles(names)
        -- Quest packs load on demand. Loaded status would give a false negative.
        local missing = {}
        for _, name in ipairs(names) do
            local ok, title = pcall(metadata, name, "Title")
            if not ok or not title then missing[#missing+1] = name end
        end
        return missing
    end
    local other = missingFiles({ "QuestieDB", "Baganator", "Syndicator", "Auctionator" })
    if #other > 0 then say("Check addon folders: " .. table.concat(other, ", ")) end
    local missing = missingFiles(packs)
    say(#missing == 0 and "Audio pack files found. Try a quest's Play button."
        or "Check audio folders: " .. table.concat(missing, ", "))
end

SLASH_TRAILDUO1 = "/trail"
SlashCmdList.TRAILDUO = function(input)
    TrailDuoDB = TrailDuoDB or {}
    TrailDuoChar = TrailDuoChar or {}
    local cmd = (input or ""):lower():match("^%s*(.-)%s*$")
    if cmd == "" or cmd == "help" then
        say("/trail check, apply, undo, macros, view, roam, book")
        say("Apply changes shared settings, auto-loot, grey sales and personal repairs. Then /reload.")
        return
    end
    if InCombatLockdown() then return say("Use /trail after combat.") end
    if cmd == "view" or cmd == "roam" or cmd == "book" then
        routeAction(cmd)
    elseif cmd == "macros" then
        makeMacros()
    elseif cmd == "check" then
        check()
    elseif cmd == "apply" or cmd == "undo" then
        if TrailDuoChar.roam then return say("Leave roam with /trail roam first.") end
        T.preset(cmd)
    else
        say("Type /trail for commands.")
    end
end
