-- Rajnee Tools · Twink: en la casa de subastas, las piezas que mejor le vienen al druida feral
-- (las que ya puede llevar y las que podrá llevar en pocos niveles), comparadas con lo que lleva puesto.
-- Solo druida y por debajo de 60. Valor feral = Fuerza + Agilidad + Poder de ataque / 2
-- (en forma de oso o gato el arma no pega: solo cuentan sus estadísticas).
local RT = RajneeTools
RT:ModuleBody("twink", function()
local UI, C = RT.UI, RT.C
local CDB
-- este cliente solo trae la versión C_Item de estas funciones
local function GetItemInfo(x) local f = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo; if f then return f(x) end end

local AHEAD = 5      -- niveles por delante que también enseña
local BEHIND = 6     -- y por detrás
local PER_SLOT = 3
local W = 520

local WEIGHTS = {STR = 1, AGI = 1, AP = 0.5}
local STAT_KEYS = {
  ITEM_MOD_STRENGTH_SHORT = "STR", ITEM_MOD_AGILITY_SHORT = "AGI", ITEM_MOD_STAMINA_SHORT = "STA",
  ITEM_MOD_ATTACK_POWER_SHORT = "AP", ITEM_MOD_MELEE_ATTACK_POWER_SHORT = "AP", ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "AP",
}
local STAT_LABEL = {STR = "Str", AGI = "Agi", AP = "AP", STA = "Sta"}

-- lo que puede llevar un druida
local WEAPON_OK = {[4] = true, [5] = true, [10] = true, [13] = true, [15] = true} -- maza 1M/2M, bastón, puño, daga
local ARMOR_OK = {[0] = true, [1] = true, [2] = true, [8] = true}                -- varios, tela, cuero, ídolo

-- dónde va cada pieza
local SLOTS = {
  INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3}, INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5},
  INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7}, INVTYPE_FEET = {8}, INVTYPE_WRIST = {9}, INVTYPE_HAND = {10},
  INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14}, INVTYPE_CLOAK = {15},
  INVTYPE_WEAPON = {16}, INVTYPE_WEAPONMAINHAND = {16}, INVTYPE_2HWEAPON = {16, two = true},
  INVTYPE_HOLDABLE = {17}, INVTYPE_RELIC = {18},
}
local SLOT_NAME = {"Cabeza", "Cuello", "Hombros", nil, "Pecho", "Cintura", "Piernas", "Pies", "Muñecas", "Manos",
  "Anillo", "Anillo", "Abalorio", "Abalorio", "Capa", "Arma", "Mano izq.", "Ídolo"}
local SLOT_ORDER = {16, 17, 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 13, 18}

local function isDruid() local _, c = UnitClass("player"); return c == "DRUID" end
-- con el druida se mira lo que lleva puesto; con otro personaje (el mago), la foto guardada del druida
local function druidSnap()
  local A = RajneeToolsDB and RajneeToolsDB.twinkDruid
  return A
end
local function saveSnap()
  if not isDruid() then return end
  RajneeToolsDB = RajneeToolsDB or {}
  local g = {}
  for s = 1, 18 do g[s] = GetInventoryItemLink("player", s) end
  RajneeToolsDB.twinkDruid = {name = UnitName("player"), level = UnitLevel("player") or 1, gear = g, at = time()}
end
local function level()
  if isDruid() then return UnitLevel("player") or 1 end
  local d = druidSnap(); return d and d.level or 1
end
local function active() return isDruid() and level() < 60 end
local function slotLink(slot)
  if isDruid() then return GetInventoryItemLink("player", slot) end
  local d = druidSnap(); return d and d.gear and d.gear[slot]
end

-------------------------------------------------------------------------------
-- Estadísticas y valor feral
-------------------------------------------------------------------------------
local statCache = {}
local TIP_PAT = {
  {"^%+(%d+) Strength", "STR"}, {"^%+(%d+) Agility", "AGI"}, {"^%+(%d+) Stamina", "STA"},
  {"^%+(%d+) Attack Power", "AP"}, {"attack power by (%d+)", "AP"},
}
local function readStats(link)
  if not link then return end
  if statCache[link] then return statCache[link] end
  local out, any = {}, false
  local f = (C_Item and C_Item.GetItemStats) or GetItemStats
  local ok, st = pcall(f, link)
  if ok and type(st) == "table" then
    for k, v in pairs(st) do local s = STAT_KEYS[k]; if s then out[s] = (out[s] or 0) + v; any = true end end
    if next(st) then any = true end
  end
  if not any and C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local ok2, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if ok2 and data and data.lines then
      for _, l in ipairs(data.lines) do
        local t = l.leftText or ""
        for _, p in ipairs(TIP_PAT) do local n = t:match(p[1]); if n then out[p[2]] = (out[p[2]] or 0) + tonumber(n); any = true end end
      end
      if #data.lines > 2 and not any and GetItemInfo(link) then any = true end
    end
  end
  if not any then return nil end -- aún sin datos del servidor
  statCache[link] = out
  return out
end
local function score(st)
  if not st then return 0 end
  local s = 0
  for k, w in pairs(WEIGHTS) do s = s + (st[k] or 0) * w end
  return s
end
local function statText(st)
  local t = {}
  for _, k in ipairs({"STR", "AGI", "AP", "STA"}) do
    if st and st[k] and st[k] ~= 0 then
      local col = k == "STA" and "|cff9a8a7a" or "|cffe8d5b0"
      t[#t + 1] = col .. "+" .. st[k] .. " " .. STAT_LABEL[k] .. "|r"
    end
  end
  return #t > 0 and table.concat(t, "  ") or "|cff776a5csin Str/Agi|r"
end
local function equippedScore(slot)
  local link = slotLink(slot)
  if not link then return 0, nil end
  return score(readStats(link)), link
end
-- cuánto mejora respecto a lo que llevas (anillos y abalorios: contra el peor de los dos)
local function gain(equipLoc, sc)
  local sl = SLOTS[equipLoc]; if not sl then return end
  if sl.two then return sc - (equippedScore(16) + equippedScore(17)), 16 end
  if #sl == 2 then
    local a, b = equippedScore(sl[1]), equippedScore(sl[2])
    return sc - math.min(a, b), sl[1]
  end
  return sc - equippedScore(sl[1]), sl[1]
end

-- igual que gain, pero sabiendo solo el hueco (de qué búsqueda salió)
local function gainSlot(slot, sc)
  if slot == 11 or slot == 13 then return sc - math.min(equippedScore(slot), equippedScore(slot + 1)), slot end
  return sc - equippedScore(slot), slot
end
local function usable(link)
  local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local _, _, _, equipLoc, _, classID, subID = get(link)
  if not SLOTS[equipLoc] then return end
  if classID == 2 and WEAPON_OK[subID] then return equipLoc end
  if classID == 4 and ARMOR_OK[subID] then return equipLoc end
end

-------------------------------------------------------------------------------
-- Escaneo de la casa de subastas: como lo harías a mano, una búsqueda por hueco
-- (Armor › Leather + Cloth › Chest, Armor › Miscellaneous › Neck…, Weapons › bastones y mazas…)
-------------------------------------------------------------------------------
local function F(classID, subClassID, inv) return {classID = classID, subClassID = subClassID, inventoryType = inv} end
local function both(inv) return {F(4, 1, inv), F(4, 2, inv)} end -- tela y cuero
local QUERIES = {
  {slot = 16, name = "Armas", filters = {F(2, 10), F(2, 5), F(2, 4), F(2, 15), F(2, 13)}},
  {slot = 5, name = "Pecho", filters = {F(4, 1, 5), F(4, 2, 5), F(4, 1, 20), F(4, 2, 20)}},
  {slot = 7, name = "Piernas", filters = both(7)},
  {slot = 1, name = "Cabeza", filters = both(1)},
  {slot = 3, name = "Hombros", filters = both(3)},
  {slot = 10, name = "Manos", filters = both(10)},
  {slot = 8, name = "Pies", filters = both(8)},
  {slot = 6, name = "Cintura", filters = both(6)},
  {slot = 9, name = "Muñecas", filters = both(9)},
  {slot = 15, name = "Capa", filters = {F(4, 1, 16)}},
  {slot = 2, name = "Cuello", filters = {F(4, 0, 2)}},
  {slot = 11, name = "Anillos", filters = {F(4, 0, 11)}},
  {slot = 13, name = "Abalorios", filters = {F(4, 0, 12)}},
  {slot = 17, name = "Mano izquierda", filters = {F(4, 0, 23)}},
}

local scan -- {mode, qi, page, found = {key -> {link, price, lvl, slot}}, seen}
local win, refresh
local function setStatus(t) if win then win.status:SetText(t) end end
local function dbg(t) if CDB and CDB.debug then RT:Print("|cff9a8a7atwink:|r " .. t) end end

local function addFound(link, price, lvl, slot)
  if not link or not price or price <= 0 then return end
  -- misma pieza = mismo objeto y mismo sufijo («of the Monkey»…), sin el id único de cada copia
  local id, suf = link:match("item:(%d+):[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:|]*)")
  local key = id and (id .. ":" .. (suf or "")) or link
  local cur = scan.found[key]
  if not cur or price < cur.price then scan.found[key] = {link = link, price = price, lvl = lvl, slot = slot} end
end
local function publish()
  local list = {}
  for _, v in pairs(scan.found) do list[#list + 1] = v end
  CDB.results = list
end

local nextQuery
local function finish()
  publish(); CDB.at = time(); CDB.level = level()
  dbg(("fin: %d piezas"):format(#CDB.results))
  scan = nil
  if win then win.scanBtn:SetText("Buscar") end
  refresh()
end
local function advance()
  publish()
  scan.qi = scan.qi + 1; scan.page = 0; scan.idx = 0
  if scan.qi > #QUERIES then finish() else refresh(); C_Timer.After(0.25, nextQuery) end
end

-- API antigua (AuctionFrame): QueryAuctionItems con el filtro de la categoría, páginas de 50
local function legacyPage()
  if not scan or not scan.waiting then return end
  scan.waiting = false
  local q = QUERIES[scan.qi]
  local batch, total = GetNumAuctionItems("list")
  for i = 1, batch or 0 do
    local _, _, count, _, _, lvl, _, _, _, buyout = GetAuctionItemInfo("list", i)
    local link = GetAuctionItemLink("list", i)
    if buyout and buyout > 0 then addFound(link, buyout / math.max(1, count or 1), lvl, q.slot) end
  end
  scan.seen = scan.seen + (batch or 0)
  dbg(("%s pág. %d: %d de %d"):format(q.name, scan.page, batch or 0, total or 0))
  scan.page = scan.page + 1
  if scan.page < math.ceil((total or 0) / 50) and scan.page < 10 then publish(); refresh(); C_Timer.After(0.2, nextQuery)
  else advance() end
end

-- API moderna (AuctionHouseFrame): SendBrowseQuery con el filtro de la categoría
local function modernProcess()
  local q = QUERIES[scan.qi]
  local res = C_AuctionHouse.GetBrowseResults() or {}
  for i = (scan.idx or 0) + 1, #res do
    local k = res[i].itemKey
    if k and k.itemID then
      local link = ("item:%d::::::%d"):format(k.itemID, k.itemSuffix or 0)
      local _, full, _, _, minLvl = GetItemInfo(link)
      addFound(full or link, res[i].minPrice, minLvl, q.slot)
    end
  end
  scan.seen = scan.seen + (#res - (scan.idx or 0))
  scan.idx = #res
  return #res
end
local function modernResults()
  if not scan or not scan.waiting then return end
  scan.last = GetTime()
  local n = modernProcess()
  local full = C_AuctionHouse.HasFullBrowseResults and C_AuctionHouse.HasFullBrowseResults()
  dbg(("%s: %d resultados%s"):format(QUERIES[scan.qi].name, n, full and "" or " (hay más)"))
  if full or n >= 500 then scan.waiting = false; advance()
  else publish(); refresh(); pcall(C_AuctionHouse.RequestMoreBrowseResults) end
end

nextQuery = function()
  if not scan then return end
  local q = QUERIES[scan.qi]
  local lv = level()
  local lo, hi = math.max(1, lv - BEHIND), lv + AHEAD
  scan.waiting = true; scan.last = GetTime()
  local ok, err
  if scan.mode == "legacy" then
    if CanSendAuctionQuery and not CanSendAuctionQuery() then scan.waiting = false; C_Timer.After(0.3, nextQuery) return end
    ok, err = pcall(QueryAuctionItems, "", lo, hi, scan.page, false, 0, false, false, q.filters)
  else
    ok, err = pcall(C_AuctionHouse.SendBrowseQuery, {searchString = "", sorts = {}, filters = {}, itemClassFilters = q.filters, minLevel = lo, maxLevel = hi})
  end
  if not ok then dbg(q.name .. ": " .. tostring(err)); scan.waiting = false; advance() return end
  if refresh then refresh() end
end

-- vigilante: si una búsqueda deja de contestar 4 s, pasa a la siguiente (nunca se queda colgado)
local function guard()
  if not scan then return end
  if scan.waiting and GetTime() - (scan.last or 0) > 4 then
    dbg(QUERIES[scan.qi].name .. ": sin respuesta, sigo")
    scan.waiting = false
    if scan.mode == "modern" then pcall(modernProcess) end
    advance()
  end
  if scan then C_Timer.After(1, guard) end
end
-------------------------------------------------------------------------------
-- Sin escanear: lo que Auctionator ya vio (precio y antigüedad de su base de datos)
-------------------------------------------------------------------------------
local function auctionatorDB()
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
local adb = {} -- lista desde Auctionator
local function readAuctionator()
  wipe(adb)
  local db = auctionatorDB(); if not db then return 0 end
  local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local d0 = Auctionator and Auctionator.Constants and Auctionator.Constants.SCAN_DAY_0
  local now = d0 and math.floor((time() - d0) / 86400)
  for key, e in pairs(db) do
    local k = tostring(key)
    local id = tonumber(k:match("^%D*(%d+)"))
    local suf = k:match("^%d+:(%-?%d+)$")
    local price = type(e) == "number" and e or (type(e) == "table" and (e.m or e.l))
    if id and price and price > 0 then
      local _, _, _, loc, _, cls, sub = get(id)
      if SLOTS[loc] and ((cls == 2 and WEAPON_OK[sub]) or (cls == 4 and ARMOR_OK[sub])) then
        local age
        if now and type(e) == "table" and type(e.h) == "table" then
          local last; for d in pairs(e.h) do local n = tonumber(d); if n and (not last or n > last) then last = n end end
          if last then age = now - last end
        end
        adb[#adb + 1] = {link = suf and ("item:%d::::::%s"):format(id, suf) or ("item:" .. id), price = price, age = age, adb = true}
      end
    end
  end
  return #adb
end

local function startScan()
  if scan then finish() return end -- «Parar»: te quedas con lo visto
  local legacy = AuctionFrame and AuctionFrame:IsShown() and QueryAuctionItems
  local modern = AuctionHouseFrame and AuctionHouseFrame:IsShown() and C_AuctionHouse and C_AuctionHouse.SendBrowseQuery
  if not legacy and not modern then RT:Print("abre la casa de subastas primero.") return end
  scan = {mode = modern and "modern" or "legacy", qi = 1, page = 0, idx = 0, seen = 0, found = {}}
  dbg("modo " .. scan.mode)
  if win then win.scanBtn:SetText("Parar") end
  nextQuery()
  C_Timer.After(1, guard)
end

-------------------------------------------------------------------------------
-- La lista
-------------------------------------------------------------------------------
local rows, content = {}, nil
local ROW_H = 34

local function searchAH(name)
  if not name then return end
  if BrowseName and AuctionFrameBrowse_Search then BrowseName:SetText(name); pcall(AuctionFrameBrowse_Search) return end
  local sb = AuctionHouseFrame and AuctionHouseFrame.SearchBar
  if sb and sb.SetSearchText then sb:SetSearchText(name); if sb.StartSearch then pcall(sb.StartSearch, sb) end end
end

local function header(i)
  local h = rows[i]
  if not h then
    h = CreateFrame("Button", nil, content); rows[i] = h
    h.bg = UI.Solid(h, "BACKGROUND", {0, 0, 0}, 0); h.bg:SetAllPoints()
    h.icon = UI.Icon(h, 28); h.icon:SetPoint("LEFT", 4, 0)
    h.name = UI.Text(h, 12, true); h.name:SetPoint("TOPLEFT", h.icon, "TOPRIGHT", 7, -1); h.name:SetJustifyH("LEFT"); h.name:SetWordWrap(false)
    h.stats = UI.Text(h, 10, false); h.stats:SetPoint("BOTTOMLEFT", h.icon, "BOTTOMRIGHT", 7, 1); h.stats:SetJustifyH("LEFT")
    h.price = UI.Text(h, 11, true); h.price:SetPoint("TOPRIGHT", -6, -3); h.price:SetJustifyH("RIGHT")
    h.gain = UI.Text(h, 11, true, C.on); h.gain:SetPoint("BOTTOMRIGHT", -6, 3); h.gain:SetJustifyH("RIGHT")
    h.lvl = UI.Text(h, 10, false); h.lvl:SetPoint("RIGHT", h.gain, "LEFT", -8, 0)
    h.name:SetPoint("RIGHT", h.price, "LEFT", -6, 0)
    h:SetScript("OnEnter", function(self)
      if not self.link then return end
      self.bg:SetColorTexture(1, 1, 1, 0.05)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(self.link); GameTooltip:Show()
    end)
    h:SetScript("OnLeave", function(self) self.bg:SetColorTexture(0, 0, 0, 0); GameTooltip:Hide() end)
    h:RegisterForClicks("LeftButtonUp")
    h:SetScript("OnClick", function(self)
      if not self.link then return end
      if IsShiftKeyDown() then
        local ins = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
        if ins then ins(self.link) end
      else searchAH(self.iname) end
    end)
  end
  return h
end

local labels = {}
local function label(i, txt)
  local l = labels[i]
  if not l then l = UI.Text(content, 11, true, C.accent); labels[i] = l end
  l:SetText(txt); l:Show()
  return l
end

-- nombre, calidad y nivel requerido de un objeto (de la caché del juego o de la de la Subasta portátil)
local metaCache = {}
local function meta(id)
  local m = metaCache[id]
  if m then return m end
  local P = RajneeToolsDB and RajneeToolsDB.precios
  local name, _, q, _, req = GetItemInfo(id)
  if not name and P and P.names and P.names[id] and P.lvl and P.lvl[id] then name, q, req = P.names[id], P.qual and P.qual[id], P.lvl[id] end
  if not name or not req then return nil end
  m = {name = name, q = q, req = req}
  metaCache[id] = m
  return m
end
-- pedir datos al servidor de 40 en 40, sin inundarlo
local wantQ, wantSet, loader = {}, {}, nil
local function want(id)
  if wantSet[id] then return end
  wantSet[id] = true; wantQ[#wantQ + 1] = id
  if loader then return end
  loader = true
  local function step()
    local n = 0
    while #wantQ > 0 and n < 40 do
      local x = table.remove(wantQ, 1)
      if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, x) end
      n = n + 1
    end
    if #wantQ > 0 then C_Timer.After(0.2, step) else loader = nil; C_Timer.After(2, function() wipe(wantSet); if refresh then refresh() end end) end
  end
  C_Timer.After(0, step)
end

refresh = function()
  if not win or not win:IsShown() then return end
  for _, r in ipairs(rows) do r:Hide() end
  for _, l in pairs(labels) do l:Hide() end
  local lv = level()
  local who = isDruid() and "Druida feral" or ("Para tu druida" .. (druidSnap() and druidSnap().name and (" " .. druidSnap().name) or ""))
  win.sub:SetText(("%s · nivel %d · valor = Str + Agi + AP/2"):format(who, lv))
  -- lo escaneado ahora manda; lo demás, de la base de Auctionator
  local list, seenKey = {}, {}
  local function key(l) local id, suf = l:match("item:(%d+):?[^:]*:?[^:]*:?[^:]*:?[^:]*:?[^:]*:?([^:|]*)"); return (id or l) .. ":" .. (suf or "") end
  for _, it in ipairs(CDB.results or {}) do list[#list + 1] = it; seenKey[key(it.link)] = true end
  if #adb == 0 then readAuctionator() end
  for _, it in ipairs(adb) do if not seenKey[key(it.link)] then list[#list + 1] = it end end
  -- agrupar por hueco. Solo cuenta lo que el juego ya ha cargado (nombre y nivel requerido):
  -- lo demás se pide poco a poco y va apareciendo
  local bySlot, pending, total = {}, 0, 0
  local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  for _, it in ipairs(list) do
    local id = tonumber(it.link:match("item:(%d+)"))
    if id then
      total = total + 1
      local m = meta(id)
      if not m then pending = pending + 1; want(id)
      elseif m.req <= lv + AHEAD then
        local st = readStats(it.link)
        if not st then pending = pending + 1; want(id)
        else
          local _, _, _, equipLoc, tex = get(id)
          local sc = score(st)
          local g, slot = gain(equipLoc, sc)
          if not g and it.slot then g, slot = gainSlot(it.slot, sc) end
          if g and sc > 0 and (win.all or g > 0) then
            bySlot[slot] = bySlot[slot] or {}
            -- el nombre con sufijo («of the Monkey») sale del enlace completo si lo hay
            local full = it.link:match("|h%[(.-)%]|h") or ((select(1, GetItemInfo(it.link))) or m.name)
            table.insert(bySlot[slot], {link = it.link, price = it.price, st = st, sc = sc, g = g, req = m.req, name = full, q = m.q, tex = tex, adb = it.adb, age = it.age})
          end
        end
      end
    end
  end
  local y, ri, li = -4, 0, 0
  for _, slot in ipairs(SLOT_ORDER) do
    local t = bySlot[slot]
    if t then
      -- primero lo que más mejora; a igualdad, lo que antes puedes llevar y lo más barato
      table.sort(t, function(a, b)
        if CDB.byValue and a.g > 0 and b.g > 0 then
          -- lo que cuesta cada punto de mejora: lo más barato por punto primero
          local x, y = a.price / a.g, b.price / b.g
          if x ~= y then return x < y end
        end
        if a.g ~= b.g then return a.g > b.g end
        if (a.req <= lv) ~= (b.req <= lv) then return a.req <= lv end
        return a.price < b.price
      end)
      li = li + 1
      local _, eq = equippedScore(slot)
      local eqName = eq and (GetItemInfo(eq)) or "nada"
      local l = label(li, SLOT_NAME[slot] .. "  |cff9a8a7a(llevas: " .. eqName .. ")|r")
      l:ClearAllPoints(); l:SetPoint("TOPLEFT", 6, y); y = y - 18
      for k = 1, math.min(PER_SLOT, #t) do
        local e = t[k]
        ri = ri + 1
        local r = header(ri)
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, y); r:SetPoint("RIGHT", content, "RIGHT", 0, 0); r:SetHeight(ROW_H)
        r.link, r.iname = e.link, e.name
        r.icon:SetIcon(e.tex)
        local col = ITEM_QUALITY_COLORS and e.q and ITEM_QUALITY_COLORS[e.q]
        r.name:SetText((col and col.hex or "|cffffffff") .. (e.name or "?") .. "|r")
        local when = not e.adb and "|cff9fe08aen la AH ahora|r" or (e.age == nil and "" or e.age <= 0 and "|cff9a8a7avisto hoy|r" or ("|cff9a8a7avisto hace %d d|r"):format(e.age))
        r.stats:SetText(statText(e.st) .. (when ~= "" and ("   " .. when) or ""))
        r.price:SetText(UI.Money(e.price, 11))
        local gs = (e.g % 1 == 0) and ("%d"):format(e.g) or ("%.1f"):format(e.g)
        local per = e.g > 0 and ("|cff9a8a7a" .. UI.Money(e.price / e.g, 9):gsub("|cffffffff", "|cffb8a890") .. " /punto|r   ") or ""
        r.gain:SetText(per .. (e.g > 0 and ("+" .. gs) or ("|cff9a8a7a" .. gs .. "|r")))
        if e.req <= lv then r.lvl:SetText("|cff9fe08aya|r")
        else r.lvl:SetText(("|cffe0c060nivel %d|r"):format(e.req)) end
        r:Show()
        y = y - ROW_H - 2
      end
      y = y - 6
    end
  end
  if ri == 0 then
    li = li + 1
    local l = label(li, scan and "Buscando… las piezas que mejoran lo que llevas irán saliendo aquí." or #list > 0 and ("Nada de lo visto en la AH mejora lo que llevas (" .. #list .. " piezas de druida miradas).") or "Auctionator aún no tiene precios de equipo. Abre la AH y pulsa «Buscar».")
    l:ClearAllPoints(); l:SetPoint("TOPLEFT", 6, -6)
  end
  if scan then
    local n = 0; for _ in pairs(scan.found) do n = n + 1 end
    setStatus(("|cffe0c060Buscando %s|r (%d/%d) · %d piezas"):format(QUERIES[scan.qi] and QUERIES[scan.qi].name or "", math.min(scan.qi, #QUERIES), #QUERIES, n))
  elseif pending > 0 then setStatus(("Cargando datos: %d de %d piezas…"):format(total - pending, total)) elseif CDB.at then
    setStatus(("Mirado a las %s%s"):format(date("%H:%M", CDB.at), (CDB.level and CDB.level ~= lv) and (" (con nivel " .. CDB.level .. ")") or ""))
  else setStatus("") end
  content:SetHeight(-y + 4)
  win.scroll.Update()
end

local function build()
  win = UI.Window("RajneeTwinkFrame", W, 560, {title = "Twink", sub = "", icon = "Interface\\Icons\\Ability_Druid_CatForm", noPoint = true})
  win:SetPoint("CENTER")
  local body = win.body
  local top = CreateFrame("Frame", nil, body); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(30)
  win.scanBtn = UI.Button(top, "Buscar", 80, 20, 11); win.scanBtn:SetPoint("LEFT", 8, 0)
  win.scanBtn:SetScript("OnClick", startScan)
  win.scanBtn.tip = "La lista ya sale con lo que Auctionator ha visto. «Buscar» (con la AH abierta) lo actualiza con lo que hay ahora mismo: mira en la casa de subastas todas las armas y armaduras que puede llevar un druida, desde " .. BEHIND .. " niveles por debajo hasta " .. AHEAD .. " por encima del tuyo."
  win.allBtn = UI.Button(top, "Solo mejoras", 96, 20, 10); win.allBtn:SetPoint("LEFT", win.scanBtn, "RIGHT", 6, 0)
  win.allBtn:SetScript("OnClick", function() win.all = not win.all; win.allBtn:SetText(win.all and "Todo" or "Solo mejoras"); refresh() end)
  win.sortBtn = UI.Button(top, CDB.byValue and "Orden: oro por punto" or "Orden: mejora", 124, 20, 10); win.sortBtn:SetPoint("LEFT", win.allBtn, "RIGHT", 6, 0)
  win.sortBtn:SetScript("OnClick", function() CDB.byValue = not CDB.byValue; win.sortBtn:SetText(CDB.byValue and "Orden: oro por punto" or "Orden: mejora"); refresh() end)
  win.sortBtn.tip = "Mejora: primero lo que más sube tu valor feral.\nOro por punto: primero lo que menos cuesta por cada punto que mejora (33g por +8 = 4g por punto)."
  win.status = UI.Text(top, 10, false, C.dim); win.status:SetPoint("LEFT", win.sortBtn, "RIGHT", 8, 0); win.status:SetPoint("RIGHT", -8, 0); win.status:SetJustifyH("LEFT")
  win.scroll = UI.Scroll(body)
  win.scroll:SetPoint("TOPLEFT", 4, -32); win.scroll:SetPoint("BOTTOMRIGHT", -4, 26)
  content = win.scroll.child; content:SetWidth(W - 16)
  local ft = UI.Footer(win, 24)
  ft.text:SetText("Clic: buscarlo en la subasta · Shift+clic: enlazarlo · |cff9fe08aya|r = lo puedes llevar")
  win:SetScript("OnShow", refresh)
end

local function ahFrame()
  if AuctionHouseFrame and AuctionHouseFrame:IsShown() then return AuctionHouseFrame end
  if AuctionFrame and AuctionFrame:IsShown() then return AuctionFrame end
end
local function onAH()
  if not active() then return end
  local ah = ahFrame(); if not ah then return end
  if not win then build() end
  win:ClearAllPoints()
  win:SetPoint("TOPLEFT", ah, "TOPRIGHT", 4, 0)
  win:SetHeight(math.max(420, ah:GetHeight() or 560))
  win.auto = true
  win:Show()
end

local function toggle()
  if not isDruid() and not druidSnap() then RT:Print("entra una vez con el druida para que Twink sepa qué lleva puesto.") return end
  if not win then build() end
  if win:IsShown() then win:Hide() else
    local ah = ahFrame()
    if ah then win:ClearAllPoints(); win:SetPoint("TOPLEFT", ah, "TOPRIGHT", 4, 0); win:SetHeight(math.max(420, ah:GetHeight() or 560)); win.auto = true end
    win:Show()
  end
end

-- patita al lado de la pestaña Despensa de la subasta (con cualquier personaje que no sea el druida)
local paw
local function makePaw()
  if isDruid() or not druidSnap() then if paw then paw:Hide() end return end
  local ah = ahFrame(); if not ah then return end
  if not paw then
    paw = CreateFrame("Button", nil, ah)
    paw:SetSize(28, 28)
    UI.Solid(paw, "BACKGROUND", C.bg, 0.96):SetAllPoints(); UI.Border(paw, C.line)
    paw.ic = UI.Icon(paw, 22); paw.ic:SetPoint("CENTER"); paw.ic:SetIcon("Interface\\Icons\\Ability_Druid_CatForm")
    local hl = paw:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.08)
    paw:SetScript("OnClick", toggle)
    paw:SetScript("OnEnter", function(self)
      local d = druidSnap()
      GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Twink", 1, 1, 1)
      GameTooltip:AddLine(("Qué le puedes comprar a tu druida%s (nivel %d) para mejorar lo que lleva."):format(d and d.name and (" " .. d.name) or "", d and d.level or 0), 0.8, 0.8, 0.8, true)
      GameTooltip:Show()
    end)
    paw:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end
  paw:SetParent(ah); paw:SetFrameLevel((ah:GetFrameLevel() or 1) + 6)
  paw:ClearAllPoints()
  local tab = RT.despensaTab
  if tab and tab:IsShown() then paw:SetPoint("LEFT", tab, "RIGHT", 4, 0)
  else paw:SetPoint("TOPRIGHT", ah, "BOTTOMRIGHT", -10, 2) end
  paw:Show()
end
RT.Twink = {toggle = toggle, scan = startScan}
RT._twinkTest = function(list) CDB.results = list; if not win then build() end; win:Show(); refresh(); local o = {}; for _, r in ipairs(rows) do if r:IsShown() then o[#o + 1] = r.name:GetText() .. " " .. r.gain:GetText() .. " " .. r.lvl:GetText() .. " " .. r.stats:GetText() end end; return #rows, table.concat(o, "\n") end

local ev = CreateFrame("Frame")
for _, e in ipairs({"AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_ITEM_LIST_UPDATE", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
  "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "GET_ITEM_INFO_RECEIVED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_LOGIN"}) do pcall(ev.RegisterEvent, ev, e) end
local pend
ev:SetScript("OnEvent", function(_, e)
  if e == "AUCTION_HOUSE_SHOW" then
    C_Timer.After(0.3, function() pcall(onAH) end)
    C_Timer.After(0.9, function() pcall(makePaw) end); C_Timer.After(2.2, function() pcall(makePaw) end)
    return
  end
  if e == "PLAYER_LOGIN" or e == "PLAYER_EQUIPMENT_CHANGED" or e == "PLAYER_LEVEL_UP" then C_Timer.After(1, saveSnap) end
  if e == "AUCTION_HOUSE_CLOSED" then C_Timer.After(1, function() wipe(adb) end); scan = nil; if win and win.auto then win:Hide(); win.auto = false end; if win then win.scanBtn:SetText("Buscar") end return end
  if e == "AUCTION_ITEM_LIST_UPDATE" then if scan and scan.mode == "legacy" then legacyPage() end return end
  if e == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or e == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
    if scan and scan.mode == "modern" then modernResults() end return
  end
  if win and win:IsShown() and not pend then pend = true; C_Timer.After(0.4, function() pend = false; refresh() end) end
end)

SLASH_RAJNEETWINK1 = "/twink"
SlashCmdList.RAJNEETWINK = function(msg)
  msg = (msg or ""):lower()
  if msg == "buscar" then startScan()
  elseif msg == "debug" then CDB.debug = not CDB.debug; RT:Print("twink debug " .. (CDB.debug and "on" or "off"))
  else toggle() end
end

RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.twink = RajneeCharDB.twink or {}
CDB = RajneeCharDB.twink
C_Timer.After(2, saveSnap) -- foto del equipo del druida al entrar
end)
