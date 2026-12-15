-- The missing recipes inside the game's own recipe list (ProfessionsFrame.CraftingPage.RecipeList,
-- Blizzard_ProfessionsRecipeList.lua): after the game builds its tree, each missing recipe goes
-- under its category, after the learned ones. A category with none learned is added, greyed out.
--
-- The rows' element data carries no recipeInfo, so the game's selection, search and craft code
-- never sees them. They render as the plain "Frame" the list's factory gives unknown data
-- (sized by dividerHeight), and a button of ours inside that frame draws and handles them.

local _, ns = ...
local L = ns.L
local Data, Rows = ns.Data, ns.Rows

local List = {}
ns.List = List

local ROW_H = 20
local TRIES = 6
local OTHER = 0
local FAVORITES = -1

local page, recipeList, box
local installed = false
local added, addedTo = {}, nil
local read
local tries = 0
local timer
local warned = false

local function rgb(name, r, g, b)
    local c = rawget(_G, name)
    if type(c) == "table" and type(c.GetRGB) == "function" then return c:GetRGB() end
    return r, g, b
end

local function filtering()
    local ts = rawget(_G, "C_TradeSkillUI")
    if type(ts) ~= "table" then return false end
    for _, name in ipairs({ "GetOnlyShowMakeableRecipes", "GetOnlyShowSkillUpRecipes", "GetOnlyShowFirstCraftRecipes",
                            "AreAnyInventorySlotsFiltered", "AnyRecipeCategoriesFiltered" }) do
        local fn = ts[name]
        if type(fn) == "function" then
            local ok, on = pcall(fn)
            if ok and on == true then return true end
        end
    end
    return false
end

local function children(node)
    local kids = type(node.GetNodes) == "function" and node:GetNodes()
    return type(kids) == "table" and kids or {}
end

local function walk(node, fn)
    for _, child in ipairs(children(node)) do
        fn(child)
        walk(child, fn)
    end
end

local function bySort(a, b)
    local da, db = a:GetData(), b:GetData()
    local ca, cb = da.categoryInfo, db.categoryInfo
    if ca or cb then
        if ca and not cb then return true end
        if cb and not ca then return false end
        if (ca.uiOrder or 0) ~= (cb.uiOrder or 0) then return (ca.uiOrder or 0) < (cb.uiOrder or 0) end
        return (ca.name or "") < (cb.name or "")
    end
    return (da.order or 0) < (db.order or 0)
end

local function strip()
    for i = #added, 1, -1 do
        local node = added[i]
        local parent = node.parent
        if parent and type(parent.Remove) == "function" then parent:Remove(node, true) end
        added[i] = nil
    end
    addedTo = nil
end

local function categoryInfo(id)
    local ts = rawget(_G, "C_TradeSkillUI")
    local get = type(ts) == "table" and ts.GetCategoryInfo
    if type(get) ~= "function" or not id then return nil end
    local ok, info = pcall(get, id)
    if ok and type(info) == "table" and type(info.name) == "string" then return info end
end

local function build(dp, items)
    local root = dp:GetRootNode()
    local cats, group, sorter = {}, nil, nil
    walk(root, function(node)
        local d = node:GetData()
        local ci = type(d) == "table" and d.categoryInfo
        if type(ci) == "table" and ci.categoryID and ci.categoryID ~= FAVORITES then
            cats[ci.categoryID] = cats[ci.categoryID] or node
            group = group or d.group
            sorter = sorter or node.sortComparator
        end
    end)

    local collapses = type(page.GetCollapses) == "function" and page:GetCollapses() or nil

    -- Like the game's own list, a category whose parent isn't listed sits at the top level.
    local function categoryNode(id)
        if id and cats[id] then return cats[id] end
        local info = categoryInfo(id)
        if not info then
            id = OTHER
            if cats[OTHER] then return cats[OTHER] end
            info = { categoryID = OTHER, name = L["Other"], uiOrder = 1e6 }
        end
        info.categoryID = info.categoryID or id
        info.unlearned = true
        info.group = group or 2
        info.uiOrder = info.uiOrder or Data.ShelfOrder(id) or 1e6
        local parent = (info.parentCategoryID and cats[info.parentCategoryID]) or root
        local node = parent:Insert({ categoryInfo = info, group = info.group })
        if type(node.SetSortComparator) == "function" then node:SetSortComparator(sorter or bySort, false, true) end
        node:Insert({ topPadding = true, order = -1 })
        node:Insert({ bottomPadding = true, order = 1 })
        if type(collapses) == "table" and collapses[id] and type(node.SetCollapsed) == "function" then
            node:SetCollapsed(true, false, true)
        end
        cats[id] = node
        added[#added + 1] = node
        return node
    end

    for i, info in ipairs(items) do
        local cat = categoryNode(info.category)
        added[#added + 1] = cat:Insert({ yoMissing = info, dividerHeight = ROW_H, order = 0.5 + i / 1e6 })
    end
end

local function quiet(dp, fn, ...)
    local view = box.GetView and box:GetView()
    local detach = view and type(view.DetachDataProviderCallbacks) == "function"
        and type(view.AttachDataProviderCallbacks) == "function" and view.dataProvider == dp
    if detach then view:DetachDataProviderCallbacks() end
    local ok, err = pcall(fn, ...)
    if detach then view:AttachDataProviderCallbacks() end
    if type(dp.Invalidate) == "function" then dp:Invalidate() end
    if not ok then geterrorhandler()(err) end
end

local function showNoResults(dp)
    local text = recipeList.NoResultsText
    if text and type(dp.IsEmpty) == "function" then text:SetShown(dp:IsEmpty()) end
end

function List.Inject()
    if not installed then return end
    local dp = box:GetDataProvider()
    if addedTo ~= dp then
        wipe(added)
        addedTo = nil
    end
    if not dp then return end
    local had = #added > 0
    if had then strip() end

    local items = {}
    if ns.Setting("enabled") ~= false and not filtering() then
        local r, why, _, again, dataProblem = Rows.Read()
        if r then
            tries = 0
            read = r
            local search = recipeList.SearchBox and recipeList.SearchBox:GetText()
            local now, later = Rows.Pick(r, search)
            for _, info in ipairs(now) do items[#items + 1] = info end
            for _, info in ipairs(later) do items[#items + 1] = info end
        elseif again and tries < TRIES then
            tries = tries + 1
            List.Soon(0.5)
        elseif dataProblem and not warned then
            warned = true
            ns.Say(why)
        end
    end

    if #items == 0 then
        if had then
            if type(dp.Invalidate) == "function" then dp:Invalidate() end
            showNoResults(dp)
        end
        return
    end
    quiet(dp, build, dp, items)
    addedTo = dp
    showNoResults(dp)
end

function List.Soon(delay)
    if not installed or timer then return end
    timer = C_Timer.NewTimer(delay or 0.2, function()
        timer = nil
        if page:IsVisible() then List.Inject() end
    end)
end

function List.Refresh()
    tries = 0
    if installed and page:IsVisible() then List.Inject() end
end

function List.Changed()
    if installed and page:IsVisible() then List.Soon(0.3) end
end

local function paintLabel(row)
    row.label:SetTextColor(rgb("DISABLED_FONT_COLOR", 0.5, 0.5, 0.5))
end

local function makeRow(frame)
    local row = CreateFrame("Button", nil, frame)
    row:SetAllPoints(frame)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local light = row:CreateTexture(nil, "HIGHLIGHT")
    if pcall(light.SetAtlas, light, "Professions_Recipe_Hover", true) then
        light:SetPoint("CENTER", row, "CENTER", 0, -1)
        light:SetAlpha(0.5)
    else
        light:SetAllPoints(row)
        light:SetColorTexture(1, 1, 1, 0.08)
    end

    row.skill = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight_NoShadow")
    row.skill:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight_NoShadow")
    row.label:SetPoint("LEFT", row, "LEFT", 21, 0)
    row.label:SetPoint("RIGHT", row.skill, "LEFT", -6, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)

    row:SetScript("OnEnter", function(self)
        self.label:SetTextColor(rgb("HIGHLIGHT_FONT_COLOR", 1, 1, 1))
        Rows.Tip(self, self.info, read and read.prof, "right")
    end)
    row:SetScript("OnLeave", function(self)
        paintLabel(self)
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function(self, button) Rows.Click(self, self.info, button) end)
    frame.yoMissingRow = row
    return row
end

local function fill(row, info)
    local skill = read and read.prof and read.prof.skill or 0
    row.info = info
    row.label:SetText(info.sortName or Data.RecipeName(info.id))
    paintLabel(row)
    row.skill:SetText(info.learn and info.learn > 0 and tostring(info.learn) or "")
    if info.learn > skill then
        row.skill:SetTextColor(rgb("RED_FONT_COLOR", 1, 0.13, 0.13))
    else
        row.skill:SetTextColor(rgb("DISABLED_FONT_COLOR", 0.5, 0.5, 0.5))
    end
end

local function acquired(_, frame, node)
    local d = type(node) == "table" and type(node.GetData) == "function" and node:GetData()
    local info = type(d) == "table" and d.yoMissing
    local row = frame.yoMissingRow
    if type(info) ~= "table" then
        if row then
            row:Hide()
            row.info = nil
        end
        return
    end
    row = row or makeRow(frame)
    fill(row, info)
    row:Show()
end

local function released(_, frame)
    local row = frame.yoMissingRow
    if row then
        row:Hide()
        row.info = nil
    end
end

local function filterMenu(_, root)
    if type(root) ~= "table" or type(root.CreateCheckbox) ~= "function" then return end
    local function toggle(key) return function() ns.Set(key, not ns.Setting(key)) end end
    local function on(key) return function() return ns.Setting(key) == true end end
    if root.CreateDivider then root:CreateDivider() end
    root:CreateCheckbox(L["Show missing recipes"], function() return ns.Setting("enabled") ~= false end,
        function() ns.Set("enabled", ns.Setting("enabled") == false) end)
    local sub = root:CreateButton(L["Missing recipes"])
    if type(sub) ~= "table" or type(sub.CreateRadio) ~= "function" then return end
    if sub.CreateTitle then sub:CreateTitle(L["Show recipes from"]) end
    local labels = Rows.SourceLabels()
    for _, key in ipairs(Rows.SOURCES) do
        sub:CreateRadio(labels[key], function() return (ns.Setting("source") or "all") == key end,
            function() ns.Set("source", key) end)
    end
    if sub.CreateDivider then sub:CreateDivider() end
    sub:CreateCheckbox(L["Learnable now"], on("learnableOnly"), toggle("learnableOnly"))
    sub:CreateCheckbox(L["Recipes with no known source"], function() return ns.Setting("showUnknown") ~= false end,
        function() ns.Set("showUnknown", ns.Setting("showUnknown") == false) end)
    sub:CreateCheckbox(L["The other faction's NPCs"], on("otherFaction"), toggle("otherFaction"))
    if sub.CreateDivider then sub:CreateDivider() end
    sub:CreateButton(L["More options..."], function() ns.OpenSettings() end)
end

function List.HookMenu()
    if List.menuHooked then return end
    local menu = rawget(_G, "Menu")
    if type(menu) == "table" and type(menu.ModifyMenu) == "function" then
        menu.ModifyMenu("MENU_PROFESSIONS_FILTER", filterMenu)
        List.menuHooked = true
    end
end

local function parts()
    local frame = rawget(_G, "ProfessionsFrame")
    local p = type(frame) == "table" and frame.CraftingPage
    local list = type(p) == "table" and p.RecipeList
    local b = type(list) == "table" and list.ScrollBox
    if type(b) ~= "table" or type(p.Init) ~= "function" then return nil end
    for _, method in ipairs({ "GetDataProvider", "GetView", "RegisterCallback" }) do
        if type(b[method]) ~= "function" then return nil end
    end
    local events = rawget(_G, "ScrollBoxListMixin")
    events = type(events) == "table" and events.Event
    if type(events) ~= "table" or not events.OnAcquiredFrame or not events.OnReleasedFrame then return nil end
    return p, list, b, events
end

function List.Install()
    if installed then return true end
    local p, list, b, events = parts()
    if not p then return false end
    page, recipeList, box = p, list, b
    hooksecurefunc(page, "Init", function() List.Inject() end)
    box:RegisterCallback(events.OnAcquiredFrame, acquired, List)
    box:RegisterCallback(events.OnReleasedFrame, released, List)
    installed = true
    if page:IsVisible() then List.Inject() end
    return true
end

function List.Installed() return installed end

function List.Count() return #added end
