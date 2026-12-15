-- The side pane on the profession window's right edge: only for when the game's recipe list
-- can't take the missing recipes (List.Install failed, as after a client update).

local _, ns = ...
local L = ns.L

local Pane = {}
ns.Pane = Pane

local WIDTH = 320
local FOLD_W = 28
local GAP = 2

local shell, view, strip
local attached = false
local hooked = {}

local BACKDROP = {
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local function stacked(s)
    local loc = GetLocale()
    if loc ~= "zhTW" and loc ~= "zhCN" and loc ~= "koKR" then return "" end
    local chars = {}
    for ch in string.gmatch(s, "[%z\1-\127\194-\244][\128-\191]*") do chars[#chars + 1] = ch end
    return table.concat(chars, "\n")
end

local function build(win)
    shell = CreateFrame("Frame", "YoMissingRecipesPane", win, "BackdropTemplate")
    shell:EnableMouse(true)
    if shell.SetBackdrop then shell:SetBackdrop(BACKDROP) end

    view = ns.ListView.New(shell, { onFold = function() ns.Set("collapsed", true) end })
    view.frame:SetAllPoints(shell)

    strip = CreateFrame("Button", nil, shell)
    strip:SetAllPoints(shell)
    strip:SetScript("OnShow", function() view.Soon(0) end)
    local light = strip:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints(strip)
    light:SetColorTexture(1, 1, 1, 0.06)
    local arrow = strip:CreateTexture(nil, "ARTWORK")
    arrow:SetSize(20, 20)
    arrow:SetPoint("TOP", strip, "TOP", 0, -8)
    arrow:SetTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    strip.count = strip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    strip.count:SetPoint("TOP", arrow, "BOTTOM", 0, -6)
    strip.label = strip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    strip.label:SetPoint("TOP", strip.count, "BOTTOM", 0, -8)
    strip.label:SetText(stacked(L["Missing Recipes"]))
    strip:SetScript("OnClick", function() ns.Set("collapsed", false) end)
    strip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Missing Recipes"])
        GameTooltip:AddLine(L["Click to unfold."], 1, 1, 1)
        GameTooltip:Show()
    end)
    strip:SetScript("OnLeave", function() GameTooltip:Hide() end)
    view.SetCount(strip.count)
end

-- After another addon's pane on the same edge (Glowey's Recipes'), when that one shows.
local function dock()
    local win = shell:GetParent()
    local anchor = win
    local other = rawget(_G, "DaylightRecipesPane")
    if type(other) == "table" and other ~= shell and type(other.GetParent) == "function" and other:GetParent() == win
        and other:IsShown() and (other:GetWidth() or 0) > 4 then
        anchor = other
    end
    shell:ClearAllPoints()
    shell:SetPoint("TOPLEFT", anchor, "TOPRIGHT", GAP, 0)
    shell:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", GAP, 0)
    shell:SetWidth(ns.Setting("collapsed") == true and FOLD_W or WIDTH)
    if type(other) == "table" and not hooked[other] and type(other.HookScript) == "function" then
        hooked[other] = true
        for _, script in ipairs({ "OnShow", "OnHide", "OnSizeChanged" }) do
            other:HookScript(script, function() if attached then dock() end end)
        end
    end
end

function Pane.Apply()
    if not shell then return end
    local on = attached and ns.Setting("enabled") ~= false
    shell:SetShown(on)
    if not on then return end
    dock()
    local folded = ns.Setting("collapsed") == true
    view.frame:SetShown(not folded)
    strip:SetShown(folded)
    view.Soon(0)
end

function Pane.AttachTo(win)
    if not shell then build(win) elseif shell:GetParent() ~= win then shell:SetParent(win) end
    attached = true
    Pane.Apply()
end

function Pane.Detach()
    attached = false
    if shell then shell:Hide() end
end

function Pane.GameWindow()
    for _, name in ipairs({ "ProfessionsFrame", "TradeSkillFrame" }) do
        local f = rawget(_G, name)
        if type(f) == "table" and type(f.IsShown) == "function" and f:IsShown() then return f end
    end
end

function Pane.Active() return attached end

function Pane.ToTop() if view then view.ToTop() end end

function Pane.Changed()
    if view and attached and view.Shown() then view.Soon(0.3) end
end
