local ADDON, ns = ...
local L = ns.L

ns.DEFAULTS = {
    enabled = true,
    source = "all",
    learnableOnly = false,
    showUnknown = true,
    otherFaction = false,
    maxNpcs = 4,
    maxDrops = 5,
    collapsed = false,
}

local listeners = {}
local category

function ns.Setting(key)
    local db = ns.db
    if db and db[key] ~= nil then return db[key] end
    return ns.DEFAULTS[key]
end

function ns.OnSetting(fn)
    listeners[#listeners + 1] = fn
end

function ns.Set(key, value)
    if ns.Setting(key) == value then return end
    ns.db = ns.db or {}
    ns.db[key] = value
    for _, fn in ipairs(listeners) do fn(key, value) end
end

function ns.LoadSettings()
    local db = rawget(_G, "YoMissingRecipesDB")
    if type(db) ~= "table" then
        db = {}
        _G.YoMissingRecipesDB = db
    end
    for k, v in pairs(ns.db or {}) do
        if db[k] == nil then db[k] = v end
    end
    ns.db = db
end

local function build()
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory(L["YoMissingRecipes"])
    local B, S, N = Settings.VarType.Boolean, Settings.VarType.String, Settings.VarType.Number

    local function proxy(key, varType, label)
        return Settings.RegisterProxySetting(category, ADDON .. "_" .. key, varType, label, ns.DEFAULTS[key],
            function() return ns.Setting(key) end,
            function(value) ns.Set(key, value) end)
    end
    local function header(text)
        local make = rawget(_G, "CreateSettingsListSectionHeaderInitializer")
        if type(make) == "function" and layout and layout.AddInitializer then layout:AddInitializer(make(text)) end
    end
    local function slider(key, label, low, high, tooltip)
        local options = Settings.CreateSliderOptions(low, high, 1)
        local labels = rawget(_G, "MinimalSliderWithSteppersMixin")
        if labels and labels.Label and options.SetLabelFormatter then options:SetLabelFormatter(labels.Label.Right) end
        Settings.CreateSlider(category, proxy(key, N, label), options, tooltip)
    end

    Settings.CreateCheckbox(category, proxy("enabled", B, L["Show missing recipes"]),
        L["List the recipes you haven't learned in the profession window, greyed out under their category. The Filter menu over the recipe list has the same switch."])

    header(L["Which recipes"])
    Settings.CreateDropdown(category, proxy("source", S, L["Show recipes from"]), function()
        local container = Settings.CreateControlTextContainer()
        local labels = ns.Rows.SourceLabels()
        for _, key in ipairs(ns.Rows.SOURCES) do container:Add(key, labels[key]) end
        return container:GetData()
    end, L["Only recipes you can get this way."])
    Settings.CreateCheckbox(category, proxy("learnableOnly", B, L["Learnable now"]),
        L["Only recipes your skill is high enough to learn."])
    Settings.CreateCheckbox(category, proxy("showUnknown", B, L["Recipes with no known source"]),
        L["Recipes the data names no trainer, vendor, drop or quest for (some may no longer be in the game)."])
    Settings.CreateCheckbox(category, proxy("otherFaction", B, L["The other faction's NPCs"]),
        L["Count trainers, vendors and quests of the other faction as sources too (in red)."])

    header(L["Tooltip"])
    slider("maxNpcs", L["Trainers, vendors and quests shown"], 1, 12,
        L["How many of each a recipe's tooltip lists, nearest first."])
    slider("maxDrops", L["Drops shown"], 1, 15,
        L["How many enemies a recipe's tooltip lists under Drops, likeliest first."])

    Settings.RegisterAddOnCategory(category)
end

function ns.RegisterSettings()
    if category then return end
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterProxySetting
            and Settings.RegisterAddOnCategory and Settings.VarType) then
        return
    end
    local ok, err = pcall(build)
    if not ok then
        category = nil
        geterrorhandler()(err)
    end
end

function ns.OpenSettings()
    if category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
        return true
    end
    return false
end
