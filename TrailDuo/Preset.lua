local _, T = ...

function T.say(message)
    print("|cff7ae2beTrailDuo|r  " .. message)
end

-- Only scalar preferences. No copied character records, route indices, layouts or binds.
local route = {
    mini = true, compact = false, hideCombat = true, bigArrow = false, arrow = true,
    sound = false, chat = false, sessionSummary = false, shareRemind = false,
    buddies = true, party = true, partyShare = true, tips = true, alsoHere = true,
    trainerRemind = true, travel = true, bagsVendor = true, questItems = true,
    autoJunk = false, autoAccept = false, autoTurnIn = false,
}
local plus = {
    AutoSellJunk = "On", AutoRepairGear = "On", AutoRepairGuildFunds = "Off",
    FasterLooting = "On", AutomateGossip = "Off", AutomateQuests = "Off",
    MinimapModder = "On", MinimapButtonBag = "On", HideMiniAddonButtons = "On",
    HideMiniAddonMenu = "On", SquareMinimap = "On",
}
local maps = {
    RevealMap = "On", ShowCoords = "On", ShowZoneLevels = "On",
    ShowDungeonIcons = "On", ShowDungeonMaps = "On", ShowFlightPoints = "On",
    ShowBoatZeppTram = "On", ShowZoneCrossings = "On", ShowPointsOfInterest = "On",
    UnlockMap = "On", EnableMovement = "On", HideBlackoutFrame = "On",
}
local wowdee = {
    guideOn = false, guideTracker = false, tracker = false, toasts = false,
    dingPopup = false, rareAlert = false, rareAssist = false, rareSound = false,
    minimapHidden = true, minimapTrayEnabled = false, xpBar = false,
    previously = false, recap = false, dungeonQuests = false, questRewards = false,
    classHubButton = false, professionHubButton = false, tooltip = true,
    autoAccept = false, autoGossip = false, autoTurnIn = false, autoSellJunk = false,
}
local function profile(addon)
    local db = addon and addon.db
    if type(db) == "table" and type(db.GetCurrentProfile) == "function" and type(db.profile) == "table" then
        return db.profile, db:GetCurrentProfile()
    end
end

-- Each AceDB profile gets a distinct undo record, even when two characters share it.
local function visit(mode, leatrixOnly)
    local total, skipped, kept = 0, {}, 0
    local function group(label, target, desired, scope, profileName, isCVar)
        if type(target) ~= "table" then
            skipped[#skipped+1] = label
            return
        end
        local id = label .. (profileName and "/" .. profileName or "")
        local history = scope[id] or {}
        local differences = {}
        for key, value in pairs(desired) do
            local old = target[key]
            local record = history[key]
            local function write(v)
                if isCVar then
                    local ok = pcall(SetCVar, key, v)
                    if not ok or GetCVar(key) ~= v then
                        skipped[#skipped+1] = key
                        return false
                    end
                else
                    target[key] = v
                end
                total = total + 1
                return true
            end
            if mode == "undo" then
                if record then
                    if old ~= record.after then
                        -- The player changed this after applying. Keep their newer choice.
                        kept = kept + 1
                        history[key] = nil
                    elseif write(record.before) then
                        history[key] = nil
                    end
                end
            elseif old ~= nil and type(old) ~= type(value) then
                skipped[#skipped+1] = label .. "." .. key
            elseif old ~= value then
                if mode == "check" then
                    total = total + 1
                    differences[#differences+1] = key
                elseif write(value) then
                    -- Reapplying never replaces the first backup with the preset.
                    if not record then history[key] = { before = old, after = value } end
                end
            end
        end
        if #differences > 0 then
            table.sort(differences)
            T.say(label .. " differs: " .. table.concat(differences, ", "))
        elseif mode ~= "check" then
            scope[id] = next(history) and history or nil
        end
    end

    local account = TrailDuoDB
    if leatrixOnly then
        group("Leatrix Plus", LeaPlusDB, plus, account)
        group("Leatrix Maps", LeaMapsDB, maps, account)
    else
        group("Buddies", BuddiesQuestForeverDB and BuddiesQuestForeverDB.opt, route, TrailDuoChar)
        local q, qid = profile(Questie)
        group("Questie", q, {
            trackerEnabled = false, showAvailableQuests = true, showPartyQuestObjectives = true,
            autocomplete = false, questAnnounceChannel = "disabled",
        }, account, qid)
        group("Questie auto", q and q.autoAccept, { enabled = false }, account, qid)
        local settings = WowdeeDB and (WowdeeDB.schema or 1) == 1 and WowdeeDB.settings
        group("Wowdee", settings, wowdee, account)
        if BAGANATOR_CONFIG or mode == "undo" then
            group("Wowdee bags", settings, { bagReplacement = false }, account)
        end
        group("Auto Spell Ranks", AutoSpellRanksDB, { enabled = true, report = false }, account)
        local s, sid = profile(SpokenEnv and SpokenEnv.Addon)
        group("Spoken", s and s.Frame, { Style = "subtitle" }, account, sid)
        group("Spoken mix", s and s.Audio and s.Audio.LowerOthers, { Enabled = true }, account, sid)
        local v, vid = profile(VoiceOver and VoiceOver.Addon)
        group("Spoken Quests", v and v.Audio, {
            Autoplay = true, StopAudioOnDisengage = false, ReadAfterClose = false,
        }, account, vid)
        local loot = GetCVar and SetCVar and GetCVar("autoLootDefault")
        group("Auto loot", loot and { autoLootDefault = loot }, { autoLootDefault = "1" }, account, nil, true)
    end
    if #skipped > 0 then T.say("Unavailable or changed layout: " .. table.concat(skipped, ", ")) end
    if kept > 0 then T.say("Kept " .. kept .. " newer choices.") end
    return total
end

-- Leatrix writes its private working copies back at logout. Register after it, on
-- explicit request only, so it saves unrelated changes before we patch the named keys.
local pending
local onExit = CreateFrame("Frame")
onExit:SetScript("OnEvent", function()
    if pending then visit(pending, true) end
end)

function T.preset(mode)
    if mode == "check" then
        local diff = visit(mode, false) + visit(mode, true)
        T.say(diff .. " differences in available settings." .. (pending and " Reload pending." or ""))
        return
    end
    if mode == "apply" and not (BuddiesQuestForeverDB and BuddiesQuestForeverDB.opt
            and SlashCmdList.BUDDIESQUESTFOREVER) then
        T.say("Enable BuddiesQuestForever and finish /bqf setup before applying.")
        return
    end
    if pending then
        T.say("Type /reload before changing presets again.")
        return
    end
    local changed = visit(mode, false)
    pending = mode
    onExit:RegisterEvent("PLAYER_LOGOUT")
    T.say("Changed " .. changed .. " settings now. Type /reload to finish, including Leatrix.")
end
