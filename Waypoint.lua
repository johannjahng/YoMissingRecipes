-- A map pin on a source: the game's own (the world map, the minimap and the arrow on screen),
-- and TomTom's too when it's installed.

local _, ns = ...
local L = ns.L

local Pin = {}
ns.Pin = Pin

local function gamePin(map, x, y)
    if not (C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then return false end
    if C_Map.CanSetUserWaypointOnMap then
        local ok, can = pcall(C_Map.CanSetUserWaypointOnMap, map)
        if not (ok and can) then return false end
    end
    local ok = pcall(function()
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        end
    end)
    return ok
end

local function tomtomPin(name, map, x, y)
    local tom = rawget(_G, "TomTom")
    if type(tom) ~= "table" or type(tom.AddWaypoint) ~= "function" then return false end
    local ok = pcall(tom.AddWaypoint, tom, map, x, y, { title = name, persistent = false, minimap = true, world = true })
    return ok
end

-- Pins a spot ({ map, x, y, zone }, x and y in percent) and says so in chat.
function Pin.To(name, spot)
    if type(spot) ~= "table" or not spot.map then
        ns.Say(L["No place is known for this source."])
        return false
    end
    local x, y = spot.x / 100, spot.y / 100
    local pinned = gamePin(spot.map, x, y)
    pinned = tomtomPin(name, spot.map, x, y) or pinned
    local zone = ns.Data.ZoneName(spot.map, spot.zone) or "?"
    if pinned then
        ns.Say(string.format(L["Map pin: %s, %s %.1f, %.1f"], name, zone, spot.x, spot.y))
    else
        ns.Say(string.format(L["%s is at %s %.1f, %.1f (this map takes no pin)."], name, zone, spot.x, spot.y))
    end
    return pinned
end
