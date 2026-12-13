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

-- OpenMap (mapa sin costuras): su API pública, versión 2 o más
local function OM()
  local om = rawget(_G, "OpenMapAPI")
  if type(om) == "table" and om.major == 1 and (om.version or 0) >= 2 and om.IsStitched then
    local ok, on = pcall(om.IsStitched); if ok and on then return om end
  end
end
-- posición en el lienzo cuando se ve el mapa de OpenMap: zona del pozo -> mundo -> mapa de debajo
local function posOM(om, mapID, w)
  local zid = zoneID[w[1]]; if not zid then return end
  local ok, u, v = pcall(om.WorldFromMap, zid, w[2] / 100, w[3] / 100); if not ok or not u then return end
  local ok2, x, y = pcall(om.MapFromWorld, mapID, u, v); if not ok2 or not x then return end
  if x < -1 or x > 2 or y < -1 or y > 2 then return end -- lejos de la vista
  return x, y
end

local function factionColor(f)
  local mine = UnitFactionGroup and UnitFactionGroup("player")
  if f == "n" then return {0.40, 0.90, 0.45}, "Se puede usar sin problemas" end
  if f == "h" then return {1, 0.62, 0.2}, "Zona con bichos hostiles" end
  if mine == "Alliance" then return {0.40, 0.90, 0.45}, "Pueblo de la Alianza" end
  return {1, 0.3, 0.3}, "Pueblo de la Alianza: guardias hostiles"
end

local pins = {}
local DOT = {n = "Interface\\COMMON\\Indicator-Green", h = "Interface\\COMMON\\Indicator-Yellow", a = "Interface\\COMMON\\Indicator-Red"}
local function pinEnter(self)
  local w = self.w; local col, txt = factionColor(w[4])
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText("Moonwell", 0.6, 0.8, 1)
  GameTooltip:AddLine(w[5], 1, 1, 1, true)
  GameTooltip:AddLine(txt, col[1], col[2], col[3])
  GameTooltip:AddLine(("%s  %.1f, %.1f"):format(w[1], w[2], w[3]), 0.7, 0.7, 0.7)
  GameTooltip:AddLine("Métete en el agua para hacer Mooncloth.", C.accent[1], C.accent[2], C.accent[3], true)
  GameTooltip:Show()
end

local function pin(i)
  if pins[i] then return pins[i] end
  local canvas = WorldMapFrame:GetCanvas()
  local b = CreateFrame("Button", nil, canvas)
  b:SetFrameLevel(2000 + i)
  -- una bolita de color: verde se puede usar, naranja con bichos, roja con guardias enemigos
  b.ring = b:CreateTexture(nil, "ARTWORK"); b.ring:SetAllPoints()
  b:SetScript("OnEnter", pinEnter)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  pins[i] = b
  return b
end

local function hasTailoring() return RT:Skill("Tailoring", "Sastrería") ~= nil end

local function refresh()
  if not (WorldMapFrame and WorldMapFrame.GetCanvas and WorldMapFrame:IsShown()) then return end
  for _, b in ipairs(pins) do b:Hide(); b.want = false end
  if not RT:Enabled("moonwells") or not hasTailoring() then return end
  if not zoneID then resolve() end
  local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID(); if not mapID then return end
  local canvas = WorldMapFrame:GetCanvas()
  local cw, ch = canvas:GetWidth(), canvas:GetHeight()
  local scale = (WorldMapFrame.GetCanvasScale and WorldMapFrame:GetCanvasScale()) or 1
  local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
  local isZone = not (info and Enum and Enum.UIMapType and info.mapType == Enum.UIMapType.Continent)
  local om = OM()
  local size = ((om or isZone) and 16 or 12) / scale
  -- por encima del dibujo de OpenMap: si no, su arte tapa los pines (aparecían y se iban)
  local level = (canvas:GetFrameLevel() or 1) + 2000
  if om and om.ArtTopLevel then local ok, top = pcall(om.ArtTopLevel); if ok and top then level = math.max(level, top + 20) end end
  local n = 0
  for _, w in ipairs(WELLS) do
    local x, y
    if om then x, y = posOM(om, mapID, w) else x, y = posOn(mapID, w) end
    if x then
      n = n + 1
      local b = pin(n)
      b.w = w
      local col = factionColor(w[4])
      local dk = w[4]; if dk == "a" and UnitFactionGroup and UnitFactionGroup("player") == "Alliance" then dk = "n" end
      b.ring:SetTexture(DOT[dk] or DOT.n)
      b:SetSize(size, size)
      b:ClearAllPoints(); b:SetPoint("CENTER", canvas, "TOPLEFT", x * cw, -y * ch)
      b:SetFrameLevel(level)
      b.want = true
      b:Show()
    end
  end
end

local update -- se define más abajo
local omHooked
local function hookOM()
  local om = rawget(_G, "OpenMapAPI")
  if omHooked or type(om) ~= "table" or om.major ~= 1 or not om.RegisterCallback then return end
  omHooked = {}
  local function r() pcall(refresh) end
  pcall(om.RegisterCallback, omHooked, "OpenMap_ViewChanged", r)
  pcall(om.RegisterCallback, omHooked, "OpenMap_StitchedChanged", r)
  -- interruptor en el menú «Mostrar» de OpenMap
  if om.RegisterMenuToggle then
    pcall(om.RegisterMenuToggle, "RajneeTools", {id = "moonwells", label = "Moonwells (Mooncloth)", section = "Rajnee Tools",
      icon = "Interface\\Icons\\INV_Fabric_Moonrag_01",
      get = function() return RT:Enabled("moonwells") end,
      set = function(on) RT:SetEnabled("moonwells", on); update() end})
  end
end

local function hookMap()
  if not WorldMapFrame or WorldMapFrame.rajneeHooked then return end
  WorldMapFrame.rajneeHooked = true
  local function r() pcall(refresh) end
  -- OpenMap y otros redibujan el mapa después de abrirlo: vuelvo a colocar los pines si cambia el mapa o su tamaño
  local watch = CreateFrame("Frame", nil, WorldMapFrame)
  local acc, last = 0, ""
  watch:SetScript("OnUpdate", function(_, el)
    acc = acc + el; if acc < 0.25 then return end; acc = 0
    local c = WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas()
    local id = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    local sig = tostring(id) .. ":" .. tostring(c and math.floor(c:GetWidth() or 0)) .. ":" .. tostring(WorldMapFrame.GetCanvasScale and WorldMapFrame:GetCanvasScale())
    local anyHidden = false
    for _, b in ipairs(pins) do if b.want and not b:IsVisible() then anyHidden = true end end
    if sig ~= last or anyHidden then last = sig; pcall(refresh) end
  end)
  WorldMapFrame:HookScript("OnShow", function() update() end)
  if WorldMapFrame.OnMapChanged then hooksecurefunc(WorldMapFrame, "OnMapChanged", r) end
  if WorldMapFrame.OnCanvasScaleChanged then hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", r) end
end

-------------------------------------------------------------------------------
-- HereBeDragons-Pins (la librería que usa GatherMate): funciona con OpenMap y
-- otros mapas. Si está cargada, la uso; si no, pinto yo sobre el mapa.
-------------------------------------------------------------------------------
local HBDP, hbdPins, hbdOn = nil, {}, false
local function newPin(w, sz)
  local b = CreateFrame("Button", nil, UIParent)
  b:SetSize(sz, sz)
  b.ring = b:CreateTexture(nil, "BACKGROUND"); b.ring:SetAllPoints()
  local col = factionColor(w[4]); b.ring:SetColorTexture(col[1], col[2], col[3], 1)
  b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetPoint("TOPLEFT", 2, -2); b.ic:SetPoint("BOTTOMRIGHT", -2, 2)
  b.ic:SetTexture("Interface\\Icons\\INV_Fabric_Moonrag_01"); b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.w = w
  b:EnableMouse(true)
  if b.SetMouseMotionEnabled then b:SetMouseMotionEnabled(true) end
  if b.SetPropagateMouseMotion then b:SetPropagateMouseMotion(false) end
  b:SetScript("OnEnter", pinEnter)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end
local function hbdRefresh()
  if not HBDP then return false end
  local want = RT:Enabled("moonwells") and hasTailoring()
  if want == hbdOn then return true end
  HBDP:RemoveAllWorldMapIcons("RajneeMoonwells")
  if HBDP.RemoveAllMinimapIcons then HBDP:RemoveAllMinimapIcons("RajneeMoonwells") end
  hbdOn = want
  if not want then return true end
  if not zoneID then resolve() end
  local flag = HBD_PINS_WORLDMAP_SHOW_CONTINENT or 2
  for i, w in ipairs(WELLS) do
    local zid = zoneID[w[1]]
    if zid then
      hbdPins[i] = hbdPins[i] or {map = newPin(w, 16), mini = newPin(w, 12)}
      -- OpenMap dibuja en su mapa los iconos registrados en esta librería (como los de GatherMate)
      local ok = pcall(HBDP.AddWorldMapIconMap, HBDP, "RajneeMoonwells", hbdPins[i].map, zid, w[2] / 100, w[3] / 100, flag, "PIN_FRAME_LEVEL_AREA_POI")
      if not ok then pcall(HBDP.AddWorldMapIconMap, HBDP, "RajneeMoonwells", hbdPins[i].map, zid, w[2] / 100, w[3] / 100, flag) end
      if HBDP.AddMinimapIconMap then pcall(HBDP.AddMinimapIconMap, HBDP, "RajneeMoonwells", hbdPins[i].mini, zid, w[2] / 100, w[3] / 100, false, false) end
    end
  end
  return true
end

function update()
  pcall(hookOM)
  if not HBDP and LibStub then HBDP = LibStub("HereBeDragons-Pins-2.0", true) end
  if HBDP then pcall(hbdRefresh) end -- minimapa
  pcall(refresh)                      -- mapa del mundo
end

-- diagnóstico: /rt mapa con el ratón encima de donde debería estar un pozo
local function debug()
  local loaded = function(n) return (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(n)) or (IsAddOnLoaded and IsAddOnLoaded(n)) end
  local own, ownVis = 0, 0
  for _, b in ipairs(pins) do if b.want then own = own + 1; if b:IsVisible() then ownVis = ownVis + 1 end end end
  local hv = 0
  for _, h in pairs(hbdPins) do if h.map and h.map:IsVisible() then hv = hv + 1 end end
  RT:Print(("mapa: OpenMap %s · HereBeDragons %s · Sastrería %s · mapa %s (id %s)"):format(tostring(loaded("OpenMap")), tostring(HBDP ~= nil),
    tostring(hasTailoring()), tostring(WorldMapFrame and WorldMapFrame:IsShown()), tostring(WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID())))
  RT:Print(("pines propios: %d colocados, %d visibles · pines en la librería: %d visibles"):format(own, ownVis, hv))
  local foci = GetMouseFoci and GetMouseFoci() or {GetMouseFocus and GetMouseFocus()}
  local names = {}
  for _, f in ipairs(foci or {}) do
    local chain, x = {}, f
    for _ = 1, 4 do if not x then break end; chain[#chain + 1] = (x.GetName and x:GetName()) or (x.GetObjectType and x:GetObjectType()) or "?"; x = x.GetParent and x:GetParent() end
    names[#names + 1] = table.concat(chain, " < ")
  end
  RT:Print("bajo el ratón: " .. (#names > 0 and table.concat(names, " | ") or "nada"))
  -- librerías de pines cargadas
  local libs = {}
  if type(LibStub) == "table" and LibStub.libs then for name in pairs(LibStub.libs) do if name:find("Dragon") or name:find("Pin") or name:find("Map") then libs[#libs + 1] = name end end end
  RT:Print("librerías: " .. (#libs > 0 and table.concat(libs, ", ") or "ninguna"))
  -- qué ofrece OpenMap a otros addons (para poder dibujar en su mapa)
  local found = {}
  for k, v in pairs(_G) do
    if type(k) == "string" and (k:find("^OpenMap") or k:find("^OM_") or k:find("^OPENMAP")) then
      local sub = {}
      if type(v) == "table" then for kk, vv in pairs(v) do if type(kk) == "string" and (kk:find("[Pp]in") or kk:find("[Ii]con") or kk:find("[Pp]rovider") or kk:find("[Ll]ayer") or kk:find("API") or kk:find("[Rr]egister")) then sub[#sub + 1] = kk .. "(" .. type(vv):sub(1, 1) .. ")" end end end
      found[#found + 1] = k .. ":" .. type(v):sub(1, 3) .. (#sub > 0 and (" [" .. table.concat(sub, " ") .. "]") or "")
    end
  end
  RT:Print("OpenMap: " .. (#found > 0 and table.concat(found, " · ") or "no encuentro nada global"))
  -- contenido completo de su API y de su sistema de pines
  for _, gname in ipairs({"OpenMapAPI", "OpenMapPins"}) do
    local t = _G[gname]
    if type(t) == "table" then
      local keys = {}
      for k, v in pairs(t) do keys[#keys + 1] = tostring(k) .. "(" .. type(v):sub(1, 1) .. ")" end
      table.sort(keys)
      RT:Print(gname .. ": " .. table.concat(keys, " "))
    end
  end
end

RT.Moonwells = {refresh = update, debug = debug}

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("SKILL_LINES_CHANGED")
pcall(ev.RegisterEvent, ev, "LEARNED_SPELL_IN_TAB")
ev:SetScript("OnEvent", function(_, e, name)
  if e == "PLAYER_LOGIN" or (e == "ADDON_LOADED" and name == "Blizzard_WorldMap") then pcall(hookMap) end
  if e == "PLAYER_LOGIN" then C_Timer.After(3, update) end -- cuando GatherMate ya ha cargado su librería
  if e == "SKILL_LINES_CHANGED" or e == "LEARNED_SPELL_IN_TAB" then update() end
end)
end)
