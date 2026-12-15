local ADDON, ns = ...
local L = ns.L

ns.COLOR = { 0.878, 0.698, 0.361 }

function ns.Say(text)
    local c = ns.COLOR
    local frame = DEFAULT_CHAT_FRAME
    if frame then
        frame:AddMessage(string.format("|cff%02x%02x%02x%s|r: %s", c[1] * 255, c[2] * 255, c[3] * 255, L["YoMissingRecipes"], text))
    end
end

local FILTERS = { source = true, learnableOnly = true, showUnknown = true, otherFaction = true }

local function place()
    if not ns.ready then return end
    if ns.List.Installed() or ns.List.Install() then
        ns.Pane.Detach()
        ns.List.Refresh()
        return
    end
    local win = ns.Pane.GameWindow()
    if win then ns.Pane.AttachTo(win) end
end

local function changed()
    ns.List.Changed()
    ns.Pane.Changed()
end

ns.OnSetting(function(key)
    if FILTERS[key] then ns.Pane.ToTop() end
    ns.List.Refresh()
    ns.Pane.Apply()
end)

local function professionsLoaded()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or rawget(_G, "IsAddOnLoaded")
    if type(loaded) ~= "function" then return false end
    local ok, yes = pcall(loaded, "Blizzard_Professions")
    return ok and yes == true
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
for _, event in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
                         "NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == ADDON then
            ns.LoadSettings()
            ns.RegisterSettings()
            ns.List.HookMenu()
            ns.ready = true
            if professionsLoaded() then ns.List.Install() end
        elseif name == "Blizzard_Professions" and ns.ready then
            ns.List.Install()
        end
        return
    end
    if not ns.ready then return end
    if event == "TRADE_SKILL_SHOW" then
        place()
        C_Timer.After(0.2, place)
    end
    changed()
end)

SLASH_YOMISSINGRECIPES1 = "/yomr"
SLASH_YOMISSINGRECIPES2 = "/yomissingrecipes"
SlashCmdList.YOMISSINGRECIPES = function(msg)
    msg = strtrim(string.lower(msg or ""))
    if msg == "options" or msg == "config" then
        if not ns.OpenSettings() then ns.Say(L["Options are in the Filter menu over the recipe list."]) end
        return
    end
    local on = ns.Setting("enabled") == false
    ns.Set("enabled", on)
    ns.Say(on and L["Missing recipes shown."] or L["Missing recipes hidden."])
end
