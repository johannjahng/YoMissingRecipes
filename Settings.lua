local _, ns = ...

ns.DEFAULTS = {
    enabled = true,
    source = "all",
    learnableOnly = true,
    collapsed = false,
}

local listeners = {}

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
    for k in pairs(db) do
        if ns.DEFAULTS[k] == nil then db[k] = nil end
    end
    -- A source filter that is gone, such as "unknown", is back to all sources.
    if db.source ~= nil and not ns.Rows.IsSource(db.source) then db.source = nil end
    ns.db = db
end
