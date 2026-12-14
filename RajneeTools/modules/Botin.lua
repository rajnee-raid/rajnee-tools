-- Rajnee Tools · Botín: una línea en el tooltip que dice qué hacer con el objeto
-- (vender al vendedor, desencantar o subastar), según cuál da más oro.
local RT = RajneeTools
RT:ModuleBody("botin", function()
local UI = RT.UI

-- Materiales de encantamiento
local SD, SOD, VD, DD, ID = 10940, 11083, 11137, 11176, 16204                  -- polvos
local LME, GME, LAE, GAE, LMY, GMY, LNE, GNE, LEE, GEE =
  10938, 10939, 10998, 11082, 11134, 11135, 11174, 11175, 16202, 16203         -- esencias
local SGS, LGS, SGW, LGW, SRS, LRS, SBS, LBS, NEX =
  10978, 11084, 11138, 11139, 11177, 11178, 14343, 14344, 20725                -- fragmentos

-- Desencantar en Classic. Verdes: {nivel máx., polvo, cantidad media, esencia, cantidad media, fragmento, % polvo, % esencia, % fragmento}
-- (armadura; en armas se invierten polvo y esencia)
local GREEN = {
  {10, SD, 1.5, LME, 1.5, nil, 0.80, 0.20, 0},
  {15, SD, 2.0, GME, 1.5, nil, 0.75, 0.25, 0},
  {20, SD, 2.5, GME, 1.5, SGS, 0.75, 0.20, 0.05},
  {25, SD, 5.0, LAE, 1.5, SGS, 0.75, 0.15, 0.10},
  {30, SOD, 1.5, GAE, 1.5, LGS, 0.75, 0.20, 0.05},
  {35, SOD, 3.5, LMY, 1.5, SGW, 0.75, 0.20, 0.05},
  {40, VD, 1.5, GMY, 1.5, LGW, 0.75, 0.20, 0.05},
  {45, VD, 3.5, LNE, 1.5, SRS, 0.75, 0.20, 0.05},
  {50, DD, 1.5, GNE, 1.5, LRS, 0.75, 0.20, 0.05},
  {55, DD, 3.5, LEE, 1.5, SBS, 0.75, 0.20, 0.05},
  {60, ID, 1.5, GEE, 1.5, LBS, 0.75, 0.20, 0.05},
  {999, ID, 3.5, GEE, 2.5, LBS, 0.75, 0.20, 0.05},
}
local BLUE = {{25, SGS, 1}, {30, LGS, 1}, {35, SGW, 1}, {40, LGW, 1}, {45, SRS, 1}, {50, LRS, 1}, {55, SBS, 1}, {999, LBS, 0.995, NEX, 0.005}}
local EPIC = {{45, SRS, 3}, {50, LRS, 3}, {55, SBS, 3}, {999, NEX, 1.2}}

local function p(id) return RT:AHPrice(id) or 0 end

local function tableValue(q, ilvl, isWeapon)
  if q == 2 then
    for _, b in ipairs(GREEN) do
      if ilvl <= b[1] then
        local pd, pe = b[7], b[8]
        if isWeapon then pd, pe = pe, pd end
        return pd * b[3] * p(b[2]) + pe * b[5] * p(b[4]) + (b[6] and b[9] * p(b[6]) or 0)
      end
    end
  elseif q == 3 then
    for _, b in ipairs(BLUE) do if ilvl <= b[1] then return b[3] * p(b[2]) + (b[4] and b[5] * p(b[4]) or 0) end end
  elseif q == 4 then
    for _, b in ipairs(EPIC) do if ilvl <= b[1] then return b[3] * p(b[2]) end end
  end
end

local function deValue(id, link, q, ilvl, isWeapon)
  if TSM_API and TSM_API.GetCustomPriceValue then
    local ok, v = pcall(TSM_API.GetCustomPriceValue, "destroy", "i:" .. id)
    if ok and v and v > 0 then return v end
  end
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if A and A.GetDisenchantPriceByItemLink and link then
    local ok, v = pcall(A.GetDisenchantPriceByItemLink, "RajneeTools", link)
    if ok and v and v > 0 then return v end
  end
  local v = tableValue(q, ilvl, isWeapon)
  if v and v > 0 then return v end
end

local SKIP_LOC = {INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true, [""] = true}
local function bound(lines)
  for _, l in ipairs(lines or {}) do
    local t = l.leftText
    if t and (t == ITEM_SOULBOUND or t == ITEM_BIND_ON_PICKUP or t == ITEM_ACCOUNTBOUND or t == ITEM_BNETACCOUNTBOUND or t == "Soulbound" or t == "Binds when picked up") then return true end
  end
end

local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local GIII = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

-- qué conviene hacer con una pieza: {k = "vend"|"de"|"ah", v = cobre}, ordenado de mejor a peor
local function verdict(id, link, lines)
  local name, _, q, ilvl, _, _, _, _, equipLoc, _, sell, classID = GII(link or id)
  if not name then return end
  if not classID and GIII then classID = select(6, GIII(id)) end
  local opts = {}
  opts[#opts + 1] = {k = "vend", v = sell or 0}
  if RT:Skill("Enchanting", "Encantamiento") then
    local de = deValue(id, link, q, ilvl or 0, classID == 2)
    if de then opts[#opts + 1] = {k = "de", v = de} end
  end
  if not bound(lines) then
    local ah = RT:AHPrice(id, link)
    if ah then opts[#opts + 1] = {k = "ah", v = ah * 0.95} end -- la subasta se queda un 5 %
  end
  table.sort(opts, function(a, b) return a.v > b.v end)
  return opts[1], opts
end

local function judge(tt, id, link, lines)
  if not id or not RT:Enabled("botin") then return end
  local name, _, q, ilvl, _, _, _, _, equipLoc, _, sell, classID = GII(link or id)
  if not name then return end
  if not classID and GIII then classID = select(6, GIII(id)) end
  if RT.Armory and RT.Armory.isJunk and RT.Armory.isJunk(id) then tt:AddLine("» Marcada como basura en Armory", 1, 0.42, 0.37); tt:Show() end
  if (classID ~= 2 and classID ~= 4) or SKIP_LOC[equipLoc or ""] then return end
  if not q or q < 2 or q > 4 then return end
  if IsEquippedItem and IsEquippedItem(id) then return end
  if RT.Tier and RT.Tier.isTier and RT.Tier.isTier(id) then
    tt:AddLine("» Guárdala: pieza de tier", 0.7, 0.45, 1); tt:Show(); return
  end
  local best = verdict(id, link, lines)
  if not best or best.v <= 0 then return end
  local label, r, g, b
  if best.k == "de" then label, r, g, b = "» Desencantar", 1, 0.82, 0
  elseif best.k == "ah" then label, r, g, b = "» Subastar", 0.35, 0.75, 1
  else label, r, g, b = "» Vender al vendedor", 1, 1, 1 end
  tt:AddDoubleLine(label, UI.Money(best.v, 11), r, g, b, 1, 1, 1)
  tt:Show()
end

local function hook()
  local function ok(tt) return tt == GameTooltip or tt == ItemRefTooltip end
  if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if not ok(tt) or not data then return end
      local _, link = tt:GetItem()
      local ok, err = pcall(judge, tt, data.id, link, data.lines); if not ok and RT.debug then print(err) end
    end)
  else
    local f = function(tt)
      local _, link = tt:GetItem()
      local id = link and tonumber(link:match("item:(%d+)"))
      pcall(judge, tt, id, link, nil)
    end
    GameTooltip:HookScript("OnTooltipSetItem", f)
    ItemRefTooltip:HookScript("OnTooltipSetItem", f)
  end
end

RT.Botin = {verdict = function(link)
  local id = link and tonumber(link:match("item:(%d+)"))
  if not id then return end
  local lines
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then local ok, d = pcall(C_TooltipInfo.GetHyperlink, link); lines = ok and d and d.lines end
  return verdict(id, link, lines)
end}

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function() pcall(hook) end)
end)
