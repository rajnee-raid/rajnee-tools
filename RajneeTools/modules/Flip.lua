-- Rajnee Tools · Flip: oportunidades en la casa de subastas con datos reales de tu AH (historial de Auctionator).
--  · Flips: lo que ahora está muy por debajo de su precio normal (mediana de los últimos días) para revenderlo.
--  · Vendedor: lo que en la AH cuesta menos de lo que paga el vendedor (ganancia segura).
--  · Desencantar: piezas verdes y azules que valen menos que lo que sale al desencantarlas (tabla de Forever).
--  · Craftear: recetas que conoces cuyo producto vale más que los materiales.
--  · Ventas: lo que has vendido y lo que ganaste respecto a lo que pagaste.
-- Nunca compra ni vende: solo te enseña qué mirar.
local RT = RajneeTools
RT:ModuleBody("flip", function()
local UI, C = RT.UI, RT.C
local function GetItemInfo(x) local f = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo; if f then return f(x) end end
local function GetInstant(x) local f = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant; if f then return f(x) end end
local DB, CDB -- cuenta / personaje
local P -- caché de nombres, calidad y nivel (compartida con la Subasta portátil)

local CUT = 0.95
local W, H = 1060, 640
local ROW_H = 24
local MAX_ROWS = 300

-------------------------------------------------------------------------------
-- Datos de Auctionator
-------------------------------------------------------------------------------
local function realmDB()
  local root = _G.AUCTIONATOR_PRICE_DATABASE
  if type(root) ~= "table" then return end
  local realm = GetRealmName and GetRealmName() or ""
  local best, bestN
  for k, v in pairs(root) do
    if type(v) == "table" and type(k) == "string" and not k:find("^__") then
      if k:find(realm, 1, true) then return v end
      local n = 0; for _ in pairs(v) do n = n + 1 end
      if not bestN or n > bestN then best, bestN = v, n end
    end
  end
  return best
end
local function today()
  local d0 = Auctionator and Auctionator.Constants and Auctionator.Constants.SCAN_DAY_0
  if d0 then return math.floor((time() - d0) / 86400) end
end

-- mercado: id -> {cur, med, n, lo, hi, cv, age, avail}
local market, ids = {}, {}
local function median(t)
  if #t == 0 then return end
  table.sort(t)
  local m = math.floor((#t + 1) / 2)
  if #t % 2 == 1 then return t[m] end
  return (t[m] + t[m + 1]) / 2
end
local U = _G.RajneeMarket -- datos empaquetados de Umbral Market (data/Market.lua)
local function buildMarket()
  wipe(market); wipe(ids)
  local now = today()
  -- 1) Umbral Market: EU · PvP · Horda, historial diario de 14 días y ventas por día (TSM)
  if U and U.items then
    local uAge = math.floor((time() - U.at) / 86400)
    for id, r in pairs(U.items) do
      local name, q, cls, sub, ilvl, req, minp, mkt, qty, spd, rate, minall, med14, lo14, hi14, n14, cv, spark, avg, reset = (unpack or table.unpack)(r)
      if minall or minp then
        -- valor prudente: lo más bajo entre la mediana de 14 días y la de los 3 últimos (si el precio va bajando, manda lo reciente)
        local rec = {}
        if spark then for i = #spark, 1, -1 do if spark[i] and spark[i] > 0 then rec[#rec + 1] = spark[i] end; if #rec == 3 then break end end end
        local m3 = median(rec)
        local val = med14 or mkt
        if m3 and val then val = math.min(val, m3) end
        -- y nunca más que el precio medio al que SE VENDE de verdad (TSM): lo que se pone a la venta no es lo que se cobra
        if avg and avg > 0 and val then val = math.min(val, avg) end
        -- y nunca más que el valor de mercado de ahora: si el mercado ha cambiado (hotfix, evento), manda el presente
        if mkt and mkt > 0 and val then val = math.min(val, mkt) end
        market[id] = {cur = minp or minall, buy = minall or minp, med = med14 or mkt, val = val, m3 = m3, n = n14 or 0, lo = lo14, hi = hi14, cv = cv and cv / 100,
          age = uAge, spd = spd, rate = rate, qty = qty, spark = spark, avg = avg, reset = reset, src = "umbral", q = q, cls = cls, sub = sub, req = req, ilvl = ilvl, mkt = mkt}
        ids[#ids + 1] = id
        if not P.names[id] then P.names[id] = name end
        P.qual[id] = P.qual[id] or q; if (P.lvl[id] or 0) == 0 then P.lvl[id] = req end
      end
    end
  end
  -- 2) Auctionator: si escaneaste hoy, su precio manda (es el de este momento); y lo que Umbral no tenga
  local db = realmDB(); if not db then DB.builtAt = time(); return #ids end
  local uHours = U and (time() - U.at) / 3600 or 999
  for key, e in pairs(db) do
    local k = tostring(key)
    local id = tonumber(k:match("^%d+$")) -- solo la clave simple (los objetos con sufijo van aparte)
    if id then
      local cur = type(e) == "number" and e or (type(e) == "table" and (e.m or e.l))
      if cur and cur > 0 then
        local vals, last = {}, nil
        if type(e) == "table" and type(e.h) == "table" then
          for d, v in pairs(e.h) do
            local day = tonumber(d)
            if day and type(v) == "number" and v > 0 and (not now or now - day <= 30) then
              vals[#vals + 1] = v
              if not last or day > last then last = day end
            end
          end
        end
        local n = #vals
        local lo, hi, sum = math.huge, 0, 0
        for _, v in ipairs(vals) do lo = math.min(lo, v); hi = math.max(hi, v); sum = sum + v end
        local med = median(vals)
        local cv
        if n >= 2 then
          local mean = sum / n; local var = 0
          for _, v in ipairs(vals) do var = var + (v - mean) ^ 2 end
          cv = math.sqrt(var / n) / mean
        end
        local avail
        if type(e) == "table" and type(e.a) == "table" then
          local s, c = 0, 0
          for d, v in pairs(e.a) do if type(v) == "number" then s = s + v; c = c + 1 end end
          if c > 0 then avail = s / c end
        end
        local age = (now and last) and (now - last) or nil
        local um = market[id]
        if um then
          if age == 0 and uHours > 3 then um.cur = cur; um.buy = math.min(um.buy or cur, cur); um.src = "auctionator"; um.age = 0 end
        else
          market[id] = {cur = cur, buy = cur, med = med, val = med, n = n, lo = n > 0 and lo or nil, hi = n > 0 and hi or nil, cv = cv, age = age, avail = avail, src = "auctionator"}
          ids[#ids + 1] = id
        end
      end
    end
  end
  DB.builtAt = time()
  return #ids
end

-- fiabilidad 0..1: días con datos y estabilidad del precio
local function confidence(m)
  if not m or not m.n or m.n < 2 then return 0 end
  local days = math.min(1, m.n / 7)
  local stab = 1 - math.min(0.8, m.cv or 0.8)
  local fresh = (m.age == nil or m.age <= 1) and 1 or (m.age <= 3 and 0.7 or 0.4)
  local liq = m.spd and math.min(1, 0.25 + m.spd / 2) or 0.6 -- se vende de verdad (ventas/día de TSM)
  return days * stab * fresh * liq
end

-------------------------------------------------------------------------------
-- Info de objetos (nombre, calidad, nivel requerido, precio de vendedor), cargada poco a poco
-------------------------------------------------------------------------------

local function itemInfo(id)
  local name, _, q, ilvl, req, _, _, stack, _, tex, sell = GetItemInfo(id)
  if name then
    P.names[id] = name; P.qual[id] = q; P.lvl[id] = req or 0
    DB.sell[id] = sell or 0; DB.ilvl[id] = ilvl
    return true
  end
  return P.names[id] ~= nil and DB.sell[id] ~= nil
end
local loadQ, loading = {}, 0
local refresh
local function loadAll()
  wipe(loadQ)
  for _, id in ipairs(ids) do if DB.sell[id] == nil or not P.names[id] then loadQ[#loadQ + 1] = id end end
  loading = #loadQ
  if loading == 0 then return end
  local i = 1
  local function step()
    local n = 0
    while i <= #loadQ and n < 80 do
      local id = loadQ[i]
      if not itemInfo(id) and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
      i, n = i + 1, n + 1
    end
    loading = #loadQ - i + 1
    if i <= #loadQ then C_Timer.After(0.1, step)
    else
      C_Timer.After(3, function()
        for _, id in ipairs(loadQ) do itemInfo(id) end
        loading = 0
        if refresh then refresh() end
      end)
    end
  end
  step()
end

-------------------------------------------------------------------------------
-- Desencantar: tabla de WoW Forever por NIVEL REQUERIDO (wow-professions.com/forever/disenchanting-guide)
-- {hasta nivel, polvo {id, min, max}, esencia {id, min, max}, fragmento id}
-------------------------------------------------------------------------------
local DE = {
  {10, {10940, 1, 2}, {10938, 1, 2}, nil},
  {15, {10940, 2, 3}, {10939, 1, 2}, 10978},
  {20, {10940, 4, 6}, {10998, 1, 2}, 10978},
  {25, {11083, 1, 2}, {11082, 1, 2}, 11084},
  {30, {11083, 2, 5}, {11134, 1, 2}, 11138},
  {35, {11137, 1, 2}, {11135, 1, 2}, 11139},
  {40, {11137, 2, 5}, {11174, 1, 2}, 11177},
  {45, {11176, 1, 2}, {11175, 1, 2}, 11178},
  {50, {11176, 2, 5}, {16202, 1, 2}, 14343},
  {55, {16204, 1, 2}, {16203, 1, 2}, 14344},
  {60, {16204, 2, 5}, {16203, 1, 3}, 14344},
}
local function matValue(id)
  local m = market[id]
  if not m then return nil end
  return (m.val or m.med or m.cur) * CUT
end
-- valor esperado de desencantar (lo que sacarías vendiendo los materiales), y el desglose
local function deValue(id)
  local mk = market[id]
  local _, _, _, loc, _, cls, sub = GetInstant(id)
  cls = cls or (mk and mk.cls)
  if cls ~= 2 and cls ~= 4 then return end
  local q = (mk and mk.q) or P.qual[id]; local req = (mk and mk.req) or P.lvl[id]
  if not q or not req or (q ~= 2 and q ~= 3) then return end
  local row
  for _, r in ipairs(DE) do if req <= r[1] then row = r; break end end
  if not row then return end
  if q == 3 then
    if not row[4] then return end
    local v = matValue(row[4]); if not v then return end
    return v, {{row[4], 1, 1, 1}} -- azul: siempre un fragmento
  end
  -- verde: armadura 75 % polvo / 20 % esencia / 5 % fragmento; arma al revés
  local pd, pe = 0.75, 0.20
  if cls == 2 then pd, pe = 0.20, 0.75 end
  local ps = row[4] and 0.05 or 0
  local d, e = row[2], row[3]
  local vd, ve = matValue(d[1]), matValue(e[1])
  if not vd or not ve then return end
  local vs = row[4] and matValue(row[4]) or 0
  local ev = pd * vd * (d[2] + d[3]) / 2 + pe * ve * (e[2] + e[3]) / 2 + ps * (vs or 0)
  return ev, {{d[1], d[2], d[3], pd}, {e[1], e[2], e[3], pe}, row[4] and {row[4], 1, 1, ps} or nil}
end
local function knowsEnchanting()
  if IsPlayerSpell and IsPlayerSpell(13262) then return true end
  return CDB.recipes and CDB.recipes["Enchanting"] ~= nil
end

-------------------------------------------------------------------------------
-- Recetas: se apuntan al abrir cada profesión (ventana nueva o antigua)
-------------------------------------------------------------------------------
local function cacheRecipes()
  if not (C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetBaseProfessionInfo) then return end
  local ok, p = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
  local prof = ok and p and p.professionName
  if not prof then return end
  local list = {}
  for _, rid in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
    local info = C_TradeSkillUI.GetRecipeInfo(rid)
    if info and info.learned then
      local ok2, sch = pcall(C_TradeSkillUI.GetRecipeSchematic, rid, false)
      if ok2 and sch and sch.outputItemID then
        local reag = {}
        for _, slot in ipairs(sch.reagentSlotSchematics or {}) do
          local r = slot.reagents and slot.reagents[1]
          if r and r.itemID and (slot.reagentType == nil or slot.reagentType == 1) then reag[#reag + 1] = {r.itemID, slot.quantityRequired or 1} end
        end
        list[#list + 1] = {name = info.name, out = sch.outputItemID, made = ((sch.quantityMin or 1) + (sch.quantityMax or sch.quantityMin or 1)) / 2, reag = reag}
      end
    end
  end
  if #list > 0 then CDB.recipes = CDB.recipes or {}; CDB.recipes[prof] = {at = time(), list = list} end
end
-- precio de compra a vendedor: se apunta al abrir cualquier vendedor
local function cacheMerchant()
  if not GetMerchantNumItems then return end
  for i = 1, GetMerchantNumItems() do
    local link = GetMerchantItemLink(i)
    local id = link and tonumber(link:match("item:(%d+)"))
    local _, _, price, qty, numAvail, _, _, extCost = GetMerchantItemInfo(i)
    if id and price and price > 0 and not extCost and (numAvail == nil or numAvail < 0) then DB.vendorBuy[id] = price / math.max(1, qty or 1) end
  end
end
local function buyCost(id)
  local m = market[id]
  local ah = m and (m.buy or m.cur)
  local v = DB.vendorBuy[id]
  if v and (not ah or v < ah) then return v, "vendedor" end
  return ah, ah and "AH" or nil
end

-------------------------------------------------------------------------------
-- Ventas y compras propias
-------------------------------------------------------------------------------
local function logSales()
  if not (C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions) then return end
  CDB.sales = CDB.sales or {}; CDB.seen = CDB.seen or {}
  for _, a in ipairs(C_AuctionHouse.GetOwnedAuctions() or {}) do
    if a.status == 1 and a.auctionID and not CDB.seen[a.auctionID] then
      CDB.seen[a.auctionID] = time()
      local id = a.itemKey and a.itemKey.itemID
      table.insert(CDB.sales, 1, {id = id, link = a.itemLink, qty = a.quantity or 1, got = a.buyoutAmount or a.bidAmount or 0, at = time()})
    end
  end
  while #CDB.sales > 500 do table.remove(CDB.sales) end
end
local function paidFor(id, qty)
  local b = CDB.bought and CDB.bought[id]
  if not b or b.qty <= 0 then return end
  return math.floor(b.cost / b.qty * qty)
end
local function addBought(id, qty, total)
  if not id or not qty or not total or total <= 0 then return end
  CDB.bought = CDB.bought or {}
  local b = CDB.bought[id] or {qty = 0, cost = 0}
  b.qty, b.cost, b.at = b.qty + qty, b.cost + total, time()
  CDB.bought[id] = b
  CDB.buys = CDB.buys or {}
  table.insert(CDB.buys, 1, {id = id, qty = qty, cost = total, at = time()})
  while #CDB.buys > 300 do table.remove(CDB.buys) end
end
local pendingCommodity
if C_AuctionHouse then
  if C_AuctionHouse.StartCommoditiesPurchase then hooksecurefunc(C_AuctionHouse, "StartCommoditiesPurchase", function(itemID, qty) pendingCommodity = {id = itemID, qty = qty} end) end
  if C_AuctionHouse.PlaceBid then hooksecurefunc(C_AuctionHouse, "PlaceBid", function(auctionID, amount)
    local ok, info = pcall(C_AuctionHouse.GetAuctionInfoByID, auctionID)
    local id = ok and info and info.itemKey and info.itemKey.itemID
    if id then addBought(id, info.quantity or 1, amount) end
  end) end
end

-------------------------------------------------------------------------------
-- Oportunidades
-------------------------------------------------------------------------------
local function name(id) return P.names[id] or ("#" .. id) end
local function flips(maxInv, minProfit)
  local out = {}
  for _, id in ipairs(ids) do
    local m = market[id]
    local q = m.q or P.qual[id]
    if q ~= 0 and m.val and m.n >= 5 and (m.age == nil or m.age <= 2) and m.cur <= maxInv and (m.spd == nil or m.spd >= 0.3) and (m.rate == nil or m.rate >= 0.1) then
      local sale = m.val * CUT
      local profit = sale - m.cur
      if profit >= minProfit and m.cur < m.val * 0.7 then
        out[#out + 1] = {kind = "flip", id = id, inv = m.cur, sale = sale, profit = profit, roi = profit / m.cur, conf = confidence(m), m = m}
      end
    end
  end
  return out
end
local function vendor(maxInv, minProfit)
  local out = {}
  for _, id in ipairs(ids) do
    local m = market[id]; local sell = DB.sell[id]
    local buy = m.buy or m.cur
    if sell and sell > 0 and buy < sell and buy <= maxInv and (m.age == nil or m.age <= 2) then
      local profit = sell - buy
      if profit >= minProfit then
        out[#out + 1] = {kind = "vendor", id = id, inv = buy, sale = sell, profit = profit, roi = profit / buy, conf = (m.age == nil or m.age <= 1) and 1 or 0.7, m = m}
      end
    end
  end
  return out
end
local function disenchant(maxInv, minProfit)
  local out = {}
  if not knowsEnchanting() then return out, "no" end
  for _, id in ipairs(ids) do
    local m = market[id]
    local buy = m.buy or m.cur
    if buy <= maxInv and (m.age == nil or m.age <= 2) then
      local ev, parts = deValue(id)
      if ev and ev - buy >= minProfit then
        out[#out + 1] = {kind = "de", id = id, inv = buy, sale = ev, profit = ev - buy, roi = (ev - buy) / buy, conf = 0.6 * ((m.age == nil or m.age <= 1) and 1 or 0.7), m = m, parts = parts}
      end
    end
  end
  return out
end
local PROF = {tailoring = "Tailoring", enchanting = "Enchanting", ["first-aid"] = "First Aid"}
local function craftList()
  -- recetas que conoces: las apuntadas al abrir cada profesión; si una profesión no se ha abierto, no se usa
  local list = {}
  for prof, data in pairs(CDB.recipes or {}) do for _, r in ipairs(data.list) do list[#list + 1] = {prof = prof, r = r} end end
  return list
end
local function crafts(maxInv, minProfit)
  local out = {}
  for _, cr in ipairs(craftList()) do
    local prof, r = cr.prof, cr.r
    do
      local pm = market[r.out]
      if pm and (pm.med or pm.cur) then
        local cost, ok, src = 0, true, {}
        for _, x in ipairs(r.reag) do
          local c, from = buyCost(x[1])
          if not c then ok = false; break end
          cost = cost + c * x[2]; src[#src + 1] = {x[1], x[2], c, from}
        end
        if ok and cost > 0 and cost <= maxInv then
          local sale = (pm.val or pm.med or pm.cur) * CUT * r.made
          local profit = sale - cost
          if profit >= minProfit then
            out[#out + 1] = {kind = "craft", id = r.out, inv = cost, sale = sale, profit = profit, roi = profit / cost, conf = confidence(pm), m = pm, recipe = r, prof = prof, src = src}
          end
        end
      end
    end
  end
  return out
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local TABS = {
  {key = "best", label = "Mejores"}, {key = "flip", label = "Flips"}, {key = "vendor", label = "Vendedor"},
  {key = "de", label = "Desencantar"}, {key = "craft", label = "Craftear"}, {key = "sales", label = "Ventas"},
}
local KIND = {flip = "|cff6fb7ffFlip|r", vendor = "|cff9fe08aVendedor|r", de = "|cffc890ffDesencantar|r", craft = "|cffffc060Craftear|r"}
local COLS = {
  {key = "name", label = "Objeto", w = 300, align = "LEFT"},
  {key = "kind", label = "Tipo", w = 90, align = "LEFT"},
  {key = "inv", label = "Inversión", w = 105, align = "RIGHT"},
  {key = "sale", label = "Vendes por", w = 105, align = "RIGHT"},
  {key = "profit", label = "Beneficio", w = 105, align = "RIGHT"},
  {key = "roi", label = "ROI", w = 65, align = "RIGHT"},
  {key = "spd", label = "Venden/día", w = 85, align = "RIGHT"},
  {key = "conf", label = "Fiable", w = 70, align = "RIGHT"},
  {key = "seen", label = "Datos", w = 105, align = "RIGHT"},
}
local SCOLS = {
  {key = "name", label = "Objeto", w = 380, align = "LEFT"},
  {key = "qty", label = "Cant.", w = 60, align = "RIGHT"},
  {key = "got", label = "Cobrado (sin 5 %)", w = 150, align = "RIGHT"},
  {key = "paid", label = "Pagaste", w = 130, align = "RIGHT"},
  {key = "profit", label = "Beneficio", w = 130, align = "RIGHT"},
  {key = "when", label = "Cuándo", w = 120, align = "RIGHT"},
}
local function ahFrame()
  if AuctionHouseFrame and AuctionHouseFrame:IsShown() then return AuctionHouseFrame end
  if AuctionFrame and AuctionFrame:IsShown() then return AuctionFrame end
end
local closingAH = false
local win, rows, heads = nil, {}, {}
local tab, sortKey, sortDesc = "best", "score", true

local function ago(t)
  if not t then return "?" end
  local m = math.floor((time() - t) / 60)
  if m < 60 then return m .. " min" elseif m < 1440 then return math.floor(m / 60) .. " h" else return math.floor(m / 1440) .. " d" end
end
local function money(c, size) if not c then return "" end; if c < 0 then return "|cffe06a5a−" .. UI.Money(-c, size or 11) .. "|r" end; return UI.Money(math.floor(c), size or 11) end

local function tipFor(self)
  local d = self.d; if not d then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local link = d.link or select(2, GetItemInfo(d.id))
  if IsShiftKeyDown() and link then GameTooltip:SetHyperlink(link); GameTooltip:Show(); return end
  GameTooltip:SetText(name(d.id), 1, 1, 1)
  local m = d.m
  if d.kind == "flip" or d.kind == "craft" or d.kind == "vendor" or d.kind == "de" then
    if m then
      GameTooltip:AddDoubleLine("Precio ahora (Auctionator)", money(m.cur), 0.8, 0.8, 0.8)
      if m.med then GameTooltip:AddDoubleLine(("Mediana %d días"):format(m.n), money(m.med), 0.8, 0.8, 0.8) end
      if m.m3 then GameTooltip:AddDoubleLine("Mediana de los 3 últimos días", money(m.m3), 0.8, 0.8, 0.8) end
      if m.val then GameTooltip:AddDoubleLine("Valor que uso (el más bajo de los dos)", money(m.val), 1, 0.82, 0.5) end
      if m.lo then GameTooltip:AddDoubleLine("Mín. / máx. del historial", money(m.lo, 10) .. " / " .. money(m.hi, 10), 0.8, 0.8, 0.8) end
      if m.avail then GameTooltip:AddDoubleLine("En venta de media", ("%d"):format(m.avail), 0.8, 0.8, 0.8) end
      if m.qty and m.qty > 0 then GameTooltip:AddDoubleLine("Unidades a la venta (último escaneo)", ("%d"):format(m.qty), 0.8, 0.8, 0.8) end
      if m.spd then GameTooltip:AddDoubleLine("Se venden al día (TSM)", ("%.1f"):format(m.spd), 0.8, 0.8, 0.8) end
      if m.avg and m.avg > 0 then GameTooltip:AddDoubleLine("Precio medio de venta real (TSM)", money(m.avg), 0.8, 0.8, 0.8) end
      if m.reset then
        local why = ""
        for _, ev in ipairs((U and U.events) or {}) do if ev.at == m.reset then why = ev.why end end
        GameTooltip:AddLine(("Mercado cambiado el %s (%s): solo cuento desde entonces."):format(date("%d/%m", m.reset), why), 1, 0.6, 0.3, true)
      end
      if m.rate then GameTooltip:AddDoubleLine("De lo que se pone a la venta, se vende", ("%d %%"):format(math.floor(m.rate * 100 + 0.5)), 0.8, 0.8, 0.8) end
      GameTooltip:AddLine(m.src == "auctionator" and "Precio de ahora: tu escaneo de Auctionator de hoy" or ("Precios: Data by Umbral Market (hace %s)"):format(U and ago(U.at) or "?"), 0.55, 0.55, 0.55, true)
    end
  end
  if d.kind == "flip" then
    GameTooltip:AddLine("Comprar ahora y revender a su precio normal (ya sin el 5 %).", 0.6, 0.6, 0.6, true)
    GameTooltip:AddDoubleLine("Compra como mucho a", money(m.val * CUT * 0.8), 1, 0.82, 0.5)
  elseif d.kind == "vendor" then
    GameTooltip:AddDoubleLine("Te paga el vendedor", money(d.sale), 1, 0.82, 0.5)
    GameTooltip:AddLine("Ganancia segura: el vendedor paga siempre lo mismo.", 0.6, 0.6, 0.6, true)
  elseif d.kind == "de" then
    GameTooltip:AddLine(("Desencantar (nivel requerido %d, %s):"):format(P.lvl[d.id] or 0, P.qual[d.id] == 3 and "azul" or "verde"), 1, 0.82, 0.5)
    for _, p in ipairs(d.parts or {}) do
      local q = p[2] == p[3] and tostring(p[2]) or (p[2] .. "-" .. p[3])
      GameTooltip:AddDoubleLine(("%d %%  ·  %s × %s"):format(math.floor(p[4] * 100 + 0.5), q, name(p[1])), money(matValue(p[1])) .. " c/u", 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine("Estimación con la tabla de WoW Forever de wow-professions.com (por nivel requerido). Precio de los materiales: mediana de Auctionator, sin el 5 %.", 0.55, 0.55, 0.55, true)
  elseif d.kind == "craft" then
    GameTooltip:AddLine(("%s · %s (x%s)"):format(d.prof, d.recipe.name, d.recipe.made), 1, 0.82, 0.5)
    for _, s in ipairs(d.src or {}) do
      GameTooltip:AddDoubleLine(("%d × %s (%s)"):format(s[2], name(s[1]), s[4]), money(s[3] * s[2]), 0.8, 0.8, 0.8)
    end
  end
  GameTooltip:AddLine("Clic: buscarlo en la subasta y ver su historial · Shift+clic: a la lista de Auctionator · Ctrl+clic: enlazarlo · Shift+ratón: tooltip del objeto", 0.5, 0.5, 0.5, true)
  GameTooltip:Show()
end

local function searchAH(n, id) return RT.SearchAH(n, id) end
local function toList(n)
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if not (A and A.CreateShoppingList) then RT:Print("necesito Auctionator para la lista.") return end
  DB.list = DB.list or {}
  for _, x in ipairs(DB.list) do if x == n then RT:Print(n .. " ya está en la lista «Rajnee · Flip».") return end end
  table.insert(DB.list, n)
  local terms = {}
  for _, x in ipairs(DB.list) do terms[#terms + 1] = '"' .. x .. '"' end
  pcall(A.CreateShoppingList, "RajneeTools", "Rajnee · Flip", terms)
  RT:Print(n .. " añadido a la lista «Rajnee · Flip» de Auctionator.")
end


-- historial abajo: 14 días de precio (Umbral; si no, tu Auctionator), con el precio de ahora y el de venta real
local CH_H = 150
local function showChart(id, d)
  local c = win.chart; if not c then return end
  local m = market[id]
  c.icon:SetIcon(select(5, GetInstant(id)))
  local q = (m and m.q) or P.qual[id]; local col = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  c.name:SetText((col and col.hex or "|cffffffff") .. name(id) .. "|r")
  -- puntos: {etiqueta, valor}
  local pts = {}
  if m and m.spark and #m.spark > 0 then
    local n = #m.spark
    for i, v in ipairs(m.spark) do pts[#pts + 1] = {n - i, v} end
  else
    local db = realmDB(); local e = db and db[tostring(id)]; local now = today()
    if type(e) == "table" and type(e.h) == "table" and now then
      for k = 13, 0, -1 do local v = e.h[now - k] or e.h[tostring(now - k)]; pts[#pts + 1] = {k, type(v) == "number" and v or 0} end
    end
  end
  local hi = 0
  for _, p in ipairs(pts) do hi = math.max(hi, p[2]) end
  if m and m.cur then hi = math.max(hi, m.cur) end
  if m and m.avg then hi = math.max(hi, m.avg) end
  for _, b in ipairs(c.bars) do b:Hide() end
  for _, l in ipairs(c.days) do l:Hide() end
  local W2 = c.plot:GetWidth(); local H2 = c.plot:GetHeight()
  local bw = #pts > 0 and math.floor(W2 / #pts) or W2
  for i, p in ipairs(pts) do
    local b = c.bars[i]
    if not b then b = UI.Solid(c.plot, "ARTWORK", C.accent, 0.85); c.bars[i] = b end
    local h = (hi > 0 and p[2] > 0) and math.max(2, p[2] / hi * (H2 - 4)) or 1
    b:ClearAllPoints(); b:SetSize(math.max(2, bw - 3), h); b:SetPoint("BOTTOMLEFT", c.plot, "BOTTOMLEFT", (i - 1) * bw + 1, 0)
    b:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], p[2] > 0 and (i == #pts and 1 or 0.6) or 0.15)
    b:Show()
    b.v, b.k = p[2], p[1]
    local l = c.days[i]
    if not l then l = UI.Text(c.plot, 9, false, C.dim); c.days[i] = l end
    l:ClearAllPoints(); l:SetPoint("TOP", c.plot, "BOTTOMLEFT", (i - 0.5) * bw, -2)
    l:SetText(p[1] == 0 and "hoy" or (i % 2 == 0 and ("-" .. p[1]) or "")); l:Show()
  end
  local function line(tex, v, r, g, bb)
    if not v or v <= 0 or hi <= 0 then tex:Hide(); return end
    tex:ClearAllPoints(); tex:SetHeight(2); tex:SetPoint("LEFT", c.plot, "BOTTOMLEFT", 0, v / hi * (H2 - 4)); tex:SetPoint("RIGHT", c.plot, "BOTTOMRIGHT", 0, v / hi * (H2 - 4))
    tex:SetColorTexture(r, g, bb, 0.9); tex:Show()
  end
  line(c.curLine, m and m.cur, 0.45, 0.85, 0.45)
  -- raya vertical el día que cambió el mercado
  c.resetLine:Hide()
  if m and m.reset and U and #pts > 0 then
    local daysAgo = math.floor((U.at - m.reset) / 86400)
    local idx = #pts - daysAgo
    if idx >= 1 and idx <= #pts then
      c.resetLine:ClearAllPoints(); c.resetLine:SetWidth(2)
      c.resetLine:SetPoint("TOP", c.plot, "TOPLEFT", (idx - 1) * bw, 0); c.resetLine:SetPoint("BOTTOM", c.plot, "BOTTOMLEFT", (idx - 1) * bw, 0)
      c.resetLine:SetColorTexture(1, 0.5, 0.2, 0.9); c.resetLine:Show()
    end
  end
  line(c.avgLine, m and m.avg, 0.95, 0.75, 0.3)
  c.max:SetText(hi > 0 and money(hi, 9) or "")
  local L = {}
  if m then
    L[#L + 1] = "|cff74d874— Ahora:|r " .. money(m.cur)
    if m.avg and m.avg > 0 then L[#L + 1] = "|cfff2bf4d— Se vende de media a:|r " .. money(m.avg) end
    if m.med then L[#L + 1] = ("Mediana %d días: %s"):format(m.n or 0, money(m.med)) end
    if m.reset then L[#L + 1] = ("|cffff9a50Mercado cambiado el %s: solo cuenta desde la raya naranja|r"):format(date("%d/%m", m.reset)) end
    if m.spd then L[#L + 1] = ("Se venden %.1f al día"):format(m.spd) .. (m.rate and (" · se vende el %d %% de lo puesto"):format(math.floor(m.rate * 100 + 0.5)) or "") end
    if m.qty and m.qty > 0 then L[#L + 1] = ("%d a la venta ahora"):format(m.qty) end
  else L[#L + 1] = "Sin datos de mercado." end
  c.info:SetText(table.concat(L, "\n"))
  c.hint:SetText(#pts == 0 and "Sin historial." or "Barras: precio de mercado de cada día (Umbral Market)")
  c:Show()
end
local function row(i, cols)
  local r = rows[i]
  if not r then
    r = CreateFrame("Button", nil, win.content); rows[i] = r
    r:SetHeight(ROW_H); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H); r:SetPoint("RIGHT", win.content, "RIGHT", 0, 0)
    r.bg = UI.Solid(r, "BACKGROUND", {1, 1, 1}, i % 2 == 0 and 0.025 or 0); r.bg:SetAllPoints()
    r.icon = UI.Icon(r, 18); r.icon:SetPoint("LEFT", 4, 0)
    r.c = {}
    r:RegisterForClicks("LeftButtonUp")
    r:SetScript("OnEnter", function(self) self.bg:SetColorTexture(1, 1, 1, 0.07); tipFor(self) end)
    r:SetScript("OnLeave", function(self) self.bg:SetColorTexture(1, 1, 1, i % 2 == 0 and 0.025 or 0); GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
      local d = self.d; if not d then return end
      local link = d.link or select(2, GetItemInfo(d.id))
      local n = P.names[d.id] or (link and link:match("%[(.-)%]"))
      if IsControlKeyDown() and link then local ins = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink; if ins then ins(link) end return end
      if IsShiftKeyDown() then if n then toList(n) end return end
      -- clic normal: ver su historial abajo y buscarlo en la subasta
      win.sel = d.id; showChart(d.id, d); refresh()
      if n and not searchAH(n, d.id) then RT:Print("abre la casa de subastas para buscar " .. n .. ".") end
    end)
  end
  -- columnas
  local x = 26
  for ci, c in ipairs(cols) do
    local fs = r.c[ci]
    if not fs then fs = UI.Text(r, 11, false); r.c[ci] = fs; fs:SetWordWrap(false) end
    fs:ClearAllPoints()
    local w = ci == 1 and (c.w - 26) or c.w
    fs:SetWidth(w - 8); fs:SetJustifyH(c.align)
    fs:SetPoint("LEFT", r, "LEFT", (ci == 1 and 26 or x) + (c.align == "RIGHT" and 0 or 0), 0)
    x = (ci == 1 and 26 + w) or (x + c.w)
    fs:Show()
  end
  for ci = #cols + 1, #r.c do r.c[ci]:Hide() end
  return r
end

local function header(cols)
  local x = 10
  for i, c in ipairs(cols) do
    local h = heads[i]
    if not h then
      h = CreateFrame("Button", nil, win.head); heads[i] = h
      h:SetHeight(20)
      h.t = UI.Text(h, 11, true, C.accent); h.t:SetAllPoints(); h.t:SetWordWrap(false)
      h:SetScript("OnClick", function(self)
        if sortKey == self.key then sortDesc = not sortDesc else sortKey = self.key; sortDesc = self.key ~= "name" end
        refresh()
      end)
    end
    h.key = c.key
    h:ClearAllPoints(); h:SetPoint("LEFT", win.head, "LEFT", x, 0); h:SetWidth(c.w - 8)
    h.t:SetJustifyH(c.align)
    h.t:SetText(c.label .. (sortKey == c.key and (sortDesc and " v" or " ^") or ""))
    h:Show()
    x = x + c.w
  end
  for i = #cols + 1, #heads do heads[i]:Hide() end
end

local function parseGold(eb, default)
  local t = (eb:GetText() or ""):gsub(",", ".")
  local v = tonumber(t)
  if not v then return default end
  return math.floor(v * 10000)
end

refresh = function()
  if not win or not win:IsShown() then return end
  for i, b in ipairs(win.tabs) do b:SetActive(b.key == tab) end
  for _, r in ipairs(rows) do r:Hide() end
  local maxInv = parseGold(win.maxInv, 999999 * 10000)
  local minProfit = parseGold(win.minProfit, 0)
  local list = {}
  local note
  if tab == "sales" then
    header(SCOLS)
    local s24, g24, p24 = 0, 0, 0
    for _, s in ipairs(CDB.sales or {}) do
      local paid = s.id and paidFor(s.id, s.qty)
      list[#list + 1] = {sale = true, id = s.id, link = s.link, qty = s.qty, got = s.got, paid = paid, profit = paid and (s.got - paid), when = s.at}
      if time() - s.at < 86400 then s24 = s24 + 1; g24 = g24 + s.got; if paid then p24 = p24 + s.got - paid end end
    end
    note = ("24 h: %d ventas, %s cobrado (beneficio en lo comprado: %s)"):format(s24, money(g24), money(p24))
    if sortKey ~= "when" and sortKey ~= "got" and sortKey ~= "profit" and sortKey ~= "qty" and sortKey ~= "paid" and sortKey ~= "name" then sortKey, sortDesc = "when", true end
    table.sort(list, function(a, b)
      local x, y = a[sortKey], b[sortKey]
      if sortKey == "name" then x, y = name(a.id or 0), name(b.id or 0) end
      if x == nil then return false elseif y == nil then return true end
      if sortDesc then return x > y else return x < y end
    end)
    for i = 1, math.min(#list, MAX_ROWS) do
      local d = list[i]
      local r = row(i, SCOLS); r.d = {id = d.id, link = d.link}
      local _, _, _, _, tex = GetInstant(d.id or 0)
      r.icon:SetIcon(tex)
      local q = P.qual[d.id or 0]; local col = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
      r.c[1]:SetText((col and col.hex or "|cffffffff") .. (d.link and d.link:match("%[(.-)%]") or name(d.id or 0)) .. "|r")
      r.c[2]:SetText(d.qty); r.c[3]:SetText(money(d.got)); r.c[4]:SetText(d.paid and money(d.paid) or "|cff776a5c—|r")
      r.c[5]:SetText(d.profit and money(d.profit) or "|cff776a5c—|r"); r.c[6]:SetText(ago(d.when))
      r:Show()
    end
  else
    header(COLS)
    if tab == "best" or tab == "flip" then for _, x in ipairs(flips(maxInv, minProfit)) do list[#list + 1] = x end end
    if tab == "best" or tab == "vendor" then for _, x in ipairs(vendor(maxInv, minProfit)) do list[#list + 1] = x end end
    if tab == "best" or tab == "de" then
      local t, no = disenchant(maxInv, minProfit)
      if no and tab == "de" then note = "No veo Enchanting en este personaje: desencantar solo sale con quien lo tenga." end
      for _, x in ipairs(t) do list[#list + 1] = x end
    end
    if tab == "best" or tab == "craft" then
      if not CDB.recipes and tab == "craft" then note = "Abre una vez cada profesión (Tailoring, Enchanting, First Aid…) para que Flip apunte tus recetas." end
      for _, x in ipairs(crafts(maxInv, minProfit)) do list[#list + 1] = x end
    end
    -- puntuación: mucho retorno por poca inversión y datos fiables
    for _, d in ipairs(list) do
      d.score = math.min(d.roi, 5) * (0.3 + 0.7 * d.conf)
      d.name = name(d.id); d.seen = d.m and d.m.n or 0; d.spd = d.m and d.m.spd or -1
    end
    local key = sortKey
    if key == "kind" then key = "kind" end
    table.sort(list, function(a, b)
      local x, y = a[key] or a.score, b[key] or b.score
      if key == "name" then x, y = a.name, b.name end
      if x == y then return a.score > b.score end
      if sortDesc then return x > y else return x < y end
    end)
    for i = 1, math.min(#list, MAX_ROWS) do
      local d = list[i]
      local r = row(i, COLS); r.d = d
      r.bg:SetColorTexture(1, 1, 1, d.id == win.sel and 0.1 or (i % 2 == 0 and 0.025 or 0))
      local _, _, _, _, tex = GetInstant(d.id)
      r.icon:SetIcon(tex)
      local q = P.qual[d.id]; local col = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
      r.c[1]:SetText((col and col.hex or "|cffffffff") .. d.name .. "|r")
      r.c[2]:SetText(KIND[d.kind])
      r.c[3]:SetText(money(d.inv)); r.c[4]:SetText(money(d.sale)); r.c[5]:SetText("|cff9fe08a+|r" .. money(d.profit))
      r.c[6]:SetText(("%d %%"):format(math.floor(d.roi * 100 + 0.5)))
      r.c[7]:SetText(d.m and d.m.spd and (d.m.spd >= 1 and ("%.0f"):format(d.m.spd) or ("%.1f"):format(d.m.spd)) or "|cff776a5c?|r")
      local cf = d.conf
      r.c[8]:SetText(cf >= 0.66 and "|cff9fe08aalta|r" or (cf >= 0.33 and "|cffe0c060media|r" or "|cffe06a5abaja|r"))
      local age = d.m and d.m.age
      r.c[9]:SetText(("%s%s"):format(d.m and d.m.n and (d.m.n .. " días") or "", age and (age <= 0 and " · hoy" or (" · hace " .. age .. " d")) or ""))
      r:Show()
    end
  end
  win.content:SetHeight(math.max(1, math.min(#list, MAX_ROWS) * ROW_H))
  if win.chart then
    local has = win.sel ~= nil
    win.chart.empty:SetShown(not has)
    for _, k in ipairs({"icon", "name", "info", "plot", "max", "hint"}) do win.chart[k]:SetShown(has) end
  end
  win.scroll.Update()
  local empty
  if not realmDB() and not U then empty = "No hay datos de Auctionator. Abre la subasta con Auctionator para que haga su escaneo."
  elseif #list == 0 then empty = note or "Nada que cumpla los filtros. Prueba a subir la inversión máxima o bajar el beneficio mínimo." end
  win.empty:SetText(empty or ""); win.empty:SetShown(empty ~= nil)
  -- barra de arriba
  local s24, g24 = 0, 0
  for _, s in ipairs(CDB.sales or {}) do if time() - s.at < 86400 then s24 = s24 + 1; g24 = g24 + s.got end end
  win.top:SetText(("|cffe8d5b0AH:|r %s   |cffe8d5b0objetos con precio:|r %d   |cffe8d5b0vendido 24 h:|r %d (%s)"):format(
    UnitFactionGroup("player") == "Horde" and "Horda" or (UnitFactionGroup("player") or "?"), #ids, s24, money(g24)))
  win.foot.text:SetText((note and tab ~= "sales" and #list > 0 and (note .. "   ") or "") ..
    (loading > 0 and ("|cffe0c060cargando datos de objetos: quedan %d|r · "):format(loading) or "") ..
    ("%d resultados · |cffd8c8a8Data by Umbral Market|r (umbralmarket.com/forever, EU · PvP · Horda, hace %s) + tu Auctionator · Flip = precio < 70 %% de la mediana de 14 días"):format(#list, U and ago(U.at) or "?"))
  if tab == "sales" then win.foot.text:SetText(note or "") end
end

local function build()
  win = UI.Window("RajneeFlipFrame", W, H, {title = "Flip", sub = "Oportunidades en la subasta · solo consulta, nunca compra", icon = "Interface\\Icons\\INV_Misc_Coin_17", db = DB})
  local body = win.body
  win.top = UI.Text(win, 11, false); win.top:SetPoint("RIGHT", win.title:GetParent(), "RIGHT", -44, 0)
  -- pestañas
  win.tabs = {}
  local x = 8
  for _, t in ipairs(TABS) do
    local b = UI.Button(body, t.label, 104, 22, 11); b:SetPoint("TOPLEFT", x, -8); x = x + 108
    b.key = t.key
    b:SetScript("OnClick", function() tab = t.key; if tab == "sales" then sortKey, sortDesc = "when", true elseif sortKey == "when" or sortKey == "got" then sortKey, sortDesc = "score", true end; refresh() end)
    win.tabs[#win.tabs + 1] = b
  end
  -- filtros
  local function box(label, w, default, anchor)
    local l = UI.Text(body, 11, false, C.dim); l:SetPoint("LEFT", anchor, "RIGHT", 14, 0); l:SetText(label)
    local eb = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
    eb:SetSize(w, 22); eb:SetAutoFocus(false); eb:SetPoint("LEFT", l, "RIGHT", 8, 0); eb:SetText(default)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus(); refresh() end)
    eb:SetScript("OnEditFocusLost", function() refresh() end)
    return eb, eb
  end
  local anchor = win.tabs[#win.tabs]
  win.maxInv = box("Inversión máx. (g)", 44, tostring(DB.maxInv or 20), anchor)
  win.minProfit = box("Beneficio mín. (g)", 44, tostring(DB.minProfit or 0.1), win.maxInv)
  win.maxInv:HookScript("OnTextChanged", function(self) DB.maxInv = tonumber(self:GetText()) or DB.maxInv end)
  win.minProfit:HookScript("OnTextChanged", function(self) DB.minProfit = tonumber((self:GetText() or ""):gsub(",", ".")) or DB.minProfit end)
  local rb = UI.Button(body, "Releer precios", 104, 22, 10); rb:SetPoint("TOPRIGHT", -10, -8)
  rb:SetScript("OnClick", function() buildMarket(); loadAll(); refresh() end)
  rb.tip = "Vuelve a leer los precios de Auctionator (se hace solo al cerrar la subasta)."
  -- cabecera de columnas + lista
  win.head = CreateFrame("Frame", nil, body); win.head:SetPoint("TOPLEFT", 4, -38); win.head:SetPoint("TOPRIGHT", -4, -38); win.head:SetHeight(22)
  UI.Solid(win.head, "BACKGROUND", {0, 0, 0}, 0.3):SetAllPoints()
  win.scroll = UI.Scroll(body)
  win.scroll:SetPoint("TOPLEFT", 4, -62); win.scroll:SetPoint("BOTTOMRIGHT", -4, 28 + CH_H + 6)
  local c = CreateFrame("Frame", nil, body); win.chart = c
  c:SetPoint("BOTTOMLEFT", 4, 28); c:SetPoint("BOTTOMRIGHT", -4, 28); c:SetHeight(CH_H)
  UI.Solid(c, "BACKGROUND", C.panel, 1):SetAllPoints(); UI.Border(c, C.line)
  c.icon = UI.Icon(c, 32); c.icon:SetPoint("TOPLEFT", 10, -10)
  c.name = UI.Text(c, 13, true); c.name:SetPoint("LEFT", c.icon, "RIGHT", 8, 0); c.name:SetWidth(300); c.name:SetJustifyH("LEFT")
  c.info = UI.Text(c, 11, false); c.info:SetPoint("TOPLEFT", c.icon, "BOTTOMLEFT", 0, -8); c.info:SetWidth(380); c.info:SetJustifyH("LEFT"); c.info:SetSpacing(3)
  c.plot = CreateFrame("Frame", nil, c); c.plot:SetPoint("TOPLEFT", 440, -22); c.plot:SetPoint("BOTTOMRIGHT", -14, 22)
  UI.Solid(c.plot, "BACKGROUND", {0, 0, 0}, 0.25):SetAllPoints()
  c.bars, c.days = {}, {}
  c.curLine = c.plot:CreateTexture(nil, "OVERLAY"); c.avgLine = c.plot:CreateTexture(nil, "OVERLAY"); c.resetLine = c.plot:CreateTexture(nil, "OVERLAY")
  c.max = UI.Text(c, 9, false, C.dim); c.max:SetPoint("BOTTOMLEFT", c.plot, "TOPLEFT", 0, 3)
  c.hint = UI.Text(c, 9, false, C.dim); c.hint:SetPoint("BOTTOMRIGHT", c.plot, "TOPRIGHT", 0, 3)
  c.empty = UI.Text(c, 12, false, C.dim); c.empty:SetPoint("CENTER"); c.empty:SetText("Clic en un objeto: lo busca en la subasta y aquí ves su historial de precios.")
  c:SetScript("OnShow", nil)
  win.content = win.scroll.child; win.content:SetWidth(W - 24)
  win.empty = UI.Text(body, 12, false, C.dim); win.empty:SetPoint("TOPLEFT", 16, -74); win.empty:SetWidth(W - 40); win.empty:SetJustifyH("LEFT")
  win.foot = UI.Footer(win, 24)
  win:SetScript("OnHide", function() if ahFrame() and not closingAH then DB.autoOpen = false end end)
  win:SetScript("OnShow", function()
    if #ids == 0 or not DB.builtAt or time() - DB.builtAt > 600 then buildMarket(); loadAll() end
    refresh()
  end)
  win:HookScript("OnShow", function() if ahFrame() then DB.autoOpen = true end; if tabBtn then tabBtn:SetActive(true) end end)
  win:HookScript("OnHide", function() if tabBtn then tabBtn:SetActive(false) end end)
end

-- con la subasta abierta, Flip va pegado a su derecha (y no se arrastra); sin ella, suelto donde lo dejaste
local function place()
  local ah = ahFrame()
  win:ClearAllPoints()
  if ah then
    win.docked = true
    win:SetPoint("TOPLEFT", ah, "TOPRIGHT", 4, 0)
  else
    win.docked = false
    local pos = DB.pos
    if pos then win:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else win:SetPoint("CENTER") end
  end
end
local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else place(); win:Show() end
end
RT.Flip = {toggle = toggle}

-- botón de Flip en la fila de iconos de encima de la subasta
local tabBtn
local function makeTab()
  tabBtn = RT.AHButton("flip", 2, "Interface\\Icons\\INV_Misc_Coin_17", "Flip", "Oportunidades en la subasta: flips, vendedor, desencantar y craftear.", toggle)
  tabBtn:SetActive(win and win:IsShown())
end
local function onAHShow()
  makeTab()
  if DB.autoOpen ~= false then
    if not win then build() end
    place(); win:Show()
  end
end
RT._flipRow = function(i) return rows[i or 1] end
RT._flipTest = function(t)
  if not win then build() end; tab = t or "best"; win:Show(); buildMarket(); refresh()
  local o = {}
  for _, r in ipairs(rows) do if r:IsShown() then o[#o + 1] = (r.c[1]:GetText() or "") .. " | " .. (r.c[2]:GetText() or "") .. " | " .. (r.c[5]:GetText() or "") end end
  return #ids, table.concat(o, "\n"), win.empty:IsShown() and win.empty:GetText() or ""
end

-- eventos
local ev = CreateFrame("Frame")
for _, e in ipairs({"AUCTION_HOUSE_CLOSED", "OWNED_AUCTIONS_UPDATED", "AUCTION_HOUSE_SHOW", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE",
  "MERCHANT_SHOW", "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PRICE_UPDATED", "GET_ITEM_INFO_RECEIVED"}) do pcall(ev.RegisterEvent, ev, e) end
local lastTotal
local pend
ev:SetScript("OnEvent", function(_, e, a1, a2)
  if e == "AUCTION_HOUSE_CLOSED" then
    if win and win:IsShown() and win.docked then closingAH = true; win:Hide(); closingAH = false end
    C_Timer.After(1.5, function() buildMarket() end)
    return
  end
  if e == "AUCTION_HOUSE_SHOW" then
    C_Timer.After(0.9, function() pcall(onAHShow) end)
    if C_AuctionHouse and C_AuctionHouse.QueryOwnedAuctions then C_Timer.After(1, function() pcall(C_AuctionHouse.QueryOwnedAuctions, {}) end) end
    return
  end
  if e == "OWNED_AUCTIONS_UPDATED" then pcall(logSales); if win and win:IsShown() then refresh() end return end
  if e == "TRADE_SKILL_SHOW" or e == "TRADE_SKILL_LIST_UPDATE" then
    if not pend then pend = true; C_Timer.After(0.8, function() pend = false; pcall(cacheRecipes) end) end
    return
  end
  if e == "MERCHANT_SHOW" then C_Timer.After(0.3, function() pcall(cacheMerchant) end) return end
  if e == "COMMODITY_PRICE_UPDATED" then lastTotal = a2 return end
  if e == "COMMODITY_PURCHASE_SUCCEEDED" then
    if pendingCommodity and lastTotal then addBought(pendingCommodity.id, pendingCommodity.qty, lastTotal) end
    pendingCommodity, lastTotal = nil, nil
    return
  end
  if e == "GET_ITEM_INFO_RECEIVED" and win and win:IsShown() and loading == 0 then
    if not pend then pend = true; C_Timer.After(1, function() pend = false; refresh() end) end
  end
end)

SLASH_RAJNEEFLIP1 = "/flip"
SlashCmdList.RAJNEEFLIP = toggle

RajneeToolsDB = RajneeToolsDB or {}
RajneeToolsDB.flip = RajneeToolsDB.flip or {}
DB = RajneeToolsDB.flip
DB.sell = DB.sell or {}; DB.ilvl = DB.ilvl or {}; DB.vendorBuy = DB.vendorBuy or {}
RajneeToolsDB.precios = RajneeToolsDB.precios or {}
P = RajneeToolsDB.precios
P.names = P.names or {}; P.qual = P.qual or {}; P.lvl = P.lvl or {}
RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.flip = RajneeCharDB.flip or {}
CDB = RajneeCharDB.flip
end)
