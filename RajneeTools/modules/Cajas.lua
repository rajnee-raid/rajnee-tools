-- Rajnee Tools · Cajas: las Waylaid Crates de nivel Artisan.
-- Para cada caja, qué opción sale más barata de llenar (con lo que ya tienes y precios de subasta)
-- y un orden de cuál te cuesta menos completar.
local RT = RajneeTools
RT:ModuleBody("cajas", function()
local UI, C = RT.UI, RT.C
local DB

-- {nombre de la caja, Merchant's Favor, {{cantidad, id, nombre}, ...}}
-- Datos de timesaver.gg (diciembre 2026). El Favor de las Artisan son informes de jugadores.
local CRATES = {
  {"Earthly Artisan Herbs", 20, {{10, 13464, "Golden Sansam"}, {20, 8838, "Sungrass"}, {10, 8839, "Blindweed"}, {10, 8845, "Ghost Mushroom"}, {10, 8846, "Gromsblood"}}},
  {"Flowering Artisan Herbs", 20, {{20, 13463, "Dreamfoil"}, {20, 13465, "Mountain Silversage"}, {20, 13466, "Plaguebloom"}, {20, 13467, "Icecap"}}},
  {"Artisan Ore", 20, {{10, 7911, "Truesilver Ore"}, {20, 10620, "Thorium Ore"}, {20, 11370, "Dark Iron Ore"}}},
  {"Artisan Textiles", 20, {{40, 14047, "Runecloth"}, {20, 4304, "Thick Leather"}, {20, 8170, "Rugged Leather"}}},
  {"Artisan Curiosities", 20, {{20, 11176, "Dream Dust"}, {4, 11175, "Greater Nether Essence"}, {6, 14343, "Small Brilliant Shard"}, {2, 14344, "Large Brilliant Shard"}}},
  {"Artisan Fabrics", 40, {{8, 14048, "Bolt of Runecloth"}, {2, 8172, "Cured Thick Hide"}}},
  {"Artisan Ingots", 40, {{2, 11371, "Dark Iron Bar"}, {10, 6037, "Truesilver Bar"}, {20, 12359, "Thorium Bar"}}},
  {"Artisan Parts", 40, {{5, 15994, "Thorium Widget"}, {5, 18631, "Truesilver Transformer"}, {2, 16000, "Thorium Tube"}}},
}

local GREEN, ORANGE = {0.40, 0.90, 0.45}, {0.88, 0.63, 0.31}
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function iicon(id)
  if C_Item and C_Item.GetItemIconByID then local ok, v = pcall(C_Item.GetItemIconByID, id); if ok and v then return v end end
  return GetItemIcon and GetItemIcon(id)
end
local function have(id) local bags, all = UI.Count(id); return math.max(bags or 0, all or 0) end

-- cajas vacías que llevas en la mochila, por nombre
local function cratesInBags()
  local out = {}
  local nb = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
  local gl = C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
  local gi = C_Container and C_Container.GetContainerItemInfo
  if not (nb and gl) then return out end
  for bag = 0, 4 do
    local ok, n = pcall(nb, bag)
    for s = 1, (ok and n or 0) do
      local okL, link = pcall(gl, bag, s)
      local name = okL and link and link:match("%[(.-)%]")
      local crate = name and name:match("^Waylaid Crate: (.+)$")
      if crate then
        local cnt = 1
        if gi then local okI, info = pcall(gi, bag, s); if okI and info and info.stackCount then cnt = info.stackCount end end
        out[crate] = (out[crate] or 0) + cnt
      end
    end
  end
  return out
end

-- coste de cada opción: lo que te falta × precio de subasta
local function compute()
  local res = {}
  local mine = cratesInBags()
  for _, cr in ipairs(CRATES) do
    local opts, best = {}, nil
    for _, o in ipairs(cr[3]) do
      local qty, id = o[1], o[2]
      local h = have(id)
      local miss = math.max(0, qty - h)
      local unit = RT:AHPrice(id)
      local cost = (miss == 0) and 0 or (unit and unit * miss) or nil
      local op = {qty = qty, id = id, name = GII(id) or o[3], have = h, miss = miss, unit = unit, cost = cost}
      opts[#opts + 1] = op
      if cost and (not best or cost < best.cost or (cost == best.cost and miss < best.miss)) then best = op end
    end
    if best then best.best = true end
    res[#res + 1] = {name = cr[1], favor = cr[2], opts = opts, best = best, owned = mine[cr[1]] or 0,
      perFavor = best and best.cost > 0 and best.cost / cr[2] or nil}
  end
  -- primero lo que ya puedes llenar, luego por lo que cuesta cada punto de Favor
  table.sort(res, function(a, b)
    local ca, cb = a.best and a.best.cost, b.best and b.best.cost
    if (ca == nil) ~= (cb == nil) then return ca ~= nil end
    if not ca then return a.name < b.name end
    if (ca == 0) ~= (cb == 0) then return ca == 0 end
    return (a.perFavor or 0) < (b.perFavor or 0)
  end)
  return res
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local win, scroll, content, pool = nil, nil, nil, {}
local W = 560

local function line(i)
  if pool[i] then return pool[i] end
  local r = CreateFrame("Button", nil, content)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
  r.stripe = UI.Solid(r, "ARTWORK", GREEN, 1); r.stripe:SetPoint("TOPLEFT"); r.stripe:SetPoint("BOTTOMLEFT"); r.stripe:SetWidth(3)
  r.n = UI.Text(r, 13, true, C.accent); r.n:SetPoint("LEFT", 10, 0)
  r.icon = UI.Icon(r, 20); r.icon:SetPoint("LEFT", 28, 0)
  r.a = UI.Text(r, 12, false); r.a:SetJustifyH("LEFT"); r.a:SetWordWrap(false)
  r.b = UI.Text(r, 11, false, C.dim); r.b:SetPoint("RIGHT", -110, 0); r.b:SetJustifyH("RIGHT")
  r.c = UI.Text(r, 12, true); r.c:SetPoint("RIGHT", -10, 0); r.c:SetJustifyH("RIGHT")
  r:SetScript("OnEnter", function(self) if self.tip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); self.tip(); GameTooltip:Show() end end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r:SetScript("OnClick", function(self) if self.crate then DB.open[self.crate] = not DB.open[self.crate] or nil; win.refresh() end end)
  pool[i] = r
  return r
end

local function money(v, size) return v and UI.Money(v, size or 11) or "|cffaa8866sin precio|r" end

local function render()
  local res = compute()
  local i, y = 0, 0
  for rank, cr in ipairs(res) do
    -- cabecera de la caja
    i = i + 1
    local h = line(i)
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 0, -y); h:SetPoint("RIGHT", content, "RIGHT", 0, 0); h:SetHeight(30)
    h.crate = cr.name; h.icon:Hide(); h.n:Show(); h.n:SetText(rank)
    h.a:ClearAllPoints(); h.a:SetPoint("LEFT", 32, 0); h.a:SetPoint("RIGHT", h.b, "LEFT", -8, 0)
    UI.SetFont(h.a, 13, true)
    local open = DB.open[cr.name]
    h.a:SetText(cr.name .. "  |cff8a8075" .. cr.favor .. " Favor|r" .. (cr.owned > 0 and ("  |cff66e673· tienes " .. cr.owned .. "|r") or ""))
    h.a:SetTextColor(1, 1, 1)
    local bc = cr.best and cr.best.cost
    h.b:SetText(cr.best and ((bc == 0 and "|cff66e673ya la puedes llenar|r") or ("con " .. cr.best.qty .. " " .. cr.best.name)) or "sin precios")
    h.c:SetText(bc == 0 and "|TInterface\\RaidFrame\\ReadyCheck-Ready:14:14|t" or money(bc, 12))
    h.stripe:SetShown(bc == 0)
    h.bg:SetColorTexture(1, 1, 1, 0.05)
    h.tip = function()
      GameTooltip:SetText("Waylaid Crate: " .. cr.name, 1, 1, 1)
      GameTooltip:AddLine(cr.favor .. " Merchant's Favor (según jugadores)", 0.8, 0.8, 0.8)
      if cr.perFavor then GameTooltip:AddLine("Cada punto de Favor te cuesta " .. UI.Money(cr.perFavor, 11), C.accent[1], C.accent[2], C.accent[3]) end
      GameTooltip:AddLine(open and "Clic: ocultar opciones" or "Clic: ver todas las opciones", 0.6, 0.6, 0.6)
    end
    h:Show()
    y = y + 32
    -- opciones: la más barata siempre; las demás al desplegar
    for _, o in ipairs(cr.opts) do
      if o.best or open then
        i = i + 1
        local r = line(i)
        r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", content, "RIGHT", 0, 0); r:SetHeight(24)
        r.crate = cr.name; r.n:Hide(); r.icon:Show(); r.icon:SetIcon(iicon(o.id)); r.stripe:Hide()
        r.a:ClearAllPoints(); r.a:SetPoint("LEFT", r.icon, "RIGHT", 8, 0); r.a:SetPoint("RIGHT", r.b, "LEFT", -8, 0)
        UI.SetFont(r.a, 12, o.best)
        r.a:SetText(o.qty .. " × " .. o.name .. (o.best and "  |cff66e673más barata|r" or ""))
        r.a:SetTextColor(o.best and 1 or 0.75, o.best and 1 or 0.72, o.best and 1 or 0.66)
        r.b:SetText(("tienes %d · faltan %s"):format(o.have, o.miss > 0 and ("|cffffffff" .. o.miss .. "|r") or "|cff66e6730|r"))
        r.c:SetText(o.miss == 0 and "|TInterface\\RaidFrame\\ReadyCheck-Ready:13:13|t" or money(o.cost))
        r.bg:SetColorTexture(1, 1, 1, 0)
        r.tip = function()
          pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. o.id)
          GameTooltip:AddLine(" ")
          GameTooltip:AddLine(o.unit and ("Subasta: " .. UI.Money(o.unit, 11) .. " cada uno") or "Sin precio de subasta: búscalo una vez con Auctionator.", 0.8, 0.8, 0.8, true)
        end
        r:Show()
        y = y + 25
      end
    end
    y = y + 6
  end
  for j = i + 1, #pool do pool[j]:Hide() end
  content:SetHeight(math.max(1, y)); scroll.Update()
  local ready, cheapest = 0, nil
  for _, cr in ipairs(res) do
    if cr.best and cr.best.cost == 0 then ready = ready + 1 end
    if cr.best and cr.best.cost > 0 and (not cheapest or cr.best.cost < cheapest.best.cost) then cheapest = cr end
  end
  win.sum:SetText(("Puedes llenar ya: |cff66e673%d|r de %d%s"):format(ready, #res,
    cheapest and ("   ·   la más barata de comprar: |cffffffff" .. cheapest.name .. "|r (" .. UI.Money(cheapest.best.cost, 11) .. ")") or ""))
  win.foot.text:SetText((RT:AHPrice(14047) and "Precios de subasta de Auctionator/TSM" or "|cffe0a070Sin precios: haz un escaneo con Auctionator|r") .. "  ·  incluye lo que tienes en mochila y banco")
end

local function build()
  win = UI.Window("RajneeCajasFrame", W, 560, {title = "Cajas Artisan", sub = "Waylaid Crates: qué opción sale más barata y cuál completar antes", icon = "Interface\\Icons\\INV_Crate_04", db = DB})
  local hd = CreateFrame("Frame", nil, win.body); hd:SetPoint("TOPLEFT"); hd:SetPoint("TOPRIGHT"); hd:SetHeight(30)
  UI.Solid(hd, "BACKGROUND", C.panel, 0.8):SetAllPoints()
  win.sum = UI.Text(hd, 11, false, C.dim); win.sum:SetPoint("LEFT", 12, 0)
  win.foot = UI.Footer(win, 24)
  scroll = UI.Scroll(win.body)
  scroll:SetPoint("TOPLEFT", 0, -34); scroll:SetPoint("BOTTOMRIGHT", 0, 24)
  content = scroll.child; content:SetWidth(W - 10)
  win.refresh = function() if win:IsShown() then pcall(render) end end
  win:SetScript("OnShow", win.refresh)
end

local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
-- para otros módulos: la caja que da el Favor más barato ahora mismo
local function cheapestFavor()
  local ok, res = pcall(compute)
  if not ok then return end
  local best
  for _, cr in ipairs(res) do
    if cr.best and cr.best.cost and cr.best.cost > 0 and (not best or cr.perFavor < best.perFavor) then best = cr end
  end
  local ready = {}
  for _, cr in ipairs(res) do if cr.best and cr.best.cost == 0 then ready[#ready + 1] = cr end end
  return best, ready
end
RT.Cajas = {toggle = toggle, cheapestFavor = cheapestFavor}

SLASH_RAJNEECAJAS1 = "/cajas"
SlashCmdList.RAJNEECAJAS = toggle

local ev = CreateFrame("Frame")
for _, e in ipairs({"BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "GET_ITEM_INFO_RECEIVED", "AUCTION_HOUSE_CLOSED"}) do pcall(ev.RegisterEvent, ev, e) end
local pend
ev:SetScript("OnEvent", function()
  if win and win:IsShown() and not pend then pend = true; C_Timer.After(0.4, function() pend = false; win.refresh() end) end
end)

RajneeToolsDB = RajneeToolsDB or {}
RajneeToolsDB.cajas = RajneeToolsDB.cajas or {}
DB = RajneeToolsDB.cajas
DB.open = DB.open or {}
end)
