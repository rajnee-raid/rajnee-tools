-- Rajnee Tools · Tier: ventana con las piezas de conjunto de mazmorra (T0 y T0.5) que ya tienes
local RT = RajneeTools
RT:ModuleBody("tier", function()
local UI, C = RT.UI, RT.C
local DB

-- {hueco, id T0, id T0.5, de dónde sale la T0}
local SETS = {
  MAGE = {t0 = "Magister's Regalia", t05 = "Sorcerer's Regalia", pieces = {
    {"Cabeza", 16686, 22065, "Darkmaster Gandling · Scholomance", dun = "Scholomance", boss = "Darkmaster Gandling"},
    {"Hombros", 16689, 22068, "Gyth · Upper Blackrock Spire", dun = "Upper Blackrock Spire", boss = "Gyth"},
    {"Pecho", 16688, 22069, "General Drakkisath · Upper Blackrock Spire", dun = "Upper Blackrock Spire", boss = "General Drakkisath"},
    {"Muñecas", 16683, 22063},
    {"Manos", 16684, 22066},
    {"Cintura", 16685, 22062},
    {"Piernas", 16687, 22067, "Baron Rivendare · Stratholme (no-muertos)", dun = "Stratholme (no-muertos)", boss = "Baron Rivendare"},
    {"Pies", 16682, 22064, "Hearthsinger Forresten · Stratholme (vivos)", dun = "Stratholme (vivos)", boss = "Hearthsinger Forresten"},
  }},
  DRUID = {t0 = "Wildheart Raiment", t05 = "Feralheart Raiment", pieces = {
    {"Cabeza", 16720, 22109}, {"Hombros", 16718, 22112}, {"Pecho", 16706, 22113}, {"Muñecas", 16714, 22108},
    {"Manos", 16717, 22110}, {"Cintura", 16716, 22106}, {"Piernas", 16719, 22111}, {"Pies", 16715, 22107},
  }},
}
local GREEN, BLUE, PURPLE = {0.40, 0.90, 0.45}, UI.Q[3], UI.Q[4]

local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function icon(id)
  if C_Item and C_Item.GetItemIconByID then local ok, v = pcall(C_Item.GetItemIconByID, id); if ok and v then return v end end
  return GetItemIcon and GetItemIcon(id)
end
local function equipped(id)
  if IsEquippedItem and IsEquippedItem(id) then return true end
  for s = 1, 19 do if GetInventoryItemID and GetInventoryItemID("player", s) == id then return true end end
end
-- dónde está: "puesto", "mochila", "banco" o nil
local function where(id)
  if equipped(id) then return "puesto" end
  local bags = UI.Count(id)
  if bags > 0 then return "mochila" end
  if DB.bank[id] then return "banco" end
end

-- el banco solo se conoce con la ventana del banco abierta: lo apunto al abrirlo
local function scanBank()
  local set = SETS[select(2, UnitClass("player"))]; if not set then return end
  for _, pc in ipairs(set.pieces) do
    for _, id in ipairs({pc[2], pc[3]}) do
      local bags, all = UI.Count(id)
      DB.bank[id] = (all - bags) > 0 or nil
    end
  end
  DB.bankSeen = date and date("%d/%m %H:%M") or "sí"
end

local win, rows = nil, {}
local LABEL = {puesto = "Puesta", mochila = "Mochila", banco = "Banco"}

local function refresh()
  if not win or not win:IsShown() then return end
  local set = SETS[select(2, UnitClass("player"))]
  if not set then win.sub:SetText("Este personaje aún no tiene conjunto configurado"); return end
  local n0, n5 = 0, 0
  for i, pc in ipairs(set.pieces) do
    local r = rows[i]
    local w5, w0 = where(pc[3]), where(pc[2])
    local id, w, isT5
    if w5 then id, w, isT5 = pc[3], w5, true; n5 = n5 + 1
    elseif w0 then id, w = pc[2], w0 end
    if w0 then n0 = n0 + 1 end
    r.id = id or pc[2]
    r.piece = pc
    r.slot:SetText(pc[1])
    r.icon:SetIcon(icon(r.id)); r.icon:SetDesaturated(not w)
    local nm = GII(r.id) or (((isT5 and set.t05 or set.t0):match("^(%S+)")) .. " · " .. pc[1])
    r.name:SetText(nm)
    local qc = w and (isT5 and PURPLE or BLUE) or {0.45, 0.42, 0.38}
    r.name:SetTextColor(qc[1], qc[2], qc[3])
    if w then
      r.where:SetText(LABEL[w] .. (isT5 and "  · T0.5" or ""))
      r.where:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
      r.stripe:Show(); r.bg:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 0.06)
      r.src:SetText(w0 and isT5 and "también tienes la T0" or "")
    else
      r.where:SetText("Falta"); r.where:SetTextColor(0.55, 0.5, 0.45)
      r.stripe:Hide(); r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.02 or 0)
      r.src:SetText(pc[4] or "")
    end
  end
  win.count:SetText(("|cff4089ff%s|r  %d/8     |cffb35aff%s|r  %d/8"):format(set.t0, n0, set.t05, n5))
  win.foot.text:SetText(DB.bankSeen and ("Banco revisado el " .. DB.bankSeen) or "|cffe0a070Abre el banco una vez para contar lo que tienes guardado|r")
end

local function build()
  win = UI.Window("RajneeTierFrame", 380, 38 + 30 + 8 * 38 + 26, {title = "Conjunto de tier", sub = "Piezas de conjunto de mazmorra que ya tienes", icon = "Interface\\Icons\\INV_Chest_Cloth_47", db = DB})
  local hd = CreateFrame("Frame", nil, win.body); hd:SetPoint("TOPLEFT"); hd:SetPoint("TOPRIGHT"); hd:SetHeight(30)
  win.count = UI.Text(hd, 12, true); win.count:SetPoint("LEFT", 12, 0)
  local ln = UI.Solid(hd, "ARTWORK", C.line, 1); ln:SetHeight(1); ln:SetPoint("BOTTOMLEFT", 8, 0); ln:SetPoint("BOTTOMRIGHT", -8, 0)
  win.foot = UI.Footer(win, 26)
  for i = 1, 8 do
    local r = CreateFrame("Button", nil, win.body)
    r:SetHeight(37); r:SetPoint("TOPLEFT", 0, -30 - (i - 1) * 38); r:SetPoint("RIGHT", win.body, "RIGHT", 0, 0)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
    local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.05)
    r.stripe = UI.Solid(r, "ARTWORK", GREEN, 1); r.stripe:SetPoint("TOPLEFT"); r.stripe:SetPoint("BOTTOMLEFT"); r.stripe:SetWidth(3)
    r.icon = UI.Icon(r, 30); r.icon:SetPoint("LEFT", 10, 0)
    r.name = UI.Text(r, 13, true); r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 9, -1); r.name:SetPoint("RIGHT", r, "RIGHT", -96, 0); r.name:SetWordWrap(false)
    r.slot = UI.Text(r, 10, false, C.dim); r.slot:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 9, 1)
    r.src = UI.Text(r, 10, false, C.dim); r.src:SetPoint("LEFT", r.slot, "RIGHT", 6, 0); r.src:SetPoint("RIGHT", r, "RIGHT", -96, 0); r.src:SetWordWrap(false)
    r.where = UI.Text(r, 12, true); r.where:SetPoint("RIGHT", -12, 0); r.where:SetJustifyH("RIGHT")
    r:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. self.id)
      if self.piece and self.piece[4] then GameTooltip:AddLine(" "); GameTooltip:AddLine("La T0 cae de: " .. self.piece[4], 0.86, 0.6, 0.42, true) end
      GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
      if IsModifiedClick and IsModifiedClick("CHATLINK") then local _, link = GII(self.id); if link then ChatEdit_InsertLink(link) end end
    end)
    rows[i] = r
  end
  win:SetScript("OnShow", refresh)
end

local function undock()
  if win and win.docked then
    win.docked = false
    win:ClearAllPoints()
    if DB.pos then win:SetPoint(DB.pos[1], UIParent, DB.pos[2], DB.pos[3], DB.pos[4]) else win:SetPoint("CENTER") end
  end
end
local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else undock(); win:Show() end
end
-- abrir pegada a otro marco (el panel de mazmorras) o con un punto dado
local function dock(anchor, point, rel, x, y)
  if not win then build() end
  win.docked = true
  win:ClearAllPoints()
  win:SetPoint(point or "TOPLEFT", anchor, rel or "TOPRIGHT", x or 6, y or 0)
  win:Show()
end
local function isTier(id)
  for _, set in pairs(SETS) do for _, pc in ipairs(set.pieces) do if pc[2] == id or pc[3] == id then return true end end end
end
-- piezas que te faltan (ni T0 ni T0.5) y de las que sé dónde caen
local function missing()
  local set = SETS[select(2, UnitClass("player"))]
  local out = {}
  if not set or not DB then return out end
  for _, pc in ipairs(set.pieces) do
    if pc.dun and not where(pc[2]) and not where(pc[3]) then
      out[#out + 1] = {slot = pc[1], id = pc[2], dun = pc.dun, boss = pc.boss, set = set.t0}
    end
  end
  return out
end
RT.Tier = {toggle = toggle, dock = dock, isTier = isTier, missing = missing,
  hideDocked = function() if win and win.docked then win:Hide() end end,
  shown = function() return win and win:IsShown() and win.docked end,
  frame = function() return win end}

SLASH_RAJNEETIER1 = "/tier"
SlashCmdList.RAJNEETIER = toggle

local ev = CreateFrame("Frame")
for _, e in ipairs({"PLAYER_LOGIN", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED"}) do pcall(ev.RegisterEvent, ev, e) end
local bankOpen, pend
ev:SetScript("OnEvent", function(_, e)
  if e == "PLAYER_LOGIN" then
    -- si no está el botón de Mazmorras (otros personajes / compañeros), pongo uno propio en el personaje
    C_Timer.After(1, function()
      if _G.RajneeMazButton or not CharacterFrame or not _G.CharacterTrinket1Slot then return end
      local b = CreateFrame("Button", "RajneeTierButton", PaperDollFrame or CharacterFrame)
      b:SetSize(26, 26); b:SetFrameStrata("HIGH"); b:SetFrameLevel((CharacterFrame:GetFrameLevel() or 1) + 100)
      UI.Solid(b, "BACKGROUND", {0, 0, 0}, 1):SetAllPoints()
      local t = b:CreateTexture(nil, "ARTWORK"); t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1); t:SetTexture(RT.media .. "icon")
      UI.Border(b, C.line, 1, "OVERLAY")
      b:SetPoint("TOPRIGHT", _G.CharacterTrinket1Slot, "BOTTOMRIGHT", 0, -10)
      b:SetScript("OnClick", function()
        if win and win:IsShown() then win:Hide() else dock(CharacterFrame) end
      end)
      b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText("Rajnee Tools · Tier", 1, 1, 1); GameTooltip:Show() end)
      b:SetScript("OnLeave", function() GameTooltip:Hide() end)
      CharacterFrame:HookScript("OnHide", function() if win and win.docked then win:Hide() end end)
    end)
    local set = SETS[select(2, UnitClass("player"))]
    if set and C_Item and C_Item.RequestLoadItemDataByID then
      for _, pc in ipairs(set.pieces) do pcall(C_Item.RequestLoadItemDataByID, pc[2]); pcall(C_Item.RequestLoadItemDataByID, pc[3]) end
    end
    return
  end
  if e == "BANKFRAME_OPENED" then bankOpen = true; C_Timer.After(0.5, scanBank)
  elseif e == "PLAYERBANKSLOTS_CHANGED" or (e == "BAG_UPDATE_DELAYED" and bankOpen and BankFrame and BankFrame:IsShown()) then C_Timer.After(0.3, scanBank) end
  if win and win:IsShown() and not pend then pend = true; C_Timer.After(0.3, function() pend = false; refresh() end) end
end)

RajneeTierDB = RajneeTierDB or {}
DB = RajneeTierDB
DB.bank = DB.bank or {}
end)
