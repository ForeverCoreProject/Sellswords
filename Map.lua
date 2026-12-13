----------------------------------------------------------------------
-- Sellswords - the world map pins.
--
-- Pins are plain buttons on the world map's canvas (WorldMapFrame.ScrollContainer.Child), placed at the broker's
-- position on whatever map is open: its zone, a capital's outer zone, or the continent (Data.lua has each).
-- A light poll while the map is open notices a map change or a resize, so no Blizzard method has to be hooked.
----------------------------------------------------------------------
local S = Sellswords
local Map = { pins = {}, size = 18 }
S.Map = Map

local function canvas()
    return WorldMapFrame and WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.Child
end

local function enter(pin)
    local b = pin.broker
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    GameTooltip:AddLine(b.name, 1, 0.82, 0)
    GameTooltip:AddLine(b.title, 1, 1, 1)
    GameTooltip:AddLine(S.Where(b), 0.8, 0.8, 0.8)
    GameTooltip:AddLine(S.GRADES[b.grade].hires, 0.62, 0.83, 1, true)
    GameTooltip:AddLine("Click: set a waypoint", 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

function Map:Pin(i)
    local pin = self.pins[i]
    if pin then return pin end
    pin = CreateFrame("Button", nil, canvas())
    pin:SetFrameStrata("HIGH")
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetAllPoints()
    pin:SetScript("OnEnter", enter)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pin:SetScript("OnClick", function(p) S:Guide(p.broker) end)
    self.pins[i] = pin
    return pin
end

-- Lays the pins out for the open map; returns how many are shown.
function Map:Refresh()
    local child = canvas()
    if not child then return 0 end
    local mapID = WorldMapFrame:GetMapID()
    local w, h = child:GetWidth(), child:GetHeight()
    local scale = WorldMapFrame.ScrollContainer.GetCanvasScale and WorldMapFrame.ScrollContainer:GetCanvasScale() or 1
    local n = 0
    if SellswordsDB.pins and mapID then
        for _, b in ipairs(S:Mine()) do
            local p = b.pins[mapID]
            if p then
                n = n + 1
                local pin = self:Pin(n)
                pin.broker = b
                pin.icon:SetTexture(S.GRADES[b.grade].icon)
                pin:SetSize(self.size, self.size)
                pin:SetScale(1 / scale)
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", child, "TOPLEFT", p[1] * w * scale, -p[2] * h * scale)
                pin:Show()
            end
        end
    end
    for i = n + 1, #self.pins do self.pins[i]:Hide() end
    self.shown, self.key = n, nil
    return n
end

function Map:Init()
    if self.ready or not canvas() then return end
    self.ready = true
    local watch = CreateFrame("Frame", nil, WorldMapFrame)
    local elapsed = 0
    watch:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 0.2 then return end
        elapsed = 0
        local child = canvas()
        local key = tostring(WorldMapFrame:GetMapID()) .. ":" .. child:GetWidth() .. ":"
            .. (WorldMapFrame.ScrollContainer.GetCanvasScale and WorldMapFrame.ScrollContainer:GetCanvasScale() or 1)
        if key ~= Map.key then
            Map:Refresh()
            Map.key = key
        end
    end)
    WorldMapFrame:HookScript("OnShow", function() Map:Refresh() end)
end

-- The world map can load after this addon (Blizzard_WorldMap on demand).
local late = CreateFrame("Frame")
late:RegisterEvent("ADDON_LOADED")
late:RegisterEvent("PLAYER_LOGIN")
late:SetScript("OnEvent", function()
    if SellswordsDB then Map:Init() end
end)
