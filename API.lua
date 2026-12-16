-- The YoMissingRecipes global, for other addons: see docs/api.md before changing what any of
-- these takes or returns.

local ADDON, ns = ...
local Rows, Data = ns.Rows, ns.Data

local function metadata(key)
    local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or rawget(_G, "GetAddOnMetadata")
    if type(get) ~= "function" then return nil end
    local ok, value = pcall(get, ADDON, key)
    return ok and value or nil
end

local Yo = {
    version = metadata("Version"),
    L = ns.L,
    SOURCES = Rows.SOURCES,
}
YoMissingRecipes = Yo

function Yo.SourceLabels() return Rows.SourceLabels() end
function Yo.Colors() return Rows.Colors() end

function Yo.Read()
    local read, why, prof, retry = Rows.Read()
    return read, why, prof, retry == true
end

function Yo.Pick(read, search) return Rows.Pick(read, search) end
function Yo.Name(info) return info.sortName or Data.RecipeName(info.id) end
function Yo.Icon(info) return Rows.Icon(info) end
function Yo.Summary(info) return Rows.Summary(info) end
function Yo.NameColor(info, skill) return Rows.NameColor(info, skill) end

function Yo.Category(id)
    local get = C_TradeSkillUI and C_TradeSkillUI.GetCategoryInfo
    if type(id) ~= "number" or id <= 0 or type(get) ~= "function" then return nil end
    local ok, c = pcall(get, id)
    if not (ok and type(c) == "table" and type(c.name) == "string" and c.name ~= "") then return nil end
    return c.name, tonumber(c.uiOrder) or Data.ShelfOrder(id) or 1e6
end

function Yo.Materials(info)
    local out = {}
    local mats = info.mats
    if type(mats) ~= "table" then return out end
    for i = 1, #mats, 2 do
        local item = mats[i]
        if type(item) == "number" then
            local name = Data.ItemName(item)
            if name and string.sub(name, 1, 1) ~= "#" then out[#out + 1] = name end
        end
    end
    return out
end

function Yo.Matches(info, query)
    local q = type(query) == "string" and string.lower(strtrim(query)) or ""
    return q == "" or Rows.Matches(info, q)
end

function Yo.ShowTooltip(owner, info, prof, anchor) Rows.Tip(owner, info, prof, anchor) end
function Yo.Click(owner, info, button) Rows.Click(owner, info, button) end

function Yo.GetSetting(key) return ns.Setting(key) end

function Yo.SetSetting(key, value)
    local default = ns.DEFAULTS[key]
    if default == nil or type(value) ~= type(default) then return false end
    if key == "source" and not Rows.IsSource(value) then return false end
    ns.Set(key, value)
    return true
end

function Yo.OnSettingChanged(fn)
    if type(fn) == "function" then ns.OnSetting(fn) end
end

function Yo.NewListView(parent, opts)
    local v = ns.ListView.New(parent, opts)
    return { frame = v.frame, Refresh = v.Refresh, Soon = v.Soon, Render = v.Render, ToTop = v.ToTop }
end
