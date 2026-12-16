-- Headless test: stubs the WoW client and stands in for the game's profession window (its recipe
-- list's tree data provider and scroll box, as Blizzard_ProfessionsRecipeList.lua and
-- Blizzard_Professions.lua build them) and its Filter menu, loads the real recipe data, and
-- exercises the addon. The addon must add no page to the game's Settings panel and no slash
-- command.
--
-- usage, from the repository root:
--   luajit tests/harness.lua YoMissingRecipes_Data [locale] [faction] [mode]
-- mode: "fallback" (the game's list isn't there: the side pane), "nodata" (the data addon missing)

local dataDir = assert(arg[1], "usage: luajit tests/harness.lua <YoMissingRecipes_Data dir> [locale] [faction] [mode]")
LOCALE, FACTION = arg[2] or "zhTW", arg[3] or "Horde"
local MODE = arg[4]
local ADDON = "YoMissingRecipes"

local function check(cond, ...)
    if not cond then error(table.concat({ ... }, " "), 2) end
end

TIMERS = {}
local function runTimers()
    for _ = 1, 30 do
        if #TIMERS == 0 then return end
        local list = TIMERS
        TIMERS = {}
        for _, fn in ipairs(list) do fn() end
    end
end

---------------------------------------------------------------- frames
local registry = {}
local Frame = {}
Frame.__index = function(_, k)
    local v = rawget(Frame, k)
    if v ~= nil then return v end
    if type(k) == "string" and k:match("^%u") then return function() end end
    return nil
end
function Frame:Show() local was = self:IsVisible(); self._shown = true; local s = self._scripts and self._scripts.OnShow; if s and not was then s(self) end end
function Frame:Hide() self._shown = false end
function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
function Frame:IsShown() return self._shown ~= false end
function Frame:IsVisible()
    if self._shown == false then return false end
    local p = self._parent
    if p and p ~= UIParent then return p:IsVisible() end
    return true
end
function Frame:SetParent(p) self._parent = p end
function Frame:GetParent() return self._parent end
function Frame:SetWidth(w) self._w = w end
function Frame:SetHeight(h) self._h = h end
function Frame:SetSize(w, h) self._w, self._h = w, h end
function Frame:GetWidth() return self._w or 280 end
function Frame:GetHeight() return self._h or 400 end
function Frame:SetScript(k, fn) self._scripts = self._scripts or {}; self._scripts[k] = fn end
function Frame:GetScript(k) return self._scripts and self._scripts[k] end
function Frame:HookScript(k, fn)
    self._scripts = self._scripts or {}
    local old = self._scripts[k]
    self._scripts[k] = function(...) if old then old(...) end fn(...) end
end
function Frame:GetVerticalScroll() return self._vs or 0 end
function Frame:SetVerticalScroll(v) self._vs = v end
function Frame:SetText(t)
    check(t == nil or type(t) == "string", "SetText with", type(t))
    self._text = t
    local s = self.kind == "EditBox" and self._scripts and self._scripts.OnTextChanged
    if s then s(self, true) end
end
function Frame:GetText() return self._text end
function Frame:GetObjectType() return self.kind end
function Frame:CreateTexture() return setmetatable({ kind = "Texture", _parent = self }, Frame) end
function Frame:CreateFontString(_, _, font)
    if font then check(type(font) == "string", "bad font") end
    return setmetatable({ kind = "FontString", _parent = self, font = font }, Frame)
end
function Frame:SetTextColor(r, g, b) check(type(r) == "number" and type(g) == "number" and type(b) == "number", "bad color"); self._color = { r, g, b } end
function Frame:SetChecked(v) self._checked = v end
function Frame:GetChecked() return self._checked end
function Frame:ClearAllPoints() self._points = {} end
function Frame:SetPoint(a, rel)
    if type(rel) == "table" then check(rel ~= self, "anchored to itself") end
    self._points = self._points or {}
    table.insert(self._points, a)
end
function Frame:SetAllPoints(rel) check(rel ~= self, "anchored to itself"); self._points = { "ALL" } end
function Frame:RegisterEvent(e) self._events = self._events or {}; self._events[e] = true end
function Frame:Click(button) local s = self._scripts and self._scripts.OnClick; if s then s(self, button or "LeftButton") end end
function Frame:Enter() local s = self._scripts and self._scripts.OnEnter; if s then s(self) end end
function Frame:SetBackdrop(b) self._backdrop = b end
function Frame:SetupMenu(gen) self._menu = gen end

local TEMPLATES = {
    SearchBoxTemplate = function(f) f.Instructions = f:CreateFontString() end,
    WowStyle1DropdownTemplate = function() end,
    UICheckButtonTemplate = function() end,
    UIPanelScrollFrameTemplate = function() end,
    UIPanelButtonTemplate = function() end,
    InputBoxTemplate = function() end,
    BackdropTemplate = function() end,
}

function CreateFrame(kind, name, parent, template)
    if template then check(TEMPLATES[template], "unknown template", template) end
    local f = setmetatable({ kind = kind, name = name, _parent = parent, template = template }, Frame)
    if template then TEMPLATES[template](f) end
    registry[#registry + 1] = f
    if name then _G[name] = f end
    return f
end
UIParent = setmetatable({ kind = "Frame" }, Frame)

HOOKS = 0
function hooksecurefunc(t, name, fn)
    local orig = t[name]
    check(type(orig) == "function", "hook of a missing function", name)
    HOOKS = HOOKS + 1
    rawset(t, name, function(...) local r = { orig(...) }; fn(...); return unpack(r) end)
end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function geterrorhandler() return function(e) error(e, 0) end end

local tipLines = {}
GameTooltip = setmetatable({ kind = "GameTooltip" }, Frame)
function GameTooltip:SetText(t) check(type(t) == "string", "tooltip title"); tipLines = { t } end
function GameTooltip:AddLine(t) check(type(t) == "string", "tooltip line not a string"); tipLines[#tipLines + 1] = t end
function GameTooltip:AddDoubleLine(a, b, ...)
    check(type(a) == "string" and type(b) == "string", "double line not strings:", tostring(a), tostring(b))
    for i = 1, 6 do check(type(select(i, ...)) == "number", "double line color missing") end
    tipLines[#tipLines + 1] = a .. "  ||  " .. b
end
function GameTooltip:SetItemByID(id) tipLines = { "item:" .. id } end

---------------------------------------------------------------- game API
local function color(r, g, b) return { GetRGB = function() return r, g, b end } end
HIGHLIGHT_FONT_COLOR, NORMAL_FONT_COLOR, DISABLED_FONT_COLOR = color(1, 1, 1), color(1, 0.82, 0), color(0.5, 0.5, 0.5)
RED_FONT_COLOR, GREEN_FONT_COLOR = color(1, 0.1, 0.1), color(0.1, 1, 0.1)
issecretvalue = function() return false end
GetLocale = function() return LOCALE end
GetTime = function() return NOW or 0 end
UnitFactionGroup = function() return FACTION end
UnitLevel = function() return 60 end
SHIFT = false
IsShiftKeyDown = function() return SHIFT end
IsPlayerSpell = function() return false end
strtrim = function(s) return (string.gsub(string.gsub(s, "^%s+", ""), "%s+$", "")) end
C_Timer = { After = function(_, fn) TIMERS[#TIMERS + 1] = fn end,
            NewTimer = function(_, fn) TIMERS[#TIMERS + 1] = fn; return {} end }
C_Spell = { GetSpellName = function(id) return "Spell" .. id end, GetSpellTexture = function() return 1 end,
            GetSpellLink = function(id) return "|Hspell:" .. id .. "|h[x]|h" end }
C_Item = { GetItemNameByID = function(id) return "Item" .. id end, GetItemIconByID = function() return 2 end,
           GetItemInfo = function(id) return "n", "|Hitem:" .. id .. "|h[x]|h" end }
C_Map = {
    GetMapInfo = function(id) return { name = "Map" .. id } end,
    GetBestMapForUnit = function() return 1454 end,
    GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.5 end } end,
    GetWorldPosFromMapPos = function(map, v)
        local cont = (map == 1454 or map == 1411 or map == 1413) and 1 or 0
        return cont, { GetXY = function() return v.x * 1000 + map, v.y * 1000 end }
    end,
    CanSetUserWaypointOnMap = function() return true end,
    SetUserWaypoint = function(p) LASTPIN = p end,
}
CreateVector2D = function(x, y) return { x = x, y = y } end
UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { m = m, x = x, y = y } end }
C_SuperTrack = { SetSuperTrackedUserWaypoint = function() end }
C_Reputation = { GetFactionDataByID = function(id) return { name = "Faction" .. id, reaction = 5 } end }
C_QuestLog = { GetTitleForQuestID = function() return nil end, RequestLoadQuestByID = function() end }
C_CurrencyInfo = { GetCoinTextureString = function(c) return c .. "c" end }
LOCAL_NPC = {}
C_TooltipInfo = { GetHyperlink = function(link)
    local id = tonumber(link:match("^unit:Creature%-0%-0%-0%-0%-(%d+)%-"))
    check(id, "bad creature link", link)
    local name = LOCAL_NPC[id]
    if name then return { lines = { { leftText = name } } } end
    return { lines = {} }
end }
for i = 1, 8 do _G["FACTION_STANDING_LABEL" .. i] = "Standing" .. i end
CHAT = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) CHAT[#CHAT + 1] = m end }
ChatFrameUtil = { InsertLink = function(l) INSERTED = l end }
SlashCmdList = {}

PROF, KNOWN, CATS, FILTER = nil, {}, {}, {}
C_TradeSkillUI = {
    GetBaseProfessionInfo = function() return PROF end,
    GetChildProfessionInfo = function() return nil end,
    GetAllRecipeIDs = function() local t = {} for id in pairs(KNOWN) do t[#t + 1] = id end table.sort(t) return t end,
    GetRecipeInfo = function(id) return { recipeID = id, learned = KNOWN[id] == true, name = "Spell" .. id,
        categoryID = CATS[id], difficulty = id % 3, maxTrivialLevel = id % 7, itemLevel = 1 } end,
    GetCategoryInfo = function(id)
        if not id or id == 999999 then return nil end
        return { categoryID = id, name = "Cat" .. id, uiOrder = id % 97 }
    end,
    IsTradeSkillLinked = function() return LINKED == true end,
    IsTradeSkillGuild = function() return false end,
    IsNPCCrafting = function() return false end,
    IsDataSourceChanging = function() return false end,
    GetOnlyShowMakeableRecipes = function() return FILTER.makeable == true end,
    GetOnlyShowSkillUpRecipes = function() return false end,
    GetOnlyShowFirstCraftRecipes = function() return false end,
    AreAnyInventorySlotsFiltered = function() return false end,
    AnyRecipeCategoriesFiltered = function() return false end,
}

local function readToc(dir, name)
    local files = {}
    for line in io.lines(dir .. "/" .. name .. ".toc") do
        line = line:gsub("\r", "")
        if line ~= "" and not line:match("^#") then files[#files + 1] = (line:gsub("\\", "/")) end
    end
    return files
end
LOADS = 0
BLIZZARD_PROFESSIONS = false
C_AddOns = {
    GetAddOnMetadata = function(name, key)
        check(name == ADDON, "metadata of", tostring(name))
        for line in io.lines(ADDON .. ".toc") do
            local value = line:gsub("\r", ""):match("^## " .. key .. ": (.+)$")
            if value then return value end
        end
    end,
    IsAddOnLoaded = function(name) return name == "Blizzard_Professions" and BLIZZARD_PROFESSIONS end,
    LoadAddOn = function(name)
        check(name == "YoMissingRecipes_Data", "unexpected LoadAddOn", tostring(name))
        LOADS = LOADS + 1
        if MODE == "nodata" then return false, "MISSING" end
        local ns2 = {}
        for _, f in ipairs(readToc(dataDir, "YoMissingRecipes_Data")) do
            assert(loadfile(dataDir .. "/" .. f))("YoMissingRecipes_Data", ns2)
        end
        return true
    end,
}

---------------------------------------------------------------- menus
local function description(items)
    local d = { items = items or {} }
    local function add(kind, text, a, b)
        local child = description()
        child.kind, child.text, child.isSelected, child.setSelected = kind, text, a, b
        if kind == "button" then child.onClick = a end
        table.insert(d.items, child)
        return child
    end
    function d:CreateCheckbox(text, isSelected, setSelected) return add("checkbox", text, isSelected, setSelected) end
    function d:CreateRadio(text, isSelected, setSelected) return add("radio", text, isSelected, setSelected) end
    function d:CreateButton(text, onClick) return add("button", text, onClick) end
    function d:CreateTitle(text) return add("title", text) end
    function d:CreateDivider() return add("divider") end
    return d
end
local function find(d, text)
    for _, item in ipairs(d.items) do
        if item.text == text then return item end
        local deeper = find(item, text)
        if deeper then return deeper end
    end
end

MENU_MODIFIERS = {}
Menu = { ModifyMenu = function(tag, fn) MENU_MODIFIERS[tag] = fn end }
CONTEXT_MENUS = {}
MenuUtil = { CreateContextMenu = function(owner, gen)
    local d = description()
    gen(owner, d)
    CONTEXT_MENUS[#CONTEXT_MENUS + 1] = d
end }

SETTINGS_CALLS = {}
Settings = setmetatable({}, { __index = function(_, name)
    return function() SETTINGS_CALLS[#SETTINGS_CALLS + 1] = name end
end })

---------------------------------------------------------------- the game's recipe list
-- A tree node and data provider behaving as TreeListDataProvider.lua's: Insert sorts and
-- invalidates, Remove invalidates unless told not to, events reach registered callbacks.
local Node = {}
Node.__index = Node
local function newNode(dp, parent, data) return setmetatable({ nodes = {}, dataProvider = dp, parent = parent, data = data }, Node) end
function Node:GetNodes() return self.nodes end
function Node:GetData() return self.data end
function Node:Insert(data)
    local node = newNode(self.dataProvider, self, data)
    table.insert(self.nodes, node)
    self.dataProvider:Invalidate()
    self:Sort()
    return node
end
function Node:Remove(node, skip)
    for i, n in ipairs(self.nodes) do
        if n == node then
            table.remove(self.nodes, i)
            if not skip then self.dataProvider:Invalidate() end
            return n
        end
    end
end
function Node:SetSortComparator(cmp, _, skipSort) self.sortComparator = cmp; if not skipSort then self:Sort() end end
function Node:HasSortComparator() return self.sortComparator ~= nil end
function Node:Sort()
    if self.sortComparator then
        table.sort(self.nodes, self.sortComparator)
        self.dataProvider:TriggerEvent("OnSort")
    end
end
function Node:SetCollapsed(c, _, skip) self.collapsed = c; if not skip then self.dataProvider:Invalidate() end end
function Node:IsCollapsed() return self.collapsed == true end

local DP = {}
DP.__index = DP
local function newDP()
    local dp = setmetatable({ callbacks = { OnSizeChanged = {}, OnSort = {} } }, DP)
    dp.node = newNode(dp, nil, nil)
    return dp
end
function DP:GetRootNode() return self.node end
function DP:GetChildrenNodes() return self.node.nodes end
function DP:RegisterCallback(event, fn, owner) self.callbacks[event][owner] = fn end
function DP:UnregisterCallback(event, owner) self.callbacks[event][owner] = nil end
function DP:TriggerEvent(event) for owner, fn in pairs(self.callbacks[event]) do fn(owner) end end
function DP:Invalidate() self:TriggerEvent("OnSizeChanged") end
function DP:Walk(fn, skipCollapsed)
    local function go(node)
        for _, child in ipairs(node.nodes) do
            fn(child)
            if not (skipCollapsed and child:IsCollapsed()) then go(child) end
        end
    end
    go(self.node)
end
function DP:IsEmpty() local n = 0; self:Walk(function() n = n + 1 end); return n == 0 end

-- Blizzard_Professions.lua's sort order, written out again.
local function sortRoot(a, b)
    local da, db = a:GetData(), b:GetData()
    if da.group ~= db.group then return da.group < db.group end
    local ca, cb = da.categoryInfo, db.categoryInfo
    if ca.uiOrder ~= cb.uiOrder then return ca.uiOrder < cb.uiOrder end
    return ca.name < cb.name
end
local function sortCategory(a, b)
    local da, db = a:GetData(), b:GetData()
    local ca, cb = da.categoryInfo, db.categoryInfo
    if ca or cb then
        if ca and not cb then return true end
        if cb and not ca then return false end
        if ca.uiOrder ~= cb.uiOrder then return ca.uiOrder < cb.uiOrder end
        return ca.name < cb.name
    end
    if da.order ~= db.order then return da.order < db.order end
    local ra, rb = da.recipeInfo, db.recipeInfo
    if ra.difficulty ~= rb.difficulty then return ra.difficulty < rb.difficulty end
    if ra.maxTrivialLevel ~= rb.maxTrivialLevel then return ra.maxTrivialLevel > rb.maxTrivialLevel end
    return ra.name < rb.name
end

-- A scroll box as ScrollBox.lua's: a data change updates at once; each update releases the
-- frames and acquires one per shown node from a pool per template, as the list's factory picks it.
ScrollBoxListMixin = { Event = { OnAcquiredFrame = "OnAcquiredFrame", OnReleasedFrame = "OnReleasedFrame" } }
local function newScrollBox()
    local box = { callbacks = { OnAcquiredFrame = {}, OnReleasedFrame = {} }, pools = {}, frames = {}, updates = 0 }
    local view = { box = box }
    function view:AttachDataProviderCallbacks()
        self.dataProvider:RegisterCallback("OnSizeChanged", function() box:FullUpdate() end, self)
        self.dataProvider:RegisterCallback("OnSort", function() box:FullUpdate() end, self)
    end
    function view:DetachDataProviderCallbacks()
        self.dataProvider:UnregisterCallback("OnSizeChanged", self)
        self.dataProvider:UnregisterCallback("OnSort", self)
    end
    box.view = view
    function box:GetView() return view end
    function box:GetDataProvider() return view.dataProvider end
    function box:RegisterCallback(event, fn, owner) check(owner, "callback without owner"); self.callbacks[event][owner] = fn end
    function box:Trigger(event, ...) for owner, fn in pairs(self.callbacks[event]) do fn(owner, ...) end end
    function box:SetDataProvider(dp)
        if view.dataProvider then view:DetachDataProviderCallbacks() end
        view.dataProvider = dp
        view:AttachDataProviderCallbacks()
        self:FullUpdate()
    end
    function box:FullUpdate()
        self.updates = self.updates + 1
        for _, f in ipairs(self.frames) do
            self:Trigger("OnReleasedFrame", f, f.node)
            f._shown = false
            table.insert(self.pools[f.template], f)
        end
        self.frames = {}
        view.dataProvider:Walk(function(node)
            local d = node:GetData()
            local template
            if d.categoryInfo then template = "category"
            elseif d.recipeInfo then template = "recipe"
            elseif d.isDivider then template = "divider"
            else template = "Frame" end
            local extent = (d.recipeInfo and 20) or (d.categoryInfo and 25) or d.dividerHeight
                or (d.topPadding and 1) or (d.bottomPadding and 10)
            check(extent, "no extent for an element")
            self.pools[template] = self.pools[template] or {}
            local f = table.remove(self.pools[template])
            local new = f == nil
            if new then f = CreateFrame("Frame", nil, nil); f.template = template end
            f.node, f._shown = node, true
            self.frames[#self.frames + 1] = f
            self:Trigger("OnAcquiredFrame", f, node, new)
        end, true)
    end
    return box
end

local function buildProfessionsFrame()
    local frame = CreateFrame("Frame", "ProfessionsFrame", UIParent)
    if MODE == "fallback" then return frame end
    local page = CreateFrame("Frame", nil, frame)
    frame.CraftingPage = page
    local list = CreateFrame("Frame", nil, page)
    page.RecipeList = list
    list.ScrollBox = newScrollBox()
    list.SearchBox = CreateFrame("EditBox", nil, list)
    list.SearchBox._text = ""
    list.NoResultsText = list:CreateFontString()
    page.collapses = {}
    function page:GetCollapses() return self.collapses end
    -- What GenerateCraftingDataProvider and Init do with the player's known recipes.
    function page:Init(professionInfo)
        self.professionInfo = professionInfo
        local dp = newDP()
        local root = dp:GetRootNode()
        root:SetSortComparator(sortRoot, false, true)
        local q = list.SearchBox:GetText() or ""
        local cats = {}
        for id in pairs(KNOWN) do
            local r = C_TradeSkillUI.GetRecipeInfo(id)
            local show = (q == "" or r.name:lower():find(q:lower(), 1, true)) and not (FILTER.makeable and id % 2 == 0)
            if show then
                local cat = CATS[id] or 999998
                local node = cats[cat]
                if not node then
                    local info = C_TradeSkillUI.GetCategoryInfo(cat) or { categoryID = cat, name = "Cat" .. cat, uiOrder = 1 }
                    info.group = 2
                    node = root:Insert({ categoryInfo = info, group = 2 })
                    node:SetSortComparator(sortCategory, false, true)
                    if self.collapses[cat] then node:SetCollapsed(true, false, true) end
                    node:Insert({ topPadding = true, order = -1 })
                    node:Insert({ bottomPadding = true, order = 1 })
                    cats[cat] = node
                end
                node:Insert({ recipeInfo = r, order = 0 })
            end
        end
        list.ScrollBox:SetDataProvider(dp)
        list.NoResultsText:SetShown(dp:IsEmpty())
    end
    return frame
end

---------------------------------------------------------------- load the addon
local ns = {}
for _, f in ipairs(readToc(".", ADDON)) do
    assert(loadfile(f))(ADDON, ns)
end
local function fire(event, ...)
    for _, f in pairs(registry) do
        if f._events and f._events[event] then f._scripts.OnEvent(f, event, ...) end
    end
end

-- what an older version saved: the tooltip counts it let the player set, and the switches for the
-- other faction's NPCs and for recipes with no known source, are gone; the "unknown" source filter
-- is back to all sources
YoMissingRecipesDB = { maxNpcs = 8, maxDrops = 9, otherFaction = true, showUnknown = true, source = "unknown",
    learnableOnly = true }
fire("ADDON_LOADED", ADDON)
check(type(YoMissingRecipesDB) == "table", "saved variables not set up")
check(YoMissingRecipesDB.maxNpcs == nil and YoMissingRecipesDB.maxDrops == nil
    and YoMissingRecipesDB.otherFaction == nil and YoMissingRecipesDB.showUnknown == nil, "old settings kept")
check(YoMissingRecipesDB.source == nil and ns.Setting("source") == "all", "the unknown source filter kept")
check(YoMissingRecipesDB.learnableOnly == true, "a setting still in use dropped")
check(ns.Setting("learnableOnly") == true, "Learnable now isn't on by default")
check(#SETTINGS_CALLS == 0, "Settings panel used:", table.concat(SETTINGS_CALLS, ", "))
check(MENU_MODIFIERS.MENU_PROFESSIONS_FILTER, "filter menu not hooked")
check(not ns.List.Installed(), "installed before the game's window was loaded")
check(LOADS == 0, "data loaded before it was needed")

local pf = buildProfessionsFrame()
BLIZZARD_PROFESSIONS = true
fire("ADDON_LOADED", "Blizzard_Professions")

local D = ns.Data
local catOf, g = {}, nil
local function loadData()
    D.Load()
    g = YoMissingRecipesData.tables
    for id, row in pairs(g.Recipes) do catOf[id] = (g.ShelfSpellCats and g.ShelfSpellCats[id]) or row[6] end
end
local function knowUnder(line, skill)
    local list = {}
    for id, row in pairs(g.Recipes) do
        if row[1] == line and (g.AutomaticRecipes[id] or (row[2][1] or 0) < skill) then list[#list + 1] = id end
    end
    return list
end
local function setProfession(line, skill, knownList)
    PROF = { professionID = line, professionName = "Prof" .. line, skillLevel = skill, maxSkillLevel = 300 }
    KNOWN, CATS = {}, {}
    for _, id in ipairs(knownList) do KNOWN[id] = true; CATS[id] = catOf[id] end
end

---------------------------------------------------------------- the data addon missing
if MODE == "nodata" then
    PROF = { professionID = 164, professionName = "Prof164", skillLevel = 100, maxSkillLevel = 300 }
    KNOWN = { [2660] = true }
    pf:Show()
    fire("TRADE_SKILL_SHOW"); pf.CraftingPage:Init(PROF); runTimers()
    pf.CraftingPage:Init(PROF); runTimers()
    check(#CHAT == 1 and CHAT[1]:find("YoMissingRecipes_Data", 1, true), "no single warning in chat: " .. #CHAT)
    check(ns.List.Count() == 0, "rows without data")
    print("no data: one chat warning, no rows")
    print("OK")
    os.exit(0)
end

loadData()

---------------------------------------------------------------- what is listed
-- Listed, and left out by Learnable now: those only the other faction's NPCs give ("Only the other
-- faction has it"), and those the data names no source for or knows no way to learn (knownOnly):
-- "Source unknown". Learnable now, the default, keeps to what the player can learn now: their skill
-- is high enough and a source of their own has it.
do
    local other, none, never = 0, 0, 0
    local L = ns.L
    for _, line in ipairs({ 164, 165, 171, 197, 202, 333, 185, 129, 186 }) do
        setProfession(line, 300, {})
        local list = D.Missing({ line = line, skill = 300 })
        local listed = {}
        for _, info in ipairs(list) do
            listed[info.id] = true
        end
        for id, row in pairs(g.Recipes) do
            local info = row[1] == line and D.Info(id)
            if info and info.knownOnly and not info.auto and not info.variant then
                check(listed[id] and next(D.Reach(info)) == nil and #info.trainers == 0,
                    "a knownOnly recipe not listed as of unknown source", id)
                never = never + 1
            end
        end
        local read = { prof = { skill = 150 }, items = list }
        local now, later = ns.Rows.Pick(read, "")
        check(#later == 0, "Learnable now let through recipes that need more skill", line)
        for _, info in ipairs(now) do
            local _, any = ns.Rows.Kinds(info)
            check(any and info.learn <= 150, "Learnable now let through one the player can't learn now", info.id)
        end
        ns.Set("learnableOnly", false)
        local nowAll, laterAll = ns.Rows.Pick(read, "")
        for _, info in ipairs(nowAll) do
            local _, any = ns.Rows.Kinds(info)
            check(any and info.learn <= 150, "under Learnable now, one the player can't learn now", info.id)
        end
        local n = 0
        for _, l in ipairs({ nowAll, laterAll }) do
            for _, info in ipairs(l) do
                n = n + 1
                local _, any, otherOnly = ns.Rows.Kinds(info)
                local text, color = ns.Rows.Summary(info)
                if otherOnly then
                    other = other + 1
                    check(text == L["Only the other faction has it"] and color == ns.Rows.Colors().BAD,
                        "other-faction-only recipe not marked", info.id, text)
                elseif not any then
                    none = none + 1
                    check(text == L["Source unknown"], "recipe of unknown source not marked", info.id, text)
                end
            end
        end
        check(n == #list, "Learnable now off left recipes out", line, n, #list)
        ns.Set("learnableOnly", true)
    end
    check(other > 0 and none > 0 and never > 0, "nothing of a kind", other, none, never)
    local stew = D.Info(2543)   -- Westfall Stew: only Alliance vendors sell it
    check(stew and select(3, ns.Rows.Kinds(stew)) == (FACTION == "Horde"), "Westfall Stew for", FACTION)
    local robe = D.Info(7636)   -- Green Woolen Robe: the data names no source
    check(robe and next(D.Reach(robe)) == nil, "Green Woolen Robe has a source")
    local ripper = D.Info(23486)   -- Dimensional Ripper - Everlook: knownOnly, though the data names a trainer
    check(ripper and ripper.knownOnly and next(D.Reach(ripper)) == nil, "Dimensional Ripper keeps a source")

    -- Extra/Sources.lua: recipe sources the files in Data lack, only where they hold
    -- nothing, and no knownOnly mark on a recipe it knows a way to learn
    local function has(list, key, id)
        for _, e in ipairs(list) do
            if e[key] == id then return e end
        end
    end
    local legplates = D.Info(1252349)   -- Martyr's Legplates: drops from Gordok Brute
    check(legplates and has(legplates.drops, "npc", 11441) and D.Npc(11441), "Martyr's Legplates: no drop")
    local stats = D.Info(13941)   -- Enchant Chest - Stats: Annora teaches it
    check(stats and not stats.knownOnly and has(stats.trainers, "npc", 11073) and stats.learn == 245,
        "Enchant Chest - Stats: no trainer, or still knownOnly")
    local boots = D.Info(19435)   -- Mooncloth Boots: knownOnly in Data; its quest is confirmed
    check(boots and not boots.knownOnly and has(boots.quests, "quest", 6032), "Mooncloth Boots: no quest")
    local potion = D.Info(1244646)   -- Discolored Healing Potion: trainers, one of them new in Forever
    local child = potion and has(potion.trainers, "npc", 249713)
    local npc = D.Npc(249713)
    check(child and potion.learn == 135 and npc and npc.faction == "A" and #npc.spots > 0,
        "Discolored Healing Potion: no trainer, or the trainer has no place")
    local smelt = D.Info(14891)   -- Smelt Dark Iron: taught by a quest
    check(smelt and has(smelt.quests, "quest", 4083), "Smelt Dark Iron: no quest")
    local water = D.Info(11447)   -- Draught of Water Walking: fished up
    check(water and #water.objects > 0, "Draught of Water Walking: not fished")
    check(g.Trainers[2153] and #g.Trainers[2153] > 10, "Extra/Sources.lua changed what Data had")
    -- and kinds of source Data lacks for a recipe it has others for
    local red = D.Info(9072)   -- Red Whelp Gloves: Alliance vendors in Data, and a drop
    check(red and has(red.drops, "npc", 2103) and select(2, ns.Rows.Kinds(red)), "Red Whelp Gloves: no drop")
    local war = D.Info(9957)   -- Orcish War Leggings: a quest in Data, and a vendor
    local seller = war and has(war.vendors, "npc", 3356)
    check(seller and seller.copper == 500 and D.Npc(3356), "Orcish War Leggings: no vendor, price or NPC")
    local minor = D.Info(4508)   -- Minor Discolored Healing Potion: a quest in Data, and trainers
    check(minor and has(minor.trainers, "npc", 1937), "Minor Discolored Healing Potion: no trainer")
    -- a chance that would round to 0 reads "<0.1%"
    ns.Rows.Tip(CreateFrame("Frame", nil, UIParent), water, { skill = 300, line = 171 }, "right")
    local tiny = false
    for _, l in ipairs(tipLines) do
        if l:find("<0.1%", 1, true) then tiny = true end
    end
    check(tiny, "a chance under 0.05% not shown as <0.1%")
    print(string.format("listed with Learnable now off: %d only the other faction's, %d of unknown source (%d knownOnly)",
        other, none, never))
end

---------------------------------------------------------------- the game's list missing: the side pane
if MODE == "fallback" then
    setProfession(197, 150, knowUnder(197, 75))
    pf:Show()
    fire("TRADE_SKILL_SHOW"); runTimers()
    check(not ns.List.Installed(), "installed into a window without a recipe list")
    local pane = _G.YoMissingRecipesPane
    check(pane and pane:IsShown() and pane:GetParent() == pf, "side pane not on the game's window")
    local n = 0
    for _, f in ipairs(registry) do
        if f.kind == "Button" and f.info and f:IsVisible() then
            n = n + 1
            check(f.info.learn <= 150, "a recipe needing more skill in the side pane by default")
        end
    end
    check(n > 0, "no rows in the side pane")
    print("fallback: side pane rows", n)
    ns.Set("collapsed", true); runTimers()
    check(pane:GetWidth() == 28, "fold width")
    ns.Set("collapsed", false); runTimers()
    check(pane:GetWidth() == 320, "unfold width")
    print("OK")
    os.exit(0)
end

---------------------------------------------------------------- the game's list
check(ns.List.Installed(), "not installed into the game's recipe list")
local page = pf.CraftingPage
local box = page.RecipeList.ScrollBox

local function open(line, skill)
    setProfession(line, skill, knowUnder(line, 75))
    pf:Show()
    fire("TRADE_SKILL_SHOW")
    page:Init(PROF)
    runTimers()
end

local function ours()
    local rows, cats = {}, {}
    box:GetDataProvider():Walk(function(node)
        local d = node:GetData()
        if d.yoMissing then rows[#rows + 1] = node end
        if d.categoryInfo and d.categoryInfo.unlearned then cats[#cats + 1] = node end
    end)
    return rows, cats
end

local function shownRows()
    local out = {}
    for _, f in ipairs(box.frames) do
        local row = f.yoMissingRow
        if row and row:IsShown() then
            check(f.template == "Frame", "our row on a", f.template, "frame")
            check(row.info == f.node:GetData().yoMissing, "row shows another recipe")
            out[#out + 1] = row
        end
    end
    for _, f in ipairs(box.frames) do
        if not f.node:GetData().yoMissing then
            check(not (f.yoMissingRow and f.yoMissingRow:IsShown()), "our row left on a", f.template, "frame")
        end
    end
    return out
end

local function expected()
    local read = ns.Rows.Read()
    local now, later = ns.Rows.Pick(read, page.RecipeList.SearchBox:GetText())
    return #now + #later
end

local total, tips, learnable = 0, 0, 0
local clickedOther = false
for _, line in ipairs({ 164, 165, 171, 197, 202, 333, 185, 129, 186, 182 }) do
    if D.HasLine(line) then
        -- by default, only the recipes the player can learn now: skill high enough, a source of their own
        ns.Set("learnableOnly", true)
        open(line, 150)
        local now = ours()
        check(#now == expected(), "profession", line, "learnable rows", #now, "expected", expected())
        for _, node in ipairs(now) do
            local info = node:GetData().yoMissing
            local _, any = ns.Rows.Kinds(info)
            check(info.learn <= 150 and any, "a recipe the player can't learn now shown by default", info.id)
        end
        learnable = learnable + #now
        -- every missing recipe, so that each tooltip is tried
        ns.Set("learnableOnly", false)
        runTimers()
        local rows, cats = ours()
        check(#rows >= #now, "Learnable now off hid rows", line)
        local want = expected()
        check(#rows == want, "profession", line, "rows", #rows, "expected", want)
        -- After every learned recipe of its category, before the bottom padding.
        for _, node in ipairs(rows) do
            local siblings = node.parent.nodes
            local seenOurs = false
            for _, s in ipairs(siblings) do
                local d = s:GetData()
                if d.yoMissing then seenOurs = true end
                if d.recipeInfo then check(not seenOurs, "a learned recipe after a missing one") end
            end
            check(siblings[#siblings]:GetData().bottomPadding, "bottom padding not last")
        end
        local shown = shownRows()
        check(#shown == #rows, "drawn rows", #shown, "of", #rows)
        for _, row in ipairs(shown) do
            row:Enter()
            check(#tipLines > 3, "short tooltip")
            tips = tips + 1
            check(row.label:GetText() and row.label:GetText() ~= "", "empty label")
            -- a click on one only the other faction's NPCs give says so
            if row.info.otherOnly and not clickedOther then
                clickedOther = true
                row:Click("LeftButton")
                check(CHAT[#CHAT] and CHAT[#CHAT]:find(ns.L["Only the other faction can get this recipe from an NPC."], 1, true),
                    "click on an other-faction-only recipe said", CHAT[#CHAT])
            end
        end
        total = total + #rows
        print(string.format("profession %d: %d missing rows, %d unlearned categories", line, #rows, #cats))
    end
end
check(total > 500, "too few rows overall", total)
check(learnable > 0 and learnable < total, "Learnable now didn't narrow", learnable, total)
check(clickedOther, "no other-faction-only recipe to click")
ns.Set("learnableOnly", true)

-- one profession, closely
open(171, 150)
local rowsBefore = #ours()
check(rowsBefore > 0, "no alchemy rows")

local updates = box.updates
ns.List.Refresh()
check(#ours() == rowsBefore, "refresh changed the count")
check(box.updates - updates <= 2, "too many list updates for one refresh: " .. (box.updates - updates))

page:Init(PROF); runTimers()
check(#ours() == rowsBefore, "a rebuild by the game lost or doubled rows")

page.RecipeList.SearchBox:SetText("zzzz"); page:Init(PROF); runTimers()
check(#ours() == 0, "search zzzz kept rows")
check(page.RecipeList.NoResultsText:IsShown(), "no-results text hidden with nothing listed")
page.RecipeList.SearchBox:SetText("item"); page:Init(PROF); runTimers()
local byMaterial = #ours()
check(byMaterial > 0, "material search found nothing")
check(not page.RecipeList.NoResultsText:IsShown(), "no-results text over our rows")
page.RecipeList.SearchBox:SetText(""); page:Init(PROF); runTimers()

FILTER.makeable = true; page:Init(PROF); runTimers()
check(#ours() == 0, "rows while Have Materials filters")
FILTER.makeable = false; page:Init(PROF); runTimers()
check(#ours() == rowsBefore, "rows after the filter was cleared")

-- the Filter menu
local menu = description()
MENU_MODIFIERS.MENU_PROFESSIONS_FILTER(nil, menu)
local L = ns.L
local show = find(menu, L["Show missing recipes"])
check(show and show.kind == "checkbox" and show.isSelected() == true, "Show missing recipes checkbox")
show.setSelected()
check(#ours() == 0, "rows after switching off")
check(show.isSelected() == false, "checkbox still on")
show.setSelected()
check(#ours() == rowsBefore, "rows after switching on")
local counts = {}
for _, key in ipairs(ns.Rows.SOURCES) do
    local radio = find(menu, ns.Rows.SourceLabels()[key])
    check(radio and radio.kind == "radio", "radio for", key)
    radio.setSelected()
    check(radio.isSelected(), "radio not selected", key)
    counts[key] = #ours()
    if key ~= "all" then
        for _, node in ipairs(ours()) do
            check(next(D.Reach(node:GetData().yoMissing)) ~= nil, "a recipe of unknown source under", key)
        end
    end
end
find(menu, ns.Rows.SourceLabels().all).setSelected()
check(#ns.Rows.SOURCES == 5 and not ns.Rows.IsSource("unknown"), "the source filter's choices")
print(string.format("sources: trainer %d, vendor %d, quest %d, drop %d, all %d",
    counts.trainer, counts.vendor, counts.quest, counts.drop, counts.all))
check(counts.all == rowsBefore and counts.trainer > 0 and counts.trainer < counts.all, "source counts")
local learnableBox = find(menu, L["Learnable now"])
check(learnableBox and learnableBox.kind == "checkbox" and learnableBox.isSelected() == true, "Learnable now checkbox not on")
learnableBox.setSelected()
local everyRow = #ours()
check(everyRow > rowsBefore and learnableBox.isSelected() == false, "Learnable now off didn't widen")
learnableBox.setSelected()
check(#ours() == rowsBefore and learnableBox.isSelected() == true, "Learnable now back on")
local boxes = {}
for _, item in ipairs(find(menu, L["Missing recipes"]).items) do
    check(item.kind ~= "button", "a button in the Missing recipes submenu:", item.text)
    if item.kind == "checkbox" then boxes[#boxes + 1] = item.text end
end
check(#boxes == 1 and boxes[1] == L["Learnable now"], "the Missing recipes submenu's check boxes:",
    table.concat(boxes, ", "))

-- no slash command: the Filter menu is where the switch is
check(next(SlashCmdList) == nil, "a slash command:", next(SlashCmdList))

-- a collapsed category of ours stays collapsed after the game rebuilds (alchemy at 150 has
-- such a category only among the recipes that need more skill)
ns.Set("learnableOnly", false); runTimers()
local _, cats = ours()
check(#cats > 0, "no category of ours in alchemy")
local catID = cats[1]:GetData().categoryInfo.categoryID
page.collapses[catID] = true
page:Init(PROF); runTimers()
local stillCollapsed = false
for _, node in ipairs(select(2, ours())) do
    if node:GetData().categoryInfo.categoryID == catID then stillCollapsed = node:IsCollapsed() end
end
check(stillCollapsed, "collapse not kept")
page.collapses[catID] = nil
ns.Set("learnableOnly", true)
page:Init(PROF); runTimers()
check(#ours() == rowsBefore, "rows after Learnable now was back on")

-- clicks: a pin, a menu of sources, a chat link
local row = shownRows()[1]
LASTPIN, CONTEXT_MENUS = nil, {}
row:Click("LeftButton")
check(LASTPIN or #CHAT > 0, "click did nothing")
local withSources
for _, r in ipairs(shownRows()) do
    if #ns.Rows.Targets(r.info) > 1 then withSources = r break end
end
if withSources then
    withSources:Click("RightButton")
    check(#CONTEXT_MENUS == 1 and #CONTEXT_MENUS[1].items > 1, "right-click menu")
    local first
    for _, item in ipairs(CONTEXT_MENUS[1].items) do if item.kind == "button" then first = item break end end
    LASTPIN = nil
    first.onClick()
    check(LASTPIN, "menu entry didn't pin")
end
SHIFT, INSERTED = true, nil
row:Click("LeftButton")
check(INSERTED, "shift-click didn't link")
SHIFT = false

-- another player's recipes
LINKED = true; page:Init(PROF); runTimers()
check(#ours() == 0, "rows on someone else's recipes")
LINKED = false; page:Init(PROF); runTimers()

-- NPC names from the client in its language
if LOCALE ~= "enUS" then
    local info = shownRows()[1].info
    local npcID = (info.trainers[1] and info.trainers[1].npc) or (info.vendors[1] and info.vendors[1].npc)
    for _, r in ipairs(shownRows()) do
        npcID = npcID or (r.info.trainers[1] and r.info.trainers[1].npc) or (r.info.vendors[1] and r.info.vendors[1].npc)
    end
    if npcID then
        LOCAL_NPC[npcID] = "LOCALNAME"
        NOW = 100
        check(D.Npc(npcID).name == "LOCALNAME", "localized NPC name not used")
    end
end

-- the API other addons read
local Yo = YoMissingRecipes
check(type(Yo) == "table" and Yo.version and Yo.version:match("^%d+%.%d+%.%d+$") and Yo.L == ns.L, "the YoMissingRecipes global")
local read, _, _, retry = Yo.Read()
check(read and read.prof.skill == 150 and retry == false, "API Read")
local now, later = Yo.Pick(read, "")
check(#now + #later == rowsBefore and #later == 0, "API Pick", #now, #later, rowsBefore)
local some = now[1] or later[1]
check(type(Yo.Name(some)) == "string" and Yo.Icon(some) and Yo.Summary(some), "API row texts")
local withMats
for _, info in ipairs(read.items) do
    if #Yo.Materials(info) > 0 then withMats = info break end
end
check(withMats and type(Yo.Materials(withMats)[1]) == "string", "API Materials")
local withCat
for _, info in ipairs(read.items) do
    if info.category then withCat = info break end
end
local catName, catOrder = Yo.Category(withCat.category)
check(catName == "Cat" .. withCat.category and type(catOrder) == "number", "API Category")
check(Yo.Category(nil) == nil and Yo.Category(999999) == nil, "API Category of none")
check(Yo.Matches(some, "") and Yo.Matches(some, "  " .. string.upper(Yo.Name(some)) .. " "), "API Matches")
check(not Yo.Matches(some, "zzzz"), "API Matches zzzz")
check(Yo.SetSetting("source", 5) == false and Yo.SetSetting("nope", true) == false, "API took a bad setting")
check(Yo.SetSetting("maxNpcs", 8) == false and Yo.SetSetting("otherFaction", true) == false
    and Yo.SetSetting("showUnknown", true) == false and Yo.OpenSettings == nil, "API kept a removed setting")
check(Yo.SetSetting("source", "unknown") == false and Yo.GetSetting("source") == "all", "API took a gone source")
local heard
Yo.OnSettingChanged(function(key, value) heard = key .. "=" .. tostring(value) end)
check(Yo.SetSetting("learnableOnly", false) and heard == "learnableOnly=false", "API SetSetting")
check(Yo.GetSetting("learnableOnly") == false, "API GetSetting")
Yo.SetSetting("learnableOnly", true)

local function inside(f, root)
    while f do
        if f == root then return true end
        f = f._parent
    end
end
local host = CreateFrame("Frame", nil, UIParent)
local query = ""
local view = Yo.NewListView(host, { compact = true, searchText = function() return query end })
local function viewRows()
    local n = 0
    for _, f in ipairs(registry) do
        if f.kind == "Button" and f.info and f:IsVisible() and inside(f, view.frame) then n = n + 1 end
    end
    return n
end
view.Refresh()
check(viewRows() == rowsBefore, "compact view rows", viewRows(), rowsBefore)
for _, f in ipairs(registry) do
    if f.kind == "EditBox" and inside(f, view.frame) then check(not f:IsShown(), "compact view kept its search box") end
end
query = "zzzz"
view.Render()
check(viewRows() == 0, "compact view ignored the outside search")
print("API: global, read, pick, search, settings and a compact view")

print("tooltips", tips, "rows overall", total, "learnable now by default", learnable)
print("OK")
