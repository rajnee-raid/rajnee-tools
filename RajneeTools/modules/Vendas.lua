-- Rajnee Tools · Vendas: con First Aid abierto, a qué precio tiene que estar la tela
-- para que hacer cada venda y venderla al vendedor dé dinero, y cuánto ganas con el precio de Auctionator.
local RT = RajneeTools
RT:ModuleBody("vendas", function()
local UI, C = RT.UI, RT.C
local function GetItemInfo(x) local f = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo; if f then return f(x) end end

local W, ROW_H = 300, 40
local win, rows, refresh = nil, {}, nil

-- no depende de la ventana de Blizzard: otros addons (como el de tu captura) la sustituyen
local tradeOpen = false
-- ventana de profesiones nueva (ProfessionsFrame + C_TradeSkillUI), la que trae tu cliente
local function modernOpen()
  return ProfessionsFrame and ProfessionsFrame:IsShown() and C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs
end
local function modernName()
  if not (C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo) then return end
  local ok, p = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
  return ok and p and p.professionName
end
local function isFirstAid()
  if modernOpen() then local n = modernName(); return n == "First Aid" or n == "Primeros auxilios" end
  if not GetTradeSkillLine then return false end
  if not tradeOpen and not (TradeSkillFrame and TradeSkillFrame:IsShown()) then return false end
  local name = GetTradeSkillLine()
  return name == "First Aid" or name == "Primeros auxilios"
end
local function idOf(link) return link and tonumber(link:match("item:(%d+)")) end
local function sellOf(link)
  local _, _, _, _, _, _, _, _, _, _, sell = GetItemInfo(link)
  if sell == nil then local id = idOf(link); if id and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end end
  return sell
end
local function money(c, size)
  if c == nil then return "|cff9a8a7a?|r" end
  if c <= 0 then return "0" end
  return UI.Money(c, size or 10)
end

-- recetas de la ventana nueva
local function modernRecipes()
  local out = {}
  for _, rid in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
    local info = C_TradeSkillUI.GetRecipeInfo(rid)
    if info and info.learned then
      local ok, sch = pcall(C_TradeSkillUI.GetRecipeSchematic, rid, false)
      if ok and sch and sch.outputItemID then
        local reag = {}
        for _, slot in ipairs(sch.reagentSlotSchematics or {}) do
          local r = slot.reagents and slot.reagents[1]
          local basic = slot.reagentType == nil or slot.reagentType == 1 or (Enum and Enum.CraftingReagentType and slot.reagentType == Enum.CraftingReagentType.Basic)
          if r and r.itemID and basic and (slot.required ~= false) then
            local rlink = "item:" .. r.itemID
            reag[#reag + 1] = {name = (GetItemInfo(r.itemID)) or (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(r.itemID)), link = rlink, need = slot.quantityRequired or 1, id = r.itemID}
          end
        end
        local link = "item:" .. sch.outputItemID
        local made = ((sch.quantityMin or 1) + (sch.quantityMax or sch.quantityMin or 1)) / 2
        out[#out + 1] = {name = info.name, link = link, tex = info.icon, made = made, reag = reag, sell = sellOf(link)}
      end
    end
  end
  return out
end

-- recetas de la profesión abierta, con lo que cuesta y lo que da
local function recipes()
  if modernOpen() then return modernRecipes() end
  local out = {}
  for i = 1, (GetNumTradeSkills and GetNumTradeSkills() or 0) do
    local name, kind = GetTradeSkillInfo(i)
    if name and kind ~= "header" then
      local link = GetTradeSkillItemLink(i)
      local lo, hi = GetTradeSkillNumMade(i)
      local made = ((lo or 1) + (hi or lo or 1)) / 2
      local reag = {}
      for r = 1, (GetTradeSkillNumReagents(i) or 0) do
        local rname, rtex, need = GetTradeSkillReagentInfo(i, r)
        local rlink = GetTradeSkillReagentItemLink(i, r)
        reag[#reag + 1] = {name = rname, link = rlink, need = need or 1, id = idOf(rlink)}
      end
      local sell = link and sellOf(link)
      out[#out + 1] = {name = name, link = link, tex = GetTradeSkillIcon and GetTradeSkillIcon(i), made = made, reag = reag, sell = sell}
    end
  end
  return out
end

local function row(i)
  local r = rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, win.body); rows[i] = r
  r:SetHeight(ROW_H); r:SetPoint("TOPLEFT", 4, -4 - (i - 1) * (ROW_H + 2)); r:SetPoint("RIGHT", win.body, "RIGHT", -4, 0)
  r.bg = UI.Solid(r, "BACKGROUND", {1, 1, 1}, 0.03); r.bg:SetAllPoints()
  r.icon = UI.Icon(r, 26); r.icon:SetPoint("LEFT", 4, 0)
  r.l1 = UI.Text(r, 10, false); r.l1:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 6, 1); r.l1:SetPoint("RIGHT", -4, 0); r.l1:SetJustifyH("LEFT"); r.l1:SetWordWrap(false)
  r.l2 = UI.Text(r, 10, false); r.l2:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 6, -1); r.l2:SetPoint("RIGHT", -4, 0); r.l2:SetJustifyH("LEFT"); r.l2:SetWordWrap(false)
  r:SetScript("OnEnter", function(self)
    if not self.d then return end
    local d = self.d
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(d.name, 1, 1, 1)
    GameTooltip:AddDoubleLine(("Al vendedor (x%s)"):format(d.made % 1 == 0 and ("%d"):format(d.made) or ("%.1f"):format(d.made)), money(d.sellTotal, 11), 0.8, 0.8, 0.8)
    for _, x in ipairs(d.reag) do
      local p = RT:AHPrice(x.id, x.link)
      GameTooltip:AddDoubleLine(("%d × %s"):format(x.need, x.name or "?"), p and (money(p, 11) .. " c/u") or "sin precio en Auctionator", 0.8, 0.8, 0.8)
    end
    if d.cost then GameTooltip:AddDoubleLine("Ganas por venda (con Auctionator)", (d.sellTotal - d.cost >= 0 and "+" or "−") .. money(math.abs(d.sellTotal - d.cost), 11), 1, 0.82, 0.5) end
    GameTooltip:AddLine("Precio de compra de Auctionator; la venta al vendedor no paga comisión.", 0.55, 0.55, 0.55, true)
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return r
end

refresh = function()
  if not win or not win:IsShown() then return end
  local list = recipes()
  local n = 0
  for _, d in ipairs(list) do
    if d.sell and d.sell > 0 and #d.reag > 0 then
      n = n + 1
      local r = row(n)
      d.sellTotal = math.floor(d.sell * d.made)
      r.d = d
      r.icon:SetIcon(d.tex)
      -- precio límite: con un solo material, lo que puede costar cada unidad; con varios, el total
      local lim, what
      if #d.reag == 1 then
        lim = math.floor(d.sellTotal / d.reag[1].need)
        what = (d.reag[1].name or "?") .. " <"
      else
        lim = d.sellTotal; what = "Materiales <"
      end
      -- coste con Auctionator
      local cost, all = 0, true
      for _, x in ipairs(d.reag) do
        local p = RT:AHPrice(x.id, x.link)
        if p then cost = cost + p * x.need else all = false end
      end
      d.cost = all and cost or nil
      r.l1:SetText(("|cffe8d5b0%s|r  |cff9a8a7a· vende %s|r"):format(d.name, money(d.sellTotal, 10)))
      local tail
      if d.cost then
        local m = d.sellTotal - d.cost
        local unit = #d.reag == 1 and RT:AHPrice(d.reag[1].id, d.reag[1].link)
        tail = ("   |cff9a8a7aAH %s|r  %s"):format(money(unit or d.cost, 10),
          m >= 0 and ("|cff9fe08a+" .. money(m, 10) .. "|r") or ("|cffe06a5a−" .. money(-m, 10) .. "|r"))
      else
        tail = "   |cff9a8a7asin precio AH|r"
      end
      r.l2:SetText(("Gana si %s |cffffd27f%s|r%s"):format(what, money(lim, 10), tail))
      r:Show()
    end
  end
  for i = n + 1, #rows do rows[i]:Hide() end
  win.empty:SetShown(n == 0)
  win:SetHeight(math.max(90, 52 + n * (ROW_H + 2) + 30))
end

local function build()
  RajneeToolsDB.vendas = RajneeToolsDB.vendas or {}
  win = UI.Window("RajneeVendasFrame", W, 200, {title = "Vendas al vendedor", sub = "A qué precio de tela sale a cuenta", icon = "Interface\\Icons\\INV_Misc_Bandage_12", noPoint = true, db = RajneeToolsDB.vendas})
  win.empty = UI.Text(win.body, 11, false, C.dim); win.empty:SetPoint("TOPLEFT", 10, -10); win.empty:SetWidth(W - 20); win.empty:SetJustifyH("LEFT")
  win.empty:SetText("Cargando precios de venta…")
  local ft = UI.Footer(win, 22)
  ft.text:SetText("Ratón encima: desglose · |cff9fe08a+|r ganas  |cffe06a5a−|r pierdes, por venda")
  win:SetScript("OnShow", refresh)
end

local function place()
  if not win then build() end
  if modernOpen() then
    win.docked = true
    win:ClearAllPoints(); win:SetPoint("TOPLEFT", ProfessionsFrame, "TOPRIGHT", 4, 0)
  elseif TradeSkillFrame and TradeSkillFrame:IsShown() then
    win.docked = true
    win:ClearAllPoints(); win:SetPoint("TOPLEFT", TradeSkillFrame, "TOPRIGHT", -30, -12)
  else
    -- la ventana de profesión es de otro addon: la mía va suelta, la puedes arrastrar y recuerda dónde la dejas
    win.docked = false
    local pos = RajneeToolsDB.vendas and RajneeToolsDB.vendas.pos
    win:ClearAllPoints()
    if pos then win:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4]) else win:SetPoint("TOPLEFT", UIParent, "CENTER", 260, 260) end
  end
  win:Show(); refresh()
end

local function onTrade()
  if not isFirstAid() then if win then win:Hide() end return end
  place()
end

RT.Vendas = {refresh = function() if win then refresh() end end}
RT._vendasTest = function()
  if not win then build() end; win:Show(); refresh()
  local o = {}
  for _, r in ipairs(rows) do if r:IsShown() then o[#o + 1] = r.l1:GetText() .. " | " .. r.l2:GetText() end end
  return table.concat(o, "\n")
end

SLASH_RAJNEEVENDAS1 = "/vendas"
SlashCmdList.RAJNEEVENDAS = function()
  local shown = TradeSkillFrame and TradeSkillFrame:IsShown()
  local name = GetTradeSkillLine and GetTradeSkillLine()
  RT:Print(("vendas: TradeSkillFrame %s · «%s» · ProfessionsFrame %s · «%s» · recetas %d · First Aid %s"):format(
    shown and "abierta" or "cerrada", tostring(name), modernOpen() and "abierta" or "no", tostring(modernName()),
    #recipes(), isFirstAid() and "sí" or "no"))
  place()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({"TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE", "GET_ITEM_INFO_RECEIVED"}) do pcall(ev.RegisterEvent, ev, e) end
local pend
ev:SetScript("OnEvent", function(_, e)
  if e == "TRADE_SKILL_SHOW" then tradeOpen = true; C_Timer.After(0.25, function() pcall(onTrade) end) return end
  if e == "TRADE_SKILL_CLOSE" then tradeOpen = false; if win then win:Hide() end return end
  if e == "TRADE_SKILL_UPDATE" or e == "TRADE_SKILL_LIST_UPDATE" then
    -- cambiar de profesión con la ventana abierta
    if not pend then pend = true; C_Timer.After(0.3, function() pend = false; pcall(onTrade) end) end
    return
  end
  if win and win:IsShown() and not pend then pend = true; C_Timer.After(0.4, function() pend = false; refresh() end) end
end)
end)
