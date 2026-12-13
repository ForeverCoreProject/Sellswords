-- Headless tests: lua tests/run.lua .
local root = arg and arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local W = require("wow")

local passed, failed = 0, 0
local function check(c, what) if c then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end end
local function eq(a, b, what) check(a == b, what .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end

W.load(root)
local S = Sellswords

------------------------------------------------------------------ data
eq(#S.Data, 40, "every broker")
local count = { A = 0, H = 0, N = 0 }
for _, b in ipairs(S.Data) do
    count[b.side] = count[b.side] + 1
    eq(b.grade, math.floor((b.entry - 6110000) / 100), b.town .. ": the grade follows the entry block")
    check(b.pins[b.home] ~= nil, b.town .. ": a pin on its own zone")
    local continents = 0
    for id, p in pairs(b.pins) do
        check(p[1] >= 0 and p[1] <= 1 and p[2] >= 0 and p[2] <= 1, b.town .. ": map " .. id .. " position inside the map")
        if id == 1414 or id == 1415 then continents = continents + 1 end
    end
    eq(continents, 1, b.town .. ": on one continent")
end
eq(count.A, 19, "Alliance brokers (16 inns, 3 capitals)")
eq(count.H, 18, "Horde brokers (15 inns, 3 capitals)")
eq(count.N, 3, "goblin brokers")
local goldshire = S.Data[1]
eq(goldshire.town, "Goldshire", "the first broker")
check(math.abs(goldshire.pins[1429][1] - 0.438) < 0.01 and math.abs(goldshire.pins[1429][2] - 0.658) < 0.01,
    "Goldshire's broker stands at the inn (43.8, 65.8)")

------------------------------------------------------------------ factions
eq(#S:Mine(), 22, "an Alliance player hires from Alliance and goblin brokers")
W.faction = "Horde"
eq(#S:Mine(), 21, "a Horde player from Horde and goblin brokers")
SellswordsDB.allFactions = true
eq(#S:Mine(), 40, "every faction with 'all'")
SellswordsDB.allFactions = false
W.faction = "Alliance"

------------------------------------------------------------------ nearest
W.player = { map = 1429, x = 0.45, y = 0.72 }
eq(S:Nearest().town, "Goldshire", "standing in Goldshire, Goldshire is nearest")
W.player = { map = 1429, x = 0.436, y = 0.695 }
eq(S:Nearest().town, "Stormwind", "at Stormwind's gate, Stormwind is nearest")
W.player = { map = 1411, x = 0.59, y = 0.51 }
eq(S:Nearest().town, "Ratchet", "an Alliance player in Durotar gets the goblins of Ratchet, not a Horde town")
W.faction = "Horde"
eq(S:Nearest().town, "Razor Hill", "a Horde player there gets Razor Hill")
W.faction = "Alliance"
W.player = { map = 9999 }
eq(S:Nearest(), nil, "off the known maps there is no nearest")

------------------------------------------------------------------ waypoints and the command
W.chat = {}
eq(S:Waypoint(goldshire), nil, "no waypoint API: none set")
S:Command("goldshire")
check(W.chat[1] and W.chat[1]:find("Goldshire, Elwynn Forest %(43%.8, 65%.8%)"), "a town gives its broker and coordinates")
W.gameWaypoints()
eq(S:Waypoint(goldshire), "game", "the game's own waypoint when the client has one")
eq(W.waypoints[1].map, 1429, "set on the broker's zone")
TomTom = { AddWaypoint = function(_, m, x, y, o) W.tomtom = { m, x, y, o.title } end }
eq(S:Waypoint(goldshire), "tomtom", "TomTom's arrow when it is installed")
eq(W.tomtom[4], "Brannock Ironhale (Sellsword Captain)", "titled with the broker")
TomTom = nil
W.chat = {}
S:Command("list")
eq(#W.chat, 22, "list prints every broker you can hire from")
W.chat = {}
S:Command("nowhere")
check(W.chat[1]:find("No broker in"), "an unknown town says so")
S:Command("pins")
eq(SellswordsDB.pins, false, "pins toggle off")
S:Command("pins")
eq(SellswordsDB.pins, true, "and on")

------------------------------------------------------------------ map pins
WorldMapFrame.mapID = 1429
eq(S.Map:Refresh(), 2, "Elwynn shows Goldshire and Stormwind's recruiter")
local pin = S.Map.pins[1]
eq(pin.point[2], WorldMapFrame.ScrollContainer.Child, "pins sit on the map canvas")
check(math.abs(pin.point[4] - goldshire.pins[1429][1] * 1002) < 0.01, "at the broker's x on the canvas")
check(math.abs(pin.point[5] + goldshire.pins[1429][2] * 668) < 0.01, "and its y (downwards)")
WorldMapFrame.ScrollContainer.canvasScale = 2
S.Map:Refresh()
eq(pin.scale, 0.5, "a zoomed map keeps pins their size")
check(math.abs(pin.point[4] - goldshire.pins[1429][1] * 1002 * 2) < 0.01, "and their place")
WorldMapFrame.ScrollContainer.canvasScale = 1
WorldMapFrame.mapID = 1415
eq(S.Map:Refresh(), 12, "the Eastern Kingdoms map shows the Alliance and Booty Bay brokers there")
WorldMapFrame.mapID = 1411
eq(S.Map:Refresh(), 0, "an Alliance player sees no Horde broker in Durotar")
check(not S.Map.pins[1].shown, "and the earlier pins are hidden")
SellswordsDB.pins = false
WorldMapFrame.mapID = 1429
eq(S.Map:Refresh(), 0, "pins off: none")
SellswordsDB.pins = true

print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
