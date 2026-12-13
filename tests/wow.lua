-- A stubbed WoW client, just enough for Sellswords. Unknown capitalized frame methods are no-ops, so the tests
-- catch Sellswords' own mistakes, not misuse of the real widget API.
local W = { chat = {}, scripts = {}, frames = {}, waypoints = {} }

local Frame = {}
Frame.__index = function(t, k)
    if Frame[k] then return Frame[k] end
    if type(k) == "string" and k:match("^%u") then return function() end end
end
function Frame:SetScript(what, fn) self.scripts = self.scripts or {}; self.scripts[what] = fn end
function Frame:HookScript(what, fn) self.hooks = self.hooks or {}; self.hooks[what] = fn end
function Frame:RegisterEvent(e) W.frames[#W.frames + 1] = self; self.events = self.events or {}; self.events[e] = true end
function Frame:SetPoint(...) self.point = { ... } end
function Frame:ClearAllPoints() self.point = nil end
function Frame:Show() self.shown = true end
function Frame:Hide() self.shown = false end
function Frame:IsShown() return self.shown end
function Frame:SetScale(s) self.scale = s end
function Frame:SetSize(w, h) self.w, self.h = w, h end
function Frame:GetWidth() return self.w or 0 end
function Frame:GetHeight() return self.h or 0 end
function Frame:CreateTexture() return setmetatable({ SetTexture = function(t, p) t.path = p end }, Frame) end

function CreateFrame(_, _, parent) return setmetatable({ parent = parent }, Frame) end

DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) W.chat[#W.chat + 1] = m end }
GameTooltip = setmetatable({}, Frame)
SlashCmdList = {}
W.faction = "Alliance"
function UnitFactionGroup() return W.faction end

-- The map tree the tests use: Elwynn (zone) and Durotar (zone) under their continents.
local INFO = {
    [1429] = { mapType = 3, parentMapID = 1415 }, [1415] = { mapType = 2, parentMapID = 947 },
    [1411] = { mapType = 3, parentMapID = 1414 }, [1414] = { mapType = 2, parentMapID = 947 },
    [947] = { mapType = 1, parentMapID = 0 },
}
W.player = { map = 1429, x = 0.45, y = 0.72 }   -- the continent position used by PlayerContinent
C_Map = {
    GetBestMapForUnit = function() return W.player.map end,
    GetMapInfo = function(id) return INFO[id] end,
    GetPlayerMapPosition = function(id)
        if INFO[id] and INFO[id].mapType == 2 then
            return { GetXY = function() return W.player.x, W.player.y end }
        end
    end,
}
function W.gameWaypoints()
    C_Map.SetUserWaypoint = function(p) W.waypoints[#W.waypoints + 1] = p end
    UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { map = m, x = x, y = y } end }
end

WorldMapFrame = setmetatable({ mapID = 1429 }, Frame)
function WorldMapFrame:GetMapID() return self.mapID end
WorldMapFrame.ScrollContainer = setmetatable({ canvasScale = 1 }, Frame)
function WorldMapFrame.ScrollContainer:GetCanvasScale() return self.canvasScale end
WorldMapFrame.ScrollContainer.Child = setmetatable({ w = 1002, h = 668 }, Frame)

function W.fire(event, ...)
    for _, f in ipairs(W.frames) do
        if f.events[event] and f.scripts and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

function W.load(root)
    for line in io.lines(root .. "/Sellswords.toc") do
        if line:match("%.lua%s*$") then dofile(root .. "/" .. line:gsub("\\", "/"):gsub("%s+$", "")) end
    end
    W.fire("ADDON_LOADED", "Sellswords")
end

return W
