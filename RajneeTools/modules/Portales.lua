-- Rajnee Tools · Portales: vender portales y agua en las capitales.
-- Escucha el chat; si alguien que no es mago pide portal o agua, lo invita al momento (antes que
-- otro mago), lo pone en la cola con su destino y te deja el portal preparado en un botón.
-- Solo funciona en Orgrimmar, Undercity y Thunder Bluff. Nada de susurros automáticos.
local RT = RajneeTools
RT:ModuleBody("portales", function()
local UI, C = RT.UI, RT.C
local DB, CDB

local CITIES = {["Orgrimmar"] = true, ["Undercity"] = true, ["Thunder Bluff"] = true}
local DEST = {
  {key = "Undercity", spell = "Portal: Undercity", words = {"undercity", "under city", "uc", "u.c", "lordaeron"}},
  {key = "Orgrimmar", spell = "Portal: Orgrimmar", words = {"orgrimmar", "orgri", "orgrim", "org", "og"}},
  {key = "Thunder Bluff", spell = "Portal: Thunder Bluff", words = {"thunder bluff", "thunderbluff", "thunder", "tb"}},
}
local CLASSCOL = RAID_CLASS_COLORS or {}

-- solo para magos: con otro personaje no hay ventanita ni se escucha el chat
local function isMage()
  local _, cls = UnitClass("player")
  return cls == "MAGE"
end
local function inCity()
  if not isMage() then return false end
  local z = GetRealZoneText and GetRealZoneText()
  return z and CITIES[z] and true or false
end

-------------------------------------------------------------------------------
-- Leer el chat
-------------------------------------------------------------------------------
local function hasWord(t, w)
  -- palabra entera: «uc» no casa con «lucky»
  return (" " .. t .. " "):find("[^%a]" .. w:gsub("%.", "%%.") .. "[^%a]") ~= nil
end
local function parse(msg)
  local t = msg:lower():gsub("[%p]", function(c) return c == "." and "." or " " end)
  -- quien ofrece no pide
  if t:find("wts") or t:find("selling") or t:find("vendo") or t:find("lf customer") then return end
  -- palabras enteras: «report» o «support» no son un portal
  local wantsPort = hasWord(t, "port") or hasWord(t, "ports") or hasWord(t, "portal") or hasWord(t, "portals") or hasWord(t, "teleport")
  local wantsWater = hasWord(t, "water") or hasWord(t, "agua") or hasWord(t, "drinks") or hasWord(t, "mage water")
  if not (wantsPort or wantsWater) then return end
  local dest
  for _, d in ipairs(DEST) do
    for _, w in ipairs(d.words) do if hasWord(t, w) then dest = d.key; break end end
    if dest then break end
  end
  local ASK = {"wtb", "lf", "lfm", "need", "anyone", "any mage", "can i get", "can someone", "buy", "buying", "pay", "paying",
    "pls", "plz", "please", "mage", "mago", "compro", "compra", "comprar", "pago", "busco", "buscando", "necesito",
    "quiero", "alguien", "algun", "porfa", "x favor"}
  local asks = msg:find("%?") or t:find("^%s*port") or t:find("^%s*teleport")
  for _, w in ipairs(ASK) do if asks then break end; asks = hasWord(t, w) end
  -- «portal UC» ya es una petición: con destino no hace falta más
  if not asks and not (wantsPort and dest) then return end
  if wantsPort then return "portal", dest end
  return "agua"
end

-------------------------------------------------------------------------------
-- La cola
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- La cola: un renglón por persona. ✓ = le has hecho el portal / el agua. ✗ = fuera.
-------------------------------------------------------------------------------
local queue = {} -- {name, short, class, dest, kind, status, t, msg}
local sel        -- cliente elegido para el botón del portal
local refresh
local function shortName(n) return (n or ""):match("^([^%-]+)") or n end
local function find(name) local s = shortName(name); for i, q in ipairs(queue) do if q.name == name or q.short == s then return q, i end end end
-- unidad del grupo (party1, raid3…) para un nombre; tolera mayúsculas y reino
local function unitFor(short)
  if not short then return end
  local want = shortName(short):lower()
  local function same(u)
    if not UnitExists(u) then return false end
    local n = UnitName(u)
    return n and shortName(n):lower() == want
  end
  for i = 1, 4 do local u = "party" .. i; if same(u) then return u end end
  for i = 1, 40 do local u = "raid" .. i; if same(u) then return u end end
end
local function current()
  if sel then for _, q in ipairs(queue) do if q == sel then return q end end end
  sel = nil
  for _, q in ipairs(queue) do if q.kind == "portal" then return q end end
  return queue[1]
end
local function invite(name) local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit; if f then pcall(f, name) end end
local function kick(short) local f = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit; if f and unitFor(short) then pcall(f, short) end end
local function money(c) return UI.Money(c or 0, 12) end

-- auto invitar: "siempre" · "solo" (solo si tu grupo es solo de clientes) · "no"
local MODES = {siempre = "siempre", solo = "si no hay otros", no = "no"}
local NEXT = {siempre = "solo", solo = "no", no = "siempre"}
local function inviteMode()
  if not DB.inviteMode then DB.inviteMode = (DB.autoInvite == false) and "no" or "siempre" end
  return DB.inviteMode
end
local function inGroupWithOthers()
  if not (IsInGroup and IsInGroup()) then return false end
  for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
    local u = (IsInRaid and IsInRaid()) and ("raid" .. i) or ("party" .. i)
    local n = UnitExists(u) and UnitName(u)
    if n and n ~= UnitName("player") and not find(n) then return true end
  end
  return false
end

local function onRequest(msg, author, guid, chan)
  if DB.enabled == false or not inCity() or not author or author == "" then return end
  local short = shortName(author)
  if short == UnitName("player") or DB.block[short] then return end
  local cls = guid and GetPlayerInfoByGUID and select(2, GetPlayerInfoByGUID(guid))
  if cls == "MAGE" then return end
  local kind, dest = parse(msg)
  if not kind then return end
  local q = find(author)
  if q then if dest and not q.dest then q.dest = dest end; q.t = GetTime(); q.msg = msg; q.chan = chan; if refresh then refresh() end; return end
  if #queue >= 6 then return end
  q = {name = author, short = short, class = cls, dest = dest, kind = kind, status = "invitado", t = GetTime(), msg = msg, chan = chan}
  table.insert(queue, q)
  local mode = inviteMode()
  if mode == "no" then q.status = "sin invitar"
  elseif mode == "solo" and inGroupWithOthers() then q.status = "estás en grupo"
  else invite(author) end
  if DB.sound ~= false and PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.READY_CHECK or 8960) end
  if refresh then refresh() end
end

-- sesión y día
local function day()
  local k = date("%Y-%m-%d")
  CDB.days[k] = CDB.days[k] or {portals = 0, water = 0, money = 0}
  return CDB.days[k]
end

local function remove(q, done)
  for i, v in ipairs(queue) do if v == q then table.remove(queue, i) break end end
  if sel == q then sel = nil end
  if done then
    -- ✓: hecho. Lo saco del grupo en unos segundos (por si aún no ha cruzado el portal)
    local d = day()
    if q.kind == "agua" then d.water = d.water + 1; if CDB.session then CDB.session.water = CDB.session.water + 1 end
    else d.portals = d.portals + 1; if CDB.session then CDB.session.portals = CDB.session.portals + 1 end end
    if q.kind == "agua" or not UnitIsVisible then
      C_Timer.After(10, function() kick(q.short) end)
    else
      -- portal: lo saco cuando lo cruce (deja de estar a la vista) o, como mucho, al minuto y medio
      local waited = 0
      local function check()
        local u = unitFor(q.short)
        if not u then return end
        waited = waited + 3
        if not UnitIsVisible(u) or waited >= 90 then C_Timer.After(2, function() kick(q.short) end)
        else C_Timer.After(3, check) end
      end
      C_Timer.After(5, check)
    end
  else
    kick(q.short)
  end
  if refresh then refresh() end
end

local lastSend = 0
local function doAnnounce()
  local txt = DB.announce or ""
  if txt == "" then RT:Print("escribe primero el anuncio en la ventana Portales."); return end
  if GetTime() - lastSend < 30 then RT:Print("espera unos segundos entre anuncios para no hacer spam."); return end
  lastSend = GetTime()
  SendChatMessage(txt, "CHANNEL", nil, DB.channel or 1)
end
local function setDest(key)
  local q = current()
  if q then q.dest = key; q.kind = "portal" end
  DB.lastDest = key
  if refresh then refresh() end
end
-- oro por hora de la sesión (media desde que empezó)
local function perHour(se)
  local secs = math.max(60, time() - se.start) -- el primer minuto cuenta como un minuto
  return math.floor(se.money * 3600 / secs)
end
local function sessionToggle()
  if CDB.session then
    local se = CDB.session
    local mins = math.floor((time() - se.start) / 60)
    RT:Print(("sesión terminada: %dh %02dm · %d portales · %d aguas · %s · %s/h"):format(math.floor(mins / 60), mins % 60, se.portals, se.water, money(se.money), money(perHour(se))))
    CDB.lastSession = se; CDB.session = nil
  else
    CDB.session = {start = time(), money = 0, portals = 0, water = 0}
    RT:Print("sesión empezada: cuento dinero, portales y aguas desde ahora.")
  end
  if refresh then refresh() end
end

-------------------------------------------------------------------------------
-- Piezas de interfaz comunes
-------------------------------------------------------------------------------
local CLASSCOL = RAID_CLASS_COLORS or {}
local function classColor(cls) local c = cls and CLASSCOL[cls]; return c and c.r or 0.9, c and c.g or 0.85, c and c.b or 0.75 end
local function tip(f, title, text)
  f:HookScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(title, 1, 1, 1); if text then GameTooltip:AddLine(text, 0.8, 0.8, 0.8, true) end; GameTooltip:Show() end)
  f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
local function iconButton(parent, tex, size)
  local b = CreateFrame("Button", nil, parent); b:SetSize(size, size)
  b.t = b:CreateTexture(nil, "ARTWORK"); b.t:SetAllPoints(); b.t:SetTexture(tex)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
  return b
end
local function portalButton(parent, name, h, big)
  local pb = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
  pb:SetHeight(h); pb:RegisterForClicks("AnyUp", "AnyDown")
  UI.Solid(pb, "BACKGROUND", {0.16, 0.21, 0.31}, 1):SetAllPoints(); UI.Border(pb, {0.35, 0.47, 0.72})
  pb.ic = pb:CreateTexture(nil, "ARTWORK"); pb.ic:SetSize(h - 8, h - 8); pb.ic:SetPoint("LEFT", 4, 0); pb.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pb.t = UI.Text(pb, big and 14 or 12, true); pb.t:SetPoint("TOPLEFT", h, big and -7 or -3)
  pb.s = UI.Text(pb, 10, false, {0.72, 0.78, 0.91}); pb.s:SetPoint("TOPLEFT", pb.t, "BOTTOMLEFT", 0, -2)
  local hl = pb:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  return pb
end
-- un renglón de cliente: nombre · destino · estado · comercio · ✓ · ✗
local lastTradeClick -- a quién le abriste el comercio con la moneda
local function clientRow(parent, h, fs)
  local r = CreateFrame("Button", nil, parent); r:SetHeight(h)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
  -- línea 1: nombre, destino y estado, botones · línea 2: canal y mensaje original
  local ih = 16
  r.n = UI.Text(r, fs, true); r.n:SetPoint("TOPLEFT", 6, -3); r.n:SetJustifyH("LEFT"); r.n:SetWordWrap(false)
  r.no = iconButton(r, "Interface\\RaidFrame\\ReadyCheck-NotReady", ih); r.no:SetPoint("TOPRIGHT", -3, -2)
  r.ok = iconButton(r, "Interface\\RaidFrame\\ReadyCheck-Ready", ih); r.ok:SetPoint("RIGHT", r.no, "LEFT", -4, 0)
  r.tr = iconButton(r, "Interface\\Icons\\INV_Misc_Coin_01", ih - 2); r.tr:SetPoint("RIGHT", r.ok, "LEFT", -6, 0); r.tr.t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.d = UI.Text(r, fs - 1, false); r.d:SetPoint("RIGHT", r.tr, "LEFT", -6, 0); r.d:SetJustifyH("RIGHT")
  r.n:SetPoint("RIGHT", r.d, "LEFT", -4, 0)
  r.m = UI.Text(r, fs - 2, false, {0.72, 0.68, 0.6}); r.m:SetPoint("BOTTOMLEFT", 6, 3); r.m:SetPoint("RIGHT", r, "RIGHT", -6, 0)
  r.m:SetJustifyH("LEFT"); r.m:SetWordWrap(false)
  tip(r.ok, "Hecho", "Se marca solo al completar un trade con esta persona. Cuenta en la sesión y sale del grupo al cruzar el portal (agua: en 10 s).")
  tip(r.no, "Quitar", "No le haces nada (otro mago se adelantó, no contestó…). Sale de la cola y del grupo.")
  tip(r.tr, "Abrir comercio", "Abre la ventana de comercio con esta persona (para darle el agua o recibir el pago).")
  r:SetScript("OnEnter", function(self)
    if not self.q then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.q.short, classColor(self.q.class))
    GameTooltip:AddLine((self.q.chan or "") .. "  " .. (self.q.msg or ""), 0.8, 0.8, 0.8, true)
    GameTooltip:AddLine("Clic: que el botón del portal sea para esta persona. Clic derecho: volver a invitar.", 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  r:SetScript("OnClick", function(self, btn)
    if not self.q then return end
    if btn == "RightButton" then invite(self.q.name); self.q.status = "invitado"; self.q.t = GetTime() else sel = self.q end
    refresh()
  end)
  r.ok:SetScript("OnClick", function() if r.q then remove(r.q, true) end end)
  r.no:SetScript("OnClick", function(_, btn) if r.q then if IsShiftKeyDown() then DB.block[r.q.short] = true end; remove(r.q, false) end end)
  r.tr:SetScript("OnClick", function()
    if not r.q then return end
    local short = r.q.short
    -- unidad: del grupo; si no, tu objetivo o el ratón si es esa persona
    local u = unitFor(short)
    if not u then
      for _, x in ipairs({"target", "mouseover"}) do
        local n = UnitExists(x) and UnitName(x)
        if n and n:lower() == short:lower() then u = x; break end
      end
    end
    local fn = InitiateTrade or (C_TradeInfo and C_TradeInfo.InitiateTrade)
    if not fn then RT:Print("este cliente no deja abrir el comercio desde un addon: ábrelo tú.") return end
    if not u then RT:Print(short .. " no está en tu grupo todavía (o no lo tienes en el objetivo).") return end
    if CheckInteractDistance and CheckInteractDistance(u, 2) == false then RT:Print(short .. " está demasiado lejos para comerciar.") return end
    lastTradeClick = short
    local ok = pcall(fn, u)
    if not ok then pcall(fn, short) end
  end)
  return r
end
local STATUS = {["invitado"] = "|cffc9a227invitado|r", ["en grupo"] = "|cff9fe08aen grupo|r", ["estás en grupo"] = "|cffe0a070no invitado|r", ["sin invitar"] = "|cffa89880sin invitar|r"}
local function paintRow(r, q, i)
  r.q = q
  r.n:SetText(q.short); r.n:SetTextColor(classColor(q.class))
  local what = q.kind == "agua" and "Agua" or (q.dest == "Undercity" and "UC" or q.dest == "Orgrimmar" and "OG" or q.dest == "Thunder Bluff" and "TB" or "?")
  r.d:SetText(what .. "  " .. (STATUS[q.status] or ""))
  r.m:SetText("|cffc9a227" .. (q.chan or "") .. "|r " .. (q.msg or ""))
  local cur = current() == q
  r.bg:SetColorTexture(cur and 0.79 or 1, cur and 0.64 or 1, cur and 0.15 or 1, cur and 0.18 or ((i % 2 == 0) and 0.04 or 0.015))
  r:Show()
end

-------------------------------------------------------------------------------
-- Botón del portal (para el cliente elegido)
-------------------------------------------------------------------------------
local buttons = {}
local function setPortal()
  if InCombatLockdown() then return end
  local q = current()
  local d
  local key = q and q.dest or (not q and nil)
  if q and q.kind == "portal" and not key then key = nil end
  if key then for _, x in ipairs(DEST) do if x.key == key then d = x end end end
  for _, b in ipairs(buttons) do
    if d then
      b:SetAttribute("type", "spell"); b:SetAttribute("spell", d.spell)
      b.t:SetText("Portal: " .. d.key)
      local icon = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(d.spell)) or (GetSpellTexture and GetSpellTexture(d.spell))
      b.ic:SetTexture(icon or "Interface\\Icons\\Spell_Arcane_PortalUndercity")
    else
      b:SetAttribute("type", nil)
      b.t:SetText(q and (q.kind == "agua" and "Agua para " .. q.short or "¿A dónde?") or "Sin clientes")
      b.ic:SetTexture("Interface\\Icons\\Spell_Arcane_PortalOrgrimmar")
    end
    b.s:SetText(q and (d and ("para " .. q.short) or (q.kind == "agua" and "abre comercio con la moneda" or "elige UC, OG o TB abajo")) or (inCity() and "Esperando peticiones" or "Solo en capitales"))
    b:SetAlpha((d and q) and 1 or 0.6)
  end
end

-------------------------------------------------------------------------------
-- Ventanita (aparece sola en la capital)
-------------------------------------------------------------------------------
local mini, toggle
local MINI_W, ROW_H, MAXROWS, STRIP_H = 330, 38, 6, 32
local function buildMini()
  mini = CreateFrame("Frame", "RajneePortalesMini", UIParent)
  mini:SetWidth(MINI_W); mini:SetFrameStrata("MEDIUM"); mini:SetClampedToScreen(true); mini:SetMovable(true)
  if DB.miniPos then mini:SetPoint(DB.miniPos[1], UIParent, DB.miniPos[2], DB.miniPos[3], DB.miniPos[4]) else mini:SetPoint("TOPLEFT", 260, -140) end
  UI.Solid(mini, "BACKGROUND", {0.09, 0.075, 0.065}, 0.95):SetAllPoints(); UI.Border(mini, C.line)
  -- barra de arriba: se arrastra para mover
  local bar = CreateFrame("Frame", nil, mini); bar:SetHeight(18); bar:SetPoint("TOPLEFT"); bar:SetPoint("TOPRIGHT")
  UI.Solid(bar, "BACKGROUND", {0.17, 0.14, 0.11}, 1):SetAllPoints()
  bar:EnableMouse(true); bar:RegisterForDrag("LeftButton")
  bar:SetScript("OnDragStart", function() mini:StartMoving() end)
  bar:SetScript("OnDragStop", function() mini:StopMovingOrSizing(); local a, _, b2, x, y = mini:GetPoint(); DB.miniPos = {a, b2, x, y} end)
  bar:SetScript("OnMouseUp", function(_, btn) if btn == "RightButton" and toggle then toggle() end end)
  tip(bar, "Portales", "Arrastra esta barra para mover la ventanita. Clic derecho: ventana completa.")
  mini.dot = iconButton(bar, "Interface\\COMMON\\Indicator-Green", 12); mini.dot:SetPoint("LEFT", 5, 0)
  mini.dot:SetScript("OnClick", function() DB.enabled = DB.enabled == false; refresh() end)
  tip(mini.dot, "Escuchar el chat", "Verde: escuchando e invitando. Gris: apagado. Clic para cambiar.")
  mini.info = UI.Text(bar, 10, false, C.dim); mini.info:SetPoint("LEFT", mini.dot, "RIGHT", 5, 0)
  mini.sess = UI.Button(bar, "Empezar", 56, 14, 9); mini.sess:SetPoint("RIGHT", -3, 0); mini.sess:SetScript("OnClick", sessionToggle)
  tip(mini.sess, "Sesión", "Empieza o termina una sesión: cuenta el tiempo, los portales y aguas marcados con |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t y el dinero recibido por comercio.")
  -- franja de la sesión: tres casillas (tiempo · recaudado · por hora), siempre visible
  local strip = CreateFrame("Frame", nil, mini); strip:SetHeight(STRIP_H); strip:SetPoint("TOPLEFT", 0, -18); strip:SetPoint("TOPRIGHT", 0, -18)
  UI.Solid(strip, "BACKGROUND", {0.12, 0.10, 0.085}, 1):SetAllPoints()
  mini.cells = {}
  local cw = MINI_W / 3
  for i, lab in ipairs({"TIEMPO", "RECAUDADO", "POR HORA"}) do
    local l = UI.Text(strip, 8, false, C.dim); l:SetPoint("TOP", strip, "TOPLEFT", cw * (i - 0.5), -3); l:SetText(lab)
    local v = UI.Text(strip, 12, true); v:SetPoint("TOP", l, "BOTTOM", 0, -2)
    mini.cells[i] = v
    if i > 1 then local sep = UI.Solid(strip, "ARTWORK", C.line, 1); sep:SetSize(1, STRIP_H - 8); sep:SetPoint("LEFT", strip, "TOPLEFT", cw * (i - 1), -STRIP_H / 2) end
  end
  mini.idle = UI.Text(strip, 10, false, C.dim); mini.idle:SetPoint("CENTER"); mini.idle:SetText("Sin sesión · pulsa Empezar para contar tiempo y oro")
  -- portal
  mini.portal = portalButton(mini, "RajneePortalMiniButton", 34, false)
  mini.portal:SetPoint("TOPLEFT", 3, -21 - STRIP_H); mini.portal:SetPoint("RIGHT", mini, "RIGHT", -3, 0)
  table.insert(buttons, mini.portal)
  -- renglones
  mini.rows = {}
  for i = 1, MAXROWS do
    local r = clientRow(mini, ROW_H, 13)
    r:SetPoint("TOPLEFT", 3, -58 - STRIP_H - (i - 1) * (ROW_H + 1)); r:SetPoint("RIGHT", mini, "RIGHT", -3, 0)
    r:Hide(); mini.rows[i] = r
  end
  -- abajo: destino y anuncio
  mini.foot = CreateFrame("Frame", nil, mini); mini.foot:SetHeight(20); mini.foot:SetPoint("BOTTOMLEFT"); mini.foot:SetPoint("BOTTOMRIGHT")
  local x = 3
  for _, d in ipairs(DEST) do
    local short = d.key == "Undercity" and "UC" or d.key == "Orgrimmar" and "OG" or "TB"
    local b = UI.Button(mini.foot, short, 30, 16, 9); b:SetPoint("LEFT", x, 0); x = x + 32
    b:SetScript("OnClick", function() setDest(d.key) end)
    tip(b, "Destino: " .. d.key, "Para la persona elegida (la resaltada), si no dijo a dónde va.")
  end
  local an = UI.Button(mini.foot, "Anunciar en /" .. (DB.channel or 1), 110, 16, 9); an:SetPoint("RIGHT", -3, 0); an:SetScript("OnClick", doAnnounce)
  mini.an = an
  tip(an, "Anunciar", "Envía tu anuncio (lo escribes en la ventana completa) al canal. Como mucho uno cada 30 s.")
  mini.empty = UI.Text(mini, 10, false, C.dim); mini.empty:SetPoint("TOPLEFT", 8, -60 - STRIP_H); mini.empty:SetText("Nadie ha pedido nada todavía.")
end
local function refreshMini()
  if not mini then return end
  local on = DB.enabled ~= false
  mini.dot.t:SetTexture(on and "Interface\\COMMON\\Indicator-Green" or "Interface\\COMMON\\Indicator-Gray")
  local n = math.min(#queue, MAXROWS)
  for i, r in ipairs(mini.rows) do if queue[i] then paintRow(r, queue[i], i) else r:Hide() end end
  mini.empty:SetShown(n == 0)
  mini:SetHeight(58 + STRIP_H + math.max(1, n) * (ROW_H + 1) + 24)
  local se = CDB.session
  mini.info:SetText(on and "Escuchando el chat" or "|cff9a8a7aNo escucha|r · trades sí cuentan")
  for _, c in ipairs(mini.cells) do c:SetShown(se ~= nil) end
  mini.idle:SetShown(not se)
  if se then
    local secs = time() - se.start
    mini.cells[1]:SetText(("%d:%02d"):format(math.floor(secs / 3600), math.floor(secs / 60) % 60))
    mini.cells[2]:SetText(money(se.money))
    mini.cells[3]:SetText(money(perHour(se)))
    mini.sess:SetText("Parar")
  else
    mini.sess:SetText("Empezar")
  end
  mini.an:SetText("Anunciar en /" .. (DB.channel or 1))
end
-------------------------------------------------------------------------------
-- Pagos: quién te ha dado dinero por trade y cuánto (al lado de la ventanita).
-- Gris = ya no está en tu grupo; blanco con punto verde = sigue en el grupo.
-------------------------------------------------------------------------------
local pay
local PAY_W, PAY_ROW, PAY_MAX = 220, 20, 10
local function recentPays()
  CDB.pays = CDB.pays or {}
  for i = #CDB.pays, 1, -1 do if time() - (CDB.pays[i].at or 0) > 3 * 3600 then table.remove(CDB.pays, i) end end
  return CDB.pays
end
local function refreshPay()
  if not mini then return end
  local list = recentPays()
  if not mini:IsShown() or #list == 0 then if pay then pay:Hide() end return end
  if not pay then
    pay = CreateFrame("Frame", nil, mini)
    pay:SetWidth(PAY_W)
    UI.Solid(pay, "BACKGROUND", C.bg, 0.96):SetAllPoints(); UI.Border(pay, C.line)
    pay.title = UI.Text(pay, 11, true, C.accent); pay.title:SetPoint("TOPLEFT", 8, -5); pay.title:SetText("Pagos")
    pay.clear = UI.Button(pay, "Borrar", 52, 16, 9); pay.clear:SetPoint("TOPRIGHT", -4, -3)
    pay.clear:SetScript("OnClick", function() wipe(CDB.pays); refreshPay() end)
    pay.rows = {}
    for i = 1, PAY_MAX do
      local r = CreateFrame("Frame", nil, pay); r:SetHeight(PAY_ROW)
      r:SetPoint("TOPLEFT", 4, -22 - (i - 1) * PAY_ROW); r:SetPoint("RIGHT", pay, "RIGHT", -4, 0)
      r.dot = UI.Solid(r, "ARTWORK", {0.4, 0.9, 0.4}, 1); r.dot:SetSize(6, 6); r.dot:SetPoint("LEFT", 2, 0)
      r.name = UI.Text(r, 12, false); r.name:SetPoint("LEFT", 12, 0); r.name:SetWidth(90); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
      r.when = UI.Text(r, 9, false, C.dim); r.when:SetPoint("RIGHT", -2, 0); r.when:SetWidth(40); r.when:SetJustifyH("RIGHT")
      r.money = UI.Text(r, 12, true); r.money:SetPoint("RIGHT", r.when, "LEFT", -4, 0)
      pay.rows[i] = r
    end
  end
  pay:ClearAllPoints(); pay:SetPoint("TOPLEFT", mini, "TOPRIGHT", 4, 0)
  local n = math.min(#list, PAY_MAX)
  for i = 1, PAY_MAX do
    local r, p = pay.rows[i], list[i]
    if p and i <= n then
      local u = unitFor(p.name)
      local inGroup = u ~= nil
      if not p.cls and u then local _, c = UnitClass(u); p.cls = c end
      r.dot:SetShown(inGroup)
      -- color de clase; los que ya no están en el grupo, apagados
      r.name:SetText(p.name); r.name:SetTextColor(classColor(p.cls))
      r:SetAlpha(inGroup and 1 or 0.4)
      if (p.money or 0) > 0 then
        r.money:SetText(money(p.money))
      else
        r.money:SetText("|cff9a8a7asin dinero|r")
      end
      local mins = math.floor((time() - p.at) / 60)
      r.when:SetText(mins < 1 and "ahora" or (mins .. " min"))
      r:Show()
    else r:Hide() end
  end
  pay:SetHeight(26 + n * PAY_ROW)
  pay:Show()
end

local function updateMini()
  if InCombatLockdown() then return end
  local want = inCity() and DB.mini ~= false
  if want and not mini then buildMini() end
  if mini then mini:SetShown(want) end
  if refresh then refresh() end
end

-------------------------------------------------------------------------------
-- Ventana completa: opciones, anuncio, cola y ganancias
-------------------------------------------------------------------------------
local win
local W = 440
local function refreshWin()
  if not win or not win:IsShown() then return end
  for i, r in ipairs(win.rows) do if queue[i] then paintRow(r, queue[i], i) else r:Hide() end end
  win.qlabel:SetText("Cola · " .. #queue .. (#queue == 0 and "   (nadie ha pedido nada)" or ""))
  win.state:SetText(DB.enabled == false and "Apagado" or (inCity() and "Escuchando" or "Fuera de capital"))
  win.autoBtn:SetText("Invitar: " .. MODES[inviteMode()])
  win.onBtn:SetText(DB.enabled == false and "Encender" or "Apagar")
  win.miniBtn:SetText("Ventanita: " .. (DB.mini ~= false and "sí" or "no"))
  local d = day()
  local se = CDB.session
  if se then
    local m = math.floor((time() - se.start) / 60)
    win.stats:SetText(("Sesión %dh %02dm · %d portales · %d aguas"):format(math.floor(m / 60), m % 60, se.portals, se.water))
    win.money:SetText("|cff9a8a7aRecaudado|r " .. money(se.money) .. "     |cff9a8a7aPor hora|r " .. money(perHour(se)))
  else
    win.stats:SetText(("Hoy %d portales · %d aguas"):format(d.portals, d.water))
    win.money:SetText("Hoy " .. money(d.money))
  end
  win.sessBtn:SetText(se and "Terminar sesión" or "Empezar sesión")
  win.send:SetText("Anunciar en /" .. (DB.channel or 1))
end
refresh = function()
  for i = #queue, 1, -1 do
    local q = queue[i]
    if q.status == "invitado" and GetTime() - q.t > 120 then table.remove(queue, i) end -- no aceptó
  end
  setPortal(); refreshMini(); refreshWin(); refreshPay()
end

local function build()
  win = UI.Window("RajneePortalesFrame", W, 540, {title = "Portales", sub = "Portales y agua en las capitales", icon = "Interface\\Icons\\Spell_Arcane_PortalUndercity", db = DB})
  local body = win.body
  local top = CreateFrame("Frame", nil, body); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(28)
  win.state = UI.Text(top, 11, true, {0.62, 0.88, 0.54}); win.state:SetPoint("LEFT", 12, 0)
  win.autoBtn = UI.Button(top, "Invitar: siempre", 128, 18, 9); win.autoBtn:SetPoint("LEFT", 112, 0)
  win.autoBtn:SetScript("OnClick", function() DB.inviteMode = NEXT[inviteMode()]; refresh() end)
  tip(win.autoBtn, "Auto invitar", "Clic para cambiar:\n|cffffffffsiempre|r: invita aunque ya tengas gente en el grupo.\n|cffffffffsi no hay otros|r: solo si estás solo o con clientes del addon.\n|cffffffffno|r: nunca; invitas tú (clic derecho en el renglón).")
  win.onBtn = UI.Button(top, "Apagar", 70, 18, 9); win.onBtn:SetPoint("RIGHT", -10, 0)
  win.onBtn:SetScript("OnClick", function() DB.enabled = DB.enabled == false; refresh() end)
  win.miniBtn = UI.Button(top, "Ventanita: sí", 100, 18, 9); win.miniBtn:SetPoint("RIGHT", win.onBtn, "LEFT", -6, 0)
  win.miniBtn:SetScript("OnClick", function() DB.mini = DB.mini == false; updateMini() end)
  -- portal
  win.portal = portalButton(body, "RajneePortalButton", 44, true)
  win.portal:SetPoint("TOPLEFT", 8, -32); win.portal:SetPoint("RIGHT", body, "RIGHT", -8, 0)
  table.insert(buttons, win.portal)
  local dests = CreateFrame("Frame", nil, body); dests:SetHeight(20); dests:SetPoint("TOPLEFT", 8, -80); dests:SetPoint("RIGHT", body, "RIGHT", -8, 0)
  local prev
  for _, d in ipairs(DEST) do
    local b = UI.Button(dests, d.key, 138, 18, 9)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("LEFT") end
    b:SetScript("OnClick", function() setDest(d.key) end); prev = b
  end
  -- cola
  win.qlabel = UI.Text(body, 10, true, C.dim); win.qlabel:SetPoint("TOPLEFT", 12, -106)
  local hint = UI.Text(body, 10, false, C.dim); hint:SetPoint("TOPRIGHT", -10, -106); hint:SetText("|TInterface\\Icons\\INV_Misc_Coin_01:12|t comercio   |TInterface\\RaidFrame\\ReadyCheck-Ready:12|t hecho   |TInterface\\RaidFrame\\ReadyCheck-NotReady:12|t quitar")
  win.rows = {}
  for i = 1, MAXROWS do
    local r = clientRow(body, 34, 12)
    r:SetPoint("TOPLEFT", 8, -120 - (i - 1) * 35); r:SetPoint("RIGHT", body, "RIGHT", -8, 0)
    r:Hide(); win.rows[i] = r
  end
  -- agua
  local water = CreateFrame("Button", "RajneeConjureWater", body, "SecureActionButtonTemplate")
  water:SetSize(140, 22); water:SetPoint("TOPLEFT", 8, -334); water:RegisterForClicks("AnyUp", "AnyDown")
  water:SetAttribute("type", "spell"); water:SetAttribute("spell", "Conjure Water")
  UI.Solid(water, "BACKGROUND", C.panel, 1):SetAllPoints(); UI.Border(water, C.line)
  local wt = UI.Text(water, 10, true); wt:SetPoint("CENTER"); wt:SetText("Conjurar agua")
  -- anuncio
  local al = UI.Text(body, 10, true, C.dim); al:SetPoint("TOPLEFT", 12, -366); al:SetText("ANUNCIO")
  local chl = UI.Text(body, 10, false, C.dim); chl:SetPoint("LEFT", al, "RIGHT", 16, 0); chl:SetText("canal /")
  local ch = CreateFrame("EditBox", nil, body, "InputBoxTemplate"); ch:SetSize(24, 18); ch:SetPoint("LEFT", chl, "RIGHT", 6, 0); ch:SetAutoFocus(false); ch:SetNumeric(true); ch:SetMaxLetters(2)
  ch:SetText(DB.channel or 1)
  ch:SetScript("OnEditFocusLost", function(self) DB.channel = tonumber(self:GetText()) or 1; refresh() end)
  ch:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local box = CreateFrame("Frame", nil, body); box:SetPoint("TOPLEFT", 10, -382); box:SetPoint("RIGHT", body, "RIGHT", -10, 0); box:SetHeight(58)
  UI.Solid(box, "BACKGROUND", {0.05, 0.04, 0.04}, 1):SetAllPoints(); UI.Border(box, C.line)
  local eb = CreateFrame("EditBox", nil, box); eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetMaxLetters(255)
  eb:SetPoint("TOPLEFT", 6, -5); eb:SetPoint("BOTTOMRIGHT", -6, 5)
  eb:SetFontObject(ChatFontNormal or GameFontHighlight)
  box:EnableMouse(true); box:SetScript("OnMouseDown", function() eb:SetFocus() end)
  eb:SetText(DB.announce or "WTS portals to Orgrimmar, Undercity and Thunder Bluff! Water on tip. Whisper or just ask in chat :)")
  DB.announce = eb:GetText()
  local cnt = UI.Text(body, 10, false, C.dim); cnt:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, -2)
  eb:SetScript("OnTextChanged", function(self, user) local t = (self:GetText() or ""):gsub("\n", " "); if user then DB.announce = t end; cnt:SetText(#t .. "/255") end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  win.send = UI.Button(body, "Anunciar en /1", 140, 22, 10); win.send:SetPoint("TOPLEFT", 10, -458); win.send:SetScript("OnClick", doAnnounce)
  win.sessBtn = UI.Button(body, "Empezar sesión", 130, 22, 10); win.sessBtn:SetPoint("TOPRIGHT", -10, -458); win.sessBtn:SetScript("OnClick", sessionToggle)
  win.foot = UI.Footer(win, 26)
  if win.foot.text then win.foot.text:SetText("") end
  win.stats = UI.Text(win.foot, 11, false, C.dim); win.stats:SetPoint("LEFT", 10, 0)
  win.money = UI.Text(win.foot, 12, true); win.money:SetPoint("RIGHT", -10, 0)
  win:SetScript("OnShow", refresh)
end

function toggle()
  if not isMage() then RT:Print("Portales es solo para el mago.") return end
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Portales = {toggle = toggle}
RT._portTest = function(m, a, g, c) onRequest(m, a, g, c) end
RT._portMini = function() updateMini(); sessionToggle() end
SLASH_RAJNEEPORT1 = "/portales"
SlashCmdList.RAJNEEPORT = toggle

-------------------------------------------------------------------------------
-- Eventos
-------------------------------------------------------------------------------
local tradeWith, tradeMoney, tradePending = nil, 0, false
local tradeClass
-- nombre de con quién comercias: se intenta en cada evento del trade (en algunos clientes aún no está en TRADE_SHOW)
local function grabTradeName()
  local n = UnitName and UnitName("NPC")
  if not n or n == "" then n = TradeFrameRecipientNameText and TradeFrameRecipientNameText:GetText() end
  if n and n ~= "" and n ~= UNKNOWNOBJECT then tradeWith = n end
  local _, cls = UnitClass and UnitClass("NPC")
  if cls then tradeClass = cls end
end
-- ¿a quién de la cola corresponde este trade?
local function tradeTarget()
  if tradeWith then
    local q = find(tradeWith)
    if q then return q end
    local low = shortName(tradeWith):lower()
    for _, x in ipairs(queue) do if x.short:lower() == low then return x end end
  end
  if lastTradeClick then local q = find(lastTradeClick); if q then return q end end
  -- si solo hay una persona de la cola en tu grupo, es ella
  local only
  for _, x in ipairs(queue) do if unitFor(x.short) then if only then only = false; break end; only = x end end
  return only or nil
end
local function tradeDone()
  if tradeMoney and tradeMoney > 0 then
    local d = day(); d.money = d.money + tradeMoney
    if CDB.session then CDB.session.money = CDB.session.money + tradeMoney end
  end
  local q = tradeTarget()
  -- apuntar quién ha pagado y cuánto
  local who = (q and q.short) or (tradeWith and shortName(tradeWith))
  if who then
    CDB.pays = CDB.pays or {}
    table.insert(CDB.pays, 1, {name = who, money = tradeMoney or 0, at = time(), cls = (q and q.class) or tradeClass})
    while #CDB.pays > 30 do table.remove(CDB.pays) end
  end
  if q then remove(q, true)
  elseif tradeMoney and tradeMoney > 0 and #queue > 0 then
    RT:Print(("trade con %s completado, pero no sé quién de la cola es: márcalo con el tick."):format(tradeWith or "?"))
  end
  tradeMoney, tradeWith, lastTradeClick, tradeClass = 0, nil, nil, nil
  refresh()
end
RT._portPay = function() return pay and pay:IsShown(), pay and pay.rows[1].name:GetText(), pay and pay.rows[1].money:GetText() end
RT._portTrade = function(n, m) tradeWith, tradeMoney = n, m or 0; tradeDone(); return #queue end
local ev = CreateFrame("Frame")
for _, e in ipairs({"CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_WHISPER", "GROUP_ROSTER_UPDATE",
  "TRADE_SHOW", "TRADE_MONEY_CHANGED", "TRADE_ACCEPT_UPDATE", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_CLOSED", "CHAT_MSG_SYSTEM", "UI_INFO_MESSAGE", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED"}) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, e, ...)
  if e == "CHAT_MSG_SYSTEM" then
    local text = ...
    if text == ERR_TRADE_COMPLETE and tradePending then tradePending = false; tradeDone() end
  elseif e:find("^CHAT_MSG") then
    local msg, author = ...
    local chan
    if e == "CHAT_MSG_CHANNEL" then
      local idx, base = select(8, ...), select(9, ...)
      -- el /2 (Trade) no: ahí se pide de todo y no quiero invitar a nadie desde ahí
      if idx == 2 or (base and tostring(base):lower():find("^trade")) then return end
      chan = "/" .. (idx or "?")
    elseif e == "CHAT_MSG_SAY" then chan = "/s" elseif e == "CHAT_MSG_YELL" then chan = "/y" elseif e == "CHAT_MSG_WHISPER" then chan = "/w" end
    onRequest(msg or "", author, (select(12, ...)), chan)
  elseif e == "GROUP_ROSTER_UPDATE" then
    for _, q in ipairs(queue) do if unitFor(q.short) then q.status = "en grupo" end end
    refresh()
  elseif e == "TRADE_SHOW" then
    tradeWith, tradeMoney, tradePending = nil, 0, true; grabTradeName()
  elseif e == "TRADE_MONEY_CHANGED" or e == "TRADE_ACCEPT_UPDATE" or e == "TRADE_PLAYER_ITEM_CHANGED" or e == "TRADE_TARGET_ITEM_CHANGED" then
    grabTradeName()
    local m = GetTargetTradeMoney and GetTargetTradeMoney()
    if m then tradeMoney = m end
  elseif e == "TRADE_CLOSED" then
    grabTradeName()
  elseif e == "UI_INFO_MESSAGE" then
    local _, text = ...
    if text == ERR_TRADE_COMPLETE and tradePending then tradePending = false; tradeDone() end
  else
    C_Timer.After(1, updateMini)
  end
end)
if C_Timer.NewTicker then C_Timer.NewTicker(10, function() if refresh then refresh() end end) end

RajneeToolsDB = RajneeToolsDB or {}
RajneeToolsDB.portales = RajneeToolsDB.portales or {}
DB = RajneeToolsDB.portales
DB.block = DB.block or {}
RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.portales = RajneeCharDB.portales or {}
CDB = RajneeCharDB.portales
CDB.days = CDB.days or {}
end)
