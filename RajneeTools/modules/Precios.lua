-- Rajnee Tools · Subasta portátil: busca el precio de cualquier cosa que Auctionator haya visto,
-- sin estar en la casa de subastas. Solo consulta: ni compra ni vende.
local RT = RajneeTools
RT:ModuleBody("precios", function()
local UI, C = RT.UI, RT.C
local DB
-- este cliente solo trae la versión C_Item de estas funciones
local function GetItemInfo(x) local f = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo; if f then return f(x) end end


-------------------------------------------------------------------------------
-- Datos de Auctionator
-------------------------------------------------------------------------------
local function API() return Auctionator and Auctionator.API and Auctionator.API.v1 end

-- la base de precios de Auctionator para este reino
local function realmDB()
  local root = _G.AUCTIONATOR_PRICE_DATABASE
  if type(root) ~= "table" then return end
  local realm = GetRealmName and GetRealmName() or ""
  local faction = UnitFactionGroup and UnitFactionGroup("player") or ""
  local best, bestN, exact
  for k, v in pairs(root) do
    if type(v) == "table" and type(k) == "string" and not k:find("^__") then
      local n = 0; for _ in pairs(v) do n = n + 1 end
      if k == realm or k == realm .. " " .. faction or k == realm .. "_" .. faction then exact = v end
      if k:find(realm, 1, true) and k:find(faction, 1, true) then exact = exact or v end
      if not bestN or n > bestN then best, bestN = v, n end
    end
  end
  return exact or best
end

local function entryPrice(e)
  if type(e) == "number" then return e end
  if type(e) == "table" then return e.m or e.l end
end
local function today()
  local d0 = Auctionator and Auctionator.Constants and Auctionator.Constants.SCAN_DAY_0
  if d0 then return math.floor((time() - d0) / 86400) end
end

-- índice: id -> {key, price}; un objeto puede tener varias claves (sufijos): nos quedamos con la más barata
local index, ids, info = {}, {}, {}
local function buildIndex()
  wipe(index); wipe(ids); wipe(info)
  local db = realmDB()
  if not db then return 0 end
  for key, e in pairs(db) do
    local id = tonumber(tostring(key):match("^%D*(%d+)"))
    local p = entryPrice(e)
    if id and p and p > 0 then
      local cur = index[id]
      local plain = tostring(key):find("^%d+$") ~= nil
      if not cur then
        index[id] = {key = key, e = e, price = p, plain = plain}; ids[#ids + 1] = id
        local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
        local _, _, _, loc, tex, cls, sub = get(id)
        info[id] = {cls = cls, sub = sub, loc = loc, tex = tex}
      elseif plain or (not cur.plain and p < cur.price) then index[id] = {key = key, e = e, price = p, plain = plain} end
    end
  end
  return #ids
end

local function priceOf(id)
  local A = API()
  if A and A.GetAuctionPriceByItemID then
    local ok, p = pcall(A.GetAuctionPriceByItemID, "RajneeTools", id)
    if ok and p then return p end
  end
  return index[id] and index[id].price
end
local function ageOf(id)
  local A = API()
  if A and A.GetAuctionAgeByItemID then
    local ok, d = pcall(A.GetAuctionAgeByItemID, "RajneeTools", id)
    if ok and d then return d end
  end
  local e = index[id] and index[id].e
  local t = today()
  if type(e) == "table" and e.h and t then
    local last
    for k in pairs(e.h) do local d = tonumber(k); if d and (not last or d > last) then last = d end end
    if last then return t - last end
  end
end
local function ageText(d)
  if not d then return "" end
  if d <= 0 then return "|cff9fe08ahoy|r" elseif d == 1 then return "|cffd8c8a8ayer|r"
  elseif d < 7 then return ("|cffd8c8a8hace %d días|r"):format(d) else return ("|cffc08060hace %d días|r"):format(d) end
end

-------------------------------------------------------------------------------
-- Nombres: Auctionator guarda números; los nombres se piden al juego poco a poco y se guardan
-------------------------------------------------------------------------------
local function fold(s)
  s = (s or ""):lower()
  return (s:gsub("[\195][\161\160\164]", "a"):gsub("[\195][\169\168\171]", "e"):gsub("[\195][\173\172\175]", "i")
    :gsub("[\195][\179\178\182]", "o"):gsub("[\195][\186\185\188]", "u"):gsub("\195\177", "n"))
end
local queue, loading = {}, 0
local folded = {}
local function nameOf(id)
  local n = DB.names[id]
  if n and DB.lvl[id] then return n end
  local name, _, q, _, lvl = GetItemInfo(id)
  if name then DB.names[id] = name; DB.qual[id] = q; DB.lvl[id] = lvl or 0; return name end
  return n
end
local refresh, win
local function loadNames()
  wipe(queue)
  for _, id in ipairs(ids) do if not DB.names[id] or not DB.lvl[id] then queue[#queue + 1] = id end end
  loading = #queue
  if loading == 0 then return end
  local i = 1
  local ticker
  local function step()
    local n = 0
    while i <= #queue and n < 120 do
      local id = queue[i]
      nameOf(id)
      if not DB.lvl[id] and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
      i, n = i + 1, n + 1
    end
    if i > #queue then
      -- segunda vuelta para los que el servidor ha contestado mientras tanto
      local rest = {}
      for _, id in ipairs(queue) do nameOf(id); if not DB.lvl[id] then rest[#rest + 1] = id end end
      loading = #rest
      if ticker and ticker.Cancel then ticker:Cancel() end
      if #rest > 0 and (DB.passes or 0) < 3 then
        DB.passes = (DB.passes or 0) + 1
        C_Timer.After(3, function() queue = rest; i = 1; loading = #rest; ticker = C_Timer.NewTicker and C_Timer.NewTicker(0.1, step) end)
      end
      if refresh then refresh() end
      return
    end
    loading = #queue - i + 1
    if win and win:IsShown() and i % 600 < 120 then refresh() end
  end
  if C_Timer.NewTicker then ticker = C_Timer.NewTicker(0.1, step) else while i <= #queue do step() end end
end

-------------------------------------------------------------------------------
-- Ventana, como la casa de subastas: categorías a la izquierda, lista en el centro, ficha a la derecha
-------------------------------------------------------------------------------
local W, H = 900, 620
local TREE_W, LIST_W = 200, 400
local ROW_H = 26
local MAX_ROWS = 250

local function className(cls, fallback)
  local f = (C_Item and C_Item.GetItemClassInfo) or GetItemClassInfo
  local ok, n = pcall(f, cls)
  return (ok and n) or fallback
end
local function subName(cls, sub, fallback)
  local f = (C_Item and C_Item.GetItemSubClassInfo) or GetItemSubClassInfo
  local ok, n = pcall(f, cls, sub)
  return (ok and n) or fallback
end

-- huecos de armadura, como en la subasta
local ARMOR_SLOTS = {
  {"Head", {INVTYPE_HEAD = true}}, {"Shoulder", {INVTYPE_SHOULDER = true}}, {"Chest", {INVTYPE_CHEST = true, INVTYPE_ROBE = true}},
  {"Waist", {INVTYPE_WAIST = true}}, {"Legs", {INVTYPE_LEGS = true}}, {"Feet", {INVTYPE_FEET = true}},
  {"Wrist", {INVTYPE_WRIST = true}}, {"Hands", {INVTYPE_HAND = true}}, {"Back", {INVTYPE_CLOAK = true}},
}
local MISC_SLOTS = {
  {"Neck", {INVTYPE_NECK = true}}, {"Finger", {INVTYPE_FINGER = true}}, {"Trinket", {INVTYPE_TRINKET = true}},
  {"Held In Off-hand", {INVTYPE_HOLDABLE = true}}, {"Shirt", {INVTYPE_BODY = true}}, {"Tabard", {INVTYPE_TABARD = true}},
}

-- árbol: {label, test(id), children}
local function byClass(cls) return function(id) local i = info[id]; return i and i.cls == cls end end
local function bySub(cls, sub) return function(id) local i = info[id]; return i and i.cls == cls and i.sub == sub end end
local function bySlot(cls, sub, locs) return function(id) local i = info[id]; return i and i.cls == cls and (sub == nil or i.sub == sub) and locs[i.loc] end end
local function subs(cls, list, names)
  local out = {}
  for k, sub in ipairs(list) do out[#out + 1] = {label = subName(cls, sub, names[k]), test = bySub(cls, sub)} end
  return out
end
local TREE
local function buildTree()
  local armor = {}
  for k, sub in ipairs({1, 2, 3, 4}) do
    local kids = {}
    for _, sl in ipairs(ARMOR_SLOTS) do kids[#kids + 1] = {label = sl[1], test = bySlot(4, sub, sl[2])} end
    armor[#armor + 1] = {label = subName(4, sub, ({"Cloth", "Leather", "Mail", "Plate"})[k]), test = bySub(4, sub), children = kids}
  end
  local misc = {}
  for _, sl in ipairs(MISC_SLOTS) do misc[#misc + 1] = {label = sl[1], test = bySlot(4, 0, sl[2])} end
  armor[#armor + 1] = {label = subName(4, 0, "Miscellaneous"), test = bySub(4, 0), children = misc}
  for k, sub in ipairs({6, 7, 8, 9}) do armor[#armor + 1] = {label = subName(4, sub, ({"Shields", "Librams", "Idols", "Totems"})[k]), test = bySub(4, sub)} end
  TREE = {
    {label = "Weapons", cls = 2, test = byClass(2), children = subs(2, {0, 1, 4, 5, 7, 8, 6, 10, 13, 15, 2, 3, 18, 16, 19, 20, 14},
      {"One-Handed Axes", "Two-Handed Axes", "One-Handed Maces", "Two-Handed Maces", "One-Handed Swords", "Two-Handed Swords", "Polearms", "Staves", "Fist Weapons", "Daggers", "Bows", "Guns", "Crossbows", "Thrown", "Wands", "Fishing Poles", "Miscellaneous"})},
    {label = "Armor", cls = 4, test = byClass(4), children = armor},
    {label = "Containers", cls = 1, test = byClass(1)},
    {label = "Consumables", cls = 0, test = byClass(0), children = subs(0, {5, 1, 2, 3, 4, 6, 7, 8, 0},
      {"Food & Drink", "Potion", "Elixir", "Flask", "Scroll", "Item Enhancement", "Bandage", "Other", "Consumable"})},
    {label = "Trade Goods", cls = 7, test = byClass(7), children = subs(7, {5, 6, 7, 8, 9, 10, 12, 1, 2, 3, 11},
      {"Cloth", "Leather", "Metal & Stone", "Meat", "Herb", "Elemental", "Enchanting", "Parts", "Explosives", "Devices", "Other"})},
    {label = "Projectile", cls = 6, test = byClass(6)},
    {label = "Quiver", cls = 11, test = byClass(11)},
    {label = "Recipes", cls = 9, test = byClass(9), children = subs(9, {0, 1, 2, 3, 4, 5, 6, 7, 8, 9},
      {"Book", "Leatherworking", "Tailoring", "Engineering", "Blacksmithing", "Cooking", "Alchemy", "First Aid", "Enchanting", "Fishing"})},
    {label = "Reagent", cls = 5, test = byClass(5)},
    {label = "Miscellaneous", cls = 15, test = byClass(15)},
  }
  for _, n in ipairs(TREE) do n.label = className(n.cls, n.label) end
end

-------------------------------------------------------------------------------
-- Favoritos y listas de Auctionator
-------------------------------------------------------------------------------
local function ahKey(id) return {itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0} end
local function setFav(id, on)
  DB.favs[id] = on or nil -- solo aquí: nunca se tocan los favoritos de la AH
end
-- copiar los favoritos (estrella) de la subasta
local function importAHFavs(quiet)
  if not (C_AuctionHouse and C_AuctionHouse.IsFavoriteItem) then
    if not quiet then RT:Print("tu casa de subastas no tiene favoritos; usa las listas de Auctionator (salen a la izquierda).") end
    return 0
  end
  local n = 0
  for _, id in ipairs(ids) do
    local ok, fav = pcall(C_AuctionHouse.IsFavoriteItem, ahKey(id))
    if ok and fav and not DB.favs[id] then DB.favs[id] = true; n = n + 1 end
  end
  if not quiet or n > 0 then RT:Print(("%d favoritos copiados de la casa de subastas."):format(n)) end
  return n
end

-- listas de la compra de Auctionator: "Linen Cloth" exacto, o Linen;0;60;… (lo de antes del ; es el texto)
local function auctionatorLists()
  local out = {}
  local raw = _G.AUCTIONATOR_SHOPPING_LISTS
  if type(raw) == "table" then
    for _, l in ipairs(raw) do
      if type(l) == "table" and l.name and type(l.items) == "table" and not l.isTemporary then out[#out + 1] = {name = l.name, items = l.items} end
    end
  end
  return out
end
local function listMatcher(items)
  local exact, part = {}, {}
  for _, s in ipairs(items) do
    s = tostring(s)
    local txt = s:match("^([^;]*)") or s
    local q = txt:match('^"(.*)"$')
    if q then exact[fold(q)] = true elseif txt ~= "" then part[#part + 1] = fold(txt) end
  end
  return function(id)
    local n = DB.names[id]; if not n then return false end
    local fn = folded[id]; if not fn then fn = fold(n); folded[id] = fn end
    if exact[fn] then return true end
    for _, p in ipairs(part) do if fn:find(p, 1, true) then return true end end
    return false
  end
end

-------------------------------------------------------------------------------
-- Estado de la ventana
-------------------------------------------------------------------------------
local cat           -- nodo elegido a la izquierda (nil = nada)
local open = {}     -- nodos desplegados
local sortBy, selected = "name", nil
local minQ = 0
local rows, trees, content, tcontent, detail = {}, {}, nil, nil, nil

local function qcolor(id)
  local q = DB.qual[id]
  local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  return c and c.hex or "|cffffffff"
end
local function linkOf(id) local _, link = GetItemInfo(id); return link end

local function showDetail(id)
  selected = id
  local d = detail
  if not id then d:Hide() return end
  d:Show()
  d.icon:SetIcon(info[id] and info[id].tex)
  d.name:SetText(qcolor(id) .. (nameOf(id) or ("#" .. id)) .. "|r")
  local lvl = DB.lvl[id]
  d.req:SetText((lvl and lvl > 1) and ("Nivel requerido " .. lvl) or "")
  local p = priceOf(id)
  d.price:SetText(p and UI.Money(p, 14) or "|cff9a8a7asin precio|r")
  local a = ageText(ageOf(id))
  d.age:SetText("Visto por Auctionator: " .. (a ~= "" and a or "|cff9a8a7a?|r"))
  local _, _, _, _, _, _, _, stack, _, _, sell = GetItemInfo(id)
  d.vendor:SetText("Al vendedor: " .. ((sell and sell > 0) and UI.Money(sell, 11) or "|cff9a8a7ano se vende|r"))
  d.stack:SetText((stack and stack > 1) and ("Montones de " .. stack .. ":  " .. (p and UI.Money(p * stack, 11) or "")) or "")
  local bags, total = UI.Count(id)
  d.have:SetText(("Tienes: %d en la mochila · %d en el banco"):format(bags or 0, math.max(0, (total or 0) - (bags or 0))))
  d.fav:SetText(DB.favs[id] and "|TInterface\\Common\\ReputationStar:14:14:0:0:32:32:0:16:0:16|t Quitar de favoritos" or "|TInterface\\Common\\ReputationStar:14:14:0:0:32:32:16:32:0:16|t Añadir a favoritos")
  -- historial
  local e = index[id] and index[id].e
  local pts = {}
  if type(e) == "table" and type(e.h) == "table" then
    for k, v in pairs(e.h) do local day = tonumber(k); if day and type(v) == "number" and v > 0 then pts[#pts + 1] = {day, v} end end
  end
  table.sort(pts, function(x, y) return x[1] < y[1] end)
  while #pts > 30 do table.remove(pts, 1) end
  for _, b in ipairs(d.bars) do b:Hide() end
  if #pts >= 2 then
    local lo, hi = math.huge, 0
    for _, x in ipairs(pts) do lo = math.min(lo, x[2]); hi = math.max(hi, x[2]) end
    local bw = math.floor((d.chart:GetWidth() - 4) / #pts)
    for i, x in ipairs(pts) do
      local b = d.bars[i]
      if not b then b = UI.Solid(d.chart, "ARTWORK", C.accent, 0.85); d.bars[i] = b end
      local h = 6 + (hi > lo and (x[2] - lo) / (hi - lo) or 0.5) * 60
      b:ClearAllPoints(); b:SetSize(math.max(2, bw - 2), h); b:SetPoint("BOTTOMLEFT", d.chart, "BOTTOMLEFT", 2 + (i - 1) * bw, 2)
      b:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], i == #pts and 1 or 0.55)
      b:Show()
    end
    local t = today()
    d.chartLabel:SetText(("%d días con datos%s\nmín. %s   máx. %s"):format(#pts,
      t and (" (desde hace " .. (t - pts[1][1]) .. ")") or "", UI.Money(lo, 10), UI.Money(hi, 10)))
  else
    d.chartLabel:SetText("|cff9a8a7aSin historial de días anteriores.|r")
  end
end

-------------------------------------------------------------------------------
-- Columna izquierda
-------------------------------------------------------------------------------
local function visibleNodes()
  local out = {}
  out[#out + 1] = {label = "|TInterface\\Common\\ReputationStar:13:13:0:0:32:32:0:16:0:16|t Favoritos", key = "fav", test = function(id) return DB.favs[id] end, depth = 0}
  local lists = auctionatorLists()
  if #lists > 0 then
    out[#out + 1] = {label = "|cff9a8a7aListas de Auctionator|r", header = true, depth = 0}
    for _, l in ipairs(lists) do out[#out + 1] = {label = l.name, key = "list:" .. l.name, test = listMatcher(l.items), depth = 1} end
  end
  out[#out + 1] = {label = "|cff9a8a7aCategorías|r", header = true, depth = 0}
  local function walk(nodes, depth, path)
    for _, n in ipairs(nodes) do
      n.key = path .. n.label; n.depth = depth
      out[#out + 1] = n
      if n.children and open[n.key] then walk(n.children, depth + 1, n.key .. "/") end
    end
  end
  walk(TREE, 0, "")
  return out
end

local function treeRow(i)
  local r = trees[i]
  if r then return r end
  r = CreateFrame("Button", nil, tcontent); trees[i] = r
  r:SetHeight(20); r:SetPoint("TOPLEFT", 0, -(i - 1) * 21); r:SetPoint("RIGHT", tcontent, "RIGHT", 0, 0)
  r.bg = UI.Solid(r, "BACKGROUND", {0.16, 0.13, 0.11}, 1); r.bg:SetAllPoints()
  r.t = UI.Text(r, 11, false); r.t:SetPoint("LEFT", 6, 0); r.t:SetPoint("RIGHT", -14, 0); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
  r.arrow = UI.Text(r, 10, false, C.dim); r.arrow:SetPoint("RIGHT", -4, 0)
  r:SetScript("OnEnter", function(self) if not self.n.header then self.t:SetTextColor(1, 1, 1) end end)
  r:SetScript("OnLeave", function(self) local on = cat and self.n.key == cat.key; self.t:SetTextColor(on and 1 or C.text[1], on and 0.82 or C.text[2], on and 0.5 or C.text[3]) end)
  r:SetScript("OnClick", function(self)
    local n = self.n
    if n.header then return end
    if n.children then
      if cat and cat.key == n.key then open[n.key] = not open[n.key] else open[n.key] = true end
    end
    cat = n
    refresh()
  end)
  return r
end

local function paintTree()
  local nodes = visibleNodes()
  for i, n in ipairs(nodes) do
    local r = treeRow(i)
    r.n = n
    r.t:SetPoint("LEFT", 6 + (n.depth or 0) * 12, 0)
    r.t:SetText(n.label)
    local on = cat and n.key == cat.key
    UI.SetFont(r.t, n.header and 10 or (n.depth == 0 and 12 or 11), n.depth == 0 and not n.header)
    r.t:SetTextColor(on and 1 or C.text[1], on and 0.82 or C.text[2], on and 0.5 or C.text[3])
    r.bg:SetColorTexture(on and 0.32 or 0.16, on and 0.24 or 0.13, on and 0.16 or 0.11, n.header and 0 or (n.depth == 0 and 1 or 0.55))
    r.arrow:SetText(n.children and (open[n.key] and "–" or "+") or "")
    r:Show()
  end
  for i = #nodes + 1, #trees do trees[i]:Hide() end
  tcontent:SetHeight(#nodes * 21)
  win.tscroll.Update()
end

-------------------------------------------------------------------------------
-- Lista central
-------------------------------------------------------------------------------
local function row(i)
  local r = rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, content); rows[i] = r
  r:SetHeight(ROW_H); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H); r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
  r.bg = UI.Solid(r, "BACKGROUND", {1, 1, 1}, 0); r.bg:SetAllPoints()
  r.star = CreateFrame("Button", nil, r); r.star:SetSize(16, 16); r.star:SetPoint("LEFT", 2, 0)
  r.star.t = r.star:CreateTexture(nil, "ARTWORK"); r.star.t:SetAllPoints(); r.star.t:SetTexture("Interface\\Common\\ReputationStar")
  r.star:SetScript("OnClick", function() local id = r.id; setFav(id, not DB.favs[id]); refresh() end)
  r.icon = UI.Icon(r, 20); r.icon:SetPoint("LEFT", r.star, "RIGHT", 3, 0)
  r.price = UI.Text(r, 11, true); r.price:SetPoint("RIGHT", -6, 4); r.price:SetJustifyH("RIGHT")
  r.age = UI.Text(r, 9, false); r.age:SetPoint("RIGHT", -6, -7); r.age:SetJustifyH("RIGHT")
  r.lvl = UI.Text(r, 10, false, C.dim); r.lvl:SetPoint("RIGHT", -96, 0); r.lvl:SetWidth(28); r.lvl:SetJustifyH("RIGHT")
  r.name = UI.Text(r, 12, false); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.name:SetPoint("RIGHT", r.lvl, "LEFT", -6, 0)
  r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
  r:RegisterForClicks("LeftButtonUp")
  r:SetScript("OnEnter", function(self)
    self.bg:SetColorTexture(1, 1, 1, 0.05)
    if IsShiftKeyDown() then local l = linkOf(self.id); if l then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink(l); GameTooltip:Show() end end
  end)
  r:SetScript("OnLeave", function(self) self.bg:SetColorTexture(1, 1, 1, self.id == selected and 0.09 or 0); GameTooltip:Hide() end)
  r:SetScript("OnClick", function(self)
    if IsShiftKeyDown() then
      local l = linkOf(self.id)
      local ins = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
      if l and ins then ins(l) end
      return
    end
    showDetail(self.id); refresh()
  end)
  return r
end

local function num(eb) return tonumber(eb:GetText() or "") end

refresh = function()
  if not win or not win:IsShown() then return end
  paintTree()
  local q = fold(win.search:GetText() or "")
  local words = {}
  for w in q:gmatch("%S+") do words[#words + 1] = w end
  local lo, hi = num(win.minL), num(win.maxL)
  local found = {}
  if #words > 0 or cat then
    for _, id in ipairs(ids) do
      local n = DB.names[id]
      if n and (not cat or cat.test(id)) then
        local ok = true
        if #words > 0 then
          local fn = folded[id]
          if not fn then fn = fold(n); folded[id] = fn end
          for _, w in ipairs(words) do if not fn:find(w, 1, true) then ok = false; break end end
        end
        if ok and minQ > 0 and (DB.qual[id] or 1) < minQ then ok = false end
        if ok and (lo or hi) then
          local l = DB.lvl[id] or 0
          if (lo and l < lo) or (hi and l > hi) then ok = false end
        end
        if ok then found[#found + 1] = id end
      end
    end
  end
  if sortBy == "price" then table.sort(found, function(a, b) return (index[a].price or 0) > (index[b].price or 0) end)
  elseif sortBy == "level" then table.sort(found, function(a, b) local x, y = DB.lvl[a] or 0, DB.lvl[b] or 0; if x ~= y then return x < y end return DB.names[a] < DB.names[b] end)
  else table.sort(found, function(a, b) return DB.names[a] < DB.names[b] end) end
  local shown = math.min(#found, MAX_ROWS)
  for i = 1, shown do
    local id = found[i]
    local r = row(i)
    r.id = id
    r.star.t:SetTexCoord(DB.favs[id] and 0 or 0.5, DB.favs[id] and 0.5 or 1, 0, 0.5)
    r.star.t:SetAlpha(DB.favs[id] and 1 or 0.35)
    r.icon:SetIcon(info[id] and info[id].tex)
    r.name:SetText(qcolor(id) .. DB.names[id] .. "|r")
    local l = DB.lvl[id]
    r.lvl:SetText((l and l > 1) and l or "")
    local p = index[id].price
    r.price:SetText(p and UI.Money(p, 11) or "")
    r.age:SetText(ageText(ageOf(id)))
    r.bg:SetColorTexture(1, 1, 1, id == selected and 0.09 or 0)
    r:Show()
  end
  for i = shown + 1, #rows do rows[i]:Hide() end
  content:SetHeight(math.max(1, shown * ROW_H))
  win.scroll.Update()
  win.title2:SetText(cat and cat.label or (#words > 0 and "Resultados" or ""))
  local msg
  if not realmDB() then msg = "No encuentro precios de Auctionator. Abre la subasta con Auctionator una vez para que haga su escaneo."
  elseif #words == 0 and not cat then msg = ("Elige una categoría a la izquierda o escribe arriba.\n%d objetos con precio."):format(#ids)
  elseif #found == 0 then msg = (cat and cat.key == "fav") and "Aún no tienes favoritos: pulsa la estrella de cualquier objeto." or "Nada por aquí." end
  win.empty:SetText(msg or ""); win.empty:SetShown(msg ~= nil)
  local named = 0; for _, id in ipairs(ids) do if DB.names[id] then named = named + 1 end end
  win.foot.text:SetText((#found > MAX_ROWS and ("%d resultados (se ven los %d primeros) · "):format(#found, MAX_ROWS) or (#found > 0 and (#found .. " resultados · ") or ""))
    .. (loading > 0 and ("|cffe0c060cargando nombres: %d de %d|r"):format(named, #ids) or (#ids .. " objetos con precio"))
    .. "  ·  Shift+clic: enlazar · Shift+ratón: tooltip")
  if selected then showDetail(selected) end
end

local function addToList(id)
  local A = API()
  local name = nameOf(id)
  if not (A and A.CreateShoppingList) or not name then RT:Print("necesito Auctionator para crear la lista."); return end
  DB.list = DB.list or {}
  for _, n in ipairs(DB.list) do if n == name then RT:Print(name .. " ya está en la lista.") return end end
  table.insert(DB.list, name)
  local terms = {}
  for _, n in ipairs(DB.list) do
    local term
    if A.ConvertToSearchString then local ok, t = pcall(A.ConvertToSearchString, "RajneeTools", {searchString = n, isExact = true}); if ok then term = t end end
    terms[#terms + 1] = term or ('"' .. n .. '"')
  end
  local ok = pcall(A.CreateShoppingList, "RajneeTools", "Rajnee · Subasta", terms)
  RT:Print(ok and (name .. " añadido a la lista «Rajnee · Subasta» de Auctionator.") or "no he podido añadirlo a la lista.")
end

local function levelBox(parent, w)
  local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  eb:SetSize(w, 22); eb:SetAutoFocus(false); eb:SetNumeric(true); eb:SetMaxLetters(2); eb:SetJustifyH("CENTER")
  eb:SetScript("OnTextChanged", function() refresh() end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  return eb
end

local QUAL = {{0, "Cualquier calidad"}, {2, "Verde o más"}, {3, "Azul o más"}, {4, "Épico"}}

local function build()
  buildTree()
  win = UI.Window("RajneePreciosFrame", W, H, {title = "Subasta portátil", sub = "Precios que ha visto Auctionator · solo consulta", icon = "Interface\\Icons\\INV_Misc_Coin_02", db = DB})
  local body = win.body
  -- barra de arriba: búsqueda, nivel, calidad, orden
  local sb = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
  sb:SetSize(300, 24); sb:SetPoint("TOPLEFT", TREE_W + 18, -8); sb:SetAutoFocus(false); sb:SetFontObject(ChatFontNormal)
  sb:SetScript("OnTextChanged", function() refresh() end)
  sb:SetScript("OnEscapePressed", function(self) if self:GetText() ~= "" then self:SetText("") else self:ClearFocus(); win:Hide() end end)
  sb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  win.search = sb
  local ph = UI.Text(sb, 11, false, C.dim); ph:SetPoint("LEFT", 4, 0); ph:SetText("Buscar (en inglés)…")
  sb:HookScript("OnTextChanged", function(self) ph:SetShown(self:GetText() == "") end)
  local ll = UI.Text(body, 11, false, C.dim); ll:SetPoint("LEFT", sb, "RIGHT", 12, 0); ll:SetText("Nivel")
  win.minL = levelBox(body, 30); win.minL:SetPoint("LEFT", ll, "RIGHT", 8, 0)
  local dash = UI.Text(body, 11, false, C.dim); dash:SetPoint("LEFT", win.minL, "RIGHT", 4, 0); dash:SetText("–")
  win.maxL = levelBox(body, 30); win.maxL:SetPoint("LEFT", dash, "RIGHT", 8, 0)
  local qb = UI.Button(body, QUAL[1][2], 124, 20, 10); qb:SetPoint("LEFT", win.maxL, "RIGHT", 10, 0)
  local qi = 1
  qb:SetScript("OnClick", function() qi = qi % #QUAL + 1; minQ = QUAL[qi][1]; qb:SetText(QUAL[qi][2]); refresh() end)
  local so = UI.Button(body, "Orden: nombre", 104, 20, 10); so:SetPoint("LEFT", qb, "RIGHT", 6, 0)
  local SORTS = {name = "level", level = "price", price = "name"}
  local SN = {name = "Orden: nombre", level = "Orden: nivel", price = "Orden: precio"}
  so:SetScript("OnClick", function() sortBy = SORTS[sortBy]; so:SetText(SN[sortBy]); refresh() end)
  -- izquierda: categorías
  local left = CreateFrame("Frame", nil, body)
  left:SetPoint("TOPLEFT", 6, -8); left:SetPoint("BOTTOMLEFT", 6, 28); left:SetWidth(TREE_W)
  win.tscroll = UI.Scroll(left); win.tscroll:SetAllPoints()
  tcontent = win.tscroll.child; tcontent:SetWidth(TREE_W - 8)
  local imp = UI.Button(body, "Copiar favoritos de la AH", TREE_W, 20, 10); imp:SetPoint("BOTTOMLEFT", 6, 30)
  imp:SetScript("OnClick", function() importAHFavs(false); refresh() end)
  imp.tip = "Copia aquí los objetos que tienes con estrella en la casa de subastas. Solo los lee: nunca cambia los favoritos de la AH."
  left:SetPoint("BOTTOMLEFT", 6, 54)
  -- centro: lista
  win.title2 = UI.Text(body, 12, true, C.accent); win.title2:SetPoint("TOPLEFT", TREE_W + 18, -38)
  win.scroll = UI.Scroll(body)
  win.scroll:SetPoint("TOPLEFT", TREE_W + 12, -56); win.scroll:SetPoint("BOTTOMLEFT", TREE_W + 12, 28); win.scroll:SetWidth(LIST_W)
  content = win.scroll.child; content:SetWidth(LIST_W - 8)
  win.empty = UI.Text(body, 12, false, C.dim); win.empty:SetPoint("TOPLEFT", TREE_W + 20, -64); win.empty:SetWidth(LIST_W - 20); win.empty:SetJustifyH("LEFT")
  -- derecha: ficha
  local d = CreateFrame("Frame", nil, body); detail = d
  d:SetPoint("TOPLEFT", TREE_W + LIST_W + 20, -38); d:SetPoint("BOTTOMRIGHT", -8, 28)
  UI.Solid(d, "BACKGROUND", C.panel, 1):SetAllPoints(); UI.Border(d, C.line)
  local DW = W - TREE_W - LIST_W - 30
  d.icon = UI.Icon(d, 40); d.icon:SetPoint("TOPLEFT", 10, -10)
  d.name = UI.Text(d, 13, true); d.name:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 8, -1); d.name:SetPoint("RIGHT", -8, 0); d.name:SetJustifyH("LEFT")
  d.req = UI.Text(d, 10, false, C.dim); d.req:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -3)
  d.price = UI.Text(d, 16, true); d.price:SetPoint("TOPLEFT", d.icon, "BOTTOMLEFT", 0, -12)
  d.age = UI.Text(d, 11, false, C.dim); d.age:SetPoint("TOPLEFT", d.price, "BOTTOMLEFT", 0, -6)
  d.stack = UI.Text(d, 11, false); d.stack:SetPoint("TOPLEFT", d.age, "BOTTOMLEFT", 0, -8)
  d.vendor = UI.Text(d, 11, false); d.vendor:SetPoint("TOPLEFT", d.stack, "BOTTOMLEFT", 0, -6)
  d.have = UI.Text(d, 11, false); d.have:SetPoint("TOPLEFT", d.vendor, "BOTTOMLEFT", 0, -6); d.have:SetWidth(DW - 20); d.have:SetJustifyH("LEFT")
  d.chart = CreateFrame("Frame", nil, d); d.chart:SetSize(DW - 20, 70); d.chart:SetPoint("TOPLEFT", d.have, "BOTTOMLEFT", 0, -16)
  UI.Solid(d.chart, "BACKGROUND", {0, 0, 0}, 0.25):SetAllPoints()
  d.bars = {}
  d.chartLabel = UI.Text(d, 10, false, C.dim); d.chartLabel:SetPoint("TOPLEFT", d.chart, "BOTTOMLEFT", 0, -4); d.chartLabel:SetWidth(DW - 20); d.chartLabel:SetJustifyH("LEFT")
  d.fav = UI.Button(d, "", DW - 20, 22, 11); d.fav:SetPoint("BOTTOMLEFT", 10, 38)
  d.fav:SetScript("OnClick", function() if selected then setFav(selected, not DB.favs[selected]); refresh() end end)
  local add = UI.Button(d, "Añadir a lista de Auctionator", DW - 20, 22, 11); add:SetPoint("BOTTOMLEFT", 10, 10)
  add:SetScript("OnClick", function() if selected then addToList(selected) end end)
  add.tip = "Lo añade a la lista «Rajnee · Subasta» de la pestaña Shopping, para comprarlo cuando vayas a la subasta."
  d:Hide()
  win.foot = UI.Footer(win, 24)
  win:SetScript("OnShow", function()
    if #ids == 0 then buildIndex(); loadNames() end
    if not DB.favsImported then DB.favsImported = true; importAHFavs(true) end
    refresh()
    sb:SetFocus()
  end)
end

local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Precios = {toggle = toggle}
RT._preciosList = function() local l = auctionatorLists(); local m = listMatcher(l[1].items); return m(2589), m(4306), m(999) end
RT._preciosTest = function(q, catIdx)
  if not win then build() end; win:Show(); win.search:SetText(q or "")
  if catIdx then cat = TREE[catIdx]; open[cat.label] = true end
  refresh(); if rows[1] and rows[1]:IsShown() then showDetail(rows[1].id); setFav(rows[1].id, true); refresh() end
  return #ids, win.foot.text:GetText(), rows[1] and rows[1]:IsShown() and rows[1].name:GetText(), detail.fav.text:GetText()
end

-- botón invisible para el atajo (F11 si está libre; se vuelve a intentar en cada inicio de sesión)
local btn = CreateFrame("Button", "RajneePreciosToggleButton", UIParent)
btn:SetScript("OnClick", toggle)
-- en cada inicio de sesión: si F11 está libre y no tiene ya otra tecla, se la pone
C_Timer.After(3, function() if RT.BindKey then pcall(RT.BindKey, "F11", "CLICK RajneePreciosToggleButton:LeftButton", "la subasta portátil", "f11warned") end end)

-- recargar precios al cerrar la subasta (Auctionator acaba de escanear)
local ev = CreateFrame("Frame")
for _, e in ipairs({"AUCTION_HOUSE_CLOSED", "GET_ITEM_INFO_RECEIVED"}) do pcall(ev.RegisterEvent, ev, e) end
local pend
ev:SetScript("OnEvent", function(_, e, id)
  if e == "AUCTION_HOUSE_CLOSED" then C_Timer.After(1, function() local n = #ids; buildIndex(); if #ids > n then loadNames() end; refresh() end) return end
  if e == "GET_ITEM_INFO_RECEIVED" and id and index[id] and not DB.names[id] then nameOf(id) end
end)

SLASH_RAJNEEPRECIOS1 = "/precio"
SLASH_RAJNEEPRECIOS2 = "/precios"
SlashCmdList.RAJNEEPRECIOS = function(msg)
  if msg == "f11" and RT.BindKey then RT.BindKey("F11", "CLICK RajneePreciosToggleButton:LeftButton", "la subasta portátil", "f11warned", true) return end
  if not win then build() end
  win:Show()
  if msg and msg ~= "" then win.search:SetText(msg) end
end

RajneeToolsDB = RajneeToolsDB or {}
RajneeToolsDB.precios = RajneeToolsDB.precios or {}
DB = RajneeToolsDB.precios
DB.names = DB.names or {}; DB.qual = DB.qual or {}; DB.lvl = DB.lvl or {}; DB.favs = DB.favs or {}
DB.passes = 0
end)
