-- Rajnee Tools · núcleo: registro de módulos, ajustes globales, botón del minimapa y comandos
local ADDON = ...
RajneeTools = RajneeTools or {}
local RT = RajneeTools
RT.version = "1.36.15"
RT.media = "Interface\\AddOns\\" .. ADDON .. "\\media\\"
RT.modules, RT.order, RT.bodies = {}, {}, {}
RT.TAG = "|cffd4a24cRajnee|r |cffe8d5b0Tools|r"

-- Colores (inspirados en EllesmereUI: oscuro cálido con acento cobre)
RT.C = {
  bg = {0.075, 0.063, 0.055}, side = {0.10, 0.085, 0.07}, panel = {0.13, 0.11, 0.095}, line = {0.30, 0.25, 0.20},
  accent = {0.86, 0.60, 0.42}, gold = {0.83, 0.64, 0.30}, text = {0.91, 0.86, 0.78}, dim = {0.60, 0.55, 0.48},
  on = {0.40, 0.85, 0.45}, off = {0.85, 0.35, 0.30},
}

function RT:Print(msg) print(self.TAG .. ": " .. msg) end

-- def = {key, name, desc, icon, cmds = {{"/x", "qué hace"}}, actions = function() return {...} end}
function RT:RegisterModule(def)
  if not self.modules[def.key] then self.order[#self.order + 1] = def.key end
  self.modules[def.key] = def
end
-- el código del módulo se guarda y solo se ejecuta si el módulo está activado
function RT:ModuleBody(key, fn) self.bodies[key] = fn end

-- Módulos «solo Rajnee» (private = true): solo existen en personajes que se llamen exactamente Rajnee
function RT.IsRajnee() return UnitName and UnitName("player") == "Rajnee" end
function RT:Allowed(key)
  local def = self.modules[key]
  if not def or (def.private and not RT.IsRajnee()) then return false end
  -- class = "MAGE": el módulo solo existe en personajes de esa clase
  if def.class then local _, c = UnitClass("player"); if c ~= def.class then return false end end
  return true
end
function RT:List()
  local t = {}
  for _, key in ipairs(self.order) do if self:Allowed(key) then t[#t + 1] = key end end
  return t
end
function RT:Enabled(key)
  if not self:Allowed(key) then return false end
  local m = RajneeToolsDB and RajneeToolsDB.modules
  return not m or m[key] ~= false
end
function RT:SetEnabled(key, on)
  RajneeToolsDB.modules[key] = on and true or false
  RT.needReload = true
end

-------------------------------------------------------------------------------
-- Arranque
-------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, e, arg)
  if e == "ADDON_LOADED" and arg == ADDON then
    RajneeToolsDB = RajneeToolsDB or {}
    local DB = RajneeToolsDB
    DB.modules = DB.modules or {}
    DB.minimap = DB.minimap or {angle = 205, hide = false}
    for _, key in ipairs(RT.order) do
      local body = RT.bodies[key]
      if body and RT:Enabled(key) then
        local ok, err = pcall(body)
        RT.modules[key].running = ok
        if not ok then RT:Print("error al cargar " .. RT.modules[key].name .. ": " .. tostring(err)) end
      end
    end
  elseif e == "PLAYER_LOGIN" then
    RT:CreateMinimapButton()
    local on = {}
    for _, key in ipairs(RT:List()) do if RT.modules[key].running then on[#on + 1] = RT.modules[key].name end end
    RT:Print("cargado (" .. table.concat(on, ", ") .. ") · /rt abre el menú")
  end
end)

-------------------------------------------------------------------------------
-- Banco: el juego solo lo deja leer con la ventana abierta, así que lo apunto
-------------------------------------------------------------------------------
local function bankBags()
  local t = {BANK_CONTAINER or -1}
  local first = (NUM_BAG_SLOTS or 4) + 1
  for b = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do t[#t + 1] = b end
  return t
end
function RT:ScanBank()
  local CC = C_Container
  local counts = {}
  for _, b in ipairs(bankBags()) do
    local n = (CC and CC.GetContainerNumSlots and CC.GetContainerNumSlots(b)) or (GetContainerNumSlots and GetContainerNumSlots(b)) or 0
    for s = 1, n do
      local id, c
      if CC and CC.GetContainerItemInfo then local i = CC.GetContainerItemInfo(b, s); if i then id, c = i.itemID, i.stackCount end
      elseif GetContainerItemInfo then local _, cnt, _, _, _, _, _, _, _, iid = GetContainerItemInfo(b, s); id, c = iid, cnt end
      if id then counts[id] = (counts[id] or 0) + (c or 1) end
    end
  end
  RajneeCharDB = RajneeCharDB or {}
  RajneeCharDB.bank = counts
  RajneeCharDB.bankTime = time and time() or 0
end
RT.bankOpen = false
local bev = CreateFrame("Frame")
for _, e in ipairs({"BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED"}) do pcall(bev.RegisterEvent, bev, e) end
bev:SetScript("OnEvent", function(_, e)
  if e == "BANKFRAME_OPENED" then RT.bankOpen = true elseif e == "BANKFRAME_CLOSED" then RT.bankOpen = false; return end
  if RT.bankOpen then C_Timer.After(0.3, function() pcall(RT.ScanBank, RT) end) end
end)

-------------------------------------------------------------------------------
-- Botón del minimapa (arrastrable alrededor del minimapa)
-------------------------------------------------------------------------------
function RT:CreateMinimapButton()
  if self.mmb or not Minimap then return end
  local DB = RajneeToolsDB.minimap
  local b = CreateFrame("Button", "RajneeToolsMinimapButton", Minimap)
  b:SetSize(32, 32); b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp"); b:RegisterForDrag("LeftButton")
  local ic = b:CreateTexture(nil, "ARTWORK"); ic:SetTexture(self.media .. "icon"); ic:SetSize(26, 26); ic:SetPoint("CENTER")
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"); hl:SetAllPoints()
  local function place()
    local a = math.rad(DB.angle or 205)
    local r = (Minimap:GetWidth() / 2) + 6
    b:ClearAllPoints(); b:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
  end
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter(); local cx, cy = GetCursorPosition(); local s = Minimap:GetEffectiveScale()
      DB.angle = math.deg(math.atan2(cy / s - my, cx / s - mx)); place()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnClick", function(_, btn)
    if btn == "RightButton" and RT.QB then RT.QB.toggle() else RT:ToggleMenu() end
  end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Rajnee Tools", 0.83, 0.64, 0.30)
    GameTooltip:AddLine("Clic: abrir el menú", 1, 1, 1)
    if RT.QB then GameTooltip:AddLine("Clic derecho: objetos de quest", 1, 1, 1) end
    GameTooltip:AddLine("Arrastra para moverlo", 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place()
  if DB.hide then b:Hide() end
  self.mmb = b
end

-- Desde el menú de addons del minimapa (cliente moderno)
function RajneeTools_OnCompartmentClick() RT:ToggleMenu() end

SLASH_RAJNEETOOLS1 = "/rt"
SLASH_RAJNEETOOLS2 = "/rajnee"
SlashCmdList.RAJNEETOOLS = function(msg)
  msg = (msg or ""):lower()
  if msg == "minimapa" or msg == "minimap" then
    RajneeToolsDB.minimap.hide = not RajneeToolsDB.minimap.hide
    if RT.mmb then RT.mmb:SetShown(not RajneeToolsDB.minimap.hide) end
    return
  end
  if (msg == "maz" or msg == "mazmorras") and RT.Maz then RT.Maz.toggle() return end
  if msg == "mapa" and RT.Moonwells and RT.Moonwells.debug then RT.Moonwells.debug() return end
  if msg == "f12" then RT.BindF12(true) return end
  RT:ToggleMenu()
end

-- atajo de teclado (Opciones > Atajos > AddOns); por defecto F12 si está libre
BINDING_HEADER_RAJNEETOOLS = "Rajnee Tools"
BINDING_NAME_RAJNEETOOLS_TOGGLE = "Abrir o cerrar Rajnee Tools"
-- botón invisible: un atajo «CLICK» funciona siempre, aunque Bindings.xml no se cargue
local toggleBtn = CreateFrame("Button", "RajneeToolsToggleButton", UIParent)
toggleBtn:SetScript("OnClick", function() RT:ToggleMenu() end)
local function bindF12(force)
  if InCombatLockdown() then return end
  local mine = GetBindingKey and (GetBindingKey("RAJNEETOOLS_TOGGLE") or GetBindingKey("CLICK RajneeToolsToggleButton:LeftButton"))
  if mine and not force then return end
  local cur = GetBindingAction and GetBindingAction("F12")
  if force or cur == nil or cur == "" then
    if SetBinding("F12", "CLICK RajneeToolsToggleButton:LeftButton") then
      SaveBindings(GetCurrentBindingSet and GetCurrentBindingSet() or 1)
      RT:Print("F12 abre Rajnee Tools.")
    end
  elseif not RajneeToolsDB.f12warned then
    RajneeToolsDB.f12warned = true
    RT:Print("F12 ya está ocupada (" .. tostring(cur) .. "). Escribe /rt f12 para usarla igualmente, o elige tecla en Atajos > AddOns > Rajnee Tools.")
  end
end
RT.BindF12 = bindF12
-- botones de Rajnee Tools en la casa de subastas: una fila de iconos encima de su esquina de arriba a la derecha
-- (fuera de las pestañas de abajo, que ya llenan Blizzard y Auctionator)
local ahButtons = {}
local function ahFrameNow()
  if AuctionHouseFrame and AuctionHouseFrame:IsShown() then return AuctionHouseFrame end
  if AuctionFrame and AuctionFrame:IsShown() then return AuctionFrame end
end
function RT.AHLayout()
  local ah = ahFrameNow(); if not ah then return end
  local list = {}
  for _, b in pairs(ahButtons) do if b.want then list[#list + 1] = b else b:Hide() end end
  table.sort(list, function(a, b) return a.order < b.order end)
  local x = 0
  for _, b in ipairs(list) do
    b:SetParent(ah); b:SetFrameLevel((ah:GetFrameLevel() or 1) + 8)
    b:ClearAllPoints(); b:SetPoint("BOTTOMRIGHT", ah, "TOPRIGHT", -x, 2)
    b:Show()
    x = x + b:GetWidth() + 4
  end
end
function RT.AHButton(key, order, icon, title, desc, onClick)
  local b = ahButtons[key]
  if not b then
    local UI, C = RT.UI, RT.C
    b = CreateFrame("Button", nil, UIParent)
    b:SetSize(32, 32)
    UI.Solid(b, "BACKGROUND", C.bg, 0.96):SetAllPoints(); UI.Border(b, C.line)
    b.ic = UI.Icon(b, 26); b.ic:SetPoint("CENTER"); b.ic:SetIcon(icon)
    b.on = UI.Solid(b, "OVERLAY", C.accent, 1); b.on:SetHeight(2); b.on:SetPoint("BOTTOMLEFT", 1, 1); b.on:SetPoint("BOTTOMRIGHT", -1, 1); b.on:Hide()
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.1)
    b.SetActive = function(self, on) self.on:SetShown(on and true or false) end
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.title, 1, 1, 1)
      if self.desc then GameTooltip:AddLine(type(self.desc) == "function" and self.desc() or self.desc, 0.8, 0.8, 0.8, true) end
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", function(self) if self.click then self.click(self) end end)
    ahButtons[key] = b
  end
  b.order, b.title, b.desc, b.click, b.want = order, title, desc, onClick, true
  RT.AHLayout()
  return b
end
function RT.AHButtonHide(key) local b = ahButtons[key]; if b then b.want = false; b:Hide(); RT.AHLayout() end end

-- buscar un objeto en la casa de subastas abierta: con Auctionator (pestaña Shopping) si está, si no con la búsqueda de Blizzard
function RT.SearchAH(name, itemID)
  if (not name or name == "") and not itemID then return false end
  -- subasta nueva: pestaña Comprar y abrir directamente ese objeto (o buscarlo por nombre)
  local F = AuctionHouseFrame
  if F and F:IsShown() then
    local buyTab = F.BuyTab or _G.AuctionHouseFrameBuyTab
    if type(buyTab) == "table" and buyTab.Click then pcall(buyTab.Click, buyTab) end
    if itemID and type(F.SelectBrowseResult) == "function" and C_AuctionHouse then
      local key = C_AuctionHouse.MakeItemKey and C_AuctionHouse.MakeItemKey(itemID) or {itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0}
      if pcall(F.SelectBrowseResult, F, {itemKey = key}) then return true end
    end
    local sb = F.SearchBar
    if type(sb) == "table" and name then
      if sb.SetSearchText then sb:SetSearchText(name) elseif sb.SearchBox then sb.SearchBox:SetText(name) end
      if sb.StartSearch then pcall(sb.StartSearch, sb) end
      return true
    end
  end
  -- subasta antigua
  if AuctionFrame and AuctionFrame:IsShown() and BrowseName and AuctionFrameBrowse_Search and name then
    if AuctionFrameTab1 and AuctionFrameTab_OnClick then pcall(AuctionFrameTab_OnClick, AuctionFrameTab1) end
    BrowseName:SetText(name); pcall(AuctionFrameBrowse_Search); return true
  end
  return false
end
-- lo mismo para cualquier tecla: si está libre y la acción no tiene ya tecla, se pone (cada inicio de sesión)
function RT.BindKey(key, action, label, warnFlag, force)
  if InCombatLockdown() or not SetBinding then return end
  RajneeToolsDB = RajneeToolsDB or {}
  if GetBindingKey and GetBindingKey(action) and not force then return end
  local cur = GetBindingAction and GetBindingAction(key)
  if force or cur == nil or cur == "" then
    if SetBinding(key, action) then
      SaveBindings(GetCurrentBindingSet and GetCurrentBindingSet() or 1)
      RT:Print(key .. " abre " .. label .. ".")
    end
  elseif not RajneeToolsDB[warnFlag] then
    RajneeToolsDB[warnFlag] = true
    RT:Print(key .. " ya está ocupada (" .. tostring(cur) .. "). Cuando la liberes, " .. label .. " la cogerá sola al entrar al juego.")
  end
end
do
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGIN")
  f:SetScript("OnEvent", function()
    C_Timer.After(2, function() RajneeToolsDB = RajneeToolsDB or {}; pcall(bindF12, false) end)
  end)
end
