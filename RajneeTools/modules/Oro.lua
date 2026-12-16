-- Rajnee Tools · Oro: cuánto oro tendrías al cobrar lo vendido en la AH, y si además se vendiera todo lo puesto.
-- Barra encima de la casa de subastas y del buzón. Se apunta:
--  · correo: el dinero que hay en el buzón sin recoger (cada vez que lo abres)
--  · subasta: lo vendido que aún no ha llegado al correo y lo que sigue a la venta (cada vez que abres la AH)
local RT = RajneeTools
RT:ModuleBody("oro", function()
local UI, C = RT.UI, RT.C
local CDB

local CUT = 0.95 -- la AH se queda el 5 %
local DELIVERY = 3600 -- lo vendido llega al correo en una hora

-------------------------------------------------------------------------------
-- Cuentas
-------------------------------------------------------------------------------
local function pendingSold()
  -- lo vendido que, por tiempo, aún no estaba en el correo la última vez que lo miraste
  local sum = 0
  for _, s in ipairs(CDB.sold or {}) do
    if not (CDB.mailAt and CDB.mailAt > (s.at or 0) + DELIVERY) then sum = sum + (s.amt or 0) end
  end
  return sum
end
local function totals()
  local bag = GetMoney()
  local mail = CDB.mail or 0
  local sold = pendingSold()
  local active = CDB.active or 0
  return bag, mail, sold, active, bag + mail + sold, bag + mail + sold + active
end
local function ago(t)
  if not t then return "nunca" end
  local m = math.floor((time() - t) / 60)
  if m < 1 then return "ahora" elseif m < 60 then return ("hace %d min"):format(m)
  elseif m < 60 * 48 then return ("hace %d h"):format(math.floor(m / 60)) else return ("hace %d días"):format(math.floor(m / 1440)) end
end

-------------------------------------------------------------------------------
-- Lecturas
-------------------------------------------------------------------------------
local function readMail()
  if not GetInboxNumItems then return end
  local n = GetInboxNumItems() or 0
  local sum = 0
  for i = 1, n do
    local _, _, _, _, money, cod = GetInboxHeaderInfo(i)
    if money and money > 0 and not (cod and cod > 0) then sum = sum + money end
  end
  CDB.mail, CDB.mailAt = sum, time()
end

local function readOwnedLegacy()
  if not GetNumAuctionItems then return end
  local n = GetNumAuctionItems("owner") or 0
  local sold, active = {}, 0
  for i = 1, n do
    local _, _, count, _, _, _, _, minBid, _, buyout, bid, _, _, _, _, saleStatus = GetAuctionItemInfo("owner", i)
    if saleStatus == 1 then
      sold[#sold + 1] = {amt = math.floor(((bid and bid > 0) and bid or buyout or 0) * CUT), at = time()}
    else
      local v = (buyout and buyout > 0) and buyout or (bid and bid > 0 and bid) or minBid or 0
      active = active + math.floor(v * CUT)
    end
  end
  CDB.sold, CDB.active, CDB.ahAt = sold, active, time()
end

local function readOwnedModern()
  if not (C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions) then return end
  local list = C_AuctionHouse.GetOwnedAuctions() or {}
  local sold, active = {}, 0
  for _, a in ipairs(list) do
    local q = a.quantity or 1
    if a.status == 1 then
      -- vendida: el importe ya es el total que te llega (el «Incoming Amount» de la AH), sin multiplicar ni descontar
      local v = a.buyoutAmount or a.bidAmount or 0
      sold[#sold + 1] = {amt = math.floor(v), at = time()}
    else
      local v = a.buyoutAmount or a.bidAmount or 0
      active = active + math.floor(v * q * CUT)
    end
  end
  CDB.sold, CDB.active, CDB.ahAt = sold, active, time()
end

-------------------------------------------------------------------------------
-- Barra
-------------------------------------------------------------------------------
local bars = {}
local function paint(b)
  local bag, mail, sold, active, cobrar, todo = totals()
  b.t1:SetText("|cff9a8a7aTienes|r " .. UI.Money(bag, 12))
  b.t2:SetText("|cff9a8a7aAl cobrar lo vendido|r " .. UI.Money(cobrar, 12))
  b.t3:SetText("|cff9a8a7aSi se vende todo|r " .. UI.Money(todo, 12))
end
local function refresh() for _, b in pairs(bars) do if b:IsShown() then paint(b) end end end

local function tip(self)
  local bag, mail, sold, active, cobrar, todo = totals()
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:SetText("Tu oro", 1, 1, 1)
  GameTooltip:AddDoubleLine("En la mochila", UI.Money(bag, 11), 0.8, 0.8, 0.8, 1, 1, 1)
  GameTooltip:AddDoubleLine("En el correo sin recoger (" .. ago(CDB.mailAt) .. ")", UI.Money(mail, 11), 0.8, 0.8, 0.8, 1, 1, 1)
  GameTooltip:AddDoubleLine("Vendido, aún no en el correo", UI.Money(sold, 11), 0.8, 0.8, 0.8, 1, 1, 1)
  GameTooltip:AddDoubleLine("= Al cobrar lo vendido", UI.Money(cobrar, 11), 1, 0.82, 0.5, 1, 1, 1)
  GameTooltip:AddDoubleLine("A la venta (" .. ago(CDB.ahAt) .. ")", UI.Money(active, 11), 0.8, 0.8, 0.8, 1, 1, 1)
  GameTooltip:AddDoubleLine("= Si se vende todo", UI.Money(todo, 11), 1, 0.82, 0.5, 1, 1, 1)
  GameTooltip:AddLine("Ya descontado el 5 % de la casa de subastas. El correo se apunta al abrir el buzón; la subasta, al abrirla.", 0.55, 0.55, 0.55, true)
  GameTooltip:Show()
end

local function makeBar(parent, key)
  local b = bars[key]
  if not b then
    b = CreateFrame("Frame", nil, parent)
    b:SetHeight(24)
    UI.Solid(b, "BACKGROUND", C.bg, 0.96):SetAllPoints(); UI.Border(b, C.line)
    b.t1 = UI.Text(b, 12, false); b.t1:SetPoint("LEFT", 10, 0)
    b.t2 = UI.Text(b, 12, false); b.t2:SetPoint("LEFT", b.t1, "RIGHT", 18, 0)
    b.t3 = UI.Text(b, 12, false); b.t3:SetPoint("LEFT", b.t2, "RIGHT", 18, 0)
    b:EnableMouse(true)
    b:SetScript("OnEnter", tip); b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bars[key] = b
  end
  b:SetParent(parent); b:SetFrameLevel((parent:GetFrameLevel() or 1) + 6)
  b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", 0, 2)
  b:SetWidth(math.max(470, (b.t1:GetStringWidth() or 0) + (b.t2:GetStringWidth() or 0) + (b.t3:GetStringWidth() or 0) + 60))
  b:Show(); paint(b)
  b:SetWidth((b.t1:GetStringWidth() or 120) + (b.t2:GetStringWidth() or 160) + (b.t3:GetStringWidth() or 160) + 60)
  return b
end

local function ahFrame()
  if AuctionHouseFrame and AuctionHouseFrame:IsShown() then return AuctionHouseFrame end
  if AuctionFrame and AuctionFrame:IsShown() then return AuctionFrame end
end
local function onAH()
  local ah = ahFrame(); if not ah then return end
  makeBar(ah, "ah")
  -- pedir mis subastas (lo que lea Auctionator también nos llega)
  if C_AuctionHouse and C_AuctionHouse.QueryOwnedAuctions then pcall(C_AuctionHouse.QueryOwnedAuctions, {})
  elseif GetOwnerAuctionItems then pcall(GetOwnerAuctionItems, 0) end
end

RT.Oro = {totals = totals}
RT._oroTest = function() CDB.mail = 50000; CDB.mailAt = time(); CDB.sold = {{amt = 20000, at = time()}}; CDB.active = 100000
  local p = CreateFrame("Frame", nil, UIParent); local b = makeBar(p, "test"); return b.t2:GetText(), b.t3:GetText() end

local ev = CreateFrame("Frame")
for _, e in ipairs({"AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_OWNED_LIST_UPDATE", "OWNED_AUCTIONS_UPDATED",
  "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "PLAYER_MONEY"}) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, e)
  if e == "AUCTION_HOUSE_SHOW" then C_Timer.After(0.6, function() pcall(onAH) end) return end
  if e == "AUCTION_HOUSE_CLOSED" then if bars.ah then bars.ah:Hide() end return end
  if e == "AUCTION_OWNED_LIST_UPDATE" then pcall(readOwnedLegacy); refresh() return end
  if e == "OWNED_AUCTIONS_UPDATED" then pcall(readOwnedModern); refresh() return end
  if e == "MAIL_SHOW" then C_Timer.After(0.5, function() pcall(readMail); if MailFrame then makeBar(MailFrame, "mail") end end) return end
  if e == "MAIL_INBOX_UPDATE" then if MailFrame and MailFrame:IsShown() then pcall(readMail) end; refresh() return end
  if e == "MAIL_CLOSED" then if bars.mail then bars.mail:Hide() end return end
  refresh()
end)

SLASH_RAJNEEORO1 = "/oro"
local function debug()
  RT:Print(("correo: %s en %d cartas (%s)"):format(UI.Money(CDB.mail or 0, 11), GetInboxNumItems and GetInboxNumItems() or -1, ago(CDB.mailAt)))
  if GetInboxNumItems and (GetInboxNumItems() or 0) > 0 then
    for i = 1, GetInboxNumItems() do
      local _, _, sender, subject, money, cod = GetInboxHeaderInfo(i)
      if (money or 0) > 0 then print(("  carta %d: %s · %s · dinero %s · COD %s"):format(i, tostring(sender), tostring(subject), UI.Money(money, 10), tostring(cod))) end
    end
  end
  if C_AuctionHouse and C_AuctionHouse.GetOwnedAuctions then
    local list = C_AuctionHouse.GetOwnedAuctions() or {}
    RT:Print(("subastas propias (API nueva): %d"):format(#list))
    for i, a in ipairs(list) do
      if i > 40 then break end
      print(("  %d: %s · estado %s · cantidad %s · compra %s · puja %s"):format(i, tostring(a.itemLink or (a.itemKey and a.itemKey.itemID)), tostring(a.status), tostring(a.quantity),
        a.buyoutAmount and UI.Money(a.buyoutAmount, 10) or "nil", a.bidAmount and UI.Money(a.bidAmount, 10) or "nil"))
    end
  end
  RT:Print(("vendido apuntado: %d entradas · a la venta %s (%s)"):format(#(CDB.sold or {}), UI.Money(CDB.active or 0, 11), ago(CDB.ahAt)))
end
SlashCmdList.RAJNEEORO = function(msg)
  if msg == "debug" then debug() return end
  if msg == "reset" then wipe(CDB); RT:Print("datos de oro borrados: abre el buzón y la AH para volver a apuntarlos.") return end
  local bag, mail, sold, active, cobrar, todo = totals()
  RT:Print(("tienes %s · al cobrar lo vendido %s · si se vende todo %s"):format(UI.Money(bag, 12), UI.Money(cobrar, 12), UI.Money(todo, 12)))
  RT:Print(("correo %s (%s) · vendido sin llegar %s · a la venta %s (%s)"):format(UI.Money(mail, 11), ago(CDB.mailAt), UI.Money(sold, 11), UI.Money(active, 11), ago(CDB.ahAt)))
end

RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.oro = RajneeCharDB.oro or {}
CDB = RajneeCharDB.oro
end)
