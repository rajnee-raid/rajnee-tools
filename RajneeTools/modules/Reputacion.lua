-- Rajnee Tools · Reputación: llegar a Honrado con Durotar Supply and Logistics
-- (o Azeroth Commerce Authority) de la forma más barata, con los pasos a seguir en cada momento.
--
-- Cómo funciona (guías de Forever, diciembre 2026):
--  · Las cajas llenas dan Merchant's Favor, no reputación.
--  · En Amistoso, el Uncertified Scribe vende Forged Delivery Receipt por 15 Favor.
--    Un recibo puesto en una Waylaid Crate vacía se entrega por +50 de reputación.
--  · Los Sealed Writs dan reputación al completarlos (lo que has visto tú: Journeyman 75,
--    Expert 125, Artisan 200, +10 % con el bonus de Legacy).
local RT = RajneeTools
RT:ModuleBody("reputacion", function()
local UI, C = RT.UI, RT.C
local DB

local FACTIONS = {"Durotar Supply and Logistics", "Azeroth Commerce Authority"}
local RECEIPT_FAVOR, RECEIPT_REP = 15, 50
local WRIT_REP = {Journeyman = 75, Expert = 125, Artisan = 200}
local GOAL = 6 -- Honrado
local STANDING = {[4] = "Neutral", [5] = "Amistoso", [6] = "Honrado", [7] = "Reverenciado", [8] = "Exaltado"}
local GREEN, GOLD = {0.40, 0.90, 0.45}, {1, 0.82, 0.3}

local function horde() return UnitFactionGroup and UnitFactionGroup("player") == "Horde" end
local function bonus() return DB.legacy ~= false and 1.1 or 1 end

-- reputación: {name, standing, cur, max} (cur/max dentro del nivel actual)
local function faction()
  local want = horde() and FACTIONS[1] or FACTIONS[2]
  if C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex then
    for i = 1, C_Reputation.GetNumFactions() do
      local d = C_Reputation.GetFactionDataByIndex(i)
      if d and d.name == want then
        return {name = d.name, standing = d.reaction, cur = (d.currentStanding or 0) - (d.currentReactionThreshold or 0),
          max = (d.nextReactionThreshold or 0) - (d.currentReactionThreshold or 0)}
      end
    end
  end
  if GetNumFactions and GetFactionInfo then
    for i = 1, GetNumFactions() do
      local name, _, standing, bmin, bmax, val = GetFactionInfo(i)
      if name == want then return {name = name, standing = standing, cur = val - bmin, max = bmax - bmin} end
    end
  end
  return {name = want}
end

-- cosas en la mochila, por nombre
local function scanBags()
  local out = {writs = {}, receipts = 0, crates = 0, favorItem = 0}
  local nb = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
  local gl = C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
  local gi = C_Container and C_Container.GetContainerItemInfo
  if not (nb and gl) then return out end
  for bag = 0, 4 do
    local ok, n = pcall(nb, bag)
    for s = 1, (ok and n or 0) do
      local okL, link = pcall(gl, bag, s)
      local name = okL and link and link:match("%[(.-)%]")
      if name then
        local cnt = 1
        if gi then local okI, info = pcall(gi, bag, s); if okI and info and info.stackCount then cnt = info.stackCount end end
        local tier = name:match("^Sealed (%a+)'?s? Writ")
        if tier and WRIT_REP[tier] then out.writs[tier] = (out.writs[tier] or 0) + cnt
        elseif name == "Forged Delivery Receipt" then out.receipts = out.receipts + cnt
        elseif name:find("^Waylaid Crate") or name:find("^Throw%-away Waylaid Crate") then out.crates = out.crates + cnt
        elseif name == "Merchant's Favor" then out.favorItem = out.favorItem + cnt end
      end
    end
  end
  return out
end

-- Merchant's Favor: moneda (o, si fuese un objeto, lo que lleves)
local function favor(bags)
  if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyListSize then
    for i = 1, C_CurrencyInfo.GetCurrencyListSize() do
      local info = C_CurrencyInfo.GetCurrencyListInfo(i)
      if info and info.name == "Merchant's Favor" then return info.quantity or 0 end
    end
  end
  if GetCurrencyListSize and GetCurrencyListInfo then
    for i = 1, GetCurrencyListSize() do
      local name, _, _, _, _, count = GetCurrencyListInfo(i)
      if name == "Merchant's Favor" then return count or 0 end
    end
  end
  return bags.favorItem or 0
end

local function cratePrice()
  -- las cajas vacías no tienen un número de objeto fijo: el precio lo escribes tú (lo recuerda)
  return DB.cratePrice or 500
end

-------------------------------------------------------------------------------
-- El plan
-------------------------------------------------------------------------------
local function plan()
  local f = faction()
  local bags = scanBags()
  local fav = favor(bags)
  local p = {f = f, bags = bags, favor = fav, steps = {}}
  if not f.standing then p.err = "No encuentro la reputación «" .. f.name .. "». ¿Has hecho ya Shipping Label con Dokimi?"; return p end
  if f.standing >= GOAL then p.done = true; return p end
  if f.standing < 5 then p.err = "Aún no eres Amistoso: los recibos se desbloquean en Amistoso. Haz Shipping Label y You're Hired! con Dokimi."; return p end
  local need = f.max - f.cur
  p.need = need
  local b = bonus()
  -- 1) los writs que ya tienes
  local writRep, writN = 0, 0
  for tier, n in pairs(bags.writs) do writRep = writRep + math.floor(WRIT_REP[tier] * b) * n; writN = writN + n end
  local afterWrits = math.max(0, need - writRep)
  -- 2) recibos
  local per = math.floor(RECEIPT_REP * b)
  local receipts = math.ceil(afterWrits / per)
  local buyReceipts = math.max(0, receipts - bags.receipts)
  local favorNeed = math.max(0, buyReceipts * RECEIPT_FAVOR - fav)
  local crateNeed = math.max(0, receipts - bags.crates)
  -- 3) el Favor más barato
  local best, ready
  if RT.Cajas and RT.Cajas.cheapestFavor then best, ready = RT.Cajas.cheapestFavor() end
  local favorGold = best and best.perFavor and favorNeed * best.perFavor or nil
  local crateGold = crateNeed * cratePrice()
  p.receipts, p.buyReceipts, p.favorNeed, p.crateNeed, p.per, p.writRep, p.writN = receipts, buyReceipts, favorNeed, crateNeed, per, writRep, writN
  p.best, p.ready, p.favorGold, p.crateGold = best, ready, favorGold, crateGold
  p.total = (favorGold or 0) + crateGold

  local S = p.steps
  local function step(done, title, detail, extra) S[#S + 1] = {done = done, title = title, detail = detail, extra = extra} end
  -- writs
  if writN > 0 then
    local parts = {}
    for tier, n in pairs(bags.writs) do parts[#parts + 1] = n .. " " .. tier end
    step(false, ("Usa tus Sealed Writs (%s): +%d"):format(table.concat(parts, ", "), writRep),
      "Ábrelos desde la mochila y completa la misión de cada uno. Lo que ganes se descuenta solo de lo que falta.")
  end
  if afterWrits > 0 then
    -- favor
    local fdetail
    if favorNeed == 0 then fdetail = ("Tienes %d Favor: suficiente para los recibos."):format(fav)
    elseif best then
      fdetail = ("La forma más barata ahora: Waylaid Crate: %s con %d %s (%s por punto de Favor, %d Favor por caja). Mira el módulo Cajas para ver todas.")
        :format(best.name, best.best.qty, best.best.name, UI.Money(best.perFavor, 10), best.favor)
      if ready and #ready > 0 then
        local names = {}
        for _, r in ipairs(ready) do names[#names + 1] = r.name end
        fdetail = fdetail .. "\nYa puedes llenar gratis con lo que tienes: " .. table.concat(names, ", ") .. "."
      end
    else fdetail = "Llena Waylaid Crates (Apprentice 10 Favor, Journeyman 20…). Activa el módulo Cajas para saber cuál sale más barata." end
    step(favorNeed == 0, ("Consigue %d Merchant's Favor más (tienes %d)"):format(favorNeed, fav), fdetail, favorGold and ("≈ " .. UI.Money(favorGold, 11)))
    -- recibos
    step(buyReceipts == 0, ("Compra %d Forged Delivery Receipt (%d Favor)"):format(buyReceipts, buyReceipts * RECEIPT_FAVOR),
      (horde() and "Kurvelk Shadowhoof" or "Dianne Softstep") .. ", el Uncertified Scribe de " .. (horde() and "Durotar Supply and Logistics (The Barrens 42, 34)" or "la Azeroth Commerce Authority (Redridge 10, 73)") ..
      (". 15 Favor cada uno. Llevas %d de %d."):format(bags.receipts, receipts))
    -- cajas
    step(crateNeed == 0, ("Compra %d Waylaid Crate vacías"):format(crateNeed),
      ("Las más baratas de la subasta, de cualquier tipo, sin llenar. Llevas %d de %d. Cuento %s por caja (cámbialo abajo)."):format(bags.crates, receipts, UI.Money(cratePrice(), 10)),
      crateNeed > 0 and ("≈ " .. UI.Money(crateGold, 11)) or nil)
    -- entregar
    step(false, ("Pon un recibo en cada caja y entrégalas: %d × %d = %d"):format(receipts, per, receipts * per),
      "Usa el Forged Delivery Receipt (te pide una caja vacía) y entrega el resultado en el campamento. No llenes la caja antes.")
  end
  return p
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local win, rows = nil, {}
local W = 520

local function render()
  local p = plan()
  local f = p.f
  -- barra
  if f.standing then
    win.bar:SetMinMaxValues(0, math.max(1, f.max or 1)); win.bar:SetValue(f.cur or 0)
    win.barText:SetText(("%s  ·  %d / %d"):format(STANDING[f.standing] or ("nivel " .. f.standing), f.cur or 0, f.max or 0))
  else
    win.bar:SetMinMaxValues(0, 1); win.bar:SetValue(0); win.barText:SetText("—")
  end
  win.fname:SetText(f.name)
  if p.done then win.need:SetText("|cff66e673Ya eres Honrado o más.|r")
  elseif p.err then win.need:SetText("|cffe0a070" .. p.err .. "|r")
  else win.need:SetText(("Te faltan |cffffffff%d|r para Honrado  ·  coste estimado |cffffffff%s|r"):format(p.need, UI.Money(p.total, 12))) end
  -- pasos
  local y = 0
  local cur
  for i, st in ipairs(p.steps) do if not st.done and not cur then cur = i end end
  for i = 1, math.max(#rows, #p.steps) do
    local r = rows[i]
    local st = p.steps[i]
    if st then
      if not r then
        r = CreateFrame("Frame", nil, win.list.child); r:SetPoint("LEFT"); r:SetPoint("RIGHT")
        r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
        r.stripe = UI.Solid(r, "ARTWORK", GOLD, 1); r.stripe:SetPoint("TOPLEFT"); r.stripe:SetPoint("BOTTOMLEFT"); r.stripe:SetWidth(3)
        r.num = UI.Text(r, 14, true, C.accent); r.num:SetPoint("TOPLEFT", 12, -8)
        r.mark = r:CreateTexture(nil, "ARTWORK"); r.mark:SetSize(16, 16); r.mark:SetPoint("TOPLEFT", 10, -8); r.mark:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        r.t = UI.Text(r, 12, true); r.t:SetPoint("TOPLEFT", 36, -8); r.t:SetPoint("RIGHT", -100, 0); r.t:SetJustifyH("LEFT")
        r.x = UI.Text(r, 11, true); r.x:SetPoint("TOPRIGHT", -10, -8); r.x:SetJustifyH("RIGHT")
        r.d = UI.Text(r, 11, false, C.dim); r.d:SetPoint("TOPLEFT", r.t, "BOTTOMLEFT", 0, -4); r.d:SetPoint("RIGHT", -12, 0); r.d:SetJustifyH("LEFT"); r.d:SetWordWrap(true)
        rows[i] = r
      end
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", win.list.child, "RIGHT", 0, 0)
      r.num:SetText(i); r.num:SetShown(not st.done); r.mark:SetShown(st.done)
      r.t:SetText(st.title); r.d:SetText(st.detail or ""); r.x:SetText(st.extra or "")
      local now = i == cur
      r.stripe:SetShown(now)
      r.bg:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], now and 0.10 or 0.02)
      r.t:SetTextColor(st.done and GREEN[1] or (now and GOLD[1] or C.text[1]), st.done and GREEN[2] or (now and GOLD[2] or C.text[2]), st.done and GREEN[3] or (now and GOLD[3] or C.text[3]))
      r:SetAlpha(st.done and 0.65 or 1)
      local h = 30 + (r.d:GetStringHeight() or 12)
      r:SetHeight(h); r:Show()
      y = y + h + 6
    elseif r then r:Hide() end
  end
  win.list.child:SetHeight(math.max(1, y)); win.list.Update()
  win.legacy:SetText(DB.legacy ~= false and "Bonus Legacy +10 %: sí" or "Bonus Legacy +10 %: no")
  win.foot.text:SetText(("Recibo: +%d de reputación · Favor de Cajas Artisan con precios de subasta"):format(p.per or RECEIPT_REP))
end

local function build()
  win = UI.Window("RajneeRepFrame", W, 560, {title = "Reputación", sub = "Lo más barato para llegar a Honrado con tu campamento de comercio", icon = "Interface\\Icons\\INV_Misc_Note_02", db = DB})
  local hd = CreateFrame("Frame", nil, win.body); hd:SetPoint("TOPLEFT"); hd:SetPoint("TOPRIGHT"); hd:SetHeight(78)
  UI.Solid(hd, "BACKGROUND", C.panel, 0.8):SetAllPoints()
  win.fname = UI.Text(hd, 12, true); win.fname:SetPoint("TOPLEFT", 12, -8)
  win.bar = CreateFrame("StatusBar", nil, hd); win.bar:SetPoint("TOPLEFT", 12, -28); win.bar:SetPoint("TOPRIGHT", -12, -28); win.bar:SetHeight(16)
  win.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); win.bar:SetStatusBarColor(0.2, 0.75, 0.3)
  UI.Solid(win.bar, "BACKGROUND", {0, 0, 0}, 0.6):SetAllPoints()
  win.barText = UI.Text(win.bar, 11, true, {1, 1, 1}, "OVERLAY"); win.barText:SetPoint("CENTER")
  win.need = UI.Text(hd, 11, false, C.dim); win.need:SetPoint("TOPLEFT", 12, -52); win.need:SetPoint("RIGHT", -12, 0); win.need:SetJustifyH("LEFT")
  win.list = UI.Scroll(win.body); win.list:SetPoint("TOPLEFT", 0, -84); win.list:SetPoint("BOTTOMRIGHT", 0, 60)
  -- opciones abajo
  local op = CreateFrame("Frame", nil, win.body); op:SetPoint("BOTTOMLEFT", 0, 26); op:SetPoint("BOTTOMRIGHT", 0, 26); op:SetHeight(30)
  win.legacy = UI.Button(op, "Bonus Legacy +10 %: sí", 170, 22, 10); win.legacy:SetPoint("LEFT", 10, 0)
  win.legacy:SetScript("OnClick", function() DB.legacy = DB.legacy == false; render() end)
  local cl = UI.Text(op, 10, false, C.dim); cl:SetPoint("LEFT", win.legacy, "RIGHT", 14, 0); cl:SetText("Precio de una caja vacía (plata):")
  local eb = CreateFrame("EditBox", nil, op, "InputBoxTemplate"); eb:SetSize(46, 20); eb:SetPoint("LEFT", cl, "RIGHT", 8, 0); eb:SetAutoFocus(false); eb:SetNumeric(true)
  eb:SetText(math.floor(cratePrice() / 100))
  local function save(self) local v = tonumber(self:GetText()); if v then DB.cratePrice = v * 100 end; self:ClearFocus(); render() end
  eb:SetScript("OnEnterPressed", save); eb:SetScript("OnEditFocusLost", save)
  local cb = UI.Button(op, "Cajas", 60, 22, 10); cb:SetPoint("RIGHT", -10, 0)
  cb:SetScript("OnClick", function() if RT.Cajas then RT.Cajas.toggle() end end)
  win.foot = UI.Footer(win, 24)
  win:SetScript("OnShow", function() local ok, err = pcall(render); if not ok then RT:Print("reputación: " .. tostring(err)) end end)
end

local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Rep = {toggle = toggle}

SLASH_RAJNEEREP1 = "/repu"
SlashCmdList.RAJNEEREP = toggle

local ev = CreateFrame("Frame")
for _, e in ipairs({"UPDATE_FACTION", "BAG_UPDATE_DELAYED", "CURRENCY_DISPLAY_UPDATE", "QUEST_TURNED_IN", "AUCTION_HOUSE_CLOSED"}) do pcall(ev.RegisterEvent, ev, e) end
local pend
ev:SetScript("OnEvent", function()
  if win and win:IsShown() and not pend then pend = true; C_Timer.After(0.4, function() pend = false; pcall(render) end) end
end)

RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.rep = RajneeCharDB.rep or {}
DB = RajneeCharDB.rep
end)
