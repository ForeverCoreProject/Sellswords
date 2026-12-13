----------------------------------------------------------------------
-- Sellswords - where to hire bots on a WoW Forever realm (ForeverCore's hired bots, Playerbot.Hire.*).
--
-- The brokers (Data.lua, generated) stand beside the innkeepers: Sellsword Captains in 31 towns, Veteran
-- Recruiters in the six capitals, Black Market Brokers in Gadgetzan, Booty Bay and Ratchet. Talk to one to hire.
-- This file: which brokers are yours, the nearest one, waypoints, and the /sellswords command. Map.lua: the pins.
----------------------------------------------------------------------
local S = Sellswords
S.DEFAULTS = { allFactions = false, pins = true }

S.GRADES = {
    [0] = { label = "Sellsword Captain",   hires = "Sellswords at your level, any level.",
            icon = "Interface\\Icons\\INV_Sword_04" },
    [1] = { label = "Veteran Recruiter",   hires = "Sellswords, and Veterans in raid gear at the level cap.",
            icon = "Interface\\Icons\\INV_Shield_06" },
    [2] = { label = "Black Market Broker", hires = "Legends in best-in-slot gear, at the level cap.",
            icon = "Interface\\Icons\\INV_Misc_Coin_02" },
}
local SIDES = { Alliance = "A", Horde = "H" }

function S:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffd4af37Sellswords|r: " .. msg)
end

-- The brokers this character can hire from: their faction's and the goblins' (or every one, with "all").
function S:Mine()
    local side = SIDES[UnitFactionGroup("player") or ""]
    local all = SellswordsDB and SellswordsDB.allFactions
    local out = {}
    for _, b in ipairs(self.Data) do
        if all or b.side == "N" or b.side == side then out[#out + 1] = b end
    end
    return out
end

-- The continent map the player is on, and where on it: walks up from the best map for the player.
function S:PlayerContinent()
    local id = C_Map.GetBestMapForUnit("player")
    while id do
        local info = C_Map.GetMapInfo(id)
        if not info then return nil end
        if info.mapType == 2 then
            local pos = C_Map.GetPlayerMapPosition(id, "player")
            if pos then
                local x, y = pos:GetXY()
                return id, x, y
            end
            return nil
        end
        id = info.parentMapID ~= 0 and info.parentMapID or nil
    end
end

-- The nearest of `list` (default: yours) on the player's continent, and its distance in continent-map units.
-- A continent map is about half again as wide as it is tall in yards, hence the 1.5 on x.
function S:Nearest(list)
    local cont, px, py = self:PlayerContinent()
    if not cont then return nil end
    local best, bestD
    for _, b in ipairs(list or self:Mine()) do
        local p = b.pins[cont]
        if p then
            local dx, dy = (p[1] - px) * 1.5, p[2] - py
            local d = dx * dx + dy * dy
            if not bestD or d < bestD then best, bestD = b, d end
        end
    end
    return best, bestD and math.sqrt(bestD)
end

local function where(b)
    local p = b.pins[b.home]
    return string.format("%s, %s (%.1f, %.1f)", b.town, b.zone, p[1] * 100, p[2] * 100)
end
S.Where = where

-- Points the player at a broker: TomTom's arrow if it is installed, else the game's own waypoint, else the coordinates.
function S:Waypoint(b)
    local p = b.pins[b.home]
    local title = b.name .. " (" .. b.title .. ")"
    if TomTom and TomTom.AddWaypoint then
        TomTom:AddWaypoint(b.home, p[1], p[2], { title = title, from = "Sellswords" })
        return "tomtom"
    end
    if C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates
        and (not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(b.home)) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(b.home, p[1], p[2]))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
        return "game"
    end
    return nil
end

function S:Guide(b)
    local how = self:Waypoint(b)
    self:Print(string.format("%s, %s: %s %s", b.name, b.title, where(b),
        how and "|cff9fd4ff(waypoint set)|r" or ""))
    self:Print(self.GRADES[b.grade].hires .. " Talk to them to hire.")
end

local HELP = {
    "/sellswords - the nearest broker you can hire from, with a waypoint",
    "/sellswords list - every broker you can hire from",
    "/sellswords <town> - a waypoint to that town's broker",
    "/sellswords all - show every faction's brokers too (on/off)",
    "/sellswords pins - world map pins (on/off)",
}

function S:Command(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if msg == "" then
        local b = self:Nearest()
        if b then self:Guide(b) else self:Print("No broker on this continent. /sellswords list shows them all.") end
    elseif msg == "help" then
        for _, line in ipairs(HELP) do self:Print(line) end
    elseif msg == "list" then
        for _, b in ipairs(self:Mine()) do
            self:Print(string.format("%s - %s, %s", where(b), b.name, self.GRADES[b.grade].label))
        end
    elseif msg == "all" or msg == "pins" then
        local key = msg == "all" and "allFactions" or "pins"
        SellswordsDB[key] = not SellswordsDB[key]
        self:Print((msg == "all" and "Every faction's brokers: " or "Map pins: ") .. (SellswordsDB[key] and "on" or "off"))
        if self.Map then self.Map:Refresh() end
    else
        for _, b in ipairs(self.Data) do
            if b.town:lower():find(msg, 1, true) or b.zone:lower():find(msg, 1, true) then return self:Guide(b) end
        end
        self:Print("No broker in \"" .. msg .. "\". /sellswords help")
    end
end

SLASH_SELLSWORDS1, SLASH_SELLSWORDS2 = "/sellswords", "/brokers"
SlashCmdList.SELLSWORDS = function(msg) S:Command(msg) end

local boot = CreateFrame("Frame")
boot:RegisterEvent("ADDON_LOADED")
boot:SetScript("OnEvent", function(_, _, name)
    if name ~= "Sellswords" then return end
    SellswordsDB = SellswordsDB or {}
    for k, v in pairs(S.DEFAULTS) do
        if SellswordsDB[k] == nil then SellswordsDB[k] = v end
    end
    if S.Map then S.Map:Init() end
end)
