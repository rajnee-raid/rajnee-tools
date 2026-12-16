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

local function inCity()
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
  local asks = t:find("wtb") or t:find("lf") or t:find("need") or t:find("any mage") or t:find("anyone") or t:find("can i get")
    or t:find("busco") or t:find("necesito") or t:find("quiero") or t:find("%?") or t:find("pls") or t:find("please")
    or t:find("mage") or t:find("^%s*port") or t:find("^%s*portal")
  if not (wantsPort or wantsWater) or not asks then return end
  local dest
  for _, d in ipairs(DEST) do
    for _, w in ipairs(d.words) do if hasWord(t, w) then dest = d.key; break end end
    if dest then break end
  end
  if wantsPort then return "portal", dest end
  return "agua"
end

-------------------------------------------------------------------------------
-- La cola
-------------------------------------------------------------------------------
local queue = {} -- {name, short, class, dest, kind, status, t}
local refresh
local function find(name) for i, q in ipairs(queue) do if q.name == name or q.short == name then return q, i end end end
local function shortName(n) return (n or ""):match("^([^%-]+)") or n end
local function unitFor(short)
  for i = 1, 4 do local u = "party" .. i; if UnitExists(u) and UnitName(u) == short then return u end end
  for i = 1, 40 do local u = "raid" .. i; if UnitExists(u) and UnitName(u) == short then return u end end
end
local function nextClient(kind)
  for _, q in ipairs(queue) do if q.status ~= "hecho" and (not kind or q.kind == kind) then return q end end
end

local function invite(name)
  local f = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
  if f then pcall(f, name) end
end
local function kick(short)
  local f = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
  if f and unitFor(short) then pcall(f, short) end
end

local function onRequest(msg, author, guid)
  if DB.enabled == false or not inCity() then return end
  if not author or author == "" then return end
  local short = shortName(author)
  if short == UnitName("player") then return end
  local cls = guid and GetPlayerInfoByGUID and select(2, GetPlayerInfoByGUID(guid))
  if cls == "MAGE" then return end
  if DB.block[short] then return end
  local kind, dest = parse(msg)
  if not kind then return end
  local q = find(author)
  if q then
    if dest and not q.dest then q.dest = dest end
    q.t = GetTime(); if refresh then refresh() end
    return
  end
  if #queue >= 8 then return end
  q = {name = author, short = short, class = cls, dest = dest, kind = kind, status = "invitado", t = GetTime(), msg = msg}
  table.insert(queue, q)
  -- en grupo con amigos no se invita a nadie (te lo deja en cola por si quieres hacerlo tú)
  local busy = false
  if IsInGroup and IsInGroup() then
    for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
      local u = (IsInRaid and IsInRaid()) and ("raid" .. i) or ("party" .. i)
      local n = UnitExists(u) and UnitName(u)
      if n and n ~= UnitName("player") and not find(n) then busy = true end
    end
  end
  if DB.autoInvite ~= false and not busy then invite(author) else q.status = busy and "tú decides" or "en cola" end
  if DB.sound ~= false and PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.READY_CHECK or 8960) end
  if refresh then refresh() end
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local win
local W = 440

local function classColor(cls) local c = cls and CLASSCOL[cls]; return c and c.r or 0.9, c and c.g or 0.85, c and c.b or 0.75 end

local mini
local function portalButtons() local t = {}; if win then t[#t + 1] = win.portal end; if mini then t[#t + 1] = mini.portal end; return t end
local function setPortalButton()
  if InCombatLockdown() then return end
  if not (win or mini) then return end
  local q = nextClient("portal")
  local d
  if q and q.dest then for _, x in ipairs(DEST) do if x.key == q.dest then d = x end end end
  -- si no sabemos el destino, el último que hayas elegido a mano
  if not d and win.manualDest then for _, x in ipairs(DEST) do if x.key == win.manualDest then d = x end end end
  for _, b in ipairs(portalButtons()) do
    if d then
      b:SetAttribute("type", "spell"); b:SetAttribute("spell", d.spell)
      b.t:SetText("Portal: " .. d.key)
      local icon = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(d.spell)) or (GetSpellTexture and GetSpellTexture(d.spell))
      b.ic:SetTexture(icon or "Interface\\Icons\\Spell_Arcane_PortalUndercity")
    else
      b:SetAttribute("type", nil)
      b.t:SetText(q and "¿Destino?" or "Sin clientes")
      b.ic:SetTexture("Interface\\Icons\\Spell_Arcane_PortalOrgrimmar")
    end
    b.s:SetText(q and (q.short .. (q.dest and "" or " · elige destino")) or (inCity() and "Esperando peticiones" or "Solo en capitales"))
    b:SetAlpha((d and q) and 1 or 0.55)
  end
end

local refreshMini
refresh = function()
  if refreshMini then refreshMini() end
  if not win then setPortalButton(); return end
  -- quitar los que no aceptaron en 2 minutos o ya acabaron hace rato
  for i = #queue, 1, -1 do
    local q = queue[i]
    if (q.status == "invitado" and GetTime() - q.t > 120) or (q.status == "hecho" and GetTime() - q.t > 20) then table.remove(queue, i) end
  end
  for i, r in ipairs(win.rows) do
    local q = queue[i]
    if q then
      r.q = q
      r.n:SetText(q.short); r.n:SetTextColor(classColor(q.class))
      r.d:SetText(q.kind == "agua" and "Agua" or (q.dest or "?"))
      local st = q.status
      r.s:SetText(st == "en grupo" and "|cff9fe08aen grupo|r" or st == "invitado" and "|cffc9a227invitado|r" or st == "hecho" and "|cff8a8075hecho|r" or st == "tú decides" and "|cffe0a070estás en grupo|r" or "|cffa89880en cola|r")
      r.stripe:SetShown(q == nextClient())
      r:Show()
    else r:Hide() end
  end
  local n = 0; for _, q in ipairs(queue) do if q.status ~= "hecho" then n = n + 1 end end
  win.qlabel:SetText("Cola · " .. n)
  win.state:SetText(DB.enabled == false and "Apagado" or (inCity() and "Escuchando" or "Fuera de capital"))
  local on = DB.enabled ~= false and inCity()
  win.stateBg:SetColorTexture(on and 0.18 or 0.25, on and 0.29 or 0.22, on and 0.16 or 0.2, 1)
  win.autoBtn:SetText("Auto invitar: " .. (DB.autoInvite ~= false and "sí" or "no"))
  win.onBtn:SetText(DB.enabled == false and "Encender" or "Apagar")
  win.miniBtn:SetText("Ventanita: " .. (DB.mini ~= false and "sí" or "no"))
  local today = date("%Y-%m-%d")
  local s = CDB.days[today] or {portals = 0, water = 0, money = 0}
  win.stats:SetText(("Hoy %d portales · %d aguas"):format(s.portals, s.water))
  local se = CDB.session
  if se then
    local m = math.floor((time() - se.start) / 60)
    win.stats:SetText(("Sesión %dh %02dm · %d portales · %d aguas"):format(math.floor(m / 60), m % 60, se.portals, se.water))
    win.money:SetText(UI.Money(se.money, 12))
  else
    win.money:SetText("Hoy " .. UI.Money(s.money, 12))
  end
  win.sessBtn:SetText(se and "Terminar sesión" or "Empezar sesión")
  setPortalButton()
end

local updateMini
local function doDone()
  local q = nextClient(); if not q then return end
  q.status = "hecho"; q.t = GetTime(); kick(q.short); refresh()
end
local function doTrade()
  local q = nextClient("agua") or nextClient(); if not q then return end
  local u = unitFor(q.short)
  if u and InitiateTrade then InitiateTrade(u) else RT:Print(q.short .. " aún no está en tu grupo o no está cerca.") end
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
  if InCombatLockdown() then return end
  local q = nextClient("portal")
  if q then q.dest = key end
  if win then win.manualDest = key end
  DB.lastDest = key
  refresh()
end

-- sesión: desde que la empiezas, dinero y portales
local function sessionToggle()
  if CDB.session then
    local se = CDB.session
    local mins = math.floor((time() - se.start) / 60)
    RT:Print(("sesión terminada: %d min, %d portales, %d aguas, %s."):format(mins, se.portals, se.water, GetCoinTextureString and GetCoinTextureString(se.money) or (se.money .. " c")))
    CDB.lastSession = se; CDB.session = nil
  else
    CDB.session = {start = time(), money = 0, portals = 0, water = 0}
  end
  refresh()
end

local function build()
  win = UI.Window("RajneePortalesFrame", W, 470, {title = "Portales", sub = "Portales y agua en las capitales", icon = "Interface\\Icons\\Spell_Arcane_PortalUndercity", db = DB})
  local body = win.body
  -- estado y opciones
  local top = CreateFrame("Frame", nil, body); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(28)
  local sf = CreateFrame("Frame", nil, top); sf:SetSize(110, 18); sf:SetPoint("LEFT", 10, 0)
  win.stateBg = sf:CreateTexture(nil, "BACKGROUND"); win.stateBg:SetAllPoints()
  win.state = UI.Text(sf, 10, true, {0.62, 0.88, 0.54}); win.state:SetPoint("CENTER")
  win.autoBtn = UI.Button(top, "Auto invitar: sí", 110, 18, 9); win.autoBtn:SetPoint("LEFT", sf, "RIGHT", 6, 0)
  win.autoBtn:SetScript("OnClick", function() DB.autoInvite = DB.autoInvite == false; refresh() end)
  win.onBtn = UI.Button(top, "Apagar", 70, 18, 9); win.onBtn:SetPoint("RIGHT", -10, 0)
  win.miniBtn = UI.Button(top, "Ventanita: sí", 100, 18, 9); win.miniBtn:SetPoint("RIGHT", win.onBtn, "LEFT", -6, 0)
  win.miniBtn:SetScript("OnClick", function() DB.mini = DB.mini == false; updateMini() end)
  win.onBtn:SetScript("OnClick", function() DB.enabled = DB.enabled == false; refresh() end)
  -- cola
  win.qlabel = UI.Text(body, 10, true, C.dim); win.qlabel:SetPoint("TOPLEFT", 12, -32)
  win.rows = {}
  for i = 1, 6 do
    local r = CreateFrame("Button", nil, body); r:SetHeight(22); r:SetPoint("TOPLEFT", 8, -46 - (i - 1) * 23); r:SetPoint("RIGHT", body, "RIGHT", -8, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    UI.Solid(r, "BACKGROUND", {1, 1, 1}, (i % 2 == 0) and 0.03 or 0.015):SetAllPoints()
    r.stripe = UI.Solid(r, "ARTWORK", {0.79, 0.64, 0.15}, 1); r.stripe:SetPoint("TOPLEFT"); r.stripe:SetPoint("BOTTOMLEFT"); r.stripe:SetWidth(3)
    r.n = UI.Text(r, 12, true); r.n:SetPoint("LEFT", 10, 0)
    r.d = UI.Text(r, 11, false); r.d:SetPoint("LEFT", 150, 0)
    r.s = UI.Text(r, 11, false); r.s:SetPoint("RIGHT", -8, 0)
    local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.06)
    r:SetScript("OnEnter", function(self)
      if not self.q then return end
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(self.q.short, classColor(self.q.class))
      GameTooltip:AddLine(self.q.msg or "", 0.8, 0.8, 0.8, true)
      GameTooltip:AddLine("Clic: invitar otra vez · Clic derecho: quitar (y echar del grupo) · Shift+clic derecho: no volver a invitarle", 0.5, 0.5, 0.5, true)
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self, btn)
      local q = self.q; if not q then return end
      if btn == "RightButton" then
        if IsShiftKeyDown() then DB.block[q.short] = true end
        kick(q.short)
        for k, v in ipairs(queue) do if v == q then table.remove(queue, k) break end end
      else invite(q.name); q.t = GetTime() end
      refresh()
    end)
    r:Hide()
    win.rows[i] = r
  end
  -- botón del portal (seguro: el clic es tuyo)
  local pb = CreateFrame("Button", "RajneePortalButton", body, "SecureActionButtonTemplate")
  pb:SetHeight(46); pb:SetPoint("TOPLEFT", 8, -190); pb:SetPoint("RIGHT", body, "RIGHT", -8, 0)
  pb:RegisterForClicks("AnyUp", "AnyDown")
  UI.Solid(pb, "BACKGROUND", {0.16, 0.21, 0.31}, 1):SetAllPoints(); UI.Border(pb, {0.35, 0.47, 0.72})
  pb.ic = pb:CreateTexture(nil, "ARTWORK"); pb.ic:SetSize(34, 34); pb.ic:SetPoint("LEFT", 8, 0); pb.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pb.t = UI.Text(pb, 14, true); pb.t:SetPoint("TOPLEFT", 50, -7)
  pb.s = UI.Text(pb, 10, false, {0.72, 0.78, 0.91}); pb.s:SetPoint("TOPLEFT", pb.t, "BOTTOMLEFT", 0, -3)
  local phl = pb:CreateTexture(nil, "HIGHLIGHT"); phl:SetAllPoints(); phl:SetColorTexture(1, 1, 1, 0.08)
  win.portal = pb
  -- elegir destino a mano (si no lo dijo)
  local dests = CreateFrame("Frame", nil, body); dests:SetHeight(20); dests:SetPoint("TOPLEFT", 8, -240); dests:SetPoint("RIGHT", body, "RIGHT", -8, 0)
  local prev
  for _, d in ipairs(DEST) do
    local b = UI.Button(dests, d.key, 138, 18, 9)
    if prev then b:SetPoint("LEFT", prev, "RIGHT", 3, 0) else b:SetPoint("LEFT") end
    b:SetScript("OnClick", function() setDest(d.key) end)
    prev = b
  end
  -- acciones
  local acts = CreateFrame("Frame", nil, body); acts:SetHeight(22); acts:SetPoint("TOPLEFT", 8, -264); acts:SetPoint("RIGHT", body, "RIGHT", -8, 0)
  local done = UI.Button(acts, "Listo", 80, 22, 10); done:SetPoint("LEFT")
  done:SetScript("OnClick", doDone)
  local trade = UI.Button(acts, "Comerciar", 90, 22, 10); trade:SetPoint("LEFT", done, "RIGHT", 4, 0)
  trade:SetScript("OnClick", doTrade)
  local water = CreateFrame("Button", "RajneeConjureWater", acts, "SecureActionButtonTemplate")
  water:SetSize(150, 22); water:SetPoint("LEFT", trade, "RIGHT", 4, 0); water:RegisterForClicks("AnyUp", "AnyDown")
  water:SetAttribute("type", "spell"); water:SetAttribute("spell", "Conjure Water")
  UI.Solid(water, "BACKGROUND", C.panel, 1):SetAllPoints(); UI.Border(water, C.line)
  local wt = UI.Text(water, 10, true); wt:SetPoint("CENTER"); wt:SetText("Conjurar agua")
  local whl = water:CreateTexture(nil, "HIGHLIGHT"); whl:SetAllPoints(); whl:SetColorTexture(1, 1, 1, 0.08)
  -- anuncio
  local al = UI.Text(body, 10, true, C.dim); al:SetPoint("TOPLEFT", 12, -296); al:SetText("ANUNCIO")
  local ch = CreateFrame("EditBox", nil, body, "InputBoxTemplate"); ch:SetSize(24, 18); ch:SetPoint("LEFT", al, "RIGHT", 70, 0); ch:SetAutoFocus(false); ch:SetNumeric(true); ch:SetMaxLetters(2)
  local chl = UI.Text(body, 10, false, C.dim); chl:SetPoint("RIGHT", ch, "LEFT", -6, 0); chl:SetText("canal /")
  ch:SetText(DB.channel or 1)
  ch:SetScript("OnEditFocusLost", function(self) DB.channel = tonumber(self:GetText()) or 1 end)
  ch:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  local box = CreateFrame("Frame", nil, body); box:SetPoint("TOPLEFT", 10, -312); box:SetPoint("RIGHT", body, "RIGHT", -10, 0); box:SetHeight(58)
  UI.Solid(box, "BACKGROUND", {0.05, 0.04, 0.04}, 1):SetAllPoints(); UI.Border(box, C.line)
  local eb = CreateFrame("EditBox", nil, box); eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetMaxLetters(255)
  eb:SetPoint("TOPLEFT", 6, -5); eb:SetPoint("BOTTOMRIGHT", -6, 5)
  eb:SetFontObject(ChatFontNormal or GameFontHighlight); eb:SetTextInsets(0, 0, 0, 0)
  box:EnableMouse(true); box:SetScript("OnMouseDown", function() eb:SetFocus() end)
  eb:SetText(DB.announce or "WTS portals to Orgrimmar, Undercity and Thunder Bluff! Water on tip. Whisper or just ask in chat :)")
  DB.announce = eb:GetText()
  eb:SetScript("OnTextChanged", function(self, user) if user then DB.announce = (self:GetText() or ""):gsub("\n", " ") end end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  local cnt = UI.Text(body, 10, false, C.dim); cnt:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, -2)
  eb:HookScript("OnTextChanged", function(self) cnt:SetText(#(self:GetText() or "") .. "/255") end)
  local send = UI.Button(body, "Anunciar en /1", 140, 22, 10); send:SetPoint("TOPLEFT", 10, -378)
  local function chanLabel() send.text:SetText("Anunciar en /" .. (DB.channel or 1)) end
  ch:HookScript("OnEditFocusLost", chanLabel); chanLabel()
  send:SetScript("OnClick", doAnnounce)
  local tip = UI.Text(body, 10, false, C.dim); tip:SetPoint("LEFT", send, "RIGHT", 10, 0); tip:SetText("como mucho cada 30 s")
  -- pie con ganancias
  win.foot = UI.Footer(win, 26)
  win.stats = UI.Text(win.foot, 11, false, C.dim); win.stats:SetPoint("LEFT", 10, 0)
  win.money = UI.Text(win.foot, 12, true); win.money:SetPoint("RIGHT", -10, 0)
  win.sessBtn = UI.Button(body, "Empezar sesión", 130, 22, 10); win.sessBtn:SetPoint("TOPRIGHT", -10, -378)
  win.sessBtn:SetScript("OnClick", sessionToggle)
  if win.foot.text then win.foot.text:SetText("") end
  win:SetScript("OnShow", refresh)
  -- refresco periodico (caducar invitaciones)
  if C_Timer.NewTicker then C_Timer.NewTicker(5, function() if win:IsShown() then refresh() end end) end
end

local toggle
-- ventanita del tamaño de un marco de unidad: aparece sola en las capitales
local function buildMini()
  mini = CreateFrame("Frame", "RajneePortalesMini", UIParent)
  mini:SetSize(240, 96); mini:SetFrameStrata("MEDIUM"); mini:SetClampedToScreen(true); mini:SetMovable(true)
  mini:EnableMouse(true); mini:RegisterForDrag("LeftButton")
  mini:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self:StartMoving() end end)
  mini:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); local a, _, b2, x, y = self:GetPoint(); DB.miniPos = {a, b2, x, y} end)
  if DB.miniPos then mini:SetPoint(DB.miniPos[1], UIParent, DB.miniPos[2], DB.miniPos[3], DB.miniPos[4]) else mini:SetPoint("TOPLEFT", 260, -140) end
  UI.Solid(mini, "BACKGROUND", {0.09, 0.075, 0.065}, 0.95):SetAllPoints(); UI.Border(mini, C.line)
  -- fila 1: estado, sesión y dinero
  mini.dot = mini:CreateTexture(nil, "ARTWORK"); mini.dot:SetSize(10, 10); mini.dot:SetPoint("TOPLEFT", 6, -6)
  mini.dotBtn = CreateFrame("Button", nil, mini); mini.dotBtn:SetAllPoints(mini.dot)
  mini.dotBtn:SetScript("OnClick", function() DB.enabled = DB.enabled == false; refresh() end)
  mini.dotBtn:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(DB.enabled == false and "Apagado: clic para encender" or "Escuchando: clic para apagar", 1, 1, 1); GameTooltip:AddLine("Shift + arrastrar: mover la ventanita", 0.6, 0.6, 0.6); GameTooltip:Show() end)
  mini.dotBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  mini.info = UI.Text(mini, 10, false, C.dim); mini.info:SetPoint("LEFT", mini.dot, "RIGHT", 5, 0)
  mini.money = UI.Text(mini, 11, true); mini.money:SetPoint("TOPRIGHT", -54, -4)
  mini.sess = UI.Button(mini, "Sesión", 46, 15, 9); mini.sess:SetPoint("TOPRIGHT", -4, -3)
  mini.sess:SetScript("OnClick", sessionToggle)
  -- fila 2: el portal
  local pb = CreateFrame("Button", "RajneePortalMiniButton", mini, "SecureActionButtonTemplate")
  pb:SetHeight(36); pb:SetPoint("TOPLEFT", 4, -20); pb:SetPoint("RIGHT", mini, "RIGHT", -4, 0)
  pb:RegisterForClicks("AnyUp", "AnyDown")
  UI.Solid(pb, "BACKGROUND", {0.16, 0.21, 0.31}, 1):SetAllPoints(); UI.Border(pb, {0.35, 0.47, 0.72})
  pb.ic = pb:CreateTexture(nil, "ARTWORK"); pb.ic:SetSize(28, 28); pb.ic:SetPoint("LEFT", 4, 0); pb.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pb.t = UI.Text(pb, 12, true); pb.t:SetPoint("TOPLEFT", 38, -4)
  pb.s = UI.Text(pb, 10, false, {0.72, 0.78, 0.91}); pb.s:SetPoint("TOPLEFT", pb.t, "BOTTOMLEFT", 0, -2)
  pb.n = UI.Text(pb, 10, true, {1, 0.82, 0.3}); pb.n:SetPoint("RIGHT", -6, 0)
  local hl = pb:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
  mini.portal = pb
  -- fila 3: destino y acciones
  local x = 4
  for _, d in ipairs(DEST) do
    local short = d.key == "Undercity" and "UC" or d.key == "Orgrimmar" and "OG" or "TB"
    local b = UI.Button(mini, short, 28, 16, 9); b:SetPoint("BOTTOMLEFT", x, 4); x = x + 30
    b:SetScript("OnClick", function() setDest(d.key) end)
  end
  local done = UI.Button(mini, "Listo", 38, 16, 9); done:SetPoint("BOTTOMLEFT", x + 4, 4); done:SetScript("OnClick", doDone)
  local tr = UI.Button(mini, "Comercio", 52, 16, 9); tr:SetPoint("LEFT", done, "RIGHT", 2, 0); tr:SetScript("OnClick", doTrade)
  local an = UI.Button(mini, "Anunciar", 50, 16, 9); an:SetPoint("LEFT", tr, "RIGHT", 2, 0); an:SetScript("OnClick", doAnnounce)
  mini:SetScript("OnMouseUp", function(_, btn) if btn == "RightButton" then toggle() end end)
end
refreshMini = function()
  if not mini then return end
  local on = DB.enabled ~= false
  mini.dot:SetColorTexture(on and 0.4 or 0.5, on and 0.9 or 0.45, on and 0.45 or 0.4, 1)
  local n = 0; for _, q in ipairs(queue) do if q.status ~= "hecho" then n = n + 1 end end
  mini.portal.n:SetText(n > 0 and (n .. " en cola") or "")
  local se = CDB.session
  if se then
    local m = math.floor((time() - se.start) / 60)
    mini.info:SetText(("%dh%02d · %d port."):format(math.floor(m / 60), m % 60, se.portals))
    mini.money:SetText(UI.Money(se.money, 11))
    mini.sess:SetText("Parar")
  else
    mini.info:SetText(on and "Escuchando" or "Apagado")
    local d = CDB.days[date("%Y-%m-%d")]
    mini.money:SetText(d and d.money > 0 and UI.Money(d.money, 11) or "")
    mini.sess:SetText("Sesión")
  end
end
function updateMini()
  if InCombatLockdown() then return end
  local want = inCity() and DB.mini ~= false
  if want and not mini then buildMini() end
  if mini then mini:SetShown(want) end
  refresh()
end

function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Portales = {toggle = toggle}
RT._portTest = function(m, a, g) onRequest(m, a, g) end
RT._portMini = function() updateMini(); sessionToggle() end
SLASH_RAJNEEPORT1 = "/portales"
SlashCmdList.RAJNEEPORT = toggle

-------------------------------------------------------------------------------
-- Eventos: chat, grupo, comercio y lanzamientos
-------------------------------------------------------------------------------
local function day()
  local k = date("%Y-%m-%d")
  CDB.days[k] = CDB.days[k] or {portals = 0, water = 0, money = 0}
  return CDB.days[k]
end
local tradeWith, tradeMoney = nil, 0
local ev = CreateFrame("Frame")
for _, e in ipairs({"CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_WHISPER", "GROUP_ROSTER_UPDATE",
  "TRADE_SHOW", "TRADE_MONEY_CHANGED", "TRADE_ACCEPT_UPDATE", "UI_INFO_MESSAGE", "UNIT_SPELLCAST_SUCCEEDED", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED"}) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, e, ...)
  if e:find("^CHAT_MSG") then
    local msg, author = ...
    local guid = select(12, ...)
    onRequest(msg or "", author, guid)
  elseif e == "GROUP_ROSTER_UPDATE" then
    for _, q in ipairs(queue) do
      if unitFor(q.short) then if q.status ~= "hecho" then q.status = "en grupo" end
      elseif q.status == "en grupo" then q.status = "hecho"; q.t = GetTime() end
    end
    if refresh then refresh() end
  elseif e == "TRADE_SHOW" then
    tradeWith = (TradeFrameRecipientNameText and TradeFrameRecipientNameText:GetText()) or UnitName("NPC"); tradeMoney = 0
  elseif e == "TRADE_MONEY_CHANGED" or e == "TRADE_ACCEPT_UPDATE" then
    tradeMoney = GetTargetTradeMoney and GetTargetTradeMoney() or tradeMoney
  elseif e == "UI_INFO_MESSAGE" then
    local _, text = ...
    if text == ERR_TRADE_COMPLETE and tradeMoney and tradeMoney > 0 then
      local d = day(); d.money = d.money + tradeMoney
      if CDB.session then CDB.session.money = CDB.session.money + tradeMoney end
      local q = tradeWith and find(tradeWith)
      if q and q.kind == "agua" then d.water = d.water + 1; if CDB.session then CDB.session.water = CDB.session.water + 1 end; q.status = "hecho"; q.t = GetTime() end
      tradeMoney = 0
      if refresh then refresh() end
    end
  elseif e == "UNIT_SPELLCAST_SUCCEEDED" then
    local unit, _, sid = ...
    if unit ~= "player" then return end
    local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(sid)) or (GetSpellInfo and GetSpellInfo(sid))
    if name and name:find("^Portal:") then
      day().portals = day().portals + 1
      if CDB.session then CDB.session.portals = CDB.session.portals + 1 end
      local q = nextClient("portal")
      if q then q.status = "hecho"; q.t = GetTime(); C_Timer.After(15, function() kick(q.short) end) end
      if refresh then refresh() end
    end
  elseif e == "ZONE_CHANGED_NEW_AREA" or e == "PLAYER_ENTERING_WORLD" or e == "PLAYER_REGEN_ENABLED" then
    C_Timer.After(1, updateMini)
  else
    if refresh then refresh() end
  end
end)

RajneeToolsDB = RajneeToolsDB or {}
RajneeToolsDB.portales = RajneeToolsDB.portales or {}
DB = RajneeToolsDB.portales
DB.block = DB.block or {}
RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.portales = RajneeCharDB.portales or {}
CDB = RajneeCharDB.portales
CDB.days = CDB.days or {}
end)
