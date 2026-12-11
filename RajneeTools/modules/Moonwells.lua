-- Rajnee Tools · Moonwells: marca en el mapa los Moonwells donde se hace Mooncloth (si tienes Sastrería)
local RT = RajneeTools
RT:ModuleBody("moonwells", function()
local UI, C = RT.UI, RT.C

-- f: "n" = sin guardias / neutral, "a" = pueblo de la Alianza, "h" = zona con bichos hostiles
local WELLS = {
  {"Moonglade", 46.2, 45.4, "n", "Nighthaven"},
  {"Moonglade", 52.5, 41.5, "n", "Nighthaven"},
  {"Moonglade", 48.6, 33.0, "n", "Nighthaven"},
  {"Silithus", 49.0, 37.7, "n", "Cenarion Hold, bajo el maestro de vuelo de la Horda"},
  {"Duskwood", 49.2, 33.3, "n", "Twilight Grove · sin guardias"},
  {"Ashenvale", 60.2, 72.9, "n", "Sin guardias (lobos Ghostpaw 23-24) · al oeste de Splintertree Post"},
  {"Ashenvale", 53.6, 46.0, "n", "Pozo de Shael'dryn · solo el de la misión"},
  {"Feralas", 89.6, 46.3, "n", "Thalanaar, junto al maestro de vuelo · sin guardias"},
  {"Feralas", 58.0, 44.4, "h", "Fuera de Dire Maul · ogros Gordok 52-54"},
  {"Feralas", 60.2, 46.3, "h", "Fuera de Dire Maul · ogros Gordok 52-54"},
  {"Felwood", 35.2, 59.8, "h", "Jaedenar · cultistas del Shadow Council"},
  {"Felwood", 32.4, 66.5, "h", "Campamento de sátiros Jadefire"},
  {"Stormwind City", 35.5, 65.7, "a", "El Parque · métete bien en el agua, en el borde no funciona"},
  {"Teldrassil", 56.0, 62.0, "a", "Dolanaar"},
  {"Darkshore", 37.8, 44.0, "a", "Auberdine · centinelas nivel 40"},
  {"Ashenvale", 62.1, 51.0, "a", "Raynewood Retreat · druidas 25-27"},
  {"Ashenvale", 59.3, 60.0, "a", "Puesto de centinelas nivel 40"},
  {"Feralas", 32.6, 43.9, "a", "Feathermoon Stronghold · centinelas"},
  {"Desolace", 67.7, 9.8, "a", "Nijel's Point · guardias nivel 48"},
  {"Stonetalon Mountains", 36.8, 7.9, "a", "Stonetalon Peak"},
}
-- uiMapID de Classic por si no se encuentra la zona por nombre
local FALLBACK = {["Moonglade"] = 1450, ["Silithus"] = 1451, ["Duskwood"] = 1431, ["Ashenvale"] = 1440, ["Feralas"] = 1444,
  ["Felwood"] = 1448, ["Stormwind City"] = 1453, ["Teldrassil"] = 1438, ["Darkshore"] = 1439, ["Desolace"] = 1443, ["Stonetalon Mountains"] = 1442}

local zoneID
local function resolve()
  zoneID = {}
  if C_Map and C_Map.GetMapChildrenInfo then
    for _, cont in ipairs({1414, 1415}) do
      local ok, kids = pcall(C_Map.GetMapChildrenInfo, cont, nil, true)
      if ok and kids then for _, k in ipairs(kids) do if k.name and not zoneID[k.name] then zoneID[k.name] = k.mapID end end end
    end
  end
  for n, id in pairs(FALLBACK) do zoneID[n] = zoneID[n] or id end
end

-- posición del pozo (0..1) en el mapa que se está viendo: su zona o el continente
local function posOn(mapID, w)
  local zid = zoneID[w[1]]; if not zid then return end
  if mapID == zid then return w[2] / 100, w[3] / 100 end
  if not (C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return end
  local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
  if not info or (Enum and Enum.UIMapType and info.mapType ~= Enum.UIMapType.Continent) then return end
  local ok, cont, world = pcall(C_Map.GetWorldPosFromMapPos, zid, CreateVector2D(w[2] / 100, w[3] / 100))
  if not ok or not world then return end
  local ok2, pos = pcall(C_Map.GetMapPosFromWorldPos, cont, world, mapID)
  if ok2 and pos then local x, y = pos:GetXY(); if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end end
end

local function factionColor(f)
  local mine = UnitFactionGroup and UnitFactionGroup("player")
  if f == "n" then return {0.40, 0.90, 0.45}, "Se puede usar sin problemas" end
  if f == "h" then return {1, 0.62, 0.2}, "Zona con bichos hostiles" end
  if mine == "Alliance" then return {0.40, 0.90, 0.45}, "Pueblo de la Alianza" end
  return {1, 0.3, 0.3}, "Pueblo de la Alianza: guardias hostiles"
end

local pins = {}
local function pin(i)
  if pins[i] then return pins[i] end
  local canvas = WorldMapFrame:GetCanvas()
  local b = CreateFrame("Button", nil, canvas)
  b:SetFrameLevel(2000 + i)
  b.ring = b:CreateTexture(nil, "BACKGROUND"); b.ring:SetAllPoints()
  b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetPoint("TOPLEFT", 2, -2); b.ic:SetPoint("BOTTOMRIGHT", -2, 2)
  b.ic:SetTexture("Interface\\Icons\\INV_Fabric_Moonrag_01"); b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b:SetScript("OnEnter", function(self)
    local w = self.w; local col, txt = factionColor(w[4])
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Moonwell", 0.6, 0.8, 1)
    GameTooltip:AddLine(w[5], 1, 1, 1, true)
    GameTooltip:AddLine(txt, col[1], col[2], col[3])
    GameTooltip:AddLine(("%s  %.1f, %.1f"):format(w[1], w[2], w[3]), 0.7, 0.7, 0.7)
    GameTooltip:AddLine("Métete en el agua para hacer Mooncloth.", C.accent[1], C.accent[2], C.accent[3], true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  pins[i] = b
  return b
end

local function hasTailoring() return RT:Skill("Tailoring", "Sastrería") ~= nil end

local function refresh()
  if not (WorldMapFrame and WorldMapFrame.GetCanvas and WorldMapFrame:IsShown()) then return end
  for _, b in ipairs(pins) do b:Hide() end
  if not RT:Enabled("moonwells") or not hasTailoring() then return end
  if not zoneID then resolve() end
  local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID(); if not mapID then return end
  local canvas = WorldMapFrame:GetCanvas()
  local cw, ch = canvas:GetWidth(), canvas:GetHeight()
  local scale = (WorldMapFrame.GetCanvasScale and WorldMapFrame:GetCanvasScale()) or 1
  local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
  local isZone = not (info and Enum and Enum.UIMapType and info.mapType == Enum.UIMapType.Continent)
  local size = (isZone and 22 or 14) / scale
  local n = 0
  for _, w in ipairs(WELLS) do
    local x, y = posOn(mapID, w)
    if x then
      n = n + 1
      local b = pin(n)
      b.w = w
      local col = factionColor(w[4])
      b.ring:SetColorTexture(col[1], col[2], col[3], 1)
      b:SetSize(size, size)
      b:ClearAllPoints(); b:SetPoint("CENTER", canvas, "TOPLEFT", x * cw, -y * ch)
      b:Show()
    end
  end
end

local function hookMap()
  if not WorldMapFrame or WorldMapFrame.rajneeHooked then return end
  WorldMapFrame.rajneeHooked = true
  WorldMapFrame:HookScript("OnShow", function() pcall(refresh) end)
  if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", function() pcall(refresh) end) end
  if WorldMapFrame.OnCanvasScaleChanged then hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", function() pcall(refresh) end) end
end

RT.Moonwells = {refresh = function() pcall(refresh) end}

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("SKILL_LINES_CHANGED")
ev:SetScript("OnEvent", function(_, e, name)
  if e == "PLAYER_LOGIN" or (e == "ADDON_LOADED" and name == "Blizzard_WorldMap") then pcall(hookMap) end
  if e == "SKILL_LINES_CHANGED" then pcall(refresh) end
end)
end)
