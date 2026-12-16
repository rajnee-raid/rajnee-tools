-- Rajnee Tools · Subasta portátil: busca el precio de cualquier cosa que Auctionator haya visto,
-- sin estar en la casa de subastas. Solo consulta: ni compra ni vende.
local RT = RajneeTools
RT:ModuleBody("precios", function()
local UI, C = RT.UI, RT.C
local DB

local W, H = 640, 600
local LIST_W = 360
local ROW_H = 26
local MAX_ROWS = 150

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
local index, ids = {}, {}
local function buildIndex()
  wipe(index); wipe(ids)
  local db = realmDB()
  if not db then return 0 end
  for key, e in pairs(db) do
    local id = tonumber(tostring(key):match("^%D*(%d+)"))
    local p = entryPrice(e)
    if id and p and p > 0 then
      local cur = index[id]
      local plain = tostring(key):find("^%d+$") ~= nil
      if not cur then index[id] = {key = key, e = e, price = p, plain = plain}; ids[#ids + 1] = id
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
  if n then return n end
  local name, _, q = GetItemInfo(id)
  if name then DB.names[id] = name; DB.qual[id] = q; return name end
end
local refresh, win
local function loadNames()
  wipe(queue)
  for _, id in ipairs(ids) do if not DB.names[id] then queue[#queue + 1] = id end end
  loading = #queue
  if loading == 0 then return end
  local i = 1
  local ticker
  local function step()
    local n = 0
    while i <= #queue and n < 120 do
      local id = queue[i]
      if not nameOf(id) and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
      i, n = i + 1, n + 1
    end
    if i > #queue then
      -- segunda vuelta para los que el servidor ha contestado mientras tanto
      local rest = {}
      for _, id in ipairs(queue) do if not nameOf(id) then rest[#rest + 1] = id end end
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
-- Ventana
-------------------------------------------------------------------------------
local FILTERS = {
  {key = "all", label = "Todo"},
  {key = "cons", label = "Consumibles", class = {[0] = true}},
  {key = "mat", label = "Materiales", class = {[7] = true, [5] = true}},
  {key = "gear", label = "Equipo", class = {[2] = true, [4] = true}},
  {key = "rec", label = "Recetas", class = {[9] = true}},
  {key = "other", label = "Otros", other = true},
}
local KNOWN = {[0] = true, [7] = true, [5] = true, [2] = true, [4] = true, [9] = true}
local filter, sortBy, selected = "all", "name", nil
local rows, content, detail = {}, nil, nil

local function classOf(id)
  local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local _, _, _, _, _, cls = get(id)
  return cls
end
local function passFilter(id)
  if filter == "all" then return true end
  local f; for _, x in ipairs(FILTERS) do if x.key == filter then f = x end end
  local cls = classOf(id)
  if f.other then return not KNOWN[cls] end
  return f.class[cls]
end
local function qcolor(id)
  local q = DB.qual[id]
  local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
  return c and c.hex or "|cffffffff"
end
local function icon(id)
  local get = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  local _, _, _, _, tex = get(id)
  return tex
end

local function linkOf(id)
  local _, link = GetItemInfo(id)
  return link
end

local function showDetail(id)
  selected = id
  local d = detail
  if not id then d:Hide() return end
  d:Show()
  d.icon:SetIcon(icon(id))
  d.name:SetText(qcolor(id) .. (nameOf(id) or ("#" .. id)) .. "|r")
  local p = priceOf(id)
  d.price:SetText(p and UI.Money(p, 14) or "|cff9a8a7asin precio|r")
  d.age:SetText("Visto por Auctionator: " .. (ageText(ageOf(id)) ~= "" and ageText(ageOf(id)) or "|cff9a8a7a?|r"))
  local _, _, _, _, _, _, _, stack, _, _, sell = GetItemInfo(id)
  d.vendor:SetText("Al vendedor: " .. ((sell and sell > 0) and UI.Money(sell, 11) or "|cff9a8a7ano se vende|r") .. ((stack and stack > 1) and ("   ·   Montones de " .. stack) or ""))
  local bags, total = UI.Count(id)
  d.have:SetText(("Tienes: %d en la mochila · %d en el banco"):format(bags or 0, math.max(0, (total or 0) - (bags or 0))))
  -- historia: los últimos 30 días que Auctionator apuntó
  local e = index[id] and index[id].e
  local pts = {}
  if type(e) == "table" and type(e.h) == "table" then
    for k, v in pairs(e.h) do local day = tonumber(k); if day and type(v) == "number" and v > 0 then pts[#pts + 1] = {day, v} end end
  end
  table.sort(pts, function(a, b) return a[1] < b[1] end)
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
    d.chartLabel:SetText(("Últimos %d días con datos%s · mín. %s · máx. %s"):format(#pts,
      t and (" (desde hace " .. (t - pts[1][1]) .. " días)") or "", UI.Money(lo, 10), UI.Money(hi, 10)))
  else
    d.chartLabel:SetText("|cff9a8a7aSin historial de días anteriores.|r")
  end
end

local function row(i)
  local r = rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, content); rows[i] = r
  r:SetHeight(ROW_H); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H); r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
  r.bg = UI.Solid(r, "BACKGROUND", {1, 1, 1}, 0); r.bg:SetAllPoints()
  r.icon = UI.Icon(r, 20); r.icon:SetPoint("LEFT", 3, 0)
  r.price = UI.Text(r, 11, true); r.price:SetPoint("RIGHT", -6, 4); r.price:SetJustifyH("RIGHT")
  r.age = UI.Text(r, 9, false); r.age:SetPoint("RIGHT", -6, -7); r.age:SetJustifyH("RIGHT")
  r.name = UI.Text(r, 12, false); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0); r.name:SetPoint("RIGHT", r.price, "LEFT", -6, 0)
  r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
  r:RegisterForClicks("LeftButtonUp")
  r:SetScript("OnEnter", function(self) self.bg:SetColorTexture(1, 1, 1, 0.05) end)
  r:SetScript("OnLeave", function(self) self.bg:SetColorTexture(1, 1, 1, self.id == selected and 0.09 or 0) end)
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

refresh = function()
  if not win or not win:IsShown() then return end
  local q = fold(win.search:GetText() or "")
  local words = {}
  for w in q:gmatch("%S+") do words[#words + 1] = w end
  local found = {}
  if #words > 0 or filter ~= "all" then
    for _, id in ipairs(ids) do
      local n = DB.names[id]
      if n then
        local ok = true
        if #words > 0 then
          local fn = folded[id]
          if not fn then fn = fold(n); folded[id] = fn end
          for _, w in ipairs(words) do if not fn:find(w, 1, true) then ok = false; break end end
        end
        if ok and passFilter(id) then found[#found + 1] = id end
      end
    end
  end
  if sortBy == "price" then table.sort(found, function(a, b) return (index[a].price or 0) > (index[b].price or 0) end)
  else table.sort(found, function(a, b) return DB.names[a] < DB.names[b] end) end
  local shown = math.min(#found, MAX_ROWS)
  for i = 1, shown do
    local id = found[i]
    local r = row(i)
    r.id = id
    r.icon:SetIcon(icon(id))
    r.name:SetText(qcolor(id) .. DB.names[id] .. "|r")
    local p = index[id].price
    r.price:SetText(p and UI.Money(p, 11) or "")
    r.age:SetText(ageText(ageOf(id)))
    r.bg:SetColorTexture(1, 1, 1, id == selected and 0.09 or 0)
    r:Show()
  end
  for i = shown + 1, #rows do rows[i]:Hide() end
  content:SetHeight(math.max(1, shown * ROW_H))
  win.scroll.Update()
  -- mensajes
  local msg
  if not realmDB() then msg = "No encuentro precios de Auctionator. Abre la subasta con Auctionator una vez para que haga su escaneo."
  elseif #words == 0 and filter == "all" then msg = ("Escribe arriba para buscar entre %d objetos con precio."):format(#ids)
  elseif #found == 0 then msg = "Nada con ese nombre." end
  win.empty:SetText(msg or ""); win.empty:SetShown(msg ~= nil)
  local named = 0; for _, id in ipairs(ids) do if DB.names[id] then named = named + 1 end end
  win.foot.text:SetText((#found > MAX_ROWS and ("%d resultados (se ven los %d primeros) · "):format(#found, MAX_ROWS) or (#found > 0 and (#found .. " resultados · ") or ""))
    .. (loading > 0 and ("|cffe0c060cargando nombres: %d de %d|r"):format(named, #ids) or (#ids .. " objetos con precio"))
    .. "  ·  Shift+clic: enlazar")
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

local function build()
  win = UI.Window("RajneePreciosFrame", W, H, {title = "Subasta portátil", sub = "Precios que ha visto Auctionator", icon = "Interface\\Icons\\INV_Misc_Coin_02", db = DB})
  local body = win.body
  -- búsqueda
  local sb = CreateFrame("EditBox", nil, body, "InputBoxTemplate")
  sb:SetSize(LIST_W - 20, 24); sb:SetPoint("TOPLEFT", 16, -8); sb:SetAutoFocus(false); sb:SetFontObject(ChatFontNormal)
  sb:SetScript("OnTextChanged", function() refresh() end)
  sb:SetScript("OnEscapePressed", function(self) if self:GetText() ~= "" then self:SetText("") else self:ClearFocus(); win:Hide() end end)
  sb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  win.search = sb
  local ph = UI.Text(sb, 11, false, C.dim); ph:SetPoint("LEFT", 4, 0); ph:SetText("Buscar (en inglés)… p. ej. «elixir», «linen», «of the monkey»")
  sb:HookScript("OnTextChanged", function(self) ph:SetShown(self:GetText() == "") end)
  -- filtros
  local x = 8
  win.fbtn = {}
  for _, f in ipairs(FILTERS) do
    local b = UI.Button(body, f.label, f.key == "cons" and 82 or (f.key == "mat" and 76 or 56), 18, 10)
    b:SetPoint("TOPLEFT", x, -38); x = x + b:GetWidth() + 4
    b:SetScript("OnClick", function() filter = f.key; for _, o in ipairs(win.fbtn) do o:SetActive(o.key == filter) end; refresh() end)
    b.key = f.key; b:SetActive(f.key == filter); win.fbtn[#win.fbtn + 1] = b
  end
  local so = UI.Button(body, "Orden: nombre", 100, 18, 10); so:SetPoint("TOPRIGHT", -10, -38)
  so:SetScript("OnClick", function() sortBy = sortBy == "name" and "price" or "name"; so:SetText(sortBy == "name" and "Orden: nombre" or "Orden: precio"); refresh() end)
  -- lista
  win.scroll = UI.Scroll(body)
  win.scroll:SetPoint("TOPLEFT", 6, -62); win.scroll:SetPoint("BOTTOMLEFT", 6, 28); win.scroll:SetWidth(LIST_W)
  content = win.scroll.child; content:SetWidth(LIST_W - 8)
  win.empty = UI.Text(body, 12, false, C.dim); win.empty:SetPoint("TOPLEFT", 14, -72); win.empty:SetWidth(LIST_W - 20); win.empty:SetJustifyH("LEFT")
  -- ficha
  local d = CreateFrame("Frame", nil, body); detail = d
  d:SetPoint("TOPLEFT", LIST_W + 14, -62); d:SetPoint("BOTTOMRIGHT", -10, 28)
  UI.Solid(d, "BACKGROUND", C.panel, 1):SetAllPoints(); UI.Border(d, C.line)
  d.icon = UI.Icon(d, 40); d.icon:SetPoint("TOPLEFT", 10, -10)
  d.name = UI.Text(d, 14, true); d.name:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 8, -2); d.name:SetPoint("RIGHT", -8, 0); d.name:SetJustifyH("LEFT")
  d.price = UI.Text(d, 15, true); d.price:SetPoint("TOPLEFT", d.icon, "BOTTOMLEFT", 0, -12)
  d.age = UI.Text(d, 11, false, C.dim); d.age:SetPoint("TOPLEFT", d.price, "BOTTOMLEFT", 0, -6)
  d.vendor = UI.Text(d, 11, false); d.vendor:SetPoint("TOPLEFT", d.age, "BOTTOMLEFT", 0, -8)
  d.have = UI.Text(d, 11, false); d.have:SetPoint("TOPLEFT", d.vendor, "BOTTOMLEFT", 0, -6)
  d.chart = CreateFrame("Frame", nil, d); d.chart:SetSize(W - LIST_W - 44, 70); d.chart:SetPoint("TOPLEFT", d.have, "BOTTOMLEFT", 0, -16)
  UI.Solid(d.chart, "BACKGROUND", {0, 0, 0}, 0.25):SetAllPoints()
  d.bars = {}
  d.chartLabel = UI.Text(d, 10, false, C.dim); d.chartLabel:SetPoint("TOPLEFT", d.chart, "BOTTOMLEFT", 0, -4); d.chartLabel:SetWidth(W - LIST_W - 44); d.chartLabel:SetJustifyH("LEFT")
  local add = UI.Button(d, "Añadir a la lista de Auctionator", 220, 22, 11); add:SetPoint("BOTTOMLEFT", 10, 10)
  add:SetScript("OnClick", function() if selected then addToList(selected) end end)
  add.tip = "Lo añade a la lista «Rajnee · Subasta» de la pestaña Shopping, para comprarlo cuando vayas a la subasta."
  d:Hide()
  win.foot = UI.Footer(win, 24)
  win:SetScript("OnShow", function()
    if #ids == 0 then buildIndex(); loadNames() end
    refresh()
    sb:SetFocus()
  end)
end

local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Precios = {toggle = toggle}
RT._preciosTest = function(q) if not win then build() end; win:Show(); win.search:SetText(q or ""); refresh(); if rows[1] and rows[1]:IsShown() then showDetail(rows[1].id) end; return #ids, win.foot.text:GetText(), rows[1] and rows[1]:IsShown() and rows[1].name:GetText(), detail.chartLabel:GetText(), detail.vendor:GetText() end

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
DB.names = DB.names or {}; DB.qual = DB.qual or {}
DB.passes = 0
end)
