-- Módulo de Rajnee Tools (generado a partir del addon independiente)
local RT = RajneeTools
RT:ModuleBody("despensa", function()
-- Despensa 1.0 · Consumibles de mago con precio de subasta y rendimiento por oro
-- Precios: Auctionator (API v1) y, si no, TradeSkillMaster. Los toma del último escaneo de la subasta.
-- /despensa (o /desp) abre la ventana.

local ADDON = "RajneeTools"
local DB

-- Pesos (lo que vale cada estadística en "Spell Power equivalente")
local W = {
  frost  = {sp = 1, int = 0.35, crit = 8, mp5 = 0.6},
  arcane = {sp = 1, int = 0.65, crit = 8, mp5 = 0.6},
}

-- Secciones. metric: "buff" = SP·hora por oro, "mana" = maná por oro, "burst" = SP·min por oro,
-- "dmg" = daño por oro, "none" = solo precio
local SECTIONS = {
  {key = "buff",  title = "Frasco, elixires, comida, aceite y pergaminos", unit = "SP·h por oro"},
  {key = "mana",  title = "Maná (pociones y runas)", unit = "maná por oro"},
  {key = "burst", title = "Pociones de daño", unit = "SP·min por oro"},
  {key = "dmg",   title = "Explosivos", unit = "daño por oro"},
  {key = "none",  title = "Supervivencia", unit = ""},
}

-- {nombre, id (nil = se busca por nombre), sección, efecto, stats, duración en min, nota}
-- stats: sp, int, crit (en %), mp5 · mana · dmg
local ITEMS = {
  {"Flask of Supreme Power", 13512, "buff", "+150 Spell Power", {sp = 150}, 120},
  {"Greater Arcane Elixir", 13454, "buff", "+35 Spell Power", {sp = 35}, 60},
  {"Elixir of the Owl", 250337, "buff", "+2% crit", {crit = 2}, 60, "Los de crítico no se acumulan entre sí", g = "crit2"},
  {"Elixir of the Grizzly", 250351, "buff", "+2% crit", {crit = 2}, 60, g = "crit2"},
  {"Elixir of the Whale", 250348, "buff", "+2% crit", {crit = 2}, 60, g = "crit2"},
  {"Elixir of Sages", 250338, "buff", "+2% crit", {crit = 2}, 60, g = "crit2"},
  {"Elixir of the Mongoose", 13452, "buff", "+2% crit", {crit = 2}, 60, g = "crit2"},
  {"Greater Mageblood Elixir", 250341, "buff", "+20 MP5", {mp5 = 20}, 60},
  {"Cerebral Cortex Compound", 8423, "buff", "+25 Intellect", {int = 25}, 60},
  {"Elixir of Fire Power", 6373, "buff", "+10 Fire SP", {firesp = 10}, 60, "Solo Fuego"},
  {"Lobster Stew", 13933, "buff", "+28 Spell Power", {sp = 28}, 15},
  {"Baked Salmon", 13935, "buff", "+28 Spell Power", {sp = 28}, 15},
  {"Wizard Oil", 20750, "buff", "+24 Spell Power", {sp = 24}, 30, "Compatible con Imbue Precision"},
  {"Scroll of Imbue Precision", 277502, "buff", "+1% crit", {crit = 1}, 30, "Duración supuesta"},
  {"Scroll of Cat Familiar", 277493, "buff", "+12 Intellect", {int = 12}, 30, "Duración supuesta"},
  {"Major Mana Potion", 13444, "mana", "1350–2250 maná", {mana = 1800}},
  {"Superior Mana Potion", 13443, "mana", "900–1500 maná", {mana = 1200}},
  {"Dark Rune", 20520, "mana", "900–1500 maná", {mana = 1200}, nil, "Comparte cooldown con tus gemas"},
  {"Demonic Rune", 12662, "mana", "900–1500 maná", {mana = 1200}, nil, "Cuesta vida"},
  {"Potion of Elemental Purging", 250954, "burst", "+105 SP vs elementales, 5 min", {sp = 105}, 5, "Solo contra elementales"},
  {"Major Spellblasting Potion", 250937, "burst", "+47 SP, 30 s", {sp = 47}, 0.5},
  {"Goblin Sapper Charge", 10646, "dmg", "450–750 daño, sin GCD", {dmg = 600}, nil, "Ingeniería"},
  {"Dense Dynamite", 18641, "dmg", "340–460 daño", {dmg = 400}, nil, "Ingeniería"},
  {"SAF-T Clever Dynamite", 260814, "dmg", "340–460 daño", {dmg = 400}, nil, "Ingeniería"},
  {"Scroll of Greater Cryoblast", 277499, "dmg", "448–568 daño", {dmg = 508}},
  {"Stratholme Holy Water", 13180, "dmg", "438–562 a no-muertos", {dmg = 500}, nil, "Solo no-muertos"},
  {"Major Healing Potion", 13446, "none", "1050–1750 vida", {}},
  {"Elixir of the Phalanx", 250329, "none", "+500 armadura", {}},
  {"Elixir of Greater Fortitude", 250335, "none", "+400 vida", {}},
  {"Scroll of Protection IV", 10305, "none", "+240 armadura", {}},
  {"Limited Invulnerability Potion", 3387, "none", "Inmune a físico 6 s", {}},
  {"Free Action Potion", 5634, "none", "Inmune a aturdir/ralentizar 30 s", {}},
}

-------------------------------------------------------------------------------
-- Compatibilidad (en el cliente de Forever algunas funciones viven en C_Item)
-------------------------------------------------------------------------------
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function iteminfo(x) if not GII or not x then return end local ok, a, b = pcall(GII, x); if ok then return a, b end end
local function itemicon(id)
  if not id then return end
  if C_Item and C_Item.GetItemIconByID then local ok, ic = pcall(C_Item.GetItemIconByID, id); if ok and ic then return ic end end
  if GetItemIcon then local ok, ic = pcall(GetItemIcon, id); if ok then return ic end end
end
local function request(id) if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) else iteminfo(id) end end

-------------------------------------------------------------------------------
-- Precios
-------------------------------------------------------------------------------
local function itemID(it)
  if it[2] then return it[2] end
  if DB.ids and DB.ids[it[1]] then return DB.ids[it[1]] end
  local _, link = iteminfo(it[1])
  local id = link and tonumber(link:match("item:(%d+)"))
  if id then DB.ids = DB.ids or {}; DB.ids[it[1]] = id end
  return id
end

local function price(it)
  local id = itemID(it)
  local p
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if A then
    if id and A.GetAuctionPriceByItemID then local ok, v = pcall(A.GetAuctionPriceByItemID, ADDON, id); if ok then p = v end end
    if not p and A.GetAuctionPriceByItemLink then
      local _, link = iteminfo(id or it[1])
      if link then local ok, v = pcall(A.GetAuctionPriceByItemLink, ADDON, link); if ok then p = v end end
    end
  end
  if not p and TSM_API and TSM_API.GetCustomPriceValue and id then
    local s = "i:" .. id
    local ok, v = pcall(TSM_API.GetCustomPriceValue, "dbminbuyout", s); if ok and v then p = v end
    if not p then ok, v = pcall(TSM_API.GetCustomPriceValue, "dbmarket", s); if ok then p = v end end
  end
  return p, id
end

local function spEq(stats)
  local w = W[DB.spec or "frost"]
  local v = (stats.sp or 0) * w.sp + (stats.int or 0) * w.int + (stats.crit or 0) * w.crit + (stats.mp5 or 0) * w.mp5
  if DB.spec == "fire" then v = v + (stats.firesp or 0) end
  return v
end

local function metric(it, p)
  if not p or p <= 0 then return nil end
  local g = p / 10000
  local s, sec = it[5], it[3]
  if sec == "buff" then
    local v = spEq(s); if v <= 0 then return 0 end
    return v * ((it[6] or 60) / 60) / g
  elseif sec == "mana" then return (s.mana or 0) / g
  elseif sec == "burst" then return spEq(s) * (it[6] or 1) / g
  elseif sec == "dmg" then return (s.dmg or 0) / g
  end
  return nil
end


local UI = RT.UI
local C = RT.C

local function fmt(n)
  if not n then return "—" end
  if n >= 100 then return string.format("%d", n + 0.5) end
  if n >= 10 then return string.format("%.1f", n) end
  return string.format("%.2f", n)
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local frame, scroll, content, rows, collapsed = nil, nil, nil, {}, {}
local ROWH, HEADH = 36, 26
local WIDTH = 470
local tab, paintTab
local GREEN = {0.35, 0.85, 0.45}

-- ¿el efecto sigue tras morir? Lo dice el propio objeto («This effect persists through death»);
-- los aceites y piedras se quedan en el arma.
local persistCache = {}
local function persists(id)
  if not id then return end
  if persistCache[id] ~= nil then return persistCache[id] end
  local lines = {}
  if C_TooltipInfo and C_TooltipInfo.GetItemByID then
    local ok, d = pcall(C_TooltipInfo.GetItemByID, id)
    if ok and d and d.lines then for _, l in ipairs(d.lines) do if l.leftText then lines[#lines + 1] = l.leftText:lower() end end end
  end
  if #lines < 2 then return end -- aún sin datos
  local txt = table.concat(lines, " ")
  local v = txt:find("persists through death", 1, true) and true or (txt:find("weapon", 1, true) and txt:find("use:", 1, true)) and true or false
  persistCache[id] = v
  return v
end
local SKULL_OK = "|TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:13:13:0:0:64:64:0:64:0:64:100:230:115|t"
local SKULL_NO = "|TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:13:13:0:0:64:64:0:64:0:64:255:95:85|t"

local function rowTip(self)
  if not self.item then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  if not (self.id and pcall(GameTooltip.SetItemByID, GameTooltip, self.id)) then GameTooltip:SetText(self.item[1]) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Despensa: " .. self.item[4], 0.86, 0.6, 0.42)
  if self.all and self.all > 0 then
    GameTooltip:AddDoubleLine("Tienes", self.bags .. " en bolsas" .. (self.all > self.bags and (" · " .. (self.all - self.bags) .. " en el banco") or ""), 0.8, 0.8, 0.8, 0.4, 1, 0.5)
  end
  if self.item[7] then GameTooltip:AddLine(self.item[7], 1, 0.82, 0, true) end
  if self.item[3] == "buff" then
    local p = persists(self.id)
    if p == true then GameTooltip:AddLine(SKULL_OK .. " Sigue puesto aunque mueras", 0.4, 0.9, 0.45)
    elseif p == false then GameTooltip:AddLine(SKULL_NO .. " Se pierde al morir", 1, 0.37, 0.33) end
  end
  if self.alts and #self.alts > 0 then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Hacen lo mismo (no se acumulan):", 0.86, 0.6, 0.42)
    for _, o in ipairs(self.alts) do
      local tiene = (o.all or 0) > 0 and ("  |cff66e673tienes " .. o.all .. "|r") or ""
      GameTooltip:AddDoubleLine(o.it[1] .. tiene, UI.Money(o.p, 11) or "sin precio", 0.8, 0.8, 0.8, 1, 1, 1)
    end
  end
  if not self.p then GameTooltip:AddLine("Sin precio: búscalo una vez en la subasta (o haz un escaneo completo con Auctionator).", 0.7, 0.7, 0.7, true) end
  GameTooltip:Show()
end

local function getRow(i)
  if rows[i] then return rows[i] end
  local r = CreateFrame("Button", nil, content)
  r:SetHeight(ROWH)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
  r.hl = r:CreateTexture(nil, "HIGHLIGHT"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, 0.05)
  r.stripe = UI.Solid(r, "ARTWORK", GREEN, 1); r.stripe:SetPoint("TOPLEFT"); r.stripe:SetPoint("BOTTOMLEFT"); r.stripe:SetWidth(3)
  r.icon = UI.Icon(r, 30); r.icon:SetPoint("LEFT", 10, 0)
  -- cantidad a comprar (modo lista de la compra)
  r.qty = CreateFrame("EditBox", nil, r, "InputBoxTemplate"); r.qty:SetSize(34, 20); r.qty:SetPoint("LEFT", 14, 0)
  r.qty:SetAutoFocus(false); r.qty:SetNumeric(true); r.qty:SetMaxLetters(4); r.qty:SetJustifyH("CENTER"); r.qty:Hide()
  r.qty:SetScript("OnTextChanged", function(self, user)
    local row = self:GetParent()
    if not (user and row.id) then return end
    local n = tonumber(self:GetText())
    DB.cart[row.id] = (n and n > 0) and n or nil
    if frame and frame.updateCart then frame.updateCart() end
  end)
  r.qty:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  r.qty:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  r.name = UI.Text(r, 13, true); r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 9, -1); r.name:SetPoint("RIGHT", r, "RIGHT", -206, 0); r.name:SetWordWrap(false)
  r.eff = UI.Text(r, 11, false, C.dim); r.eff:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 9, 1); r.eff:SetPoint("RIGHT", r, "RIGHT", -206, 0); r.eff:SetWordWrap(false)
  -- pastilla de "tienes"
  r.pill = CreateFrame("Frame", nil, r); r.pill:SetSize(34, 20); r.pill:SetPoint("RIGHT", -168, 0)
  r.pill.bg = UI.Solid(r.pill, "BACKGROUND", GREEN, 0.18); r.pill.bg:SetAllPoints()
  UI.Border(r.pill, GREEN, 0.7)
  r.have = UI.Text(r.pill, 12, true, GREEN); r.have:SetPoint("CENTER"); r.have:SetJustifyH("CENTER")
  r.none = UI.Text(r, 12, false, {0.4, 0.37, 0.33}); r.none:SetPoint("CENTER", r.pill, "CENTER"); r.none:SetText("—")
  -- columna del banco
  r.bank = UI.Text(r, 12, true, {0.56, 0.72, 1}); r.bank:SetPoint("CENTER", r, "RIGHT", -132, 0); r.bank:SetJustifyH("CENTER")
  r.price = UI.Text(r, 12, false); r.price:SetPoint("RIGHT", -60, 0); r.price:SetJustifyH("RIGHT")
  r.metric = UI.Text(r, 13, true, C.gold); r.metric:SetPoint("RIGHT", -10, 0); r.metric:SetJustifyH("RIGHT")
  -- cabecera de sección
  r.chev = UI.Text(r, 12, true, C.accent); r.chev:SetPoint("LEFT", 10, 0)
  r.head = UI.Text(r, 11, true, C.accent); r.head:SetPoint("LEFT", 26, 0)
  r.unit = UI.Text(r, 10, false, C.dim); r.unit:SetPoint("RIGHT", -14, 0); r.unit:SetJustifyH("RIGHT")
  r.hline = UI.Solid(r, "ARTWORK", C.line, 1); r.hline:SetHeight(1); r.hline:SetPoint("BOTTOMLEFT", 8, 0); r.hline:SetPoint("BOTTOMRIGHT", -8, 0)
  r:SetScript("OnEnter", rowTip)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r:SetScript("OnClick", function(self)
    if self.section then collapsed[self.section] = not collapsed[self.section]; Despensa_Refresh()
    elseif self.item and IsModifiedClick and IsModifiedClick("CHATLINK") and self.id then
      local _, link = iteminfo(self.id); if link then ChatEdit_InsertLink(link) end
    end
  end)
  rows[i] = r
  return r
end

local function asHeader(r, on)
  r.qty:SetShown(not on and DB.shopping and true or false)
  r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", (DB.shopping and not on) and 54 or 10, 0)
  r.icon:SetShown(not on); r.name:SetShown(not on); r.eff:SetShown(not on); r.price:SetShown(not on); r.metric:SetShown(not on)
  r.pill:SetShown(false); r.none:SetShown(false); r.stripe:SetShown(false); r.bank:SetShown(false)
  r.chev:SetShown(on); r.head:SetShown(on); r.unit:SetShown(on); r.hline:SetShown(on)
  r:SetHeight(on and HEADH or ROWH)
end

local refreshInner
function Despensa_Refresh()
  if not frame or not frame:IsShown() then return end
  local ok, err = pcall(refreshInner)
  if not ok then print("|cffd4a24cDespensa|r: error al dibujar: " .. tostring(err)) end
end
refreshInner = function()
  local i, y, nHave = 0, 0, 0
  for _, sec in ipairs(SECTIONS) do
    local list = {}
    for _, it in ipairs(ITEMS) do
      if it[3] == sec.key then
        local ok, p, id = pcall(price, it)
        if not ok then p, id = nil, it[2] end
        local bags, all = UI.Count(id)
        if all > 0 then nHave = nHave + 1 end
        if not DB.onlyHave or all > 0 then list[#list + 1] = {it = it, p = p, id = id, m = metric(it, p), bags = bags, all = all} end
      end
    end
    -- los que hacen lo mismo (los 5 elixires de +2 % de crítico): solo el más barato
    do
      local best, keep = {}, {}
      for _, e in ipairs(list) do
        local g = e.it.g
        if g then
          local b = best[g]
          if not b or ((e.p or 1e12) < (b.p or 1e12)) then best[g] = e end
        end
      end
      for _, e in ipairs(list) do
        local g = e.it.g
        if not g then keep[#keep + 1] = e
        elseif best[g] == e then
          e.alts = {}
          for _, o in ipairs(list) do if o.it.g == g and o ~= e then e.alts[#e.alts + 1] = o end end
          keep[#keep + 1] = e
        end
      end
      list = keep
    end
    if #list > 0 then
      i = i + 1
      local h = getRow(i)
      h.item, h.id, h.p, h.section, h.all = nil, nil, nil, sec.key, nil
      asHeader(h, true)
      h:ClearAllPoints(); h:SetPoint("TOPLEFT", 0, -y); h:SetPoint("RIGHT", content, "RIGHT", 0, 0)
      h.bg:SetColorTexture(0, 0, 0, 0)
      h.chev:SetText(collapsed[sec.key] and "+" or "–")
      h.head:SetText(sec.title:upper()); h.unit:SetText(sec.unit ~= "" and ("rinde: " .. sec.unit) or "")
      h:Show(); y = y + HEADH + 2
      if not collapsed[sec.key] then
        table.sort(list, function(a, b)
          if (a.m or -1) ~= (b.m or -1) then return (a.m or -1) > (b.m or -1) end
          return (a.p or 1e12) < (b.p or 1e12)
        end)
        for k, e in ipairs(list) do
          i = i + 1
          local r = getRow(i)
          r.item, r.id, r.p, r.section, r.bags, r.all = e.it, e.id, e.p, nil, e.bags, e.all
          asHeader(r, false)
          if DB.shopping and not r.qty:HasFocus() then r.qty:SetText(DB.cart[e.id] and tostring(DB.cart[e.id]) or "") end
          r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
          r.icon:SetIcon(itemicon(e.id))
          local q
          if e.id and GII then local ok2, _, _, qq = pcall(GII, e.id); if ok2 then q = qq end end
          local qc = UI.Q[q or 1] or UI.Q[1]
          local pv = sec.key == "buff" and persists(e.id)
          r.name:SetText((pv == true and (SKULL_OK .. " ") or pv == false and (SKULL_NO .. " ") or "") .. e.it[1]); r.name:SetTextColor(qc[1], qc[2], qc[3])
          r.alts = e.alts
          r.eff:SetText(e.it[4] .. (e.alts and #e.alts > 0 and ("  ·  el más barato de " .. (#e.alts + 1)) or (e.it[7] and ("  ·  " .. e.it[7]) or "")))
          r.price:SetText(UI.Money(e.p, 12) or "|cff6f665csin precio|r")
          local best = k == 1 and e.m and e.m > 0
          r.metric:SetText(sec.key == "none" and "" or ((best and "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:12:12|t " or "") .. fmt(e.m)))
          r.metric:SetTextColor(best and 1 or C.gold[1], best and 0.85 or C.gold[2], best and 0.45 or C.gold[3])
          local bank = (e.all or 0) - (e.bags or 0)
          r.bank:SetText(bank > 0 and tostring(bank) or "|cff4a4540—|r"); r.bank:Show()
          if e.all > 0 then
            r.pill:SetShown(e.bags > 0); r.none:SetShown(e.bags == 0); r.stripe:Show()
            r.have:SetText(tostring(e.bags))
            r.bg:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 0.07)
            r.icon:SetDesaturated(false)
          else
            r.pill:Hide(); r.none:Show(); r.stripe:Hide()
            r.bg:SetColorTexture(1, 1, 1, (k % 2 == 0) and 0.02 or 0)
          end
          r:Show(); y = y + ROWH + 1
        end
      end
      y = y + 6
    end
  end
  for j = i + 1, #rows do rows[j]:Hide() end
  content:SetHeight(math.max(1, y)); scroll.Update()
  local src = (Auctionator and Auctionator.API and Auctionator.API.v1) and "Auctionator" or (TSM_API and "TSM") or nil
  frame.foot.text:SetText(src and ("Precios de " .. src .. "  ·  " .. SKULL_OK .. " sigue al morir  " .. SKULL_NO .. " se pierde")
    or "|cffff6060No encuentro Auctionator ni TSM: sin ellos no hay precios.|r")
  if frame.haveBtn then frame.haveBtn:SetActive(DB.onlyHave) end
  if frame.shopBtn then frame.shopBtn:SetActive(DB.shopping and true or false) end
  frame.cartBar:SetShown(DB.shopping and true or false)
  scroll:ClearAllPoints(); scroll:SetPoint("TOPLEFT", 0, -28); scroll:SetPoint("BOTTOMRIGHT", 0, DB.shopping and 58 or 24)
  frame.updateCart()
end

-- lista de la compra: total y lista de Auctionator con cantidades
local function cartItems()
  local out = {}
  for _, it in ipairs(ITEMS) do
    local ok, p, id = pcall(price, it)
    id = ok and id or it[2]
    local n = id and DB.cart[id]
    if n then out[#out + 1] = {it = it, id = id, n = n, p = ok and p or nil} end
  end
  return out
end
local function updateCart()
  if not frame then return end
  local total, units, noPrice = 0, 0, 0
  for _, c in ipairs(cartItems()) do
    units = units + c.n
    if c.p then total = total + c.p * c.n else noPrice = noPrice + 1 end
  end
  frame.cartTotal:SetText(units == 0 and "|cff8a8075Escribe cuántos quieres de cada uno|r"
    or (("%d objetos  ·  %s"):format(units, UI.Money(total, 13)) .. (noPrice > 0 and ("  |cffe0a070(" .. noPrice .. " sin precio)|r") or "")))
end
local function makeList()
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if not (A and A.CreateShoppingList) then RT:Print("necesito Auctionator para crear la lista."); return end
  local terms = {}
  for _, c in ipairs(cartItems()) do
    local name = iteminfo(c.id) or c.it[1]
    local term
    if A.ConvertToSearchString then
      local ok, t = pcall(A.ConvertToSearchString, "RajneeTools", {searchString = name, isExact = true, quantity = c.n})
      if ok then term = t end
    end
    terms[#terms + 1] = term or ('"' .. name .. '"')
  end
  if #terms == 0 then RT:Print("la lista está vacía."); return end
  local ok, err = pcall(A.CreateShoppingList, "RajneeTools", "Rajnee · Despensa", terms)
  RT:Print(ok and "lista «Rajnee · Despensa» creada en Auctionator: ábrela en la pestaña Shopping de la subasta y compra con las cantidades." or ("no he podido crear la lista: " .. tostring(err)))
end

local function build()
  frame = UI.Window("DespensaFrame", WIDTH, 560, {title = "Despensa", sub = "Precio y rendimiento por oro", icon = "Interface\\Icons\\INV_Potion_41", db = DB})
  -- spec
  local seg = UI.Segment(frame.header, {{"frost", "Escarcha"}, {"arcane", "Arcano"}, {"fire", "Fuego"}},
    function() return DB.spec or "frost" end, function(v) DB.spec = v; Despensa_Refresh() end, 66, 20)
  seg:SetPoint("RIGHT", frame.close, "LEFT", -10, 0)
  frame.seg = seg
  -- columnas
  local cols = CreateFrame("Frame", nil, frame.body); cols:SetPoint("TOPLEFT", 0, 0); cols:SetPoint("TOPRIGHT", 0, 0); cols:SetHeight(26)
  local hv = UI.Button(cols, "Solo lo que tengo", 116, 18, 10); hv:SetPoint("LEFT", 10, 0)
  hv:SetScript("OnClick", function() DB.onlyHave = not DB.onlyHave; Despensa_Refresh() end)
  frame.haveBtn = hv
  local sb = UI.Button(cols, "Lista de la compra", 120, 18, 10); sb:SetPoint("LEFT", hv, "RIGHT", 6, 0)
  sb:SetScript("OnClick", function() DB.shopping = not DB.shopping or nil; Despensa_Refresh() end)
  frame.shopBtn = sb
  -- barra de la compra
  local cb = CreateFrame("Frame", nil, frame.body); cb:SetPoint("BOTTOMLEFT", 0, 24); cb:SetPoint("BOTTOMRIGHT", 0, 24); cb:SetHeight(34)
  UI.Solid(cb, "BACKGROUND", C.panel, 0.9):SetAllPoints()
  frame.cartTotal = UI.Text(cb, 13, true); frame.cartTotal:SetPoint("LEFT", 12, 0)
  local mk = UI.Button(cb, "Crear lista", 90, 22, 10); mk:SetPoint("RIGHT", -8, 0); mk:SetScript("OnClick", makeList)
  mk:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Lista en Auctionator", 1, 1, 1); GameTooltip:AddLine("Crea «Rajnee · Despensa» en la pestaña Shopping con cada objeto y su cantidad.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
  mk:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local clr = UI.Button(cb, "Vaciar", 60, 22, 10); clr:SetPoint("RIGHT", mk, "LEFT", -6, 0)
  clr:SetScript("OnClick", function() wipe(DB.cart); Despensa_Refresh() end)
  frame.cartBar = cb
  frame.updateCart = updateCart
  local function col(txt, x, j) local t = UI.Text(cols, 10, true, C.dim); t:SetPoint(j or "RIGHT", cols, "RIGHT", x, 0); t:SetText(txt); t:SetJustifyH("RIGHT"); return t end
  col("MOCHILA", -160); col("BANCO", -116); col("PRECIO", -60); col("RINDE", -10)
  frame.foot = UI.Footer(frame, 24)
  scroll = UI.Scroll(frame.body)
  scroll:SetPoint("TOPLEFT", 0, -28); scroll:SetPoint("BOTTOMRIGHT", 0, 24)
  content = scroll.child; content:SetWidth(WIDTH - 10)
  frame:SetScript("OnShow", function() frame.seg:Refresh(); Despensa_Refresh() end)
  frame:SetScript("OnHide", function() if paintTab then paintTab() end end)
end

local function toggle(dockTo)
  if not frame then build() end
  if frame:IsShown() and (not dockTo or frame.docked) then frame:Hide(); return end
  if dockTo then
    frame.docked = true
    frame:ClearAllPoints(); frame:SetPoint("TOPLEFT", dockTo, "TOPRIGHT", 6, 0)
  elseif frame.docked then
    frame.docked = false
    frame:ClearAllPoints()
    if DB.pos then frame:SetPoint(DB.pos[1], UIParent, DB.pos[2], DB.pos[3], DB.pos[4]) else frame:SetPoint("CENTER") end
  end
  frame:Show()
end

-------------------------------------------------------------------------------
-- Pestaña en la casa de subastas (a la derecha del todo, sin pisar las de Auctionator)
-------------------------------------------------------------------------------
local function ahFrame() return AuctionHouseFrame or AuctionFrame end
local function ahTabs(ah)
  local out = {}
  for _, ch in ipairs({ah:GetChildren()}) do
    if ch ~= tab and ch.IsObjectType and ch:IsObjectType("Button") and ch:IsShown() then
      local n = ch.GetName and ch:GetName() or ""
      local top, bottom = ch:GetTop(), ah:GetBottom()
      if (n:find("Tab") or ch.Text) and top and bottom and top < bottom + 40 and top > bottom - 60 then out[#out + 1] = ch end
    end
  end
  if ah.Tabs then for _, t in ipairs(ah.Tabs) do if t:IsShown() then out[#out + 1] = t end end end
  return out
end
paintTab = function()
  if not tab then return end
  local on = frame and frame:IsShown() and frame.docked
  tab:SetActive(on)
end
local function placeTab()
  local ah = ahFrame(); if not ah or not tab then return end
  local tabs = ahTabs(ah)
  local ref = _G.AuctionFrameTab1 or (ah.Tabs and ah.Tabs[1]) or tabs[1]
  local y = 2
  if ref and ref:GetTop() and ah:GetBottom() then y = ref:GetTop() - ah:GetBottom() - 4 end
  tab:ClearAllPoints(); tab:SetPoint("TOPRIGHT", ah, "BOTTOMRIGHT", -10, y)
  -- si alguna pestaña llega hasta aquí, me pongo a su derecha
  local left = tab:GetLeft()
  local far, farR
  for _, t in ipairs(tabs) do local r = t:GetRight(); if r and (not farR or r > farR) then far, farR = t, r end end
  if left and farR and farR > left - 2 then tab:ClearAllPoints(); tab:SetPoint("TOPLEFT", far, "TOPRIGHT", 2, 0) end
end
local function makeTab()
  local ah = ahFrame(); if not ah or tab then return end
  -- botón propio con forma de pestaña: sin plantillas de Blizzard ni nombre de pestaña,
  -- para no meterse en el sistema de pestañas de la subasta (ni en el de Auctionator)
  tab = CreateFrame("Button", nil, ah)
  RT.despensaTab = tab
  tab:SetSize(108, 28)
  tab:SetFrameLevel((ah:GetFrameLevel() or 1) + 5)
  tab.bg = UI.Solid(tab, "BACKGROUND", C.bg, 0.96); tab.bg:SetAllPoints()
  UI.Border(tab, C.line)
  tab.top = UI.Solid(tab, "ARTWORK", C.accent, 1); tab.top:SetHeight(2); tab.top:SetPoint("TOPLEFT", 1, -1); tab.top:SetPoint("TOPRIGHT", -1, -1)
  tab.ic = UI.Icon(tab, 18); tab.ic:SetPoint("LEFT", 7, 0); tab.ic:SetIcon("Interface\\Icons\\INV_Potion_41")
  tab.text = UI.Text(tab, 12, true); tab.text:SetPoint("LEFT", tab.ic, "RIGHT", 6, 0); tab.text:SetText("Despensa")
  local hl = tab:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.06)
  tab.custom = true
  tab.SetActive = function(self, on)
    self.top:SetShown(on)
    self.text:SetTextColor(on and 1 or C.text[1], on and 1 or C.text[2], on and 1 or C.text[3])
  end
  tab:SetScript("OnClick", function() toggle(ah); paintTab() end)
  tab:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Despensa", 1, 1, 1); GameTooltip:AddLine("Tus consumibles con precio y rendimiento por oro.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
  tab:SetScript("OnLeave", function() GameTooltip:Hide() end)
  tab:SetActive(false)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
local pend = false
ev:SetScript("OnEvent", function(_, e)
  if e == "AUCTION_HOUSE_SHOW" then
    -- después de que Auctionator monte sus pestañas
    C_Timer.After(0.5, function() pcall(makeTab); pcall(placeTab); pcall(paintTab) end)
    C_Timer.After(2, function() pcall(placeTab) end)
    return
  elseif e == "AUCTION_HOUSE_CLOSED" then
    if frame and frame.docked then frame:Hide(); frame.docked = false end
    paintTab()
  end
  if frame and frame:IsShown() and not pend then
    pend = true
    C_Timer.After(0.5, function() pend = false; Despensa_Refresh() end)
  end
end)

SLASH_DESPENSA1 = "/despensa"
SLASH_DESPENSA2 = "/desp"
SlashCmdList.DESPENSA = function(msg)
  msg = (msg or ""):lower()
  if msg == "reset" then DB.pos = nil; if frame then frame.docked = false; frame:ClearAllPoints(); frame:SetPoint("CENTER") end; return end
  toggle()
  paintTab()
end

DespensaDB = DespensaDB or {}; DB = DespensaDB; DB.ids = DB.ids or {}; DB.cart = DB.cart or {}
for _, it in ipairs(ITEMS) do if it[2] then request(it[2]) end end
end)
