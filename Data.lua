-- Read at run time from YoMissingRecipes: Data (YoMissingRecipes_Data, GPL-3.0-only,
-- load-on-demand), which ships with this addon and holds Glowey's Recipes: Data's files, copied
-- unchanged. Its global YoMissingRecipesData = { format = 1, tables = { ... } } holds the tables
-- that docs/recipe-data.md describes. Its names are English; the client's localized names win
-- wherever the client has them.

local _, ns = ...

local Data = {}
ns.Data = Data

local DATA_ADDON = "YoMissingRecipes_Data"
local DATA_GLOBAL = "YoMissingRecipesData"
local FORMAT = 1

local T            -- the data's tables, once loaded
local byLine       -- skill line -> { recipe, ... }
local specOfNpc    -- trainer NPC -> the specialization spell whose recipes they alone teach
local infoCache = {}
local npcCache = {}

local function secret(v) return issecretvalue ~= nil and issecretvalue(v) or false end
local function num(v) return type(v) == "number" and not secret(v) and v or nil end
local function str(v) return type(v) == "string" and not secret(v) and v ~= "" and v or nil end
Data.num, Data.str = num, str

---------------------------------------------------------------------------
-- Loading
---------------------------------------------------------------------------

local function index()
    byLine = {}
    for recipe, row in pairs(T.Recipes) do
        local line = type(recipe) == "number" and type(row) == "table" and num(row[1])
        if line then
            local list = byLine[line]
            if not list then
                list = {}
                byLine[line] = list
            end
            list[#list + 1] = recipe
        end
    end
    specOfNpc = {}
    if type(T.SpecTrainers) == "table" then
        for spec, npcs in pairs(T.SpecTrainers) do
            if type(npcs) == "table" then
                for _, npc in ipairs(npcs) do specOfNpc[npc] = spec end
            end
        end
    end
end

-- Loads the data addon if it isn't yet. True when its tables are there in a shape we read;
-- otherwise false and why: "MISSING", "DISABLED", "FORMAT", or the client's own reason.
function Data.Load()
    if T then return true end
    if Data.problem then return false, Data.problem end
    local g = rawget(_G, DATA_GLOBAL)
    if g == nil then
        local load = (C_AddOns and C_AddOns.LoadAddOn) or rawget(_G, "LoadAddOn")
        if type(load) ~= "function" then
            Data.problem = "MISSING"
            return false, Data.problem
        end
        local ok, _, reason = pcall(load, DATA_ADDON)
        g = rawget(_G, DATA_GLOBAL)
        if g == nil then
            Data.problem = (ok and str(reason)) or "MISSING"
            return false, Data.problem
        end
    end
    if type(g) ~= "table" or g.format ~= FORMAT or type(g.tables) ~= "table" or type(g.tables.Recipes) ~= "table" then
        Data.problem = "FORMAT"
        return false, Data.problem
    end
    T = g.tables
    index()
    return true
end

function Data.Loaded() return T ~= nil end

function Data.HasLine(line) return byLine ~= nil and byLine[line] ~= nil end

-- A category's place in the game's list (TradeSkillCategory.OrderIndex), for one the game
-- hasn't described.
function Data.ShelfOrder(category)
    return T and type(T.ShelfOrder) == "table" and num(T.ShelfOrder[category]) or nil
end

---------------------------------------------------------------------------
-- Names (the game's localized one first, the data's English one after)
---------------------------------------------------------------------------

local function named(kind, id)
    local c = type(T.CorrectionNames) == "table" and T.CorrectionNames[kind]
    local p = type(T.PolestarNames) == "table" and T.PolestarNames[kind]
    return (type(c) == "table" and str(c[id])) or (type(p) == "table" and str(p[id])) or nil
end

local function safe(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end

function Data.RecipeName(recipe)
    local name = str(safe(C_Spell and C_Spell.GetSpellName, recipe)) or str(safe(rawget(_G, "GetSpellInfo"), recipe))
    return name or (type(T.RecipeNames) == "table" and str(T.RecipeNames[recipe])) or ("#" .. recipe)
end

function Data.ItemName(item)
    local name = str(safe(C_Item and C_Item.GetItemNameByID, item)) or str(safe(rawget(_G, "GetItemInfo"), item))
    return name or (type(T.ItemNames) == "table" and str(T.ItemNames[item])) or named("item", item) or ("#" .. item)
end

function Data.ItemIcon(item)
    return safe(C_Item and C_Item.GetItemIconByID, item) or safe(rawget(_G, "GetItemIcon"), item)
end

function Data.RecipeIcon(recipe)
    return safe(C_Spell and C_Spell.GetSpellTexture, recipe)
end

function Data.QuestName(quest)
    local name = str(safe(C_QuestLog and C_QuestLog.GetTitleForQuestID, quest))
    if name then return name end
    safe(C_QuestLog and C_QuestLog.RequestLoadQuestByID, quest)   -- the game's name next time
    local rec = type(T.Quests) == "table" and T.Quests[quest]
    return (type(rec) == "table" and str(rec[1])) or named("quest", quest) or ("#" .. quest)
end

function Data.FactionName(faction)
    local d = safe(C_Reputation and C_Reputation.GetFactionDataByID, faction)
    if type(d) == "table" and str(d.name) then return d.name end
    return str(safe(rawget(_G, "GetFactionInfoByID"), faction)) or named("faction", faction) or ("#" .. faction)
end

-- The player's standing with a faction, 1 (Hated) .. 8 (Exalted), or nil.
function Data.MyStanding(faction)
    local d = safe(C_Reputation and C_Reputation.GetFactionDataByID, faction)
    if type(d) == "table" then return num(d.reaction) end
    local _, _, standing = safe(rawget(_G, "GetFactionInfoByID"), faction)
    return num(standing)
end

function Data.StandingName(n)
    return (n and str(rawget(_G, "FACTION_STANDING_LABEL" .. n))) or tostring(n or "?")
end

function Data.ObjectName(object) return named("object", object) or ("#" .. object) end

function Data.InstanceName(key)
    return named("instance", key) or key
end

function Data.ZoneName(map, fallback)
    if map then
        local info = safe(C_Map and C_Map.GetMapInfo, map)
        if type(info) == "table" and str(info.name) then return info.name end
    end
    return fallback
end

---------------------------------------------------------------------------
-- NPCs and where they stand
---------------------------------------------------------------------------

-- "A" or "H" for the player's faction, nil while it isn't known.
function Data.MyFaction()
    local f = UnitFactionGroup("player")
    if f == "Alliance" then return "A" elseif f == "Horde" then return "H" end
    return nil
end

local function spotsOf(rec, into)
    for i = 3, #rec do
        local p = rec[i]
        if type(p) == "table" then
            into.zone = into.zone or str(p[1])
            local map, x, y = num(p[2]), num(p[3]), num(p[4])
            if map and x and y then
                into.spots[#into.spots + 1] = { map = map, x = x, y = y, zone = str(p[1]) }
            end
        end
    end
end

local ENGLISH = { enUS = true, enGB = true }
local RETRY = 30
local asked = {}

-- The NPC's name in the client's language, once the client has the creature cached.
local function clientNpcName(id)
    if ENGLISH[GetLocale()] then return nil end
    local get = C_TooltipInfo and C_TooltipInfo.GetHyperlink
    if type(get) ~= "function" then return nil end
    local now = type(GetTime) == "function" and GetTime() or 0
    if asked[id] and now - asked[id] < RETRY then return nil end
    asked[id] = now
    local data = safe(get, string.format("unit:Creature-0-0-0-0-%d-0000000000", id))
    local line = type(data) == "table" and type(data.lines) == "table" and data.lines[1]
    return type(line) == "table" and str(line.leftText) or nil
end

-- An NPC: { id, name, faction ("A", "H", or nil for both), zone, spots = { { map, x, y, zone } } }.
function Data.Npc(id)
    if type(id) ~= "number" then return nil end
    local hit = npcCache[id]
    if hit and not hit.localized then
        local name = clientNpcName(id)
        if name then hit.name, hit.localized = name, true end
    end
    if hit ~= nil then return hit or nil end
    local fix = type(T.CorrectionNpcs) == "table" and T.CorrectionNpcs[id]
    local base = type(T.Npcs) == "table" and T.Npcs[id]
    local pole = type(T.PolestarNpcs) == "table" and T.PolestarNpcs[id]
    local rec = (type(fix) == "table" and fix) or (type(base) == "table" and base) or (type(pole) == "table" and pole)
    if not rec then
        npcCache[id] = false
        return nil
    end
    local localName = clientNpcName(id)
    local npc = { id = id, name = localName or str(rec[1]) or ("#" .. id), localized = localName ~= nil or ENGLISH[GetLocale()],
                  faction = (rec[2] == "A" or rec[2] == "H") and rec[2] or nil, spots = {} }
    spotsOf(rec, npc)
    -- A record that names only a zone: Polestar's may have the spot.
    if #npc.spots == 0 and type(pole) == "table" and pole ~= rec then spotsOf(pole, npc) end
    npcCache[id] = npc
    return npc
end

-- Whether the player's faction can deal with an NPC.
function Data.ForMe(npcID)
    local npc = Data.Npc(npcID)
    local mine = Data.MyFaction()
    if not (npc and npc.faction and mine) then return true end
    return npc.faction == mine
end

local function worldOf(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    local ok, cont, pos = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not ok or type(pos) ~= "table" or type(pos.GetXY) ~= "function" then return nil end
    local wx, wy = pos:GetXY()
    if not (num(cont) and num(wx) and num(wy)) then return nil end
    return cont, wx, wy
end

-- Where the player is, in world yards: { map, cont, x, y }, or nil (an instance, no map).
function Data.Here()
    local map = num(safe(C_Map and C_Map.GetBestMapForUnit, "player"))
    if not map then return nil end
    local p = safe(C_Map.GetPlayerMapPosition, map, "player")
    if type(p) ~= "table" or type(p.GetXY) ~= "function" then return nil end
    local x, y = p:GetXY()
    if not (num(x) and num(y)) then return nil end
    local cont, wx, wy = worldOf(map, x * 100, y * 100)
    if not cont then return nil end
    return { map = map, cont = cont, x = wx, y = wy }
end

-- Yards from here to a spot; nil on another continent or when either isn't known.
function Data.Distance(here, spot)
    if not (here and spot) then return nil end
    if spot.cont == nil then
        local cont, wx, wy = worldOf(spot.map, spot.x, spot.y)
        spot.cont, spot.wx, spot.wy = cont or false, wx, wy
    end
    if not spot.cont or spot.cont ~= here.cont then return nil end
    local dx, dy = spot.wx - here.x, spot.wy - here.y
    return math.sqrt(dx * dx + dy * dy)
end

-- An NPC's spot nearest to here (its first when none can be compared), and the yards to it.
function Data.Nearest(npcID, here)
    local npc = Data.Npc(npcID)
    if not npc or #npc.spots == 0 then return nil end
    local best, bestD
    for _, s in ipairs(npc.spots) do
        local d = Data.Distance(here, s)
        if d and (not bestD or d < bestD) then best, bestD = s, d end
    end
    return best or npc.spots[1], bestD
end

---------------------------------------------------------------------------
-- One recipe and its sources
---------------------------------------------------------------------------

-- What a vendor asks for a recipe item: copper, or a count of Merchant's Favor, or a text.
local function costOf(item, npc, fallback)
    local t = type(T.RecipeVendorCosts) == "table" and T.RecipeVendorCosts[item]
    local text = type(t) == "table" and str(t[npc])
    if text then
        local copper = tonumber(string.match(text, "^(%d+) copper$"))
        if copper then return copper end
        local favor = tonumber(string.match(text, "^(%d+) Merchant's Favor$"))
        if favor then return nil, favor end
        return nil, nil, text
    end
    if num(fallback) and fallback > 0 then return fallback end
    return nil
end

local function addItemSources(info, item)
    local fix = type(T.CorrectionSources) == "table" and T.CorrectionSources[item]
    local removed = type(fix) == "table" and type(fix.remove) == "table" and fix.remove or {}
    local function gone(kind, id) return type(removed[kind]) == "table" and removed[kind][id] == true end
    local seenV, seenD, seenQ, seenO, seenN, seenG = {}, {}, {}, {}, {}, {}

    local function vendor(npc, cost)
        if not npc or gone("v", npc) or seenV[npc] then return end
        seenV[npc] = true
        local copper, favor, text = costOf(item, npc, cost)
        local lim = type(T.VendorLimited) == "table" and T.VendorLimited[item]
        info.vendors[#info.vendors + 1] = { npc = npc, copper = copper, favor = favor, text = text,
            limited = type(lim) == "table" and num(lim[npc]) or nil }
    end
    local function drop(npc, chance, instance)
        if not npc or gone("d", npc) then return end
        local d = seenD[npc]
        if d then
            if chance and (not d.chance or chance > d.chance) then d.chance = chance end
            d.instance = d.instance or instance
            return
        end
        d = { npc = npc, chance = chance, instance = instance }
        seenD[npc] = d
        info.drops[#info.drops + 1] = d
    end
    local function quest(q)
        if not q or gone("q", q) or seenQ[q] then return end
        seenQ[q] = true
        info.quests[#info.quests + 1] = { quest = q,
            giver = type(T.QuestGivers) == "table" and num(T.QuestGivers[q]) or nil,
            side = type(T.QuestSides) == "table" and T.QuestSides[q] or nil }
    end
    local function object(id, chance, name)
        local key = id or name
        if not key or (id and gone("o", id)) or seenO[key] then return end
        seenO[key] = true
        info.objects[#info.objects + 1] = { object = id, name = name, chance = chance }
    end
    local function container(id, chance)
        if not id or gone("n", id) or seenN[id] then return end
        seenN[id] = true
        info.containers[#info.containers + 1] = { item = id, chance = chance }
    end
    local function giver(npc)
        if not npc or gone("g", npc) or seenG[npc] then return end
        seenG[npc] = true
        info.givers[#info.givers + 1] = { npc = npc }
    end
    -- One source row in Polestar's form ({ kind, ... }), as Polestar.lua and Corrections.lua write them.
    local function source(s)
        if type(s) ~= "table" then return end
        local k = s[1]
        if k == "v" then vendor(num(s[2]), num(s[3]))
        elseif k == "d" then drop(num(s[2]), num(s[3]), str(s[4]))
        elseif k == "o" then object(num(s[2]), num(s[3]))
        elseif k == "q" then quest(num(s[2]))
        elseif k == "g" then giver(num(s[2]))
        elseif k == "n" then container(num(s[2]), num(s[3]))
        elseif k == "w" then info.world = { min = num(s[2]), max = num(s[3]) }
        elseif k == "r" then
            info.rep = info.rep or { faction = num(s[2]), standing = num(s[3]) }
            vendor(num(s[4]))
        end
    end

    local function list(tbl) return type(tbl) == "table" and type(tbl[item]) == "table" and tbl[item] or {} end
    for _, npc in ipairs(list(T.Sellers)) do vendor(num(npc)) end
    for _, d in ipairs(list(T.Drops)) do
        if type(d) == "table" then drop(num(d[1]), num(d[2])) end
    end
    for _, q in ipairs(list(T.QuestRewards)) do quest(num(q)) end
    for _, o in ipairs(list(T.OtherDrops)) do
        if type(o) == "table" then object(nil, num(o.chance), str(o.name)) end
    end
    for _, s in ipairs(list(T.PolestarSources)) do source(s) end
    if type(fix) == "table" and type(fix.add) == "table" then
        for _, s in ipairs(fix.add) do source(s) end
    end

    local rep = type(T.PolestarRep) == "table" and T.PolestarRep[item]
    if type(rep) == "table" and num(rep[1]) then info.rep = { faction = num(rep[1]), standing = num(rep[2]) } end
    info.bop = type(T.RecipeItemBinding) == "table" and T.RecipeItemBinding[item] == "onPickup" or false
    table.sort(info.drops, function(a, b) return (a.chance or 0) > (b.chance or 0) end)
end

-- Everything known about one recipe (built once, then kept):
-- { id, line, learn, orange, yellow, green, gray, product, mats, category, item, level, variant, auto, spec,
--   trainers = { { npc, fee, skill } }, vendors = { { npc, copper, favor, text, limited } },
--   drops = { { npc, chance, instance } }, quests = { { quest, giver, side } },
--   objects = { { object, name, chance } }, containers = { { item, chance } }, givers = { { npc } },
--   world = { min, max }, rep = { faction, standing }, bop }
function Data.Info(recipe)
    local hit = infoCache[recipe]
    if hit ~= nil then return hit or nil end
    local row = T.Recipes[recipe]
    if type(row) ~= "table" then
        infoCache[recipe] = false
        return nil
    end
    local ranges = type(row[2]) == "table" and row[2] or {}
    local meta = type(T.RecipeMeta) == "table" and type(T.RecipeMeta[recipe]) == "table" and T.RecipeMeta[recipe] or {}
    local info = {
        id = recipe, line = num(row[1]),
        orange = num(ranges[1]) or 1, yellow = num(ranges[2]), green = num(ranges[3]), gray = num(ranges[4]),
        product = type(row[4]) == "table" and num(row[4][1]) or nil,
        mats = type(row[3]) == "table" and row[3] or nil,   -- { item, count, item, count, ... }
        -- The game's category (TradeSkillCategory): where the profession window lists it.
        category = (type(T.ShelfSpellCats) == "table" and num(T.ShelfSpellCats[recipe])) or num(row[6]),
        item = num(row[5]) or (type(T.PolestarTeach) == "table" and num(T.PolestarTeach[recipe])) or nil,
        level = num(meta.minCharacterLevel) or num(meta.levelRequired),
        variant = (meta.variantFaction == "A" or meta.variantFaction == "H") and meta.variantFaction or nil,
        auto = type(T.AutomaticRecipes) == "table" and T.AutomaticRecipes[recipe] == true or false,
        -- The data knows no way to learn it, and asks that it not be listed as missing.
        knownOnly = meta.knownOnly == true,
        trainers = {}, vendors = {}, drops = {}, quests = {}, objects = {}, containers = {}, givers = {},
    }
    local client = type(T.ClientRanges) == "table" and T.ClientRanges[recipe]
    if type(client) == "table" then
        info.yellow = num(client[1]) or info.yellow
        info.gray = num(client[2]) or info.gray
    end

    -- Trainers, and the skill they teach it at.
    local learn
    local rows = type(T.Trainers) == "table" and T.Trainers[recipe]
    if type(rows) == "table" then
        for _, t in ipairs(rows) do
            local npc = type(t) == "table" and num(t[1])
            if npc then
                local skill = num(t[3])
                info.trainers[#info.trainers + 1] = { npc = npc, fee = num(t[2]), skill = skill }
                if skill and skill > 0 and (not learn or skill < learn) then learn = skill end
            end
        end
    end
    info.learn = learn or info.orange

    -- A recipe whose every trainer teaches only one specialization's recipes needs that specialization.
    local spec
    for i, t in ipairs(info.trainers) do
        local s = specOfNpc[t.npc]
        if not s or (i > 1 and s ~= spec) then
            spec = nil
            break
        end
        spec = s
    end
    info.spec = spec

    -- Quests that teach the recipe itself.
    local taught = type(T.AutomaticQuests) == "table" and T.AutomaticQuests[recipe]
    if type(taught) == "table" then
        for _, q in ipairs(taught) do
            if num(q) then
                info.quests[#info.quests + 1] = { quest = q,
                    giver = type(T.QuestGivers) == "table" and num(T.QuestGivers[q]) or nil,
                    side = type(T.QuestSides) == "table" and T.QuestSides[q] or nil }
            end
        end
    end

    if info.item then addItemSources(info, info.item) end
    infoCache[recipe] = info
    return info
end

-- How the player can get a recipe, by kind: "mine" (an NPC of their faction or of both),
-- "other" (only the other faction's), or nil (no such source). Kinds: trainer, vendor, quest, drop.
function Data.Reach(info)
    if info.reach then return info.reach end
    local function npcs(list)
        if #list == 0 then return nil end
        for _, e in ipairs(list) do
            if Data.ForMe(e.npc) then return "mine" end
        end
        return "other"
    end
    local r = {}
    r.trainer = npcs(info.trainers)
    local v, g = npcs(info.vendors), npcs(info.givers)
    r.vendor = (v == "mine" or g == "mine") and "mine" or v or g
    if #info.quests > 0 then
        local mine = Data.MyFaction()
        r.quest = "other"
        for _, q in ipairs(info.quests) do
            local sideOk = not q.side or not mine or q.side == mine
            if sideOk and (not q.giver or Data.ForMe(q.giver)) then
                r.quest = "mine"
                break
            end
        end
    end
    if #info.drops > 0 or info.world or #info.objects > 0 or #info.containers > 0 then r.drop = "mine" end
    info.reach = r
    return r
end

local KINDS = { "trainer", "vendor", "quest", "drop" }

-- Whether only the other faction's trainers, vendors and quests give the recipe: the player can't
-- learn it. A recipe with no known source at all isn't one.
function Data.OtherOnly(info)
    local r = Data.Reach(info)
    local other = false
    for _, kind in ipairs(KINDS) do
        if r[kind] == "mine" then return false end
        if r[kind] == "other" then other = true end
    end
    return other
end

---------------------------------------------------------------------------
-- The open profession
---------------------------------------------------------------------------

local function ts(name, ...)
    local api = rawget(_G, "C_TradeSkillUI")
    local fn = type(api) == "table" and api[name]
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
    return nil
end

-- The open profession: { line, name, skill, max, viewing, changing }, nil while none is open.
-- viewing: someone else's recipes (a link, a guild member's, an NPC's).
local LINE_FIELDS = { "professionID", "parentProfessionID", "skillLineID" }

-- The skill line the data files the open profession's recipes under: one of the ids the game
-- gives that the data has recipes for, else the one whose name the game shows the same.
local function lineOf(p, c)
    local first
    for _, info in ipairs({ p, c }) do
        if type(info) == "table" then
            for _, field in ipairs(LINE_FIELDS) do
                local id = num(info[field])
                if id and id > 0 then
                    first = first or id
                    if byLine and byLine[id] then return id end
                end
            end
        end
    end
    local name = type(p) == "table" and str(p.professionName)
    if byLine and name then
        for line in pairs(byLine) do
            if ts("GetTradeSkillDisplayName", line) == name then return line end
        end
    end
    return first
end

function Data.Profession()
    local p = ts("GetBaseProfessionInfo")
    if type(p) ~= "table" then return nil end
    local c = ts("GetChildProfessionInfo")
    local line = lineOf(p, c)
    if not line then return nil end
    local shown = (type(c) == "table" and (num(c.professionID) or 0) ~= 0) and c or p
    return {
        line = line,
        name = str(p.professionName) or str(shown.professionName) or "",
        skill = num(shown.skillLevel) or 0,
        max = num(shown.maxSkillLevel) or 0,
        viewing = ts("IsTradeSkillLinked") == true or ts("IsTradeSkillGuild") == true or ts("IsNPCCrafting") == true,
        changing = ts("IsDataSourceChanging") == true,
    }
end

local function playerKnows(recipe)
    local fn = rawget(_G, "IsPlayerSpell")
    if type(fn) ~= "function" then return false end
    local ok, known = pcall(fn, recipe)
    return ok and known == true
end

-- The recipes of the open profession the player knows: set, count.
function Data.Known()
    local known, n = {}, 0
    local ids = ts("GetAllRecipeIDs")
    if type(ids) == "table" then
        for _, id in ipairs(ids) do
            local r = num(id) and ts("GetRecipeInfo", id)
            if type(r) == "table" and r.learned == true then
                known[id] = true
                n = n + 1
            end
        end
    end
    return known, n
end

-- The recipes of a profession the player hasn't learned: a list of Data.Info tables, and how many
-- the game says they know (0 while the list is still loading).
function Data.Missing(prof)
    local list = {}
    local ids = byLine and byLine[prof.line]
    local known, n = Data.Known()
    if not ids then return list, n end
    local mine = Data.MyFaction()
    for _, recipe in ipairs(ids) do
        if not known[recipe] and not playerKnows(recipe) then
            local info = Data.Info(recipe)
            -- Never missing: learned with the profession, the other faction's copy of a recipe, one
            -- the data knows no way to learn, or one only the other faction's NPCs give. One the
            -- data names no source for is.
            if info and not info.auto and not (info.variant and mine and info.variant ~= mine)
                and not info.knownOnly and not Data.OtherOnly(info) then
                list[#list + 1] = info
            end
        end
    end
    return list, n
end
