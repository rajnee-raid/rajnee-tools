-- Rajnee Tools · menú principal (inspirado en EllesmereUI: barra lateral con logo y módulos, panel a la derecha)
local RT = RajneeTools
local C = RT.C
local W, H, SIDE = 1400, 900, 230

local menu, sideItems, content, selected = nil, {}, nil, "home"
local scroller, holder, embedded, infoBtn

local function tex(parent, layer, r, g, b, a)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND"); t:SetColorTexture(r, g, b, a or 1); return t
end
local SIZES = {GameFontNormalHuge = 20, GameFontNormalLarge = 15, GameFontNormal = 13, GameFontHighlight = 13, GameFontHighlightSmall = 11, GameFontNormalSmall = 11, GameFontDisableSmall = 10}
local function font(parent, obj, r, g, b, size)
  local bold = obj == "GameFontNormalHuge" or obj == "GameFontNormalLarge" or obj == "GameFontNormal" or obj == "GameFontNormalSmall"
  local f = RT.UI.Text(parent, size or SIZES[obj or ""] or 12, bold, r and {r, g, b} or (obj == "GameFontDisableSmall" and C.dim or C.text))
  return f
end
local function gradient(t, dir, c1, c2)
  if t.SetGradient and CreateColor then t:SetGradient(dir, CreateColor(c1[1], c1[2], c1[3], c1[4] or 1), CreateColor(c2[1], c2[2], c2[3], c2[4] or 1))
  elseif t.SetGradientAlpha then t:SetGradientAlpha(dir, c1[1], c1[2], c1[3], c1[4] or 1, c2[1], c2[2], c2[3], c2[4] or 1) end
end

-- Botón plano estilo EUI
local function flatButton(parent, label, w, h)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w or 150, h or 30)
  b.bg = tex(b, "BACKGROUND", 0.16, 0.13, 0.11)
  b.bg:SetAllPoints()
  b.border = CreateFrame("Frame", nil, b, BackdropTemplateMixin and "BackdropTemplate" or nil)
  b.border:SetAllPoints()
  if b.border.SetBackdrop then
    b.border:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1})
    b.border:SetBackdropBorderColor(C.line[1], C.line[2], C.line[3], 1)
  end
  b.text = font(b, "GameFontHighlight", C.text[1], C.text[2], C.text[3]); b.text:SetPoint("CENTER"); b.text:SetText(label)
  b:SetScript("OnEnter", function() b.bg:SetColorTexture(0.24, 0.19, 0.15); if b.border.SetBackdropBorderColor then b.border:SetBackdropBorderColor(C.accent[1], C.accent[2], C.accent[3], 1) end end)
  b:SetScript("OnLeave", function() b.bg:SetColorTexture(0.16, 0.13, 0.11); if b.border.SetBackdropBorderColor then b.border:SetBackdropBorderColor(C.line[1], C.line[2], C.line[3], 1) end end)
  return b
end

-- Interruptor (tipo toggle de EUI)
local function toggleSwitch(parent, get, set)
  local s = CreateFrame("Button", nil, parent)
  s:SetSize(40, 20)
  s.track = tex(s, "BACKGROUND", 0.25, 0.22, 0.2); s.track:SetAllPoints()
  s.knob = tex(s, "ARTWORK", 0.92, 0.88, 0.8); s.knob:SetSize(16, 16)
  function s:Refresh()
    local on = get()
    if on then s.track:SetColorTexture(C.accent[1] * 0.8, C.accent[2] * 0.8, C.accent[3] * 0.8) else s.track:SetColorTexture(0.25, 0.22, 0.2) end
    s.knob:ClearAllPoints(); s.knob:SetPoint(on and "RIGHT" or "LEFT", on and -2 or 2, 0)
  end
  s:SetScript("OnClick", function() set(not get()); s:Refresh() end)
  s:Refresh()
  return s
end

-------------------------------------------------------------------------------
-- Contenido de la derecha
-------------------------------------------------------------------------------
local pool = {}
local function clear() for _, f in ipairs(pool) do f:Hide(); f:SetParent(nil) end; wipe(pool) end
local function keep(f) pool[#pool + 1] = f; return f end

local function header(title, sub, icon)
  local h = keep(CreateFrame("Frame", nil, content)); h:SetPoint("TOPLEFT", 0, 0); h:SetPoint("TOPRIGHT", 0, 0); h:SetHeight(96)
  local g = tex(h, "BACKGROUND", 1, 1, 1); g:SetAllPoints(); gradient(g, "VERTICAL", {0.10, 0.08, 0.07, 1}, {0.20, 0.15, 0.11, 1})
  local x = 28
  if icon then local i = h:CreateTexture(nil, "ARTWORK"); i:SetTexture(icon); i:SetSize(44, 44); i:SetPoint("LEFT", 26, -2); i:SetTexCoord(0.07, 0.93, 0.07, 0.93); x = 84 end
  local t = font(h, "GameFontNormalHuge", 1, 1, 1, 26); t:SetPoint("TOPLEFT", x, -26); t:SetText(title)
  local s = font(h, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3]); s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6); s:SetText(sub or "")
  local ln = tex(h, "ARTWORK", C.accent[1], C.accent[2], C.accent[3], 0.6); ln:SetHeight(1); ln:SetPoint("BOTTOMLEFT"); ln:SetPoint("BOTTOMRIGHT")
  return h
end

local function section(title, y)
  local f = keep(CreateFrame("Frame", nil, content)); f:SetPoint("TOPLEFT", 26, y); f:SetPoint("TOPRIGHT", -26, y); f:SetHeight(20)
  local t = font(f, "GameFontNormalSmall", C.dim[1], C.dim[2], C.dim[3]); t:SetPoint("LEFT"); t:SetText(title:upper())
  return y - 24
end

local function row(y, height)
  local f = keep(CreateFrame("Frame", nil, content)); f:SetPoint("TOPLEFT", 26, y); f:SetPoint("TOPRIGHT", -26, y); f:SetHeight(height or 40)
  local bg = tex(f, "BACKGROUND", C.panel[1], C.panel[2], C.panel[3], 0.9); bg:SetAllPoints()
  return f
end

local function showHome()
  clear()
  header("Rajnee Tools", "Las herramientas de Rajnee para WoW Forever, en un solo addon.", RT.media .. "icon")
  local y = section("Módulos", -116)
  for _, key in ipairs(RT:List()) do
    local m = RT.modules[key]
    local f = row(y, 44)
    local i = f:CreateTexture(nil, "ARTWORK"); i:SetTexture(m.icon); i:SetSize(34, 34); i:SetPoint("LEFT", 10, 0); i:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local n = font(f, "GameFontNormal", C.text[1], C.text[2], C.text[3]); n:SetPoint("TOPLEFT", 54, -9); n:SetText(m.name)
    local d = font(f, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3]); d:SetPoint("TOPLEFT", n, "BOTTOMLEFT", 0, -4); d:SetText(m.tagline)
    local st = font(f, "GameFontNormalSmall"); st:SetPoint("RIGHT", -120, 0)
    if RT:Enabled(key) then st:SetText(m.running and "Activo" or "Error"); st:SetTextColor(m.running and C.on[1] or C.off[1], m.running and C.on[2] or C.off[2], m.running and C.on[3] or C.off[3])
    else st:SetText("Apagado"); st:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end
    local b = keep(flatButton(f, "Abrir", 90, 26)); b:SetParent(f); b:SetPoint("RIGHT", -10, 0)
    b:SetScript("OnClick", function() RT:Select(key) end)
    y = y - 48
  end
  y = section("General", y - 8)
  local f = row(y, 40)
  local l = font(f, "GameFontHighlight", C.text[1], C.text[2], C.text[3]); l:SetPoint("LEFT", 12, 0); l:SetText("Botón en el minimapa")
  local sw = toggleSwitch(f, function() return not RajneeToolsDB.minimap.hide end, function(v) RajneeToolsDB.minimap.hide = not v; if RT.mmb then RT.mmb:SetShown(v) end end)
  sw:SetPoint("RIGHT", -12, 0)
  local f2 = row(y - 46, 40)
  local l2 = font(f2, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3]); l2:SetPoint("LEFT", 12, 0)
  l2:SetText("/rt abre este menú · clic en el icono del minimapa · clic derecho: objetos de quest")
  return y - 46 - 40
end

local function showModule(key)
  clear()
  local m = RT.modules[key]
  header(m.name, m.tagline, m.icon)
  local y = -112
  -- activar / desactivar
  local f = row(y, 44)
  local l = font(f, "GameFontHighlight", C.text[1], C.text[2], C.text[3]); l:SetPoint("LEFT", 12, 0); l:SetText("Módulo activado")
  local note = font(f, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3]); note:SetPoint("LEFT", l, "RIGHT", 12, 0)
  if RT.needReload then note:SetText("|cffe0a070Recarga la interfaz para aplicar el cambio|r") end
  local sw = toggleSwitch(f, function() return RT:Enabled(key) end, function(v) RT:SetEnabled(key, v); RT:RefreshSide(); note:SetText("|cffe0a070Recarga la interfaz para aplicar el cambio|r") end)
  sw:SetPoint("RIGHT", -12, 0)
  y = y - 56
  -- descripción
  local dsc = keep(CreateFrame("Frame", nil, content)); dsc:SetPoint("TOPLEFT", 28, y); dsc:SetPoint("TOPRIGHT", -28, y); dsc:SetHeight(56)
  local dt = font(dsc, "GameFontHighlight", C.text[1], C.text[2], C.text[3]); dt:SetPoint("TOPLEFT"); dt:SetPoint("TOPRIGHT"); dt:SetJustifyH("LEFT"); dt:SetText(m.desc)
  y = y - math.max(40, (dt:GetStringHeight() or 30) + 14)
  -- controles
  if m.running and m.actions then
    y = section("Acciones", y)
    local bx = 26
    local acts = m.actions()
    for _, a in ipairs(acts) do
      if a.type == "button" then
        local b = keep(flatButton(content, a.label, 170, 30)); b:SetPoint("TOPLEFT", bx, y); b:SetScript("OnClick", a.fn); bx = bx + 180
      end
    end
    if bx > 26 then y = y - 42 end
    for _, a in ipairs(acts) do
      if a.type == "toggle" then
        local r = row(y, 40)
        local t = font(r, "GameFontHighlight", C.text[1], C.text[2], C.text[3]); t:SetPoint("LEFT", 12, 0); t:SetText(a.label)
        local s = toggleSwitch(r, function() return a.get() end, a.set); s:SetPoint("RIGHT", -12, 0)
        y = y - 46
      elseif a.type == "choice" then
        local r = row(y, 40)
        local t = font(r, "GameFontHighlight", C.text[1], C.text[2], C.text[3]); t:SetPoint("LEFT", 12, 0); t:SetText(a.label)
        local x = -12
        local btns = {}
        for k = #a.options, 1, -1 do
          local o = a.options[k]
          local b = flatButton(r, o[2], 96, 26); b:SetPoint("RIGHT", x, 0); x = x - 102
          btns[#btns + 1] = {b = b, v = o[1]}
        end
        local function paint() for _, e in ipairs(btns) do local on = a.get() == e.v; e.b.bg:SetColorTexture(on and C.accent[1] * 0.55 or 0.16, on and C.accent[2] * 0.55 or 0.13, on and C.accent[3] * 0.55 or 0.11) end end
        for _, e in ipairs(btns) do e.b:SetScript("OnClick", function() a.set(e.v); paint() end); e.b:SetScript("OnLeave", function() paint() end) end
        paint()
        y = y - 46
      end
    end
  elseif not RT:Enabled(key) then
    local r = row(y, 36); local t = font(r, "GameFontHighlight", C.dim[1], C.dim[2], C.dim[3]); t:SetPoint("LEFT", 12, 0); t:SetText("El módulo está apagado. Actívalo y recarga la interfaz.")
    y = y - 46
  end
  -- comandos
  if m.cmds then
    y = section("Comandos", y - 4)
    for _, c in ipairs(m.cmds) do
      local r = row(y, 28)
      local a = font(r, "GameFontNormal", C.gold[1], C.gold[2], C.gold[3]); a:SetPoint("LEFT", 12, 0); a:SetText(c[1])
      local b = font(r, "GameFontHighlightSmall", C.text[1], C.text[2], C.text[3]); b:SetPoint("LEFT", 230, 0); b:SetText(c[2])
      y = y - 32
    end
  end
  if m.note then
    local nf = keep(CreateFrame("Frame", nil, content)); nf:SetPoint("TOPLEFT", 28, y - 6); nf:SetPoint("TOPRIGHT", -28, y - 6); nf:SetHeight(30)
    local nt = font(nf, "GameFontHighlightSmall", C.dim[1], C.dim[2], C.dim[3]); nt:SetPoint("TOPLEFT"); nt:SetPoint("TOPRIGHT"); nt:SetJustifyH("LEFT"); nt:SetText(m.note)
    y = y - 40
  end
  return y
end

-------------------------------------------------------------------------------
-- Barra lateral
-------------------------------------------------------------------------------
local function sideItem(parent, y, label, icon, key, power)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(SIDE, 30); b:SetPoint("TOPLEFT", 0, y)
  b.sel = tex(b, "BACKGROUND", 1, 1, 1); b.sel:SetAllPoints(); gradient(b.sel, "HORIZONTAL", {C.accent[1], C.accent[2], C.accent[3], 0.28}, {C.accent[1], C.accent[2], C.accent[3], 0}); b.sel:Hide()
  b.bar = tex(b, "ARTWORK", C.accent[1], C.accent[2], C.accent[3]); b.bar:SetSize(3, 30); b.bar:SetPoint("LEFT"); b.bar:Hide()
  local hl = tex(b, "HIGHLIGHT", 1, 1, 1, 0.05); hl:SetAllPoints()
  local x = 20
  if icon then local i = b:CreateTexture(nil, "ARTWORK"); i:SetTexture(icon); i:SetSize(20, 20); i:SetPoint("LEFT", 18, 0); i:SetTexCoord(0.07, 0.93, 0.07, 0.93); x = 46 end
  b.text = font(b, "GameFontHighlight", C.text[1], C.text[2], C.text[3]); b.text:SetPoint("LEFT", x, 0); b.text:SetText(label)
  b.pw = false
  if power then
    b.pw = b:CreateTexture(nil, "OVERLAY"); b.pw:SetSize(10, 10); b.pw:SetPoint("RIGHT", -16, 0); b.pw:SetTexture("Interface\\COMMON\\Indicator-Green")
  end
  b.key = key
  b:SetScript("OnClick", function() RT:Select(key) end)
  sideItems[#sideItems + 1] = b
  return b
end

function RT:RefreshSide()
  for _, b in ipairs(sideItems) do
    local on = b.key == selected
    b.sel:SetShown(on); b.bar:SetShown(on)
    b.text:SetTextColor(on and 1 or C.text[1], on and 1 or C.text[2], on and 1 or C.text[3])
    if b.pw then b.pw:SetTexture(RT:Enabled(b.key) and "Interface\\COMMON\\Indicator-Green" or "Interface\\COMMON\\Indicator-Red") end
  end
end

-- devuelve la ventana del módulo a su sitio
function RT:RestoreEmbedded()
  local f = embedded; if not f then return end
  embedded = nil
  f:Hide(); f:SetParent(UIParent); f:SetFrameStrata(f.origStrata or "HIGH"); f:SetScale(RT.uiScale or 1)
  if f.close then f.close:Show() end
  if infoBtn then infoBtn:Hide() end
  f.docked = false
  f:ClearAllPoints()
  local p = f.dbpos and f.dbpos.pos
  if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER") end
  if holder then holder:Hide() end
  if scroller then scroller:Show() end
end

-- abre la ventana de un módulo dentro del menú, a la derecha de la barra lateral
-- (si el menú está cerrado, se abre como ventana normal)
function RT:OpenHere(frameName, opener, force)
  if not (menu and menu:IsShown()) then opener(); return end
  local key = selected
  self:RestoreEmbedded()
  local f = _G[frameName]
  if force or not (f and f:IsShown()) then opener() end
  f = _G[frameName]; if not f then return end
  f.origStrata = f.origStrata or f:GetFrameStrata()
  f:SetParent(holder); f:SetFrameStrata(menu:GetFrameStrata()); f:SetFrameLevel(menu:GetFrameLevel() + 10)
  -- que quepa entero en la zona de contenido (y la llene): escala propia según su tamaño
  local hw, hh = holder:GetWidth() - 24, holder:GetHeight() - 24
  local fs = math.min(hw / f:GetWidth(), hh / f:GetHeight(), 1.5)
  if fs <= 0 or fs ~= fs then fs = 1 end
  f:SetScale(fs)
  f:ClearAllPoints(); f:SetPoint("TOP", holder, "TOP", 0, -12 / fs)
  f.docked = true
  if f.close then f.close:Hide() end
  f:Show(); scroller:Hide(); holder:Show()
  -- botón «info» al lado del título: la ficha del módulo (activar, descripción, comandos)
  if not infoBtn then
    infoBtn = CreateFrame("Button", nil, holder)
    infoBtn:SetSize(52, 20)
    infoBtn.bg = tex(infoBtn, "BACKGROUND", C.panel[1], C.panel[2], C.panel[3], 1); infoBtn.bg:SetAllPoints()
    local bd = tex(infoBtn, "BORDER", C.line[1], C.line[2], C.line[3], 1); bd:SetPoint("TOPLEFT", -1, 1); bd:SetPoint("BOTTOMRIGHT", 1, -1)
    infoBtn.bg:SetDrawLayer("ARTWORK")
    local hl = tex(infoBtn, "HIGHLIGHT", 1, 1, 1, 0.08); hl:SetAllPoints()
    local t = font(infoBtn, "GameFontHighlightSmall", C.text[1], C.text[2], C.text[3]); t:SetPoint("CENTER"); t:SetText("Info")
    infoBtn:SetScript("OnClick", function() RT:Select(selected, true) end)
    infoBtn:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText("Ficha del módulo", 1, 1, 1); GameTooltip:AddLine("Activarlo o apagarlo, qué hace y sus comandos.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
    infoBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  infoBtn:SetParent(f.header or f)
  infoBtn:SetFrameLevel((f:GetFrameLevel() or 1) + 30)
  infoBtn:ClearAllPoints()
  if f.title then infoBtn:SetPoint("LEFT", f.title, "LEFT", (f.title:GetStringWidth() or 60) + 12, 0) else infoBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -10, -10) end
  infoBtn:Show()
  embedded = f
  selected = key; self:RefreshSide()
end

-- info = true enseña la ficha; si no, los módulos con ventana se abren directamente
function RT:Select(key, info)
  self:RestoreEmbedded()
  selected = key
  local m = key ~= "home" and RT.modules[key]
  if not info and m and m.embed and m.running and m.actions then
    local ok, acts = pcall(m.actions)
    local a = ok and acts and acts[1]
    if a and a.type == "button" and a.fn then
      showModule(key) -- la ficha queda debajo por si la ventana no se puede abrir
      content:SetHeight(400)
      a.fn()
      if embedded then return end
    end
  end
  local y = (key == "home") and showHome() or showModule(key)
  content:SetHeight(math.max(1, -(y or -400) + 16))
  scroller:SetVerticalScroll(0); scroller.Update()
  self:RefreshSide()
end

-- lo más grande que cabe en pantalla
local function maxScale()
  return math.max(0.5, math.min(UIParent:GetWidth() / W, UIParent:GetHeight() / H))
end

local function build()
  menu = CreateFrame("Frame", "RajneeToolsMenu", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  menu:SetSize(W, H); menu:SetPoint("CENTER"); menu:SetFrameStrata("HIGH"); menu:SetToplevel(true)
  menu:SetMovable(true); menu:EnableMouse(true); menu:RegisterForDrag("LeftButton"); menu:SetClampedToScreen(true)
  menu:SetScript("OnDragStart", menu.StartMoving); menu:SetScript("OnDragStop", menu.StopMovingOrSizing)
  if menu.SetBackdrop then
    menu:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1})
    menu:SetBackdropColor(C.bg[1], C.bg[2], C.bg[3], 0.97); menu:SetBackdropBorderColor(C.line[1], C.line[2], C.line[3], 1)
  end
  tinsert(UISpecialFrames, "RajneeToolsMenu")

  -- barra lateral
  local side = CreateFrame("Frame", nil, menu); side:SetPoint("TOPLEFT", 1, -1); side:SetPoint("BOTTOMLEFT", 1, 1); side:SetWidth(SIDE)
  local sbg = tex(side, "BACKGROUND", 1, 1, 1); sbg:SetAllPoints(); gradient(sbg, "VERTICAL", {0.07, 0.06, 0.05, 1}, {0.13, 0.10, 0.08, 1})
  local sl = tex(side, "ARTWORK", C.line[1], C.line[2], C.line[3]); sl:SetWidth(1); sl:SetPoint("TOPRIGHT"); sl:SetPoint("BOTTOMRIGHT")
  -- logo
  local logo = side:CreateTexture(nil, "ARTWORK"); logo:SetTexture(RT.media .. "logo"); logo:SetSize(56, 56); logo:SetPoint("TOPLEFT", 18, -16)
  local t1 = font(side, "GameFontNormalHuge", C.gold[1], C.gold[2], C.gold[3], 22); t1:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -6); t1:SetText("RAJNEE")
  local t2 = font(side, "GameFontNormalLarge", C.text[1], C.text[2], C.text[3], 15); t2:SetPoint("TOPLEFT", t1, "BOTTOMLEFT", 2, -2); t2:SetText("T O O L S")
  local sep = tex(side, "ARTWORK", 1, 1, 1); sep:SetHeight(1); sep:SetPoint("TOPLEFT", 14, -86); sep:SetPoint("TOPRIGHT", -14, -86)
  gradient(sep, "HORIZONTAL", {C.accent[1], C.accent[2], C.accent[3], 0}, {C.accent[1], C.accent[2], C.accent[3], 0.8})

  local y = -100
  sideItem(side, y, "Inicio", "Interface\\Icons\\INV_Misc_Gear_01", "home"); y = y - 40
  local mh = font(side, "GameFontNormal", C.accent[1], C.accent[2], C.accent[3]); mh:SetPoint("TOPLEFT", 18, y); mh:SetText("Módulos"); y = y - 24
  for _, key in ipairs(RT:List()) do
    local m = RT.modules[key]
    sideItem(side, y, m.name, m.icon, key, true); y = y - 32
  end
  local ver = font(side, "GameFontDisableSmall"); ver:SetPoint("BOTTOMLEFT", 16, 12); ver:SetText("v" .. RT.version .. " · WoW Forever")

  -- zona de contenido
  scroller = RT.UI.Scroll(menu)
  scroller:SetPoint("TOPLEFT", side, "TOPRIGHT", 0, 0); scroller:SetPoint("BOTTOMRIGHT", -1, 57)
  content = scroller.child
  content:SetWidth(W - SIDE - 10)
  -- donde se abren los módulos con ventana propia (Teclas, Despensa, Tier…)
  holder = CreateFrame("Frame", nil, menu)
  holder:SetPoint("TOPLEFT", side, "TOPRIGHT", 0, 0); holder:SetPoint("BOTTOMRIGHT", -1, 57)
  holder:Hide()
  menu:HookScript("OnHide", function() RT:RestoreEmbedded() end)
  -- pie
  local foot = CreateFrame("Frame", nil, menu); foot:SetPoint("BOTTOMLEFT", side, "BOTTOMRIGHT", 0, 0); foot:SetPoint("BOTTOMRIGHT", -1, 1); foot:SetHeight(56)
  local fl = tex(foot, "ARTWORK", C.line[1], C.line[2], C.line[3]); fl:SetHeight(1); fl:SetPoint("TOPLEFT"); fl:SetPoint("TOPRIGHT")
  local rl = flatButton(foot, "Recargar interfaz", 170, 30); rl:SetPoint("LEFT", 20, 0); rl:SetScript("OnClick", ReloadUI)
  local cl = flatButton(foot, "Cerrar", 150, 30); cl:SetPoint("RIGHT", -20, 0); cl:SetScript("OnClick", function() menu:Hide() end)
  local x = CreateFrame("Button", nil, menu, "UIPanelCloseButton"); x:SetPoint("TOPRIGHT", -2, -2)
  -- tamaño: botones − y + (y Ctrl + rueda del ratón sobre el menú)
  local szl = font(foot, "GameFontHighlight"); szl:SetWidth(120); szl:SetJustifyH("CENTER")
  local minus = flatButton(foot, "−", 34, 30); local plus = flatButton(foot, "+", 34, 30)
  szl:SetPoint("CENTER", -40, 0)
  minus:SetPoint("RIGHT", szl, "LEFT", -6, 0); plus:SetPoint("LEFT", szl, "RIGHT", 6, 0)
  minus.text:SetText("-")
  local function label() szl:SetText(("Tamaño %d%%"):format(math.floor((RT.uiScale or 1) * 100 + 0.5))) end
  local function step(d) RT:SetUIScale(math.floor(((RT.uiScale or 1) + d) * 20 + 0.5) / 20); label() end
  minus:SetScript("OnClick", function() step(-0.05) end)
  plus:SetScript("OnClick", function() step(0.05) end)
  local big = flatButton(foot, "Máximo", 90, 30); big:SetPoint("LEFT", plus, "RIGHT", 12, 0)
  big:SetScript("OnClick", function() RT:SetUIScale(maxScale()); label() end)
  big:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Lo más grande que cabe en tu pantalla", 1, 1, 1); GameTooltip:Show() end)
  big:HookScript("OnLeave", function() GameTooltip:Hide() end)
  local norm = flatButton(foot, "100%", 70, 30); norm:SetPoint("LEFT", big, "RIGHT", 6, 0)
  norm:SetScript("OnClick", function() RT:SetUIScale(1); label() end)
  menu:EnableMouseWheel(true)
  menu:SetScript("OnMouseWheel", function(_, delta) if IsControlKeyDown() then step(delta * 0.05) end end)
  menu:HookScript("OnShow", label)
  label()
  RT:Select("home")
  menu:Hide() -- se crea oculto; ToggleMenu lo abre
end

-- escala de todo Rajnee Tools: menú y ventanas sueltas
function RT:SetUIScale(v)
  v = math.max(0.5, math.min(v, maxScale()))
  RT.uiScale = v
  RajneeToolsDB = RajneeToolsDB or {}
  RajneeToolsDB.uiScale = v
  if menu then menu:SetScale(v); menu:ClearAllPoints(); menu:SetPoint("CENTER") end
  for _, f in ipairs(RT.UI.windows or {}) do if not f.docked then f:SetScale(v) end end
end

function RT:ToggleMenu()
  if not menu then
    build()
    RajneeToolsDB = RajneeToolsDB or {}
    RT:SetUIScale(RajneeToolsDB.uiScale or math.min(1, maxScale() * 0.95))
  end
  if menu:IsShown() then menu:Hide() else menu:Show(); RT:Select(selected) end
end
