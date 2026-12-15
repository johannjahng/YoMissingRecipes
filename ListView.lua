-- The missing recipes as a list of their own: a title, the fold arrow, the profession's skill,
-- a search box, the source filter, "Learnable now", and the recipes under "Learnable now" and
-- "Needs more skill". opts.compact keeps only the filters and the list, for a place in another
-- window; opts.searchText reads that window's search box in place of ours.

local _, ns = ...
local L = ns.L
local Data = ns.Data
local Rows = ns.Rows

local ListView = {}
ns.ListView = ListView

local PAD = 10
local ROW_H = 34
local HEAD_H = 22
local TRIES = 6

local function text(parent, font, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetJustifyH(justify or "LEFT")
    return fs
end

local function ink(fs, c)
    if fs and c then fs:SetTextColor(c[1], c[2], c[3]) end
end

local function make(kind, parent, template)
    local ok, f = pcall(CreateFrame, kind, nil, parent, template)
    if ok and f then return f end
    return nil
end

function ListView.New(parent, opts)
    opts = opts or {}
    local v = {}
    local rows, heads = {}, {}
    local state = { search = "", tries = 0 }
    local soonTimer
    local content = CreateFrame("Frame", nil, parent)
    v.frame = content

    local fold = CreateFrame("Button", nil, content)
    fold:SetSize(24, 24)
    fold:SetPoint("TOPRIGHT", content, "TOPRIGHT", -PAD + 4, -PAD + 4)
    fold:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
    fold:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down")
    fold:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    fold:SetScript("OnClick", function() if opts.onFold then opts.onFold() end end)
    fold:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Fold"])
        GameTooltip:Show()
    end)
    fold:SetScript("OnLeave", function() GameTooltip:Hide() end)
    fold:SetShown(opts.onFold ~= nil)

    local count = text(content, "GameFontHighlightSmall", "RIGHT")
    count:SetPoint("RIGHT", fold, "LEFT", -4, 0)

    local title = text(content, "GameFontNormal")
    title:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, -PAD)
    title:SetPoint("RIGHT", count, "LEFT", -6, 0)
    title:SetWordWrap(false)
    title:SetText(L["Missing Recipes"])

    local sub = text(content, "GameFontDisableSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetPoint("RIGHT", content, "RIGHT", -PAD, 0)
    sub:SetWordWrap(false)

    local search = make("EditBox", content, "SearchBoxTemplate") or make("EditBox", content, "InputBoxTemplate")
    search:SetHeight(20)
    search:SetAutoFocus(false)
    search:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 6, -8)
    search:SetPoint("RIGHT", content, "RIGHT", -PAD, 0)
    if search.Instructions then search.Instructions:SetText(L["Search recipes, items, NPCs"]) end
    search:HookScript("OnTextChanged", function(self)
        state.search = self:GetText() or ""
        state.toTop = true
        v.Render()
    end)

    local source = make("DropdownButton", content, "WowStyle1DropdownTemplate")
    if source and source.SetupMenu then
        source:SetupMenu(function(_, root)
            local labels = Rows.SourceLabels()
            for _, key in ipairs(Rows.SOURCES) do
                root:CreateRadio(labels[key], function() return (ns.Setting("source") or "all") == key end,
                    function() ns.Set("source", key) end)
            end
        end)
    else
        source = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
        source:SetScript("OnClick", function()
            local list, at = Rows.SOURCES, 1
            for i, key in ipairs(list) do
                if key == (ns.Setting("source") or "all") then at = i end
            end
            ns.Set("source", list[at % #list + 1])
        end)
    end
    source:SetSize(150, 24)
    if opts.compact then
        for _, f in ipairs({ fold, count, title, sub, search }) do f:Hide() end
        source:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, -6)
    elseif opts.searchText then
        search:Hide()
        source:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -8)
    else
        source:SetPoint("TOPLEFT", search, "BOTTOMLEFT", -6, -8)
    end

    local now = CreateFrame("CheckButton", nil, content, "UICheckButtonTemplate")
    now:SetSize(24, 24)
    now:SetPoint("LEFT", source, "RIGHT", 8, 0)
    now:SetScript("OnClick", function(self) ns.Set("learnableOnly", self:GetChecked() == true) end)
    now:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Learnable now"])
        GameTooltip:AddLine(L["Only recipes your skill is high enough to learn."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    now:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local nowLabel = text(content, "GameFontHighlightSmall")
    nowLabel:SetPoint("LEFT", now, "RIGHT", 0, 1)
    nowLabel:SetPoint("RIGHT", content, "RIGHT", -PAD, 0)
    nowLabel:SetWordWrap(false)
    nowLabel:SetText(L["Learnable now"])

    local sf = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", source, "BOTTOMLEFT", 0, -8)
    sf:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -PAD - 22, PAD)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(200, 1)
    sf:SetScrollChild(child)
    sf:SetScript("OnSizeChanged", function(_, w)
        if w and w > 0 then child:SetWidth(w) end
    end)

    local empty = text(content, "GameFontDisable", "CENTER")
    empty:SetPoint("TOPLEFT", sf, "TOPLEFT", 8, -24)
    empty:SetPoint("TOPRIGHT", sf, "TOPRIGHT", -8, -24)
    empty:SetWordWrap(true)

    content:SetScript("OnShow", function() v.Soon(0) end)

    local function makeRow()
        local r = CreateFrame("Button", nil, child)
        r:SetHeight(ROW_H)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local light = r:CreateTexture(nil, "HIGHLIGHT")
        light:SetAllPoints(r)
        light:SetColorTexture(1, 1, 1, 0.08)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(26, 26)
        r.icon:SetPoint("LEFT", r, "LEFT", 2, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.skill = text(r, "GameFontHighlightSmall", "RIGHT")
        r.skill:SetPoint("TOPRIGHT", r, "TOPRIGHT", -4, -4)
        r.name = text(r, "GameFontHighlight")
        r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, 1)
        r.name:SetPoint("RIGHT", r.skill, "LEFT", -6, 0)
        r.name:SetWordWrap(false)
        r.sub = text(r, "GameFontHighlightSmall")
        r.sub:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 8, -1)
        r.sub:SetPoint("RIGHT", r, "RIGHT", -4, 0)
        r.sub:SetWordWrap(false)
        r:SetScript("OnEnter", function(self) Rows.Tip(self, self.info, state.prof) end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r:SetScript("OnClick", function(self, button) Rows.Click(self, self.info, button) end)
        return r
    end

    local function makeHead()
        local h = CreateFrame("Frame", nil, child)
        h:SetHeight(HEAD_H)
        h.text = text(h, "GameFontNormalSmall")
        h.text:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 2, 4)
        h.rule = h:CreateTexture(nil, "ARTWORK")
        h.rule:SetColorTexture(1, 1, 1, 0.12)
        h.rule:SetHeight(1)
        h.rule:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 1)
        h.rule:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 1)
        return h
    end

    local function fillRow(r, info, prof)
        local C = Rows.Colors()
        r.info = info
        r.icon:SetTexture(Rows.Icon(info))
        r.name:SetText(info.sortName or Data.RecipeName(info.id))
        ink(r.name, Rows.NameColor(info, prof.skill))
        r.skill:SetText(info.learn > 0 and tostring(info.learn) or "")
        ink(r.skill, info.learn > prof.skill and C.BAD or C.LABEL)
        local line, color = Rows.Summary(info)
        r.sub:SetText(line)
        ink(r.sub, color)
    end

    local function setCount(s)
        count:SetText(s or "")
        if v.countFS then v.countFS:SetText(s and s:match("^(%d+)") or "") end
    end

    local function showOnly(s)
        for _, r in ipairs(rows) do
            r:Hide()
            r.info = nil
        end
        for _, h in ipairs(heads) do h:Hide() end
        child:SetHeight(1)
        empty:SetText(s or "")
        empty:SetShown(s ~= nil and s ~= "")
    end

    local function subLine(prof)
        sub:SetText(prof and string.format("%s  %d / %d", prof.name, prof.skill, prof.max) or "")
    end

    local function paintFilters()
        local src = ns.Setting("source") or "all"
        if not source.SetupMenu then
            source:SetText(Rows.SourceLabels()[src] or src)
        elseif type(source.GenerateMenu) == "function" then
            pcall(source.GenerateMenu, source)
        end
        now:SetChecked(ns.Setting("learnableOnly") == true)
    end

    function v.Message(s, prof)
        state.items = nil
        subLine(prof)
        paintFilters()
        setCount(nil)
        showOnly(s)
    end

    local function layout(entries, prof)
        local w = sf:GetWidth()
        if w and w > 0 then child:SetWidth(w) end
        local y, nr, nh = 0, 0, 0
        for _, e in ipairs(entries) do
            local f
            if e.head then
                nh = nh + 1
                f = heads[nh] or makeHead()
                heads[nh] = f
                f.text:SetText(e.head)
            else
                nr = nr + 1
                f = rows[nr] or makeRow()
                rows[nr] = f
                fillRow(f, e.info, prof)
            end
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
            f:SetPoint("RIGHT", child, "RIGHT", 0, 0)
            f:Show()
            y = y + f:GetHeight()
        end
        for i = nr + 1, #rows do
            rows[i]:Hide()
            rows[i].info = nil
        end
        for i = nh + 1, #heads do heads[i]:Hide() end
        child:SetHeight(math.max(y, 1))
        if state.toTop then
            sf:SetVerticalScroll(0)
            state.toTop = nil
        else
            local most = math.max(0, y - (sf:GetHeight() or 0))
            if sf:GetVerticalScroll() > most then sf:SetVerticalScroll(most) end
        end
    end

    function v.Render()
        if not state.items then return end
        local prof = state.prof
        subLine(prof)
        paintFilters()
        local q = opts.searchText and opts.searchText() or state.search
        local nowList, later = Rows.Pick({ prof = prof, items = state.items }, q)

        local entries = {}
        if #nowList > 0 then
            entries[#entries + 1] = { head = string.format(L["Learnable now (%d)"], #nowList) }
            for _, info in ipairs(nowList) do entries[#entries + 1] = { info = info } end
        end
        if #later > 0 then
            entries[#entries + 1] = { head = string.format(L["Needs more skill (%d)"], #later) }
            for _, info in ipairs(later) do entries[#entries + 1] = { info = info } end
        end

        local shown, total = #nowList + #later, #state.items
        setCount(shown == total and string.format(L["%d missing"], total) or string.format(L["%d / %d missing"], shown, total))

        if #entries == 0 then
            showOnly(total == 0 and L["You know every recipe of this profession."] or L["No recipe matches."])
            return
        end
        empty:Hide()
        layout(entries, prof)
    end

    function v.Refresh()
        if not content:IsVisible() and not (v.countFS and v.countFS:IsVisible()) then return end
        local read, why, prof, again = Rows.Read()
        if not read then
            if again and state.tries < TRIES then
                state.tries = state.tries + 1
                v.Soon(0.5)
            end
            return v.Message(why, prof)
        end
        state.tries = 0
        state.prof, state.items = read.prof, read.items
        v.Render()
    end

    function v.Soon(delay)
        if soonTimer then return end
        soonTimer = C_Timer.NewTimer(delay or 0.2, function()
            soonTimer = nil
            v.Refresh()
        end)
    end

    function v.ToTop() state.toTop = true end
    function v.SetCount(fs) v.countFS = fs end
    function v.Shown() return content:IsVisible() or (v.countFS ~= nil and v.countFS:IsVisible()) end

    return v
end
