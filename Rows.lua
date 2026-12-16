local _, ns = ...
local L = ns.L
local Data = ns.Data

local Rows = {}
ns.Rows = Rows

local MENU_MAX = 24
local MAX_NPCS, MAX_DROPS = 4, 5

Rows.DIFF = {
    orange = { 1, 0.5, 0.25 },
    yellow = { 1, 0.82, 0 },
    green = { 0.25, 0.75, 0.25 },
    gray = { 0.55, 0.55, 0.55 },
}
local DIFF = Rows.DIFF
local KINDS = { "trainer", "vendor", "quest", "drop" }
Rows.SOURCES = { "all", "trainer", "vendor", "quest", "drop" }

function Rows.SourceLabels()
    return { all = L["All sources"], trainer = L["Trainers"], vendor = L["Vendors"], quest = L["Quests"],
             drop = L["Drops"] }
end

function Rows.IsSource(key)
    for _, k in ipairs(Rows.SOURCES) do
        if k == key then return true end
    end
    return false
end

local function rgb(name, r, g, b)
    local c = rawget(_G, name)
    if type(c) == "table" and type(c.GetRGB) == "function" then
        local ok, cr, cg, cb = pcall(c.GetRGB, c)
        if ok and type(cr) == "number" then return { cr, cg, cb } end
    end
    return { r, g, b }
end

local colors
function Rows.Colors()
    if not colors then
        colors = {
            TEXT = rgb("HIGHLIGHT_FONT_COLOR", 1, 1, 1),
            HEAD = rgb("NORMAL_FONT_COLOR", 1, 0.82, 0),
            LABEL = { 0.72, 0.72, 0.72 },
            OFF = rgb("DISABLED_FONT_COLOR", 0.5, 0.5, 0.5),
            BAD = rgb("RED_FONT_COLOR", 1, 0.13, 0.13),
            GOOD = rgb("GREEN_FONT_COLOR", 0.1, 1, 0.1),
            WARN = { 1, 0.6, 0.2 },
        }
        colors.VALUE = colors.TEXT
    end
    return colors
end

function Rows.Money(copper)
    if type(copper) ~= "number" or copper <= 0 then return nil end
    local fn = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or rawget(_G, "GetCoinTextureString")
        or rawget(_G, "GetMoneyString")
    if type(fn) == "function" then
        local ok, s = pcall(fn, copper)
        if ok and type(s) == "string" then return s end
    end
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then return string.format("%dg %ds", g, s) end
    if s > 0 then return string.format("%ds %dc", s, c) end
    return string.format("%dc", c)
end
local money = Rows.Money

-- A chance in percent, to one decimal; one that would round to 0 reads "<0.1".
local function pct(chance)
    if chance < 0.05 then return "<0.1" end
    local s = string.format("%.1f", chance)
    return (string.gsub(s, "%.0$", ""))
end

local function yards(d)
    if d then return string.format(L["%d yd"], math.floor(d + 0.5)) end
end

local function place(spot)
    if not spot then return nil end
    return string.format("%s %.0f, %.0f", Data.ZoneName(spot.map, spot.zone) or "?", spot.x, spot.y)
end

local function vendorCost(v)
    if v.copper then return money(v.copper) end
    if v.favor then return string.format(L["%d Merchant's Favor"], v.favor) end
    return v.text
end

local function marketPrice(item)
    local auctionator = rawget(_G, "Auctionator")
    local api = type(auctionator) == "table" and type(auctionator.API) == "table" and auctionator.API.v1
    if type(api) == "table" and type(api.GetAuctionPriceByItemID) == "function" then
        local ok, p = pcall(api.GetAuctionPriceByItemID, "YoMissingRecipes", item)
        if ok and type(p) == "number" and p > 0 then return p end
    end
    return nil
end

function Rows.Problem(why)
    if why == "DISABLED" or why == "DEMAND_LOADED" then
        return L["YoMissingRecipes: Data (YoMissingRecipes_Data) is turned off. Turn it on in the AddOns list: the missing recipes come from it."]
    end
    if why == "FORMAT" then
        return L["YoMissingRecipes: Data is from another version. Install YoMissingRecipes again."]
    end
    return L["YoMissingRecipes: Data (YoMissingRecipes_Data) isn't installed. It comes with YoMissingRecipes: install YoMissingRecipes again."]
end

-- Returns { prof, items }, or nil, why, prof, retry, dataProblem.
function Rows.Read()
    local ok, why = Data.Load()
    if not ok then return nil, Rows.Problem(why), nil, false, true end
    local prof = Data.Profession()
    if not prof then return nil, L["Open a profession to see the recipes you haven't learned."] end
    if prof.viewing then return nil, L["These are someone else's recipes."], prof end
    if not Data.HasLine(prof.line) then return nil, L["The recipe data has nothing for this profession."], prof end
    local list, known = Data.Missing(prof)
    if known == 0 or prof.changing then return nil, L["Reading your recipes..."], prof, true end
    return { prof = prof, items = list }
end

-- The kinds of source the player can use (their faction's NPCs or those of both, and drops),
-- whether there is any, and whether only the other faction's NPCs give the recipe.
function Rows.Kinds(info)
    local reach = Data.Reach(info)
    local kinds, any, other = {}, false, false
    for _, kind in ipairs(KINDS) do
        if reach[kind] == "mine" then
            kinds[kind] = true
            any = true
        elseif reach[kind] == "other" then
            other = true
        end
    end
    return kinds, any, other and not any
end

local function usable(npcID) return Data.ForMe(npcID) end

local function byLearn(a, b)
    if a.learn ~= b.learn then return a.learn < b.learn end
    return a.sortName < b.sortName
end

-- The recipes the settings and the search let through: now (the player's skill is high enough and
-- a source of their own has it) and later (the rest: more skill needed, or only the other
-- faction's NPCs or no known source give it), each sorted by learn skill. All sources lets through
-- those with no source of the player's own too; a single source only those it has. "Learnable now"
-- leaves later empty.
function Rows.Pick(read, search)
    local prof = read.prof
    local src = ns.Setting("source") or "all"
    local onlyNow = ns.Setting("learnableOnly") == true
    local q = type(search) == "string" and string.lower(strtrim(search)) or ""
    local now, later = {}, {}
    for _, info in ipairs(read.items) do
        local kinds, any, otherOnly = Rows.Kinds(info)
        local pass = src == "all" or kinds[src] == true
        if pass then
            info.kinds, info.otherOnly = kinds, otherOnly
            info.sortName = Data.RecipeName(info.id)
            if q ~= "" then pass = Rows.Matches(info, q) end
        end
        if pass then
            if any and info.learn <= prof.skill then
                now[#now + 1] = info
            elseif not onlyNow then
                later[#later + 1] = info
            end
        end
    end
    table.sort(now, byLearn)
    table.sort(later, byLearn)
    return now, later
end

function Rows.NameColor(info, skill)
    if info.learn > skill then return Rows.Colors().BAD end
    if info.yellow and skill < info.yellow then return DIFF.orange end
    if info.green and skill < info.green then return DIFF.yellow end
    if info.gray and skill < info.gray then return DIFF.green end
    return DIFF.gray
end

function Rows.Icon(info)
    return (info.product and Data.ItemIcon(info.product)) or Data.RecipeIcon(info.id)
        or (info.item and Data.ItemIcon(info.item)) or 134400
end

-- The main source in one line, and its color.
function Rows.Summary(info)
    local C = Rows.Colors()
    local kinds, otherOnly = info.kinds or {}, info.otherOnly
    local text
    local n = 0
    for _, kind in ipairs(KINDS) do
        if kinds[kind] then n = n + 1 end
    end
    if kinds.trainer then
        local fee
        for _, t in ipairs(info.trainers) do
            if t.fee and t.fee > 0 and usable(t.npc) and (not fee or t.fee < fee) then fee = t.fee end
        end
        text = fee and (L["Trainer"] .. "  " .. money(fee)) or L["Trainer"]
        if info.spec then text = text .. " · " .. Data.RecipeName(info.spec) end
    elseif kinds.vendor then
        local who
        for _, v in ipairs(info.vendors) do
            if usable(v.npc) then who = v break end
        end
        if not who then
            for _, g in ipairs(info.givers) do
                if usable(g.npc) then who = g break end
            end
        end
        local npc = who and Data.Npc(who.npc)
        text = string.format(L["Vendor: %s"], npc and npc.name or "?")
        if info.rep and info.rep.standing then text = text .. " · " .. Data.StandingName(info.rep.standing) end
    elseif kinds.quest then
        local mine = Data.MyFaction()
        local q = info.quests[1]
        for _, each in ipairs(info.quests) do
            if not each.side or each.side == mine then q = each break end
        end
        text = string.format(L["Quest: %s"], Data.QuestName(q.quest))
    elseif kinds.drop then
        local d = info.drops[1]
        if d then
            local npc = Data.Npc(d.npc)
            text = string.format(L["Drop: %s"], npc and npc.name or "?")
            if d.chance and d.chance > 0 then text = text .. " " .. pct(d.chance) .. "%" end
        elseif info.world then
            text = string.format(L["World drop, level %d-%d"], info.world.min or 1, info.world.max or 60)
        else
            text = L["Found in the world"]
        end
    elseif otherOnly then
        return L["Only the other faction has it"], C.BAD
    else
        return L["Source unknown"], C.OFF
    end
    if n > 1 then text = text .. "  " .. string.format(L["+%d more"], n - 1) end
    return text, C.LABEL
end

function Rows.Matches(info, q)
    local function has(s) return s and string.find(string.lower(s), q, 1, true) ~= nil end
    if has(info.sortName or Data.RecipeName(info.id)) then return true end
    if info.product and has(Data.ItemName(info.product)) then return true end
    if info.mats then
        for i = 1, #info.mats, 2 do
            if type(info.mats[i]) == "number" and has(Data.ItemName(info.mats[i])) then return true end
        end
    end
    for _, v in ipairs(info.vendors) do
        local npc = Data.Npc(v.npc)
        if npc and has(npc.name) then return true end
    end
    for i = 1, math.min(#info.drops, 10) do
        local npc = Data.Npc(info.drops[i].npc)
        if npc and has(npc.name) then return true end
    end
    for _, quest in ipairs(info.quests) do
        if has(Data.QuestName(quest.quest)) then return true end
    end
    return false
end

-- Every source with a place, in the order a click picks from: trainers, vendors, givers and
-- quest givers (each nearest first), then the likeliest drops.
function Rows.Targets(info)
    local here = Data.Here()
    local out = {}
    local function add(kind, list, note, limit)
        local group = {}
        for i, e in ipairs(list) do
            if limit and i > limit then break end
            local id = e.npc or e.giver
            if id and usable(id) then
                local npc = Data.Npc(id)
                local spot, d = Data.Nearest(id, here)
                if npc and spot then
                    group[#group + 1] = { kind = kind, name = npc.name, spot = spot, dist = d, note = note and note(e) }
                end
            end
        end
        if kind ~= "drop" then
            table.sort(group, function(a, b)
                if (a.dist ~= nil) ~= (b.dist ~= nil) then return a.dist ~= nil end
                if a.dist and b.dist and a.dist ~= b.dist then return a.dist < b.dist end
                return a.name < b.name
            end)
        end
        for _, g in ipairs(group) do out[#out + 1] = g end
    end
    add("trainer", info.trainers, function(e) return money(e.fee) end)
    add("vendor", info.vendors, vendorCost)
    add("vendor", info.givers)
    add("quest", info.quests, function(e) return Data.QuestName(e.quest) end)
    add("drop", info.drops, function(e) return e.chance and e.chance > 0 and (pct(e.chance) .. "%") or nil end,
        MAX_DROPS)
    return out
end

local function tipLine(tt, left, right, lc, rc)
    local C = Rows.Colors()
    lc = lc or C.TEXT
    if right then
        rc = rc or C.LABEL
        tt:AddDoubleLine(left, right, lc[1], lc[2], lc[3], rc[1], rc[2], rc[3])
    else
        tt:AddLine(left, lc[1], lc[2], lc[3], true)
    end
end

local function tipSection(tt, title)
    local c = Rows.Colors().HEAD
    tt:AddLine(" ")
    tt:AddLine(title, c[1], c[2], c[3])
end

local function npcRows(list, here)
    local out, hidden = {}, false
    for _, e in ipairs(list) do
        local npc = Data.Npc(e.npc)
        if npc then
            if usable(e.npc) then
                local spot, d = Data.Nearest(e.npc, here)
                out[#out + 1] = { e = e, npc = npc, spot = spot, dist = d, mine = Data.ForMe(e.npc) }
            else
                hidden = true
            end
        end
    end
    table.sort(out, function(a, b)
        if (a.dist ~= nil) ~= (b.dist ~= nil) then return a.dist ~= nil end
        if a.dist and b.dist and a.dist ~= b.dist then return a.dist < b.dist end
        return a.npc.name < b.npc.name
    end)
    return out, hidden
end

local function whereText(x)
    if x.spot then
        local s = place(x.spot)
        if x.dist then s = s .. " · " .. yards(x.dist) end
        return s
    end
    return x.npc.zone
end

local function ranges(info)
    local parts = {}
    local function add(c, v)
        if v then parts[#parts + 1] = string.format("|cff%02x%02x%02x%d|r", c[1] * 255, c[2] * 255, c[3] * 255, v) end
    end
    add(DIFF.orange, info.learn)
    add(DIFF.yellow, info.yellow)
    add(DIFF.green, info.green)
    add(DIFF.gray, info.gray)
    return table.concat(parts, "  ")
end

-- anchor "right": the tooltip to the right of the owner; else beside its right edge.
function Rows.Tip(owner, info, prof, anchor)
    if not (owner and info) then return end
    local C = Rows.Colors()
    local skill = prof and prof.skill or 0
    local tt = GameTooltip
    if anchor == "right" then
        tt:SetOwner(owner, "ANCHOR_RIGHT")
    else
        tt:SetOwner(owner, "ANCHOR_NONE")
        tt:ClearAllPoints()
        tt:SetPoint("TOPLEFT", owner, "TOPRIGHT", 18, 4)
    end

    if IsShiftKeyDown() and info.item then
        tt:SetItemByID(info.item)
        tt:Show()
        return
    end

    local nc = Rows.NameColor(info, skill)
    tt:SetText(Data.RecipeName(info.id), nc[1], nc[2], nc[3])
    tipLine(tt, L["Not learned yet"], nil, C.OFF)
    tipLine(tt, string.format(L["Requires %s (%d)"], prof and prof.name or "", info.learn), ranges(info),
        info.learn > skill and C.BAD or C.TEXT)
    if info.level and info.level > 1 then
        tipLine(tt, string.format(L["Requires level %d"], info.level), nil,
            UnitLevel("player") < info.level and C.BAD or C.TEXT)
    end
    if info.spec then
        local has = type(IsPlayerSpell) == "function" and IsPlayerSpell(info.spec)
        tipLine(tt, string.format(L["Needs the specialization %s"], Data.RecipeName(info.spec)), nil, has and C.GOOD or C.WARN)
    end
    if info.product then tipLine(tt, string.format(L["Makes %s"], Data.ItemName(info.product)), nil, C.LABEL) end

    local here = Data.Here()
    local any = false

    if #info.trainers > 0 then
        local list, hidden = npcRows(info.trainers, here)
        tipSection(tt, L["Trainers"])
        any = true
        for i = 1, math.min(#list, MAX_NPCS) do
            local x = list[i]
            local left = x.npc.name
            local fee = money(x.e.fee)
            if fee then left = left .. "  " .. fee end
            tipLine(tt, left, whereText(x), x.mine and C.VALUE or C.BAD)
        end
        if #list > MAX_NPCS then tipLine(tt, string.format(L["and %d more"], #list - MAX_NPCS), nil, C.LABEL) end
        if #list == 0 and hidden then tipLine(tt, L["Only the other faction's trainers teach it."], nil, C.BAD) end
    end

    if #info.vendors > 0 or info.rep then
        local list, hidden = npcRows(info.vendors, here)
        tipSection(tt, L["Vendors"])
        any = true
        for i = 1, math.min(#list, MAX_NPCS) do
            local x = list[i]
            local left = x.npc.name
            local cost = vendorCost(x.e)
            if cost then left = left .. "  " .. cost end
            if x.e.limited then left = left .. "  " .. string.format(L["(limited stock: %d)"], x.e.limited) end
            tipLine(tt, left, whereText(x), x.mine and C.VALUE or C.BAD)
        end
        if #list > MAX_NPCS then tipLine(tt, string.format(L["and %d more"], #list - MAX_NPCS), nil, C.LABEL) end
        if #list == 0 and hidden then tipLine(tt, L["Only the other faction's vendors sell it."], nil, C.BAD) end
        if info.rep and info.rep.faction then
            local mine = Data.MyStanding(info.rep.faction)
            local okRep = mine and info.rep.standing and mine >= info.rep.standing
            tipLine(tt, string.format(L["Needs %s: %s"], Data.FactionName(info.rep.faction), Data.StandingName(info.rep.standing)),
                mine and string.format(L["You: %s"], Data.StandingName(mine)) or nil, okRep and C.GOOD or C.WARN)
        end
    end

    if #info.givers > 0 then
        local list = npcRows(info.givers, here)
        if #list > 0 then
            tipSection(tt, L["Given by"])
            any = true
            for i = 1, math.min(#list, MAX_NPCS) do
                tipLine(tt, list[i].npc.name, whereText(list[i]), list[i].mine and C.VALUE or C.BAD)
            end
        end
    end

    if #info.quests > 0 then
        tipSection(tt, L["Quests"])
        any = true
        local mine = Data.MyFaction()
        for i = 1, math.min(#info.quests, MAX_NPCS) do
            local q = info.quests[i]
            local giver = q.giver and Data.Npc(q.giver)
            local right
            if giver then
                local spot = Data.Nearest(q.giver, here)
                right = giver.name .. (spot and (" · " .. place(spot)) or "")
            end
            local sideOk = not q.side or not mine or q.side == mine
            tipLine(tt, Data.QuestName(q.quest), right, sideOk and C.VALUE or C.BAD)
        end
    end

    if #info.drops > 0 or info.world or #info.objects > 0 or #info.containers > 0 then
        tipSection(tt, L["Drops"])
        any = true
        for i = 1, math.min(#info.drops, MAX_DROPS) do
            local d = info.drops[i]
            local npc = Data.Npc(d.npc)
            local left = npc and npc.name or ("#" .. d.npc)
            if d.chance and d.chance > 0 then left = left .. "  " .. pct(d.chance) .. "%" end
            local right
            if d.instance then
                right = Data.InstanceName(d.instance)
            elseif npc and npc.spots[1] then
                right = Data.ZoneName(npc.spots[1].map, npc.spots[1].zone)
            elseif npc then
                right = npc.zone
            end
            tipLine(tt, left, right, C.VALUE)
        end
        if #info.drops > MAX_DROPS then tipLine(tt, string.format(L["and %d more"], #info.drops - MAX_DROPS), nil, C.LABEL) end
        if info.world then
            tipLine(tt, string.format(L["World drop from level %d-%d enemies"], info.world.min or 1, info.world.max or 60), nil, C.TEXT)
        end
        for i = 1, math.min(#info.objects, 3) do
            local o = info.objects[i]
            local name = o.object and Data.ObjectName(o.object) or o.name or "?"
            tipLine(tt, string.format(L["In %s"], name), o.chance and o.chance > 0 and (pct(o.chance) .. "%") or nil, C.TEXT)
        end
        for i = 1, math.min(#info.containers, 3) do
            local c = info.containers[i]
            tipLine(tt, string.format(L["In %s"], Data.ItemName(c.item)),
                c.chance and c.chance > 0 and (pct(c.chance) .. "%") or nil, C.TEXT)
        end
    end

    if not any then
        tipSection(tt, L["Source unknown"])
        tipLine(tt, L["The recipe data names no place to learn or get this recipe."], nil, C.OFF)
    end

    if info.item then
        tipLine(tt, " ")
        if info.bop then
            tipLine(tt, L["The recipe binds when picked up: get it yourself."], nil, C.LABEL)
        else
            local price = marketPrice(info.item)
            if price then
                tipLine(tt, L["Auction House"], money(price), C.TEXT, C.VALUE)
            else
                tipLine(tt, L["Other players can sell you the recipe."], nil, C.LABEL)
            end
        end
    end

    tt:AddLine(" ")
    tipLine(tt, L["Click: map pin on the nearest source"], nil, C.LABEL)
    tipLine(tt, L["Right-click: pick a source to pin"], nil, C.LABEL)
    tipLine(tt, info.item and L["Shift-click: link in chat · hold Shift: the recipe item"] or L["Shift-click: link in chat"], nil, C.LABEL)
    tt:Show()
end

local function linkInChat(info)
    local link
    if info.item then
        local getInfo = (C_Item and C_Item.GetItemInfo) or rawget(_G, "GetItemInfo")
        if type(getInfo) == "function" then
            local ok, _, l = pcall(getInfo, info.item)
            if ok then link = l end
        end
    end
    if not link then
        local getLink = (C_Spell and C_Spell.GetSpellLink) or rawget(_G, "GetSpellLink")
        if type(getLink) == "function" then
            local ok, l = pcall(getLink, info.id)
            if ok then link = l end
        end
    end
    if type(link) ~= "string" then return end
    local insert = (ChatFrameUtil and ChatFrameUtil.InsertLink) or rawget(_G, "ChatEdit_InsertLink")
    if type(insert) == "function" then pcall(insert, link) end
end

function Rows.PinMenu(owner, list)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return ns.Pin.To(list[1].name, list[1].spot) end
    local labels = { trainer = L["Trainers"], vendor = L["Vendors"], quest = L["Quests"], drop = L["Drops"] }
    MenuUtil.CreateContextMenu(owner, function(_, root)
        local last
        for i, t in ipairs(list) do
            if i > MENU_MAX then break end
            if t.kind ~= last then
                root:CreateTitle(labels[t.kind])
                last = t.kind
            end
            local text = t.name
            if t.note then text = text .. "  " .. t.note end
            text = text .. "  ·  " .. (Data.ZoneName(t.spot.map, t.spot.zone) or "?")
            if t.dist then text = text .. "  " .. yards(t.dist) end
            root:CreateButton(text, function() ns.Pin.To(t.name, t.spot) end)
        end
    end)
end

-- Shift-click links the recipe in chat; a click pins the nearest source, a right-click opens a
-- menu of every source to pin.
function Rows.Click(owner, info, button)
    if not info then return end
    if button ~= "RightButton" and IsShiftKeyDown() then return linkInChat(info) end
    local list = Rows.Targets(info)
    if #list == 0 then
        local _, _, otherOnly = Rows.Kinds(info)
        return ns.Say(otherOnly and L["Only the other faction can get this recipe from an NPC."] or L["No place is known for this source."])
    end
    if button == "RightButton" then return Rows.PinMenu(owner, list) end
    ns.Pin.To(list[1].name, list[1].spot)
end
