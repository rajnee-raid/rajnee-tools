-- Rajnee Tools · Mazmorras: panel pequeño junto al personaje con las mazmorras por prioridad
local RT = RajneeTools
RT:ModuleBody("mazmorras", function()
local UI, C = RT.UI, RT.C
-- generado desde la lista budget de la web del Grimorio
local ITEMS = {
  {slot = "Pecho", name = "Robes of Dark Summons", id = nil, icon = "Interface\\Icons\\INV_Chest_Cloth_17", dun = "Blackmaw Hold", boss = "Impaan the Imprisoner", d = 26.6, est = false, role = "main", note = "", tip = {"Binds when picked up", "Chest|Cloth", "84 Armor", "+14 Stamina", "~Equip: Improves your chance to hit by 1.8%.", "~Equip: Increases damage and healing done by magical spells and effects by up to 21.", "!54"}},
  {slot = "Arma", name = "Staff of Sorrow", id = nil, icon = "Interface\\Icons\\INV_Staff_13", dun = "Blackmaw Hold", boss = "Mopes", d = 18.1, est = false, role = "main", note = "", tip = {"Binds when picked up", "Two-Hand|Staff", "+15 Intellect", "+21 Spirit", "~Equip: Improves your chance to hit by 1.5%.", "~Equip: Increases damage and healing done by magical spells and effects by up to 66.", "!52"}},
  {slot = "Piernas", name = "Magister's Leggings", id = 16687, icon = nil, dun = "Stratholme (no-muertos)", boss = "Baron Rivendare", d = 18.1, est = false, role = "main", note = "", tip = {"Binds when picked up", "Legs|Cloth", "76 Armor", "+12 Stamina", "+15 Intellect", "+21 Spirit", "~Equip: Improves your chance to hit by 0.9%.", "~Equip: Increases damage and healing done by magical spells and effects by up to 7.", "Magister's Regalia (Tier 0)", "!56"}},
  {slot = "Abalorio", name = "Royal Seal of Eldre'Thalas", id = 18468, icon = nil, dun = "Dire Maul", boss = "libro: cualquier jefe (raro)", d = 8.6, est = false, role = "main", note = "El libro (The Arcanist's Cookbook) cae raro de cualquier jefe de Dire Maul o de los Dusty Tomes; se entrega en la biblioteca.", tip = {"Binds when picked up", "Trinket", "+15 Nature Resistance", "~Equip: Restores 4 mana per 5 sec.", "~Equip: Increases damage done by Arcane spells and effects by up to 21.", "Classes: Mage", "!54", "\"Blessed by the Shen'dralar Ancients.\""}},
  {slot = "Pies", name = "Kayser's Boots of Precision", id = 22231, icon = nil, dun = "Lower Blackrock Spire", boss = "War Master Voone", d = 12.6, est = false, role = "main", note = "", tip = {"Binds when picked up", "Feet|Cloth", "60 Armor", "+11 Stamina", "+18 Intellect", "~Equip: Improves your chance to hit by 1.0%.", "~Equip: Increases damage and healing done by magical spells and effects by up to 4.", "!56"}},
  {slot = "Cuello", name = "Nacreous Shell Necklace", id = 22403, icon = nil, dun = "Stratholme (vivos)", boss = "Cannon Master Willey", d = 10.6, est = false, role = "main", note = "", tip = {"Binds when picked up", "Neck", "+7 Stamina", "+8 Intellect", "~Equip: Improves your chance to hit by 1.0%.", "~Equip: Increases damage and healing done by magical spells and effects by up to 9.", "!56"}},
  {slot = "Varita", name = "Bonecreeper Stylus", id = 13938, icon = nil, dun = "Scholomance", boss = "Darkmaster Gandling", d = 5.4, est = false, role = "main", note = "", tip = {"Binds when picked up", "Ranged|Wand", "+5 Intellect", "~Equip: Increases damage and healing done by magical spells and effects by up to 11.", "!57"}},
  {slot = "Abalorio", name = "Smolderweb's Eye", id = 13213, icon = nil, dun = "Lower Blackrock Spire", boss = "Mother Smolderweb", d = 14.8, est = false, role = "main", note = "", tip = {"Binds when picked up", "Trinket", "+5 Nature Resistance", "~Equip: Improves your chance to hit by 1.0%.", "~Use: Removes 1 Disarm effect from a target ally. (8 Min Cooldown)", "!55"}},
  {slot = "Hombros", name = "Soulstealer Mantle", id = 13374, icon = nil, dun = "Stratholme (no-muertos)", boss = "Ramstein the Gorger", d = 0.6, est = false, role = "main", note = "", tip = {"Binds when picked up", "Shoulder|Cloth", "64 Armor", "+22 Intellect", "~Equip: Improves your chance to hit by 1.0%.", "!55"}},
  {slot = "Cintura", name = "Clutch of Andros", id = 13956, icon = nil, dun = "Scholomance", boss = "Kirtonos the Herald", d = 4.4, est = false, role = "main", note = "El addon marca −10.1 porque al cambiarlo pierdes el bonus de set de tu cinturón actual. Lo recuperas con los Magister's Leggings, así que en realidad vale unos +4.4.", tip = {"Binds when picked up", "Waist|Cloth", "49 Armor", "+10 Stamina", "+19 Intellect", "~Equip: Improves your chance to hit by 1.0%.", "!56"}},
  {slot = "Cabeza", name = "Spellweaver's Turban", id = 22267, icon = nil, dun = "Upper Blackrock Spire", boss = "General Drakkisath", d = 13.5, est = true, role = "later", note = "", tip = {"Binds when picked up", "Head|Cloth", "73 Armor", "+13 Spirit", "~Equip: Improves your chance to hit by 1.0%.", "~Equip: Increases damage and healing done by magical spells and effects by up to 33.", "!60"}},
  {slot = "Abalorio", name = "Draconic Infused Emblem", id = 22268, icon = nil, dun = "Upper Blackrock Spire", boss = "General Drakkisath", d = 1.9, est = false, role = "main", note = "Cae del mismo jefe que el Spellweaver's Turban: dos objetivos en una pasada de Upper Blackrock Spire.", tip = {"Binds when picked up", "Trinket", "+15 Fire Resistance", "~Equip: Chance on harmful spellcast to increase your spell damage and healing by up to 35 for 10 sec. The damage increase is doubled against Dragonkin.", "!58"}},
}
local LEVELS = {["Blackrock Depths"] = "52–60", ["Lower Blackrock Spire"] = "55–60", ["Upper Blackrock Spire"] = "58–60", ["Scholomance"] = "58–60", ["Stratholme (vivos)"] = "58–60", ["Stratholme (no-muertos)"] = "58–60", ["Dire Maul East"] = "55–58", ["Dire Maul West"] = "57–60", ["Dire Maul North"] = "57–60", ["Dire Maul"] = "55–60", ["Sunken Temple"] = "50–56", ["Uldaman"] = "42–48", ["Zul'Farrak"] = "44–50", ["Maraudon"] = "46–52", ["Alcaz Prison"] = "48–53", ["Blackmaw Hold"] = "55–60", ["The Shaper's Terrace"] = "55–60"}

local DB
local SHORT = {["Stratholme (no-muertos)"] = "Stratholme · no-muertos", ["Stratholme (vivos)"] = "Stratholme · vivos",
  ["Lower Blackrock Spire"] = "Lower Blackrock Spire", ["Upper Blackrock Spire"] = "Upper Blackrock Spire"}
local GREEN = {0.40, 0.90, 0.45}
local BLUE = UI.Q[3]
local TIERC = {0.70, 0.50, 1.0}
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local W = 300

-------------------------------------------------------------------------------
-- ¿Lo tengo? (marca manual, equipado, bolsas o banco)
-------------------------------------------------------------------------------
local function nameFromLink(l) return l and l:match("%[(.-)%]") end
local function ownedNames()
  local set = {}
  for s = 1, 19 do local l = GetInventoryItemLink and GetInventoryItemLink("player", s); local n = nameFromLink(l); if n then set[n] = true end end
  local CC = C_Container
  for b = 0, 4 do
    local ns = (CC and CC.GetContainerNumSlots and CC.GetContainerNumSlots(b)) or (GetContainerNumSlots and GetContainerNumSlots(b)) or 0
    for sl = 1, ns do
      local l
      if CC and CC.GetContainerItemLink then l = CC.GetContainerItemLink(b, sl)
      elseif CC and CC.GetContainerItemInfo then local i = CC.GetContainerItemInfo(b, sl); l = i and i.hyperlink
      elseif GetContainerItemLink then l = GetContainerItemLink(b, sl) end
      local n = nameFromLink(l); if n then set[n] = true end
    end
  end
  return set
end
local function isOwned(it, names)
  local m = DB.got[it.name]
  if m ~= nil then return m end
  if names[it.name] then return true end
  if it.id then
    local _, all = UI.Count(it.id)
    if all > 0 then return true end
    if IsEquippedItem and IsEquippedItem(it.id) then return true end
  end
  return false
end

local function plan()
  local names = ownedNames()
  local dgs, hidden = {}, 0
  for _, it in ipairs(ITEMS) do
    local own = isOwned(it, names)
    if own then hidden = hidden + 1 end
    if not own or DB.showOwned then
      local g = dgs[it.dun]
      if not g then g = {name = it.dun, tot = 0, list = {}}; dgs[it.dun] = g end
      if not own and it.role ~= "backup" and it.d > 0 then g.tot = g.tot + it.d end
      g.list[#g.list + 1] = {it = it, own = own}
    end
  end
  -- piezas de tier que te faltan (otro color, aunque no estén en la lista budget)
  local tier = (RT.Tier and RT.Tier.missing and RT:Enabled("tier")) and RT.Tier.missing() or {}
  for _, t in ipairs(tier) do
    local found
    for _, g in pairs(dgs) do for _, e in ipairs(g.list) do if e.it.id == t.id then e.tier = true; found = true end end end
    if not found then
      local g = dgs[t.dun]
      if not g then g = {name = t.dun, tot = 0, list = {}}; dgs[t.dun] = g end
      g.list[#g.list + 1] = {it = {name = GII and GII(t.id) or (t.set .. " · " .. t.slot), id = t.id, slot = t.slot, boss = t.boss, dun = t.dun, d = 0, role = "tier", note = ""}, own = false, tier = true}
      g.tier = true
    end
  end
  local out = {}
  for _, g in pairs(dgs) do table.sort(g.list, function(a, b) if a.own ~= b.own then return b.own end return a.it.d > b.it.d end); out[#out + 1] = g end
  table.sort(out, function(a, b) if a.tot ~= b.tot then return a.tot > b.tot end if (a.tier or false) ~= (b.tier or false) then return a.tier end return a.name < b.name end)
  return out, hidden
end

-------------------------------------------------------------------------------
-- Tooltip (el del juego si conoce el objeto; si no, el de la web)
-------------------------------------------------------------------------------
local function fallbackTip(it)
  GameTooltip:SetText(it.name, BLUE[1], BLUE[2], BLUE[3])
  for _, l in ipairs(it.tip or {}) do
    local c = l:sub(1, 1)
    if c == "~" then GameTooltip:AddLine(l:sub(2), 0.12, 1, 0, true)
    elseif c == "!" then GameTooltip:AddLine("Requires Level " .. l:sub(2), 1, 1, 1)
    elseif c == "#" then GameTooltip:AddLine(l:sub(2), 1, 0.82, 0)
    elseif c == "?" then GameTooltip:AddLine(l:sub(2), 0.6, 0.6, 0.6, true)
    elseif c == '"' then GameTooltip:AddLine(l, 1, 0.82, 0, true)
    elseif l:find("|", 1, true) then local a, b = l:match("^(.-)|(.*)$"); GameTooltip:AddDoubleLine(a, b, 1, 1, 1, 1, 1, 1)
    else GameTooltip:AddLine(l, 1, 1, 1, true) end
  end
end
local function itemTip(self)
  local e = self.e; if not e then return end
  local it = e.it
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  local ok = it.id and pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. it.id)
  if not ok or GameTooltip:NumLines() == 0 then fallbackTip(it) end
  GameTooltip:AddLine(" ")
  if it.d > 0 then GameTooltip:AddDoubleLine("Rajnee Tools", (it.est and "~+" or "+") .. it.d .. " para tu lista", C.accent[1], C.accent[2], C.accent[3], GREEN[1], GREEN[2], GREEN[3]) end
  if e.tier then GameTooltip:AddLine("Pieza de tier que te falta", 0.75, 0.5, 1) end
  GameTooltip:AddLine("Cae de: " .. it.boss .. " (" .. it.dun .. ")", 0.85, 0.85, 0.85, true)
  if it.role == "later" then GameTooltip:AddLine("Objeto de nivel 60.", 0.7, 0.7, 0.7) end

  if it.note ~= "" then GameTooltip:AddLine(it.note, 1, 0.82, 0.4, true) end
  GameTooltip:AddLine(e.own and "Clic derecho: ya no lo tengo" or "Clic derecho: marcar que ya lo tengo", 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

-------------------------------------------------------------------------------
-- Panel
-------------------------------------------------------------------------------
local panel, scroll, content, pool, btn = nil, nil, nil, {heads = {}, rows = {}}, nil
local paintBtn

local function headRow(i)
  local h = pool.heads[i]
  if h then return h end
  h = CreateFrame("Frame", nil, content); h:SetHeight(26)
  h.bg = UI.Solid(h, "BACKGROUND", {0.16, 0.13, 0.10}, 1); h.bg:SetAllPoints()
  h.bar = UI.Solid(h, "ARTWORK", C.accent, 1); h.bar:SetPoint("TOPLEFT"); h.bar:SetPoint("BOTTOMLEFT"); h.bar:SetWidth(2)
  h.rank = UI.Text(h, 11, true, C.accent); h.rank:SetPoint("LEFT", 8, 0)
  h.name = UI.Text(h, 12, true, {1, 1, 1}); h.name:SetPoint("LEFT", 24, 0)
  h.lvl = UI.Text(h, 10, false, C.dim); h.lvl:SetPoint("LEFT", h.name, "RIGHT", 6, 0)
  h.tot = UI.Text(h, 13, true, GREEN); h.tot:SetPoint("RIGHT", -8, 0); h.tot:SetJustifyH("RIGHT")
  pool.heads[i] = h
  return h
end
local function itemRow(i)
  local r = pool.rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, content); r:SetHeight(32)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.05)
  r.icon = UI.Icon(r, 26); r.icon:SetPoint("LEFT", 10, 0)
  r.name = UI.Text(r, 12, true, BLUE); r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 7, 0); r.name:SetPoint("RIGHT", r, "RIGHT", -52, 0); r.name:SetWordWrap(false)
  r.boss = UI.Text(r, 10, false, C.dim); r.boss:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 7, 0); r.boss:SetPoint("RIGHT", r, "RIGHT", -52, 0); r.boss:SetWordWrap(false)
  r.d = UI.Text(r, 13, true, GREEN); r.d:SetPoint("RIGHT", -8, 0); r.d:SetJustifyH("RIGHT")
  r:SetScript("OnEnter", itemTip)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  r:SetScript("OnClick", function(self, b)
    if not self.e then return end
    if b == "RightButton" then DB.got[self.e.it.name] = not self.e.own; RT.Maz.refresh()
    elseif IsModifiedClick and IsModifiedClick("CHATLINK") and self.e.it.id then
      local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
      local _, link = f and f(self.e.it.id); if link then ChatEdit_InsertLink(link) end
    end
  end)
  pool.rows[i] = r
  return r
end

local function refresh()
  if not panel or not panel:IsShown() then return end
  local list, hidden = plan()
  local y, nh, nr = 0, 0, 0
  local L = UnitLevel("player") or 60
  for k, g in ipairs(list) do
    nh = nh + 1
    local h = headRow(nh)
    h:ClearAllPoints(); h:SetPoint("TOPLEFT", 0, -y); h:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    h.rank:SetText(k)
    h.name:SetText(SHORT[g.name] or g.name)
    local lv = LEVELS[g.name]
    local minL = tonumber((lv or "0"):match("^(%d+)")) or 0
    h.lvl:SetText(lv and (minL > L + 2 and ("nivel " .. lv .. " · aún no") or lv) or "")
    h.tot:SetText(g.tot > 0 and string.format("+%.1f", g.tot) or "")
    h:SetAlpha(minL > L + 2 and 0.55 or 1)
    h:Show(); y = y + 28
    for _, e in ipairs(g.list) do
      nr = nr + 1
      local r = itemRow(nr)
      r.e = e
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
      local ic = e.it.icon
      if not ic and e.it.id then
        if C_Item and C_Item.GetItemIconByID then local ok, v = pcall(C_Item.GetItemIconByID, e.it.id); if ok then ic = v end end
        if not ic and GetItemIcon then ic = GetItemIcon(e.it.id) end
      end
      r.icon:SetIcon(ic); r.icon:SetDesaturated(e.own)
      r.name:SetText(e.it.name)
      local qc = e.tier and TIERC or BLUE
      r.name:SetTextColor(qc[1], qc[2], qc[3])
      r.boss:SetText(e.it.slot .. "  ·  " .. e.it.boss .. (e.tier and "  ·  |cffb380fftier|r" or "") .. (e.it.role == "later" and "  ·  a 60" or ""))
      if e.own then r.d:SetText("|TInterface\\RaidFrame\\ReadyCheck-Ready:13:13|t"); r:SetAlpha(0.5)
      elseif e.it.d == 0 then r.d:SetText("|cffb380ffT0|r"); r:SetAlpha(1)
      else r.d:SetText((e.it.est and "≈+" or "+") .. string.format("%.1f", e.it.d)); r:SetAlpha(1) end
      r:Show(); y = y + 33
    end
    y = y + 6
  end
  for i = nh + 1, #pool.heads do pool.heads[i]:Hide() end
  for i = nr + 1, #pool.rows do pool.rows[i]:Hide() end
  content:SetHeight(math.max(1, y))
  local bodyH = math.min(y, 440)
  panel:SetHeight(38 + bodyH + 28)
  scroll.Update()
  if #list == 0 then panel.foot.text:SetText("¡Ya tienes todo lo de tu lista!") else panel.foot.text:SetText((hidden > 0 and (hidden .. (hidden == 1 and " oculto que ya tienes" or " ocultos que ya tienes")) or "Nada marcado como conseguido") .. "  ·  clic derecho: marcar") end
  panel.eye:SetActive(DB.showOwned)
end


-- Busca el borde derecho real: el personaje, su panel de estadísticas extendido y
-- cualquier otro addon pegado a su derecha (p. ej. la lista BiS). Me pongo después.
local function rect(f, sc)
  local l, r, t, b = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
  if not (l and r and t and b) then return end
  local k = (f:GetEffectiveScale() or 1) / sc
  return l * k, r * k, t * k, b * k
end
local function candidates()
  local out = {}
  local function add(...) for i = 1, select("#", ...) do out[#out + 1] = select(i, ...) end end
  add(CharacterFrame:GetChildren())
  add(UIParent:GetChildren())
  return out
end
local placing -- el marco que coloco (el panel, o la ventana de tier si no hay panel)
local function placeInner()
  local panel = placing or panel
  if not panel then return end
  local cf = CharacterFrame
  if not cf or not cf:GetRight() then panel:ClearAllPoints(); panel:SetPoint("CENTER"); return end
  local sc = cf:GetEffectiveScale() or 1
  local cl, cr, ct, cb = rect(cf, sc)
  local edge = cr
  local list = candidates()
  for _ = 1, 4 do
    local moved = false
    for _, f in ipairs(list) do
      if f and f ~= panel and f ~= cf and f ~= (RT.Tier and RT.Tier.frame and RT.Tier.frame()) and not (f.IsForbidden and f:IsForbidden()) and f.IsVisible and f:IsVisible() then
        local l, r, t, b = rect(f, sc)
        if l and (r - l) < 700 and (t - b) > 120 and l > cl + 120 and l <= edge + 30 and r > edge + 4
          and math.min(t, ct) - math.max(b, cb) > 120 then
          edge = r; moved = true
        end
      end
    end
    if not moved then break end
  end
  local screenW = (UIParent:GetRight() or 2000) * (UIParent:GetEffectiveScale() or 1) / sc
  panel:ClearAllPoints()
  local need = (panel.GetWidth and panel:GetWidth() or W) + ((RT.Tier and RT.Tier.shown() and placing == nil) and 386 or 0)
  if edge + 6 + need > screenW then
    panel:SetPoint("TOPRIGHT", cf, "TOPLEFT", -6, 0) -- no cabe a la derecha: a la izquierda del personaje
  else
    panel:SetPoint("TOPLEFT", cf, "TOPRIGHT", edge - cr + 6, 0)
  end
end

local function place() local ok = pcall(placeInner); if not ok and panel then panel:ClearAllPoints(); panel:SetPoint("TOPLEFT", CharacterFrame or UIParent, "TOPRIGHT", 6, 0) end end

local function build()
  local parent = CharacterFrame or UIParent
  panel = UI.Window("RajneeMazmorras", W, 300, {title = "Mazmorras", sub = "Por prioridad para tu lista", icon = RT.media .. "icon", parent = parent, esc = false, movable = false, noPoint = true})
  panel:SetFrameStrata("HIGH")
  place()
  panel.foot = UI.Footer(panel, 28)
  panel.foot.text:SetPoint("RIGHT", -60, 0)
  panel.eye = UI.Button(panel.foot, "ver todo", 50, 18, 10); panel.eye:SetPoint("RIGHT", -6, 0)
  panel.eye.tip = "Mostrar también lo que ya tienes"
  panel.eye:SetScript("OnClick", function() DB.showOwned = not DB.showOwned; refresh() end)
  scroll = UI.Scroll(panel.body)
  scroll:SetPoint("TOPLEFT", 0, -2); scroll:SetPoint("BOTTOMRIGHT", 0, 28)
  content = scroll.child; content:SetWidth(W - 10)
  local acc = 0
  panel:SetScript("OnUpdate", function(_, el) acc = acc + el; if acc > 1 then acc = 0; place() end end)
  panel:SetScript("OnShow", function() place(); refresh(); paintBtn() end)
  panel:SetScript("OnHide", function() if RT.Tier then RT.Tier.hideDocked() end; paintBtn() end)
end

local isMage = function() return select(2, UnitClass("player")) == "MAGE" end
local function anyOpen() return (panel and panel:IsShown()) or (RT.Tier and RT.Tier.shown()) end
paintBtn = function()
  if not btn then return end
  local c = anyOpen() and C.accent or C.line
  btn:SetBorderColor(c[1], c[2], c[3])
end
local function toggle()
  if anyOpen() then
    if panel then panel:Hide() end
    if RT.Tier then RT.Tier.hideDocked() end
  elseif isMage() then
    if not panel then build() end
    panel:Show()
    if RT.Tier and RT:Enabled("tier") then RT.Tier.dock(panel) end
  elseif RT.Tier and RT:Enabled("tier") then
    -- sin lista de mazmorras: solo la ventana de tier, junto al personaje
    RT.Tier.dock(CharacterFrame or UIParent)
    local f = RT.Tier.frame()
    placing = f; pcall(placeInner); placing = nil
  end
  C_Timer.After(0, paintBtn)
end

-- botoncito abajo a la derecha del panel de personaje
local function makeButton()
  if btn or not CharacterFrame then return end
  local parent = PaperDollFrame or CharacterFrame
  btn = CreateFrame("Button", "RajneeMazButton", parent)
  btn:SetSize(26, 26)
  -- por encima del modelo 3D del personaje, que se queda con los clics
  btn:SetFrameStrata("HIGH"); btn:SetFrameLevel((CharacterFrame:GetFrameLevel() or 1) + 100)
  btn:RegisterForClicks("AnyUp")
  UI.Solid(btn, "BACKGROUND", {0, 0, 0}, 1):SetAllPoints()
  local t = btn:CreateTexture(nil, "ARTWORK"); t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1); t:SetTexture(RT.media .. "icon")
  UI.Border(btn, C.line, 1, "OVERLAY")
  local hl = btn:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.12)
  local anchor = _G.CharacterTrinket1Slot
  if anchor then btn:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -10)
  elseif CharacterFrame.Inset then btn:SetPoint("BOTTOMRIGHT", CharacterFrame.Inset, "BOTTOMRIGHT", -6, 6)
  else btn:SetPoint("BOTTOMRIGHT", CharacterFrame, "BOTTOMRIGHT", -46, 86) end
  btn:SetScript("OnClick", toggle)
  btn:SetScript("OnEnter", function(self)
    self:SetBorderColor(C.accent[1], C.accent[2], C.accent[3])
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText("Rajnee Tools", 1, 1, 1)
    GameTooltip:AddLine(isMage() and "Mazmorras por prioridad y tu conjunto de tier." or "Tu conjunto de tier.", 0.8, 0.8, 0.8, true); GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() paintBtn(); GameTooltip:Hide() end)
  -- al cerrar el personaje se cierra también la ventana de tier pegada
  CharacterFrame:HookScript("OnHide", function() if RT.Tier then RT.Tier.hideDocked() end end)
end

RT.Maz = {toggle = toggle, refresh = refresh, place = place}

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local pend
ev:SetScript("OnEvent", function(_, e)
  if e == "PLAYER_LOGIN" then
    makeButton()
    for _, it in ipairs(ITEMS) do if it.id and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, it.id) end end
    return
  end
  if panel and panel:IsShown() and not pend then pend = true; C_Timer.After(0.3, function() pend = false; refresh() end) end
end)

RajneeMazDB = RajneeMazDB or {}
DB = RajneeMazDB
if not DB.got then
  -- lo que ya marcaste en la web
  DB.got = {["Robes of Dark Summons"] = true, ["Staff of Sorrow"] = true, ["Smolderweb's Eye"] = true}
end
end)
