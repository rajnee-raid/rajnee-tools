-- Rajnee Tools · núcleo: registro de módulos, ajustes globales, botón del minimapa y comandos
local ADDON = ...
RajneeTools = RajneeTools or {}
local RT = RajneeTools
RT.version = "1.2.0"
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

function RT:Enabled(key)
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
    for _, key in ipairs(RT.order) do if RT.modules[key].running then on[#on + 1] = RT.modules[key].name end end
    RT:Print("cargado (" .. table.concat(on, ", ") .. ") · /rt abre el menú")
  end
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
  RT:ToggleMenu()
end
