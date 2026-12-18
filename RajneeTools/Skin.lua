-- Rajnee Tools · piezas visuales comunes (ventanas planas, fuente Barlow, iconos con zoom, monedas)
local RT = RajneeTools
local C = RT.C
local UI = {}
RT.UI = UI

UI.FONT = RT.media .. "fonts\\Barlow-Medium.ttf"
UI.FONTB = RT.media .. "fonts\\Barlow-Bold.ttf"
UI.Q = { -- colores de calidad
  [0] = {0.62, 0.62, 0.62}, [1] = {1, 1, 1}, [2] = {0.12, 1, 0}, [3] = {0.25, 0.55, 1}, [4] = {0.70, 0.35, 1}, [5] = {1, 0.5, 0},
}

local floor, max, min = math.floor, math.max, math.min

-- Familias de fuente: Barlow para el alfabeto latino y las del juego para el ruso, coreano y chino
-- (Barlow no tiene cirílico: sin esto los nombres rusos salen como cuadraditos)
local families = {}
local function family(size, bold)
  if not CreateFontFamily then return nil end
  size = math.floor(size or 12)
  local key = (bold and "B" or "R") .. size
  if families[key] ~= nil then return families[key] or nil end
  local ok, f = pcall(CreateFontFamily, "RajneeToolsFont" .. key, {
    {alphabet = "roman", file = bold and UI.FONTB or UI.FONT, height = size, flags = ""},
    {alphabet = "russian", file = "Fonts\\FRIZQT___CYR.TTF", height = size, flags = ""},
    {alphabet = "korean", file = "Fonts\\2002.TTF", height = size, flags = ""},
    {alphabet = "simplifiedchinese", file = "Fonts\\ARKai_T.ttf", height = size, flags = ""},
    {alphabet = "traditionalchinese", file = "Fonts\\blei00d.TTF", height = size, flags = ""},
  })
  families[key] = (ok and f) or false
  return families[key] or nil
end
local function applyFont(fs, size, bold)
  local fam = family(size, bold)
  if fam then fs:SetFontObject(fam) return end
  local ok = fs:SetFont(bold and UI.FONTB or UI.FONT, size or 12, "")
  if ok == false then fs:SetFontObject(bold and "GameFontNormal" or "GameFontHighlight") end
end

-- Texto con la fuente del addon (si no carga, la del juego)
function UI.Text(parent, size, bold, color, layer)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY")
  applyFont(fs, size, bold)
  fs:SetShadowOffset(1, -1); fs:SetShadowColor(0, 0, 0, 0.85)
  local c = color or C.text
  fs:SetTextColor(c[1], c[2], c[3])
  fs:SetJustifyH("LEFT")
  return fs
end
function UI.SetFont(fs, size, bold) applyFont(fs, size, bold) end

function UI.Solid(parent, layer, c, a)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND")
  t:SetColorTexture(c[1], c[2], c[3], a or 1)
  return t
end

function UI.Gradient(t, dir, c1, a1, c2, a2)
  t:SetColorTexture(1, 1, 1, 1)
  if t.SetGradient and CreateColor then
    t:SetGradient(dir, CreateColor(c1[1], c1[2], c1[3], a1 or 1), CreateColor(c2[1], c2[2], c2[3], a2 or 1))
  elseif t.SetGradientAlpha then
    t:SetGradientAlpha(dir, c1[1], c1[2], c1[3], a1 or 1, c2[1], c2[2], c2[3], a2 or 1)
  end
end

-- Borde de 1 px con texturas (no depende de BackdropTemplate)
function UI.Border(f, c, a, layer)
  c = c or C.line
  local t = {}
  for i = 1, 4 do t[i] = f:CreateTexture(nil, layer or "BORDER"); t[i]:SetColorTexture(c[1], c[2], c[3], a or 1) end
  t[1]:SetPoint("TOPLEFT"); t[1]:SetPoint("TOPRIGHT"); t[1]:SetHeight(1)
  t[2]:SetPoint("BOTTOMLEFT"); t[2]:SetPoint("BOTTOMRIGHT"); t[2]:SetHeight(1)
  t[3]:SetPoint("TOPLEFT"); t[3]:SetPoint("BOTTOMLEFT"); t[3]:SetWidth(1)
  t[4]:SetPoint("TOPRIGHT"); t[4]:SetPoint("BOTTOMRIGHT"); t[4]:SetWidth(1)
  f.borderTex = t
  f.SetBorderColor = function(_, r, g, b, al) for _, x in ipairs(t) do x:SetColorTexture(r, g, b, al or 1) end end
  return t
end

-- Icono con zoom (sin el borde gris de Blizzard) y marco fino oscuro
function UI.Icon(parent, size)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(size, size)
  UI.Solid(f, "BACKGROUND", {0, 0, 0}, 1):SetAllPoints()
  f.tex = f:CreateTexture(nil, "ARTWORK")
  f.tex:SetPoint("TOPLEFT", 1, -1); f.tex:SetPoint("BOTTOMRIGHT", -1, 1)
  f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  f.count = UI.Text(f, max(10, floor(size * 0.38)), true, {1, 1, 1})
  f.count:SetPoint("BOTTOMRIGHT", -1, 1); f.count:SetJustifyH("RIGHT")
  f.SetIcon = function(self, tx) self.tex:SetTexture(tx or 134400) end
  f.SetDesaturated = function(self, v) if self.tex.SetDesaturated then self.tex:SetDesaturated(v) end end
  return f
end

-- Monedas con icono: 3g 29s → [3 oro][29 plata]
local GOLD = "|TInterface\\MoneyFrame\\UI-GoldIcon:%d:%d:2:0|t"
local SILV = "|TInterface\\MoneyFrame\\UI-SilverIcon:%d:%d:2:0|t"
local COPP = "|TInterface\\MoneyFrame\\UI-CopperIcon:%d:%d:2:0|t"
function UI.Money(c, sz)
  if not c then return nil end
  sz = sz or 12
  c = floor(c + 0.5)
  local g, s, cp = floor(c / 10000), floor((c % 10000) / 100), c % 100
  local out = {}
  if g > 0 then out[#out + 1] = "|cffffffff" .. (g >= 1000 and BreakUpLargeNumbers and BreakUpLargeNumbers(g) or g) .. "|r" .. GOLD:format(sz, sz) end
  if s > 0 and g < 100 then out[#out + 1] = "|cffffffff" .. s .. "|r" .. SILV:format(sz, sz) end
  if g == 0 and (cp > 0 or s == 0) then out[#out + 1] = "|cffffffff" .. cp .. "|r" .. COPP:format(sz, sz) end
  return table.concat(out, " ")
end

-- Botón plano
function UI.Button(parent, label, w, h, size)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w or 120, h or 24)
  b.bg = UI.Solid(b, "BACKGROUND", {0.16, 0.13, 0.11}); b.bg:SetAllPoints()
  UI.Border(b, C.line)
  b.text = UI.Text(b, size or 12, false); b.text:SetPoint("CENTER"); b.text:SetJustifyH("CENTER"); b.text:SetText(label or "")
  b.SetText = function(self, t) self.text:SetText(t) end
  b.SetActive = function(self, on)
    self.active = on
    if on then self.bg:SetColorTexture(C.accent[1] * 0.5, C.accent[2] * 0.5, C.accent[3] * 0.5); self.text:SetTextColor(1, 1, 1)
    else self.bg:SetColorTexture(0.16, 0.13, 0.11); self.text:SetTextColor(C.text[1], C.text[2], C.text[3]) end
  end
  b:SetScript("OnEnter", function(self) self:SetBorderColor(C.accent[1], C.accent[2], C.accent[3]); if self.tip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.tip, 1, 1, 1, 1, true); GameTooltip:Show() end end)
  b:SetScript("OnLeave", function(self) self:SetBorderColor(C.line[1], C.line[2], C.line[3]); if self.tip then GameTooltip:Hide() end end)
  return b
end

-- Grupo de botones excluyentes (pestañas pequeñas)
-- Deslizador: barra con un tirador que se arrastra (o clic en la barra, o rueda del ratón).
-- onChange(v) mientras se mueve; onDone(v) al soltar. fmt(v) para el texto de la derecha.
function UI.Slider(parent, w, minV, maxV, step, value, onChange, onDone, fmt)
  local s = CreateFrame("Slider", nil, parent)
  s:SetOrientation("HORIZONTAL"); s:SetSize(w, 18)
  s:EnableMouse(true); s:EnableMouseWheel(true)
  s:SetHitRectInsets(-4, -4, -6, -6)
  local track = s:CreateTexture(nil, "BACKGROUND"); track:SetHeight(6); track:SetPoint("LEFT"); track:SetPoint("RIGHT"); track:SetColorTexture(0.25, 0.21, 0.18, 1)
  s.fill = s:CreateTexture(nil, "BORDER"); s.fill:SetHeight(6); s.fill:SetPoint("LEFT"); s.fill:SetColorTexture(C.accent[1] * 0.7, C.accent[2] * 0.7, C.accent[3] * 0.7, 1)
  local th = s:CreateTexture(nil, "OVERLAY"); th:SetSize(12, 18); th:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
  s:SetThumbTexture(th)
  s:SetMinMaxValues(minV, maxV); s:SetValueStep(step); if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
  s.label = UI.Text(parent, 11, true); s.label:SetPoint("LEFT", s, "RIGHT", 10, 0)
  s.lo, s.hi = minV, maxV
  local function paint(v)
    local lo, hi = s.lo, s.hi
    s.fill:SetWidth(math.max(1, (w) * ((v - lo) / math.max(0.0001, hi - lo))))
    s.label:SetText(fmt and fmt(v) or tostring(v))
  end
  s:SetScript("OnValueChanged", function(self, v) v = math.floor(v / step + 0.5) * step; paint(v); if onChange then onChange(v) end end)
  s:SetScript("OnMouseUp", function(self) if onDone and self:GetValue() then onDone(math.floor(self:GetValue() / step + 0.5) * step) end end)
  s:SetScript("OnMouseWheel", function(self, d)
    local v = math.max(self.lo, math.min(self.hi, (self:GetValue() or self.lo) + d * step))
    self:SetValue(v); if onDone then onDone(v) end
  end)
  s:SetValue(value); paint(value)
  function s:SetRange(lo, hi, v) self.lo, self.hi = lo, hi; self:SetMinMaxValues(lo, hi); if v then self:SetValue(v) end; paint(v or self:GetValue() or lo) end
  return s
end

function UI.Segment(parent, options, get, set, w, h)
  local f = CreateFrame("Frame", nil, parent)
  f.btns = {}
  local x = 0
  for i, o in ipairs(options) do
    local b = UI.Button(f, o[2], w or 70, h or 20, 11)
    b:SetPoint("LEFT", x, 0); x = x + (w or 70) - 1
    b.value = o[1]
    b:SetScript("OnClick", function() set(o[1]); f:Refresh() end)
    f.btns[i] = b
  end
  f:SetSize(x + 1, h or 20)
  function f:Refresh() for _, b in ipairs(self.btns) do b:SetActive(get() == b.value) end end
  f:Refresh()
  return f
end

-- Ventana: fondo oscuro cálido, cabecera con icono y título, cruz, arrastrable, ESC
-- opts = {title, sub, icon, db (tabla donde guardar la posición), parent, strata}
function UI.Window(name, w, h, opts)
  opts = opts or {}
  local f = CreateFrame("Frame", name, opts.parent or UIParent)
  f:SetSize(w, h)
  UI.windows = UI.windows or {}
  table.insert(UI.windows, f)
  local sc = RT.uiScale or (RajneeToolsDB and RajneeToolsDB.uiScale)
  if sc then f:SetScale(sc) end
  f:SetFrameStrata(opts.strata or "HIGH"); f:SetToplevel(true)
  f:EnableMouse(true); f:SetClampedToScreen(true)
  f.bg = UI.Solid(f, "BACKGROUND", C.bg, 0.97); f.bg:SetAllPoints()
  UI.Border(f, C.line)
  -- cabecera
  local hd = CreateFrame("Frame", nil, f)
  hd:SetPoint("TOPLEFT", 1, -1); hd:SetPoint("TOPRIGHT", -1, -1); hd:SetHeight(opts.headerH or 38)
  local g = hd:CreateTexture(nil, "BACKGROUND"); g:SetAllPoints()
  UI.Gradient(g, "VERTICAL", {0.10, 0.08, 0.07}, 1, {0.20, 0.15, 0.11}, 1)
  local ln = UI.Solid(hd, "ARTWORK", C.accent, 0.55); ln:SetHeight(1); ln:SetPoint("BOTTOMLEFT"); ln:SetPoint("BOTTOMRIGHT")
  local x = 12
  if opts.icon then
    f.icon = UI.Icon(hd, 24); f.icon:SetPoint("LEFT", 9, 0); f.icon:SetIcon(opts.icon); x = 40
  end
  f.title = UI.Text(hd, 15, true, {1, 1, 1}); f.title:SetPoint("LEFT", x, opts.sub and 6 or 0); f.title:SetText(opts.title or "")
  f.sub = UI.Text(hd, 10, false, C.dim); f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -1); f.sub:SetText(opts.sub or "")
  -- cerrar
  local cl = CreateFrame("Button", nil, hd)
  cl:SetSize(22, 22); cl:SetPoint("RIGHT", -8, 0)
  cl.x = UI.Text(cl, 16, true, C.dim); cl.x:SetPoint("CENTER", 0, 1); cl.x:SetText("×")
  cl:SetScript("OnEnter", function() cl.x:SetTextColor(1, 0.4, 0.35) end)
  cl:SetScript("OnLeave", function() cl.x:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
  cl:SetScript("OnClick", function() f:Hide() end)
  f.header, f.close = hd, cl
  -- cuerpo
  f.body = CreateFrame("Frame", nil, f)
  f.body:SetPoint("TOPLEFT", hd, "BOTTOMLEFT", 0, 0); f.body:SetPoint("BOTTOMRIGHT", -1, 1)
  -- mover
  if opts.movable ~= false then
    f:SetMovable(true); hd:EnableMouse(true); hd:RegisterForDrag("LeftButton")
    hd:SetScript("OnDragStart", function() if not f.docked then f:StartMoving() end end)
    hd:SetScript("OnDragStop", function()
      f:StopMovingOrSizing()
      if opts.db then local p, _, rp, px, py = f:GetPoint(); opts.db.pos = {p, rp, px, py} end
    end)
  end
  f.dbpos = opts.db
  if opts.db and opts.db.pos then local p = opts.db.pos; f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) elseif not opts.noPoint then f:SetPoint("CENTER") end
  if name and opts.esc ~= false then tinsert(UISpecialFrames, name) end
  f:Hide()
  return f
end

-- Pie de ventana con texto pequeño
function UI.Footer(f, h)
  local ft = CreateFrame("Frame", nil, f)
  ft:SetPoint("BOTTOMLEFT", 1, 1); ft:SetPoint("BOTTOMRIGHT", -1, 1); ft:SetHeight(h or 24)
  UI.Solid(ft, "BACKGROUND", {0.10, 0.085, 0.07}, 1):SetAllPoints()
  local ln = UI.Solid(ft, "ARTWORK", C.line, 1); ln:SetHeight(1); ln:SetPoint("TOPLEFT"); ln:SetPoint("TOPRIGHT")
  ft.text = UI.Text(ft, 10, false, C.dim); ft.text:SetPoint("LEFT", 10, 0); ft.text:SetPoint("RIGHT", -10, 0)
  return ft
end

-- Zona con scroll y barra fina (rueda del ratón)
function UI.Scroll(parent)
  local sf = CreateFrame("ScrollFrame", nil, parent)
  local child = CreateFrame("Frame", nil, sf)
  child:SetSize(1, 1); sf:SetScrollChild(child)
  sf:EnableMouseWheel(true)
  local bar = CreateFrame("Frame", nil, sf)
  bar:SetPoint("TOPRIGHT", -2, -2); bar:SetPoint("BOTTOMRIGHT", -2, 2); bar:SetWidth(3)
  UI.Solid(bar, "BACKGROUND", C.line, 0.35):SetAllPoints()
  local thumb = UI.Solid(bar, "ARTWORK", C.accent, 0.85); thumb:SetWidth(3)
  local function upd()
    local h = sf:GetHeight() or 0
    local ch = child:GetHeight() or 0
    local mx = max(0, ch - h)
    local cur = min(sf:GetVerticalScroll() or 0, mx)
    if mx <= 0 or h <= 0 then bar:Hide(); if (sf:GetVerticalScroll() or 0) > 0 then sf:SetVerticalScroll(0) end return end
    bar:Show()
    local th = max(20, h * h / ch)
    thumb:SetHeight(th); thumb:ClearAllPoints(); thumb:SetPoint("TOP", bar, "TOP", 0, -(h - 4 - th) * cur / mx)
  end
  sf:SetScript("OnMouseWheel", function(self, d)
    local mx = max(0, (child:GetHeight() or 0) - (self:GetHeight() or 0))
    self:SetVerticalScroll(max(0, min(mx, (self:GetVerticalScroll() or 0) - d * 44))); upd()
  end)
  sf:SetScript("OnSizeChanged", function(_, w) if w and w > 0 then child:SetWidth(w - 8) end upd() end)
  sf.child, sf.Update = child, upd
  return sf
end

-- Recuento de un objeto: bolsas y total (bolsas + banco; el banco, de la última vez que lo abriste)
function UI.Count(id)
  if not id then return 0, 0 end
  local f = (C_Item and C_Item.GetItemCount) or GetItemCount
  if not f then return 0, 0 end
  local ok1, bags = pcall(f, id)
  bags = (ok1 and bags) or 0
  local bank
  if RT.bankOpen then
    local ok2, all = pcall(f, id, true)
    bank = math.max(0, ((ok2 and all) or bags) - bags)
  else
    bank = (RajneeCharDB and RajneeCharDB.bank and RajneeCharDB.bank[id]) or 0
  end
  return bags, bags + bank
end

-- Nivel de una profesión (por nombre en inglés o español); nil si no la tiene
function RT:Skill(...)
  local names = {...}
  -- 1) la lista de habilidades (si la sección de profesiones no está plegada)
  if GetNumSkillLines and GetSkillLineInfo then
    local want = {}
    for _, n in ipairs(names) do want[n:lower()] = true end
    for i = 1, GetNumSkillLines() do
      local name, isHeader, _, rank = GetSkillLineInfo(i)
      if name and not isHeader and want[name:lower()] then return rank or 1 end
    end
  end
  -- 2) el hechizo de la profesión en el libro (funciona aunque la lista esté plegada)
  for _, n in ipairs(names) do
    if C_Spell and C_Spell.GetSpellInfo then local ok, info = pcall(C_Spell.GetSpellInfo, n); if ok and info then return 1 end end
    if GetSpellInfo then local ok, nm = pcall(GetSpellInfo, n); if ok and nm then return 1 end end
  end
  return nil
end

-- Precio de subasta de un objeto (Auctionator o TSM), en cobre
function RT:AHPrice(id, link)
  if not id then return nil end
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if A then
    if link and A.GetAuctionPriceByItemLink then local ok, v = pcall(A.GetAuctionPriceByItemLink, "RajneeTools", link); if ok and v then return v end end
    if A.GetAuctionPriceByItemID then local ok, v = pcall(A.GetAuctionPriceByItemID, "RajneeTools", id); if ok and v then return v end end
  end
  if TSM_API and TSM_API.GetCustomPriceValue then
    for _, src in ipairs({"dbmarket", "dbminbuyout"}) do local ok, v = pcall(TSM_API.GetCustomPriceValue, src, "i:" .. id); if ok and v then return v end end
  end
end
