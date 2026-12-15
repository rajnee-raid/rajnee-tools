-- Rajnee Tools · Recordatorios: tus consumibles de banda.
-- Fuera de combate (en banda, o donde elijas) enseña los iconos de los consumibles cuyo efecto no
-- llevas puesto. Clic en el icono y lo usas. En gris si no te queda ninguno. Debajo, lo que hace.
local RT = RajneeTools
RT:ModuleBody("buffs", function()
local UI, C = RT.UI, RT.C
local DB

local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function GIII(x) local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant; return f(x) end
local function itemSpell(id)
  local f = (C_Item and C_Item.GetItemSpell) or GetItemSpell
  if not f then return end
  local ok, name, sid = pcall(f, id)
  if ok then return name, sid end
end
local function count(id)
  local f = (C_Item and C_Item.GetItemCount) or GetItemCount
  return f and (f(id) or 0) or 0
end

-- texto corto de lo que hace, sacado de su «Use:»
local SHORT = {
  {"maximum health", "HP"}, {"health", "HP"}, {"maximum mana", "Mana"}, {"mana every 5", "MP5"}, {"mana per 5", "MP5"},
  {"spell damage", "SP"}, {"damage and healing done by magical spells", "SP"}, {"magical spells", "SP"}, {"fire spell", "Fire SP"},
  {"frost spell", "Frost SP"}, {"arcane", "Arcane SP"}, {"intellect", "Int"}, {"spirit", "Spi"}, {"stamina", "Sta"},
  {"agility", "Agi"}, {"strength", "Str"}, {"attack power", "AP"}, {"armor", "Armor"}, {"critical", "Crit"}, {"resistance", "Res"},
}
local function useText(id)
  local lines = {}
  if C_TooltipInfo and C_TooltipInfo.GetItemByID then
    local ok, d = pcall(C_TooltipInfo.GetItemByID, id)
    if ok and d and d.lines then for _, l in ipairs(d.lines) do if l.leftText then lines[#lines + 1] = l.leftText end end end
  end
  for _, t in ipairs(lines) do
    local u = t:match("^Use: (.+)")
    if u then return u end
  end
end
-- un recordatorio puede valer con varios objetos (Lobster Stew o Baked Salmon)
local function ids(e) local t = {e.id}; for _, a in ipairs(e.alts or {}) do t[#t + 1] = a end; return t end
local function total(e) local n = 0; for _, id in ipairs(ids(e)) do n = n + count(id) end; return n end
local function pick(e) for _, id in ipairs(ids(e)) do if count(id) > 0 then return id end end; return e.id end

-- texto del tooltip de un buff (para buscar «28», «spell damage»…)
local function buffText(i)
  if C_TooltipInfo and C_TooltipInfo.GetUnitBuff then
    local ok, d = pcall(C_TooltipInfo.GetUnitBuff, "player", i)
    if ok and d and d.lines then
      local t = {}
      for _, l in ipairs(d.lines) do if l.leftText then t[#t + 1] = l.leftText end end
      return table.concat(t, " "):lower()
    end
  end
  return ""
end

local autoLabel
-- aceites y piedras: van al arma, no son un buff
local weaponCache = {}
local function isWeapon(e)
  if weaponCache[e.id] ~= nil then return weaponCache[e.id] end
  local u = useText(e.id)
  if not u then return false end
  local v = u:lower():find("weapon", 1, true) and true or false
  weaponCache[e.id] = v
  return v
end
-- ¿llevo puesto el efecto?
local function hasAura(e)
  if isWeapon(e) then
    -- con cualquier aceite o piedra en el arma me vale
    local mh = GetWeaponEnchantInfo and GetWeaponEnchantInfo()
    return mh and true or false
  end
  local want, text = {}, {}
  local custom = e.aura and e.aura ~= "" and e.aura:lower()
  if custom then want[custom] = true; text[#text + 1] = custom end
  local isFood
  for _, id in ipairs(ids(e)) do
    local sname, sid = itemSpell(id)
    if sname then
      want[sname:lower()] = true
      if sname == "Food" or sname == "Food & Drink" or sname:find("^Food") or sname:find("^Eat") then isFood = true end
    end
    if sid and C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID and C_UnitAuras.GetPlayerAuraBySpellID(sid) and not isFood then return true end
  end
  if isFood and not custom then
    want["well fed"] = true
    -- la comida da un buff con otro nombre: busco su número («+28 SP» → «28» en el texto del buff)
    local n = autoLabel(e.id):match("(%d+)")
    if n then text[#text + 1] = n end
  end
  for i = 1, 40 do
    local name
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
      local d = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL"); name = d and d.name
    elseif UnitBuff then name = UnitBuff("player", i) end
    if not name then break end
    local ln = name:lower()
    if want[ln] then return true end
    if ln ~= "food" and ln ~= "drink" and ln ~= "food & drink" and #text > 0 then
      local bt = ln .. " " .. buffText(i)
      for _, t in ipairs(text) do
        if bt:find(t, 1, true) and (not tonumber(t) or bt:find("%f[%d]" .. t .. "%f[%D]")) then return true end
      end
    end
  end
  return false
end

function autoLabel(id)
  local u = useText(id)
  if not u then return "" end
  local lu = u:lower()
  local n = lu:match("by (%d+)") or lu:match("(%d+)")
  if n then
    for _, s in ipairs(SHORT) do if lu:find(s[1], 1, true) then return "+" .. n .. " " .. s[2] end end
    return "+" .. n
  end
  return u:sub(1, 14)
end

-------------------------------------------------------------------------------
-- Barra de iconos (botones seguros: clic = usar el objeto)
-------------------------------------------------------------------------------
local bar, buttons = nil, {}
local SIZE = 40

local function inPlace()
  if DB.where == "always" then return true end
  local inInst, kind = IsInInstance()
  if DB.where == "party" then return inInst and (kind == "raid" or kind == "party") end
  return (IsInRaid and IsInRaid()) or (inInst and kind == "raid")
end

local function layout()
  if not bar or InCombatLockdown() then return end
  local show = DB.enabled ~= false and inPlace()
  local n = 0
  for _, e in ipairs(DB.list) do
    if show and not hasAura(e) then
      n = n + 1
      local b = buttons[n]
      if not b then
        b = CreateFrame("Button", "RajneeBuffButton" .. n, bar, "SecureActionButtonTemplate")
        b:SetSize(SIZE, SIZE)
        b:RegisterForClicks("AnyUp", "AnyDown")
        b.bg = UI.Solid(b, "BACKGROUND", {0, 0, 0}, 1); b.bg:SetAllPoints()
        b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetPoint("TOPLEFT", 1, -1); b.ic:SetPoint("BOTTOMRIGHT", -1, 1); b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.n = UI.Text(b, 11, true, {1, 1, 1}, "OVERLAY"); b.n:SetPoint("BOTTOMRIGHT", -2, 2)
        b.t = UI.Text(b, 11, true, {1, 0.82, 0.3}); b.t:SetPoint("TOP", b, "BOTTOM", 0, -3); b.t:SetWidth(SIZE + 40); b.t:SetJustifyH("CENTER")
        local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
        b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); pcall(GameTooltip.SetItemByID, GameTooltip, self.id); GameTooltip:Show() end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.confirm = CreateFrame("Frame", nil, b); b.confirm:SetAllPoints(); b.confirm:SetFrameLevel(b:GetFrameLevel() + 5)
        local cb = b.confirm:CreateTexture(nil, "OVERLAY"); cb:SetPoint("TOPLEFT", -3, 3); cb:SetPoint("BOTTOMRIGHT", 3, -3); cb:SetColorTexture(1, 0.82, 0.3, 0.35)
        local ct = UI.Text(b.confirm, 10, true, {1, 1, 1}, "OVERLAY"); ct:SetPoint("BOTTOM", b, "TOP", 0, 4); ct:SetText("¿Seguro? Clic otra vez")
        b.confirm:Hide()
        -- se arma solo en la fase del clic que usa el juego (pulsar o soltar), para que no se use de golpe
        b:SetScript("PostClick", function(self, _, down)
          if not self.flask or InCombatLockdown() then return end
          local phase = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
          if (down and true or false) ~= (phase and true or false) then return end
          if self.armed then
            self.armed = false; self.confirm:Hide(); self:SetAttribute("type", nil)
          else
            self.armed = true; self.confirm:Show(); self:SetAttribute("type", "item")
            C_Timer.After(4, function()
              if self.armed and not InCombatLockdown() then self.armed = false; self.confirm:Hide(); self:SetAttribute("type", nil) end
            end)
          end
        end)
        buttons[n] = b
      end
      local use = pick(e)
      b.id = use
      -- los frascos piden confirmación: primer clic arma, segundo (en 4 s) lo usa
      local flask = ((GII(use) or "") .. " " .. (useText(use) or "")):lower():find("flask", 1, true) and true or false
      b.flask, b.armed = flask, false
      b:SetAttribute("type", (not flask) and "item" or nil)
      b:SetAttribute("item", "item:" .. use)
      if b.confirm then b.confirm:Hide() end
      b:SetAttribute("target-slot", isWeapon(e) and 16 or nil) -- aceites: directamente al arma
      local ok, _, _, _, _, icon = pcall(GIII, use)
      b.ic:SetTexture(ok and icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      local c = total(e)
      b.ic:SetDesaturated(c == 0); b.ic:SetAlpha(c == 0 and 0.5 or 1)
      b.n:SetText(c > 0 and c or "")
      b.t:SetText((e.label and e.label ~= "") and e.label or autoLabel(e.id))
      b.t:SetTextColor(c == 0 and 0.5 or 1, c == 0 and 0.5 or 0.82, c == 0 and 0.5 or 0.3)
      b:ClearAllPoints(); b:SetPoint("LEFT", bar, "LEFT", 8 + (n - 1) * (SIZE + (DB.gap or 30)), 0)
      b:Show()
    end
  end
  for j = n + 1, #buttons do buttons[j]:Hide() end
  local gap = DB.gap or 30
  bar:SetWidth(math.max(120, 16 + n * (SIZE + gap) - gap + SIZE / 2))
  bar.label:SetShown(not DB.locked)
  bar.drag:SetShown(not DB.locked)
  if n == 0 and DB.locked then bar:SetAlpha(0) else bar:SetAlpha(1) end
end

local function buildBar()
  bar = CreateFrame("Frame", "RajneeBuffBar", UIParent, "SecureHandlerStateTemplate")
  bar:SetSize(200, SIZE + 24)
  bar:SetFrameStrata("MEDIUM")
  bar:SetMovable(true); bar:SetClampedToScreen(true)
  local p = DB.pos
  if p then bar:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else bar:SetPoint("CENTER", 0, 160) end
  bar:SetScale(DB.scale or 1)
  -- tirador para moverla (solo desbloqueada)
  bar.drag = CreateFrame("Frame", nil, bar)
  bar.drag:SetAllPoints(); bar.drag:EnableMouse(true); bar.drag:RegisterForDrag("LeftButton")
  bar.drag:SetFrameLevel(bar:GetFrameLevel() + 20)
  UI.Solid(bar.drag, "BACKGROUND", C.accent, 0.15):SetAllPoints()
  bar.drag:SetScript("OnDragStart", function() if not InCombatLockdown() then bar:StartMoving() end end)
  bar.drag:SetScript("OnDragStop", function()
    bar:StopMovingOrSizing()
    local a, _, b2, x, y = bar:GetPoint()
    DB.pos = {a, b2, x, y}
  end)
  bar.label = UI.Text(bar.drag, 10, true, C.accent); bar.label:SetPoint("BOTTOM", bar, "TOP", 0, 2); bar.label:SetText("Recordatorios · arrástrame (bloquéalo en el módulo)")
  -- en combate, fuera (de forma segura)
  if RegisterStateDriver then RegisterStateDriver(bar, "visibility", "[combat] hide; show") end
end

-------------------------------------------------------------------------------
-- Ventana de configuración
-------------------------------------------------------------------------------
local win, rows = nil, {}
local refreshWin

local function addItem(id)
  id = tonumber(id); if not id then return end
  for _, e in ipairs(DB.list) do if e.id == id then RT:Print("ya está en la lista."); return end end
  table.insert(DB.list, {id = id})
  if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
  layout(); refreshWin()
end

refreshWin = function()
  if not win or not win:IsShown() then return end
  local y = 0
  for i, e in ipairs(DB.list) do
    local r = rows[i]
    if not r then
      r = CreateFrame("Frame", nil, win.list.child); r:SetHeight(26)
      r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(20, 20); r.ic:SetPoint("LEFT", 8, 0); r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      r.st = r:CreateTexture(nil, "ARTWORK"); r.st:SetSize(12, 12); r.st:SetPoint("LEFT", 34, 0)
      r.name = UI.Text(r, 11, true); r.name:SetPoint("LEFT", 52, 0); r.name:SetWidth(150); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      r.cnt = UI.Text(r, 11, true, C.dim); r.cnt:SetPoint("LEFT", 206, 0); r.cnt:SetWidth(26); r.cnt:SetJustifyH("RIGHT")
      r.lab = CreateFrame("EditBox", nil, r, "InputBoxTemplate"); r.lab:SetSize(70, 18); r.lab:SetPoint("LEFT", 246, 0); r.lab:SetAutoFocus(false)
      r.aura = CreateFrame("EditBox", nil, r, "InputBoxTemplate"); r.aura:SetSize(80, 18); r.aura:SetPoint("LEFT", r.lab, "RIGHT", 10, 0); r.aura:SetAutoFocus(false)
      r.del = UI.Button(r, "Quitar", 48, 18, 9); r.del:SetPoint("RIGHT", -8, 0)
      r.alt = UI.Button(r, "+ otro", 48, 18, 9); r.alt:SetPoint("RIGHT", r.del, "LEFT", -4, 0)
      local function arrow(tex) local a = CreateFrame("Button", nil, r); a:SetSize(18, 18); a:SetNormalTexture(tex .. "-Up"); a:SetPushedTexture(tex .. "-Down"); a:SetHighlightTexture(tex .. "-Highlight", "ADD"); return a end
      r.up = arrow("Interface\\ChatFrame\\UI-ChatIcon-ScrollUp"); r.up:SetPoint("RIGHT", r.alt, "LEFT", -6, 0)
      r.down = arrow("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown"); r.down:SetPoint("RIGHT", r.up, "LEFT", -2, 0)
      r.alt:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Otro objeto que vale igual", 1, 1, 1); GameTooltip:AddLine("Coge con el ratón un consumible que haga lo mismo (por ejemplo Baked Salmon si ya tienes Lobster Stew) y haz clic aquí o suéltalo encima. Clic derecho: quitar las alternativas.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
      r.alt:SetScript("OnLeave", function() GameTooltip:Hide() end)
      r.alt:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      r.labPh = UI.Text(r.lab, 10, false, C.dim); r.labPh:SetPoint("LEFT", 2, 0)
      r.auraPh = UI.Text(r.aura, 10, false, C.dim); r.auraPh:SetPoint("LEFT", 2, 0)
      local function save(self, key) local v = (self:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", ""); if r.e then r.e[key] = v ~= "" and v or nil end; self:ClearFocus(); layout() end
      r.lab:SetScript("OnEnterPressed", function(self) save(self, "label") end); r.lab:SetScript("OnEditFocusLost", function(self) save(self, "label") end)
      r.aura:SetScript("OnEnterPressed", function(self) save(self, "aura") end); r.aura:SetScript("OnEditFocusLost", function(self) save(self, "aura") end)
      rows[i] = r
    end
    r.e = e
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", win.list.child, "RIGHT", 0, 0)
    r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.03 or 0)
    local ok, _, _, _, _, icon = pcall(GIII, e.id); r.ic:SetTexture(ok and icon or nil)
    local name, _, q = GII(e.id)
    local qc = UI.Q[q or 1] or UI.Q[1]
    local nm = name or ("objeto " .. e.id)
    for _, a in ipairs(e.alts or {}) do nm = nm .. " / " .. (GII(a) or a) end
    r.name:SetText(nm); r.name:SetTextColor(qc[1], qc[2], qc[3])
    local function addAlt()
      local k, id = GetCursorInfo()
      if k ~= "item" then RT:Print("coge primero el otro consumible con el ratón."); return end
      ClearCursor()
      if id == e.id then return end
      e.alts = e.alts or {}
      for _, a in ipairs(e.alts) do if a == id then return end end
      table.insert(e.alts, id); layout(); refreshWin()
    end
    r.alt:SetScript("OnClick", function(_, btn) if btn == "RightButton" then e.alts = nil; layout(); refreshWin() else addAlt() end end)
    r.alt:SetScript("OnReceiveDrag", addAlt)
    local c = total(e)
    local on = hasAura(e)
    r.st:SetTexture(on and "Interface\\RaidFrame\\ReadyCheck-Ready" or "Interface\\RaidFrame\\ReadyCheck-NotReady")
    r.cnt:SetText("x" .. c); r.cnt:SetTextColor(c > 0 and 0.85 or 0.5, c > 0 and 0.85 or 0.4, c > 0 and 0.85 or 0.4)
    if not r.lab:HasFocus() then r.lab:SetText(e.label or "") end
    if not r.aura:HasFocus() then r.aura:SetText(e.aura or "") end
    r.labPh:SetText(autoLabel(e.id)); r.labPh:SetShown((e.label or "") == "" and not r.lab:HasFocus())
    local sn = itemSpell(e.id)
    r.auraPh:SetText((sn and sn:find("^Food")) and ("Well Fed o «" .. (autoLabel(e.id):match("%d+") or "?") .. "»") or sn or "efecto"); r.auraPh:SetShown((e.aura or "") == "" and not r.aura:HasFocus())
    local function move(d)
      local j = i + d
      if j < 1 or j > #DB.list then return end
      DB.list[i], DB.list[j] = DB.list[j], DB.list[i]
      layout(); refreshWin()
    end
    r.up:SetScript("OnClick", function() move(-1) end); r.up:SetEnabled(i > 1)
    r.down:SetScript("OnClick", function() move(1) end); r.down:SetEnabled(i < #DB.list)
    r.del:SetScript("OnClick", function() for k, v in ipairs(DB.list) do if v == e then table.remove(DB.list, k) break end end; layout(); refreshWin() end)
    r:Show()
    y = y + 27
  end
  for j = #DB.list + 1, #rows do rows[j]:Hide() end
  win.list.child:SetHeight(math.max(1, y)); win.list.Update()
  win.empty:SetShown(#DB.list == 0)
  win.onBtn:SetText(DB.enabled ~= false and "Activado" or "Apagado"); win.onBtn:SetActive(DB.enabled ~= false)
  win.lockBtn:SetText(DB.locked and "Barra bloqueada" or "Barra desbloqueada"); win.lockBtn:SetActive(DB.locked and true or false)
  local W = {raid = "En banda", party = "Banda y mazmorra", always = "Siempre"}
  win.whereBtn:SetText("Cuándo: " .. W[DB.where or "raid"])
end

local function buildWin()
  win = UI.Window("RajneeBuffsFrame", 560, 400, {title = "Recordatorios", sub = "Consumibles que te faltan fuera de combate · clic para usarlos", icon = "Interface\\Icons\\INV_Potion_97", db = DB})
  local top = CreateFrame("Frame", nil, win.body); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(58)
  -- añadir
  local ab = CreateFrame("EditBox", nil, top, "InputBoxTemplate"); ab:SetSize(220, 20); ab:SetPoint("TOPLEFT", 14, -8); ab:SetAutoFocus(false)
  local ph = UI.Text(ab, 11, false, C.dim); ph:SetPoint("LEFT", 2, 0); ph:SetText("Añadir: arrastra, Shift+clic o nº")
  ab:SetScript("OnTextChanged", function(self) ph:SetShown(self:GetText() == "" and not self:HasFocus()) end)
  ab:SetScript("OnEditFocusGained", function() ph:Hide() end)
  local function submit()
    local t = ab:GetText() or ""
    local id = tonumber(t:match("item:(%d+)")) or tonumber(t)
    if not id then local _, l = GII(t); id = l and tonumber(l:match("item:(%d+)")) end
    if id then addItem(id) else RT:Print("no reconozco ese objeto: arrástralo o haz Shift+clic sobre él.") end
    ab:SetText(""); ab:ClearFocus()
  end
  ab:SetScript("OnEnterPressed", submit)
  ab:SetScript("OnReceiveDrag", function() local k, id = GetCursorInfo(); if k == "item" then ClearCursor(); addItem(id) end end)
  ab:SetScript("OnMouseUp", function() local k, id = GetCursorInfo(); if k == "item" then ClearCursor(); addItem(id) end end)
  local armed = 0
  ab:HookScript("OnEditFocusGained", function() armed = GetTime() + 30 end)
  local function grab(link) if type(link) == "string" and link:find("item:") and (ab:HasFocus() or GetTime() < armed) then ab:SetText(link); submit(); armed = 0 end end
  if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", grab) end
  if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", grab) end
  -- casilla grande donde soltar
  local drop = CreateFrame("Button", nil, top); drop:SetSize(22, 22); drop:SetPoint("LEFT", ab, "RIGHT", 8, 0)
  UI.Solid(drop, "BACKGROUND", C.panel, 1):SetAllPoints(); UI.Border(drop, C.accent)
  local dt = UI.Text(drop, 14, true, C.accent); dt:SetPoint("CENTER"); dt:SetText("+")
  drop:SetScript("OnReceiveDrag", function() local k, id = GetCursorInfo(); if k == "item" then ClearCursor(); addItem(id) end end)
  drop:SetScript("OnClick", function() local k, id = GetCursorInfo(); if k == "item" then ClearCursor(); addItem(id) end end)
  drop:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Suelta aquí un consumible", 1, 1, 1); GameTooltip:Show() end)
  drop:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- opciones
  win.onBtn = UI.Button(top, "Activado", 80, 20, 10); win.onBtn:SetPoint("TOPRIGHT", -10, -8)
  win.onBtn:SetScript("OnClick", function() DB.enabled = DB.enabled == false; layout(); refreshWin() end)
  win.lockBtn = UI.Button(top, "Barra bloqueada", 130, 20, 10); win.lockBtn:SetPoint("TOPRIGHT", win.onBtn, "BOTTOMRIGHT", 0, -6)
  win.lockBtn:SetScript("OnClick", function() if InCombatLockdown() then return end DB.locked = not DB.locked or nil; layout(); refreshWin() end)
  win.whereBtn = UI.Button(top, "Cuándo: En banda", 160, 20, 10); win.whereBtn:SetPoint("TOPLEFT", 14, -34)
  local gl = UI.Text(top, 11, false, C.dim); gl:SetPoint("LEFT", win.whereBtn, "RIGHT", 14, 0); gl:SetText("Separación")
  win.gap = UI.Slider(top, 100, 0, 80, 2, DB.gap or 30, function(v) DB.gap = v; layout() end, nil, function(v) return v .. " px" end)
  win.gap:SetPoint("LEFT", gl, "RIGHT", 8, 0)
  win.whereBtn:SetScript("OnClick", function() local nx = {raid = "party", party = "always", always = "raid"}; DB.where = nx[DB.where or "raid"]; layout(); refreshWin() end)
  -- cabecera de columnas
  local hd = CreateFrame("Frame", nil, win.body); hd:SetPoint("TOPLEFT", 0, -62); hd:SetPoint("TOPRIGHT", 0, -62); hd:SetHeight(18)
  local function col(t, x) local f = UI.Text(hd, 10, true, C.dim); f:SetPoint("LEFT", x, 0); f:SetText(t) end
  col("CONSUMIBLE", 52); col("QUEDAN", 196); col("TEXTO", 248); col("EFECTO", 328); col("ORDEN", 420)
  win.list = UI.Scroll(win.body); win.list:SetPoint("TOPLEFT", 0, -82); win.list:SetPoint("BOTTOMRIGHT", 0, 24)
  win.empty = UI.Text(win.body, 12, false, C.dim); win.empty:SetPoint("TOP", 0, -120); win.empty:SetWidth(440)
  win.empty:SetText("Arrastra aquí tus consumibles de banda: frascos, elixires, comida, aceites… Fuera de combate en banda te saldrán los que te falten.")
  win.foot = UI.Footer(win, 24)
  win.foot.text:SetText("«Efecto a buscar»: nombre del buff o un trozo de su texto (p. ej. «28» o «spell damage»)")
  win:SetScript("OnShow", refreshWin)
end

local function toggle()
  if not win then buildWin() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Buffs = {toggle = toggle}
SLASH_RAJNEEBUFFS1 = "/recordatorios"
SlashCmdList.RAJNEEBUFFS = toggle

local ev = CreateFrame("Frame")
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_REGEN_ENABLED", "UNIT_AURA", "BAG_UPDATE_DELAYED", "GROUP_ROSTER_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED"}) do pcall(ev.RegisterEvent, ev, e) end
local pend
ev:SetScript("OnEvent", function(_, e, unit)
  if e == "PLAYER_LOGIN" then if not bar then buildBar() end end
  if e == "UNIT_AURA" and unit ~= "player" then return end
  if not pend then
    pend = true
    C_Timer.After(0.3, function() pend = false; if bar then pcall(layout) end; if win and win:IsShown() then pcall(refreshWin) end end)
  end
end)

RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.buffs = RajneeCharDB.buffs or {}
DB = RajneeCharDB.buffs
DB.list = DB.list or {}
if IsLoggedIn and IsLoggedIn() and not bar then buildBar() end
end)
