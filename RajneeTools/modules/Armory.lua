-- Rajnee Tools · Armory: todo tu equipo por hueco (puesto, mochila y banco),
-- simular cambios y ver la diferencia de estadísticas, y guardar conjuntos de equipo.
local RT = RajneeTools
RT:ModuleBody("armory", function()
local UI, C = RT.UI, RT.C
local DB, CDB

local SLOTS = {
  {1, "Cabeza"}, {2, "Cuello"}, {3, "Hombros"}, {15, "Espalda"}, {5, "Pecho"}, {9, "Muñecas"}, {10, "Manos"}, {6, "Cintura"},
  {7, "Piernas"}, {8, "Pies"}, {11, "Anillo 1"}, {12, "Anillo 2"}, {13, "Abalorio 1"}, {14, "Abalorio 2"},
  {16, "Mano derecha"}, {17, "Mano izquierda"}, {18, "A distancia"},
}
local FITS = {
  INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3}, INVTYPE_CLOAK = {15}, INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5},
  INVTYPE_WRIST = {9}, INVTYPE_HAND = {10}, INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7}, INVTYPE_FEET = {8},
  INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14},
  INVTYPE_WEAPON = {16}, INVTYPE_2HWEAPON = {16}, INVTYPE_WEAPONMAINHAND = {16},
  INVTYPE_WEAPONOFFHAND = {17}, INVTYPE_HOLDABLE = {17}, INVTYPE_SHIELD = {17},
  INVTYPE_RANGED = {18}, INVTYPE_RANGEDRIGHT = {18}, INVTYPE_THROWN = {18}, INVTYPE_RELIC = {18},
}
-- lo que puede llevar cada clase (subtipo en inglés, como lo da el juego)
local PROF = {
  MAGE = {armor = {Cloth = 1, Miscellaneous = 1}, weapon = {Staves = 1, Daggers = 1, ["One-Handed Swords"] = 1, Wands = 1, Miscellaneous = 1}},
  DRUID = {armor = {Cloth = 1, Leather = 1, Miscellaneous = 1, Idols = 1}, weapon = {Staves = 1, Daggers = 1, ["One-Handed Maces"] = 1, ["Two-Handed Maces"] = 1, ["Fist Weapons"] = 1, Polearms = 1, Miscellaneous = 1}},
}

-- estadísticas: clave, nombre, formato
local STATS = {
  {"shit", "Spell Hit", "%"}, {"hit", "Hit", "%"}, {"scrit", "Spell Crit", "%"}, {"crit", "Crit", "%"},
  {"int", "Intellect"}, {"sta", "Stamina"}, {"spi", "Spirit"}, {"str", "Strength"}, {"agi", "Agility"}, {"armor", "Armor"},
  {"sp", "Spell Power"}, {"sp_fire", "Fire Damage"}, {"sp_frost", "Frost Damage"}, {"sp_arcane", "Arcane Damage"},
  {"sp_shadow", "Shadow Damage"}, {"sp_nature", "Nature Damage"}, {"sp_holy", "Holy Damage"}, {"heal", "Healing"},
  {"mp5", "MP5"}, {"pen", "Spell Penetration"}, {"ap", "Attack Power"}, {"def", "Defense"},
  {"r_fire", "Fire Resistance"}, {"r_frost", "Frost Resistance"}, {"r_arcane", "Arcane Resistance"}, {"r_shadow", "Shadow Resistance"}, {"r_nature", "Nature Resistance"},
}
local BASE = {Intellect = "int", Stamina = "sta", Spirit = "spi", Strength = "str", Agility = "agi"}
local SCHOOL = {Fire = "fire", Frost = "frost", Arcane = "arcane", Shadow = "shadow", Nature = "nature", Holy = "holy"}

-------------------------------------------------------------------------------
-- Leer estadísticas del tooltip (incluye encantamientos y efectos de «Equip:»)
-------------------------------------------------------------------------------
local scanTip
local function tipLines(link)
  local out = {}
  if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
    local ok, d = pcall(C_TooltipInfo.GetHyperlink, link)
    if ok and d and d.lines then
      for _, l in ipairs(d.lines) do if l.leftText then out[#out + 1] = l.leftText end end
      return out
    end
  end
  if not scanTip then scanTip = CreateFrame("GameTooltip", "RajneeArmoryScan", nil, "GameTooltipTemplate") end
  scanTip:SetOwner(WorldFrame, "ANCHOR_NONE"); scanTip:ClearLines()
  pcall(scanTip.SetHyperlink, scanTip, link)
  for i = 1, scanTip:NumLines() do local fs = _G["RajneeArmoryScanTextLeft" .. i]; local t = fs and fs:GetText(); if t then out[#out + 1] = t end end
  scanTip:Hide()
  return out
end
local cache = {}
local function stats(link)
  if not link then return {} end
  if cache[link] then return cache[link] end
  local s = {}
  local function add(k, v) s[k] = (s[k] or 0) + v end
  local lines = tipLines(link)
  if #lines < 2 then return s end -- aún sin datos: no se guarda
  for _, raw in ipairs(lines) do
    local t = raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if not t:find("^Set:") and not t:find("^Use:") and not t:find("^%(") and not t:find("^Chance on") then
      t = t:gsub("^Equip: ", "")
      local n, what = t:match("^%+(%d+) (%a+)$")
      if n and BASE[what] then add(BASE[what], tonumber(n)) end
      local rn, rs = t:match("^%+(%d+) (%a+) Resistance$"); if rn and SCHOOL[rs] then add("r_" .. SCHOOL[rs], tonumber(rn)) end
      local ar = t:match("^(%d+) Armor$"); if ar then add("armor", tonumber(ar)) end
      local v
      -- golpe y crítico: «with spells», «with all spells and attacks», «+1% Spell Hit», «Hit Rating»…
      local lt = t:lower()
      -- ojo: Forever escribe decimales («by 1.0%»)
      local pct = tonumber(lt:match("by ([%d%.]+)%%") or lt:match("^%+([%d%.]+)%%") or lt:match("([%d%.]+)%%"))
      if pct and lt:find("chance to hit") or (pct and lt:find("hit") and not lt:find("critical") and not lt:find("crit")) then
        local both = lt:find("all spells and attacks") or lt:find("spells and attacks")
        -- «chance to hit by X%» sin más en Forever vale para hechizos y ataques
        if both or not (lt:find("spell") or lt:find("attack") or lt:find("melee") or lt:find("ranged")) then add("shit", pct); add("hit", pct)
        elseif lt:find("spell") then add("shit", pct) else add("hit", pct) end
      elseif pct and (lt:find("critical strike") or lt:find("crit")) then
        local both = lt:find("all spells and attacks") or lt:find("spells and attacks")
        if both or not (lt:find("spell") or lt:find("attack") or lt:find("melee") or lt:find("ranged")) then add("scrit", pct); add("crit", pct)
        elseif lt:find("spell") then add("scrit", pct) else add("crit", pct) end
      end
      v = t:match("Increases damage and healing done by magical spells and effects by up to (%d+)"); if v then add("sp", tonumber(v)) end
      local sch; sch, v = t:match("Increases damage done by (%a+) spells and effects by up to (%d+)"); if sch and SCHOOL[sch] then add("sp_" .. SCHOOL[sch], tonumber(v)) end
      v = t:match("Increases healing done by spells and effects by up to (%d+)"); if v then add("heal", tonumber(v)) end
      v = t:match("[Rr]estores (%d+) mana per 5 sec"); if v then add("mp5", tonumber(v)) end
      v = t:match("^%+(%d+) mana every 5 sec"); if v then add("mp5", tonumber(v)) end
      v = t:match("spell penetration by (%d+)") or t:match("[Dd]ecreases the magical resistances of your spell targets by (%d+)"); if v then add("pen", tonumber(v)) end
      v = t:match("^%+(%d+) Attack Power"); if v then add("ap", tonumber(v)) end
      v = t:match("Increased Defense %+(%d+)") or t:match("^%+(%d+) Defense"); if v then add("def", tonumber(v)) end
      -- encantamientos «Spell Power +N» o «+N Spell Damage and Healing»
      v = t:match("^%+(%d+) Spell Damage and Healing") or t:match("^Spell Power %+(%d+)") or t:match("^%+(%d+) Spell Power"); if v then add("sp", tonumber(v)) end
      v = t:match("^%+(%d+) Healing"); if v then add("heal", tonumber(v)) end
    end
  end
  cache[link] = s
  return s
end

-------------------------------------------------------------------------------
-- Golpe que dan los talentos (se lee del tooltip de cada talento que tengas)
-------------------------------------------------------------------------------
local SCHOOL_ES = {arcane = "Arcane", fire = "Fire", frost = "Frost", shadow = "Shadow", nature = "Nature", holy = "Holy", all = "all"}
-- respaldo si no consigo leer el texto del talento: golpe por rango
local TALENT_HIT = {
  ["Elemental Precision"] = {2, {"fire", "frost"}}, ["Arcane Focus"] = {2, {"arcane"}},
  ["Suppression"] = {2, {"shadow"}}, ["Shadow Focus"] = {2, {"shadow"}}, ["Natural Weapons"] = {0, {}},
}
local function talentHit()
  local out, found = {}, {}
  if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then return out, found end
  if not scanTip then scanTip = CreateFrame("GameTooltip", "RajneeArmoryScan", nil, "GameTooltipTemplate") end
  for tab = 1, GetNumTalentTabs() do
    for i = 1, GetNumTalents(tab) do
      local name, _, _, _, rank = GetTalentInfo(tab, i)
      if name and rank and rank > 0 then
        scanTip:SetOwner(WorldFrame, "ANCHOR_NONE"); scanTip:ClearLines()
        if pcall(scanTip.SetTalent, scanTip, tab, i) then
          for l = 1, scanTip:NumLines() do
            local fs = _G["RajneeArmoryScanTextLeft" .. l]; local t = fs and fs:GetText()
            if t then
              local lt = t:lower()
              local schools, v = lt:match("resist your (.-) spells by ([%d%.]+)%%")
              if not schools then schools, v = lt:match("chance to hit with (.-) spells by ([%d%.]+)%%") end
              if not schools then schools, v = lt:match("hit chance .-of your (.-) spells by ([%d%.]+)%%") end
              if not schools then schools, v = lt:match("hit with your (.-) spells by ([%d%.]+)%%") end
              if not schools then v = lt:match("chance to hit with spells by ([%d%.]+)%%"); if v then schools = "all" end end
              if not schools and (lt:find("resist") or lt:find(" hit")) and lt:find("spell") then
                v = lt:match("by ([%d%.]+)%%")
                if v then schools = lt end
              end
              if schools and v then
                v = tonumber(v)
                local any
                for key in pairs(SCHOOL_ES) do if key ~= "all" and schools:find(key) then out[key] = (out[key] or 0) + v; any = true end end
                if not any then out.all = (out.all or 0) + v end
                found[#found + 1] = ("%s %d/%s: %s%%"):format(name, rank, select(6, GetTalentInfo(tab, i)) or "?", v)
                break
              end
            end
          end
        end
        scanTip:Hide()
        -- no he leído nada de este talento: ¿lo conozco por nombre?
        local known = TALENT_HIT[name]
        if known and known[1] > 0 then
          local already
          for _, f in ipairs(found) do if f:find(name, 1, true) then already = true end end
          if not already then
            for _, sch in ipairs(known[2]) do out[sch] = (out[sch] or 0) + known[1] * rank end
            found[#found + 1] = ("%s %d: %s%%"):format(name, rank, known[1] * rank)
          end
        end
      end
    end
  end
  return out, found
end

-- golpe que no viene de las piezas: el que da el juego (talentos…) o, si no lo da, el que leo de los talentos
local function bonusHit()
  local gm = GetSpellHitModifier and tonumber(GetSpellHitModifier())
  if gm and gm > 0 then return {all = gm}, true end
  return talentHit(), false
end

-- /armory talentos: qué dice cada talento que tienes (para afinar)
local function debugTalents()
  if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then RT:Print("no puedo leer los talentos en este cliente."); return end
  if not scanTip then scanTip = CreateFrame("GameTooltip", "RajneeArmoryScan", nil, "GameTooltipTemplate") end
  for tab = 1, GetNumTalentTabs() do
    for i = 1, GetNumTalents(tab) do
      local name, _, _, _, rank = GetTalentInfo(tab, i)
      if name and rank and rank > 0 then
        scanTip:SetOwner(WorldFrame, "ANCHOR_NONE"); scanTip:ClearLines()
        local ok = pcall(scanTip.SetTalent, scanTip, tab, i)
        local txt = {}
        for l = 2, scanTip:NumLines() do local fs = _G["RajneeArmoryScanTextLeft" .. l]; local t = fs and fs:GetText(); if t and t:find("%%") then txt[#txt + 1] = t end end
        print(("   %s %d: %s"):format(name, rank, ok and (#txt > 0 and table.concat(txt, " | ") or "(sin %)") or "(no se puede leer)"))
        scanTip:Hide()
      end
    end
  end
end

-------------------------------------------------------------------------------
-- Qué tienes
-------------------------------------------------------------------------------
local GIII = function(x) local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant; return f(x) end
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function canUse(link)
  local ok, _, _, _, loc, _, classID, subClassID = pcall(GIII, link)
  if not ok or not FITS[loc or ""] then return end
  local p = PROF[select(2, UnitClass("player"))]
  if p then
    local _, _, _, _, _, itype, isub = GII(link)
    if itype == "Armor" and isub and not p.armor[isub] and loc ~= "INVTYPE_CLOAK" then return end
    if itype == "Weapon" and isub and not p.weapon[isub] then return end
  end
  return FITS[loc], loc
end
local function bagLinks(bags)
  local out = {}
  local nb = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
  local gl = C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
  if not (nb and gl) then return out end
  for _, bag in ipairs(bags) do
    local ok, n = pcall(nb, bag)
    for s = 1, (ok and n or 0) do local okL, l = pcall(gl, bag, s); if okL and l then out[#out + 1] = l end end
  end
  return out
end
local function bankBags()
  local b = {-1}
  for i = 5, 12 do b[#b + 1] = i end
  if Enum and Enum.BagIndex and Enum.BagIndex.Bank then b[1] = Enum.BagIndex.Bank end
  return b
end
local function scanBank()
  local links = {}
  for _, l in ipairs(bagLinks(bankBags())) do if canUse(l) then links[#links + 1] = l end end
  CDB.bank = links
  CDB.bankSeen = date and date("%d/%m %H:%M") or "sí"
end

-- por hueco: {equipado, {candidatos {link, where}}}
local function inventory()
  local inv = {}
  for _, sl in ipairs(SLOTS) do inv[sl[1]] = {eq = GetInventoryItemLink("player", sl[1]), list = {}} end
  local seen = {}
  local function put(link, where)
    local fits = canUse(link)
    if not fits then return end
    for _, slot in ipairs(fits) do
      local key = slot .. link .. where
      seen[key] = (seen[key] or 0) + 1
      if seen[key] == 1 then table.insert(inv[slot].list, {link = link, where = where}) end
    end
  end
  for _, l in ipairs(bagLinks({0, 1, 2, 3, 4})) do put(l, "mochila") end
  for _, l in ipairs(CDB.bank or {}) do put(l, "banco") end
  -- lo que quieres conseguir
  for _, sl in ipairs(SLOTS) do inv[sl[1]].wish = {} end
  for _, id in ipairs(CDB.wish) do
    local link = select(2, GII(id)) or ("item:" .. id)
    local ok, _, _, _, loc = pcall(GIII, id)
    for _, slot in ipairs(ok and FITS[loc or ""] or {}) do table.insert(inv[slot].wish, {link = link, id = id, where = "deseado"}) end
  end
  -- otros anillos y abalorios puestos también valen para el otro hueco
  for _, pair in ipairs({{11, 12}, {13, 14}}) do
    local a, b = inv[pair[1]].eq, inv[pair[2]].eq
    if b then table.insert(inv[pair[1]].list, 1, {link = b, where = "otro hueco"}) end
    if a then table.insert(inv[pair[2]].list, 1, {link = a, where = "otro hueco"}) end
  end
  return inv
end

-------------------------------------------------------------------------------
-- Simulación
-------------------------------------------------------------------------------
local sim = {} -- [slot] = link (o false = vacío)
local function simLink(inv, slot) if sim[slot] ~= nil then return sim[slot] or nil end return inv[slot].eq end
local function twoHand(link) if not link then return end local ok, _, _, _, loc = pcall(GIII, link); return ok and loc == "INVTYPE_2HWEAPON" end
local function totals(inv, useSim)
  local t = {}
  for _, sl in ipairs(SLOTS) do
    local slot = sl[1]
    local l = useSim and simLink(inv, slot) or inv[slot].eq
    if useSim and slot == 17 and twoHand(simLink(inv, 16)) then l = nil end
    for k, v in pairs(stats(l)) do t[k] = (t[k] or 0) + v end
  end
  return t
end
local function num(v) v = math.floor(v * 10 + 0.5) / 10; return (v == math.floor(v)) and tostring(math.floor(v)) or tostring(v) end
local function fmtDelta(d, pct)
  if not d or d == 0 then return "|cff8a80750|r" end
  local s = (d > 0 and "+" or "") .. num(d) .. (pct and "%" or "")
  return d > 0 and ("|cff66e673" .. s .. "|r") or ("|cffff6b5e" .. s .. "|r")
end
local function deltaLines(a, b) -- b - a
  local out = {}
  for _, st in ipairs(STATS) do
    local d = (b[st[1]] or 0) - (a[st[1]] or 0)
    if d ~= 0 then out[#out + 1] = {st[2], d, st[3]} end
  end
  return out
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local win, rows = nil, {}
local ROW_H, ICON, LEFT_W, STAT_W = 44, 38, 800, 330
local WISH_X = LEFT_W - 8 - 3 * (ICON + 4) - 8 -- donde empieza la columna de deseados dentro del renglón
local refresh

local hovered -- la pieza bajo el ratón
local function itemButton(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(ICON, ICON)
  b.bg = UI.Solid(b, "BACKGROUND", {0, 0, 0}, 1); b.bg:SetAllPoints()
  b.ic = b:CreateTexture(nil, "ARTWORK"); b.ic:SetPoint("TOPLEFT", 1, -1); b.ic:SetPoint("BOTTOMRIGHT", -1, 1); b.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.sel = b:CreateTexture(nil, "OVERLAY"); b.sel:SetPoint("TOPLEFT", -3, 3); b.sel:SetPoint("BOTTOMRIGHT", 3, -3)
  b.sel:SetTexture("Interface\\Buttons\\CheckButtonHilight"); b.sel:SetBlendMode("ADD"); b.sel:Hide()
  b.q = b:CreateTexture(nil, "BORDER"); b.q:SetAllPoints()
  b.tag = UI.Text(b, 9, true, {1, 0.82, 0.3}, "OVERLAY"); b.tag:SetPoint("BOTTOMRIGHT", -1, 1)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.15)
  b.x = b:CreateTexture(nil, "OVERLAY", nil, 2); b.x:SetSize(16, 16); b.x:SetPoint("TOPRIGHT", 2, 2); b.x:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady"); b.x:Hide()
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:SetScript("OnLeave", function() hovered = nil; GameTooltip:Hide() end)
  return b
end
local function idOf(link) return link and tonumber(tostring(link):match("item:(%d+)")) end
local function isJunk(id) return id and CDB and CDB.junk[id] and true or false end
local function paintButton(b, link, where)
  b.link = link
  if not link then b.ic:SetTexture(nil); b.q:SetColorTexture(0, 0, 0, 0); b.tag:SetText(""); return end
  local ok, _, _, _, _, icon = pcall(GIII, link)
  b.ic:SetTexture(ok and icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  local _, _, quality = GII(link)
  local qc = UI.Q[quality or 1] or UI.Q[1]
  b.q:SetColorTexture(qc[1], qc[2], qc[3], 0.9)
  b.tag:SetText(where == "banco" and "B" or where == "otro hueco" and "2" or where == "deseado" and "|cff66b3ffD|r" or "")
  local junk = isJunk(idOf(link))
  b.x:SetShown(junk); b.ic:SetDesaturated(junk or where == "deseado"); b.ic:SetAlpha(junk and 0.6 or 1)
end

-- Alt+clic: qué texto lee el addon de esa pieza y qué entiende (para afinar)
local function debugItem(link)
  RT:Print("texto de " .. link .. ":")
  for _, t in ipairs(tipLines(link)) do print("   " .. t) end
  local parts = {}
  for _, st in ipairs(STATS) do local v = stats(link)[st[1]]; if v then parts[#parts + 1] = st[2] .. " " .. num(v) .. (st[3] or "") end end
  RT:Print("entiendo: " .. (#parts > 0 and table.concat(parts, ", ") or "nada"))
end

local function showTip(self)
  hovered = self
  if not self.link then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  -- sin Shift: solo el nombre; con Shift: el tooltip completo y la comparación
  if not IsShiftKeyDown() then
    local name, _, q = GII(self.link)
    local qc = UI.Q[q or 1] or UI.Q[1]
    GameTooltip:SetText(name or (tostring(self.link):match("%[(.-)%]") or "…"), qc[1], qc[2], qc[3])
    if isJunk(idOf(self.link)) then GameTooltip:AddLine("Basura", 1, 0.42, 0.37) end
    GameTooltip:Show()
    return
  end
  pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
  if self.vs ~= nil then
    local d = deltaLines(stats(self.vs or nil), stats(self.link))
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(self.vs and "Comparado con lo que llevas:" or "Ahora no llevas nada en este hueco:", 1, 0.82, 0.3)
    if #d == 0 then GameTooltip:AddLine("sin cambios en estadísticas", 0.6, 0.6, 0.6) end
    for _, l in ipairs(d) do GameTooltip:AddDoubleLine(l[1], fmtDelta(l[2], l[3])) end
    if self.where then GameTooltip:AddLine("En: " .. self.where, 0.6, 0.6, 0.6) end
    if self.where == "deseado" then GameTooltip:AddLine("Pieza que quieres conseguir (aún no la tienes)", 0.4, 0.7, 1) end
    if isJunk(idOf(self.link)) then GameTooltip:AddLine("Marcada como basura", 1, 0.42, 0.37) end
    GameTooltip:AddLine(self.isSim and "Clic: volver a lo que llevas" or "Clic: probar esta pieza", 0.5, 0.8, 1)
    if self.where == "deseado" then GameTooltip:AddLine("Clic derecho: quitar de deseados", 0.5, 0.5, 0.5)
    elseif self.where ~= "otro hueco" then GameTooltip:AddLine(isJunk(idOf(self.link)) and "Clic derecho: ya no es basura" or "Clic derecho: marcar como basura", 0.5, 0.5, 0.5) end
    GameTooltip:AddLine("Alt+clic: ver en el chat qué estadísticas leo", 0.5, 0.5, 0.5)
  end
  GameTooltip:Show()
end

-- al pulsar o soltar Shift encima de una pieza, cambiar de tooltip
local modWatch = CreateFrame("Frame")
modWatch:RegisterEvent("MODIFIER_STATE_CHANGED")
modWatch:SetScript("OnEvent", function()
  if hovered and hovered:IsVisible() and hovered:IsMouseOver() then showTip(hovered) end
end)

local function render()
  local inv = inventory()
  local WISH_MAX = 3
  local maxCand = math.floor((LEFT_W - 150 - 14 - WISH_MAX * (ICON + 4) - 20) / (ICON + 4))
  for i, sl in ipairs(SLOTS) do
    local slot = sl[1]
    local r = rows[i]
    local d = inv[slot]
    local cur = simLink(inv, slot)
    local changed = sim[slot] ~= nil and sim[slot] ~= d.eq
    r.label:SetText(sl[2])
    r.label:SetTextColor(changed and 1 or C.dim[1], changed and 0.82 or C.dim[2], changed and 0.3 or C.dim[3])
    paintButton(r.eq, d.eq)
    r.eq.vs, r.eq.isSim, r.eq.where = nil, false, "puesto"
    r.eq.sel:SetShown(sim[slot] == nil or sim[slot] == d.eq)
    r.eq:SetScript("OnClick", function(self) if IsAltKeyDown() and self.link then debugItem(self.link) return end sim[slot] = nil; refresh() end)
    for j = 1, #r.cand do r.cand[j]:Hide() end
    local shown = 0
    for j, c in ipairs(d.list) do
      if j > maxCand then break end
      local b = r.cand[j]
      if not b then b = itemButton(r); b:SetPoint("LEFT", r.eq, "RIGHT", 14 + (j - 1) * (ICON + 4), 0); b:SetScript("OnEnter", showTip); r.cand[j] = b end
      paintButton(b, c.link, c.where)
      b.vs = d.eq or false; b.where = c.where
      local on = sim[slot] == c.link
      b.isSim = on; b.sel:SetShown(on)
      b:SetScript("OnClick", function(_, btn)
        if IsAltKeyDown() then debugItem(c.link) return end
        if btn == "RightButton" then
          if c.where ~= "otro hueco" then local id = idOf(c.link); CDB.junk[id] = not CDB.junk[id] or nil; refresh() end
          return
        end
        if sim[slot] == c.link then sim[slot] = nil else sim[slot] = c.link end; refresh()
      end)
      b:Show(); shown = j
    end
    -- deseados, a la derecha del renglón
    for j = 1, #r.wishBtns do r.wishBtns[j]:Hide() end
    for j, w in ipairs(d.wish) do
      if j > WISH_MAX then break end
      local b = r.wishBtns[j]
      if not b then
        b = itemButton(r); b:SetPoint("LEFT", r, "LEFT", WISH_X + (j - 1) * (ICON + 4), 0); b:SetScript("OnEnter", showTip)
        b.wb = b:CreateTexture(nil, "BACKGROUND", nil, -1); b.wb:SetPoint("TOPLEFT", -2, 2); b.wb:SetPoint("BOTTOMRIGHT", 2, -2); b.wb:SetColorTexture(0.4, 0.7, 1, 0.5)
        r.wishBtns[j] = b
      end
      paintButton(b, w.link, "deseado")
      b.vs = d.eq or false; b.where = "deseado"
      local on = sim[slot] == w.link
      b.isSim = on; b.sel:SetShown(on)
      b:SetScript("OnClick", function(_, btn)
        if IsAltKeyDown() then debugItem(w.link) return end
        if btn == "RightButton" then
          for k, v in ipairs(CDB.wish) do if v == w.id then table.remove(CDB.wish, k) break end end
          if sim[slot] == w.link then sim[slot] = nil end
          refresh(); return
        end
        if sim[slot] == w.link then sim[slot] = nil else sim[slot] = w.link end; refresh()
      end)
      b:Show()
    end
    r.more:SetText(#d.list > maxCand and ("+" .. (#d.list - maxCand)) or (#d.list == 0 and "|cff5a5550nada más|r" or ""))
    r.more:ClearAllPoints(); r.more:SetPoint("LEFT", r.eq, "RIGHT", 18 + shown * (ICON + 4), 0)
    r.bg:SetColorTexture(1, 1, 1, changed and 0.06 or ((i % 2 == 0) and 0.02 or 0))
  end
  local nj = 0; for _ in pairs(CDB.junk) do nj = nj + 1 end
  win.junkBtn:SetText("Basura (" .. nj .. ")")
  if win.junk and win.junk:IsShown() then win.renderJunk() end
  -- estadísticas
  local a, b = totals(inv, false), totals(inv, true)
  local any = next(sim) ~= nil
  local n = 0
  local th0 = bonusHit()
  local tmax = 0
  for k, v in pairs(th0) do if k ~= "all" and v > tmax then tmax = v end end
  local extraHit = tmax + (th0.all or 0) + (CDB.manualHit or 0)
  local caster = ({MAGE = 1, WARLOCK = 1, PRIEST = 1})[select(2, UnitClass("player"))]
  for _, st in ipairs(STATS) do
    local va, vb = a[st[1]] or 0, b[st[1]] or 0
    if st[1] == "shit" then va, vb = va + extraHit, vb + extraHit end
    local skip = caster and (st[1] == "hit" or st[1] == "crit")
    if not skip and (va ~= 0 or vb ~= 0 or st[1] == "shit") then
      n = n + 1
      local l = win.statRows[n]
      if not l then
        l = CreateFrame("Frame", nil, win.stats); l:SetHeight(21); l:SetPoint("LEFT", 8, 0); l:SetPoint("RIGHT", -8, 0)
        l.bg = l:CreateTexture(nil, "BACKGROUND"); l.bg:SetAllPoints()
        l.n = UI.Text(l, 14, false); l.n:SetPoint("LEFT", 4, 0)
        l.a = UI.Text(l, 14, true); l.a:SetPoint("RIGHT", -120, 0); l.a:SetJustifyH("RIGHT")
        l.b = UI.Text(l, 14, true); l.b:SetPoint("RIGHT", -60, 0); l.b:SetJustifyH("RIGHT")
        l.d = UI.Text(l, 14, true); l.d:SetPoint("RIGHT", -2, 0); l.d:SetJustifyH("RIGHT")
        win.statRows[n] = l
      end
      l:ClearAllPoints(); l:SetPoint("TOPLEFT", 8, -30 - (n - 1) * 21); l:SetPoint("RIGHT", win.stats, "RIGHT", -8, 0)
      local key = st[1] == "shit" or st[1] == "hit"
      l.bg:SetColorTexture(1, 0.82, 0.3, key and 0.12 or ((n % 2 == 0) and 0.03 or 0))
      local pct = st[3] or ""
      l.n:SetText(st[2]); l.a:SetText(num(va) .. pct); l.b:SetText(any and (num(vb) .. pct) or "")
      l.d:SetText(any and fmtDelta(vb - va, st[3]) or "")
      l:Show()
    end
  end
  -- golpe total con talentos y lo que metas a mano
  local th, fromGame = bonusHit()
  local manual = CDB.manualHit or 0
  local schools = {}
  for k in pairs(th) do if k ~= "all" then schools[#schools + 1] = k end end
  table.sort(schools)
  if #schools == 0 then schools = {"all"} end
  for _, sch in ipairs(schools) do
    n = n + 1
    local l = win.statRows[n]
    if not l then
      l = CreateFrame("Frame", nil, win.stats); l:SetHeight(21)
      l.bg = l:CreateTexture(nil, "BACKGROUND"); l.bg:SetAllPoints()
      l.n = UI.Text(l, 14, false); l.n:SetPoint("LEFT", 4, 0)
      l.a = UI.Text(l, 14, true); l.a:SetPoint("RIGHT", -120, 0); l.a:SetJustifyH("RIGHT")
      l.b = UI.Text(l, 14, true); l.b:SetPoint("RIGHT", -60, 0); l.b:SetJustifyH("RIGHT")
      l.d = UI.Text(l, 14, true); l.d:SetPoint("RIGHT", -2, 0); l.d:SetJustifyH("RIGHT")
      win.statRows[n] = l
    end
    l:ClearAllPoints(); l:SetPoint("TOPLEFT", 8, -30 - (n - 1) * 21 - 8); l:SetPoint("RIGHT", win.stats, "RIGHT", -8, 0)
    l.bg:SetColorTexture(0.4, 0.9, 0.45, 0.12)
    local extra = (th[sch] or 0) + (th.all or 0) * (sch ~= "all" and 1 or 0) + manual
    local va, vb = (a.shit or 0) + extra, (b.shit or 0) + extra
    l.n:SetText("|cff66e673Total Spell Hit|r" .. (sch ~= "all" and (" · " .. SCHOOL_ES[sch]) or ""))
    l.a:SetText(num(va) .. "%"); l.b:SetText(any and (num(vb) .. "%") or ""); l.d:SetText(any and fmtDelta(vb - va, "%") or "")
    l:Show()
  end
  for j = n + 1, #win.statRows do win.statRows[j]:Hide() end
  local _, found = talentHit()
  win.talentLine:SetText((fromGame and "" or (#found > 0 and ("Talentos: " .. table.concat(found, " · ")) or "Talentos: no veo ninguno que dé golpe")) .. (manual ~= 0 and ((fromGame and "" or "  ·  ") .. "A mano: +" .. num(manual) .. "% sumado") or ""))
  win.statHead:SetText(any and "Llevas      Prueba     Dif." or "Llevas")
  local gm = GetSpellHitModifier and tonumber(GetSpellHitModifier()) or 0
  win.gameHit:SetText(fromGame and ("Golpe que da el juego (talentos…): |cffffffff%s%%|r, ya sumado arriba"):format(num(gm)) or "")
  win.foot.text:SetText(("Banco: %s  ·  solo estadísticas de las piezas (sin bonus de conjunto ni las del personaje)"):format(CDB.bankSeen and ("visto el " .. CDB.bankSeen) or "|cffe0a070abre el banco una vez|r"))
  -- conjuntos guardados
  local names = {}
  for name in pairs(CDB.sets) do names[#names + 1] = name end
  table.sort(names)
  for j, sr in ipairs(win.setRows) do
    local name = names[j]
    sr.name = name
    if name then sr.t:SetText(name); sr:Show() else sr:Hide() end
  end
end
-- lista de basura: dónde está cada pieza y qué conviene hacer
local ACT = {vend = {"Vender", 1, 1, 1}, ah = {"Subastar", 0.35, 0.75, 1}, de = {"Desencantar", 1, 0.82, 0}}
local function junkEntries()
  local where = {}
  local nb = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
  local gl = C_Container and C_Container.GetContainerItemLink or GetContainerItemLink
  for bag = 0, 4 do
    local ok, n = pcall(nb, bag)
    for sl = 1, (ok and n or 0) do
      local l = gl(bag, sl); local id = idOf(l)
      if id and CDB.junk[id] and not where[id] then where[id] = {link = l, where = "mochila", bag = bag, slot = sl} end
    end
  end
  for _, l in ipairs(CDB.bank or {}) do local id = idOf(l); if id and CDB.junk[id] and not where[id] then where[id] = {link = l, where = "banco"} end end
  local out = {}
  for id in pairs(CDB.junk) do
    local e = where[id] or {link = select(2, GII(id)) or ("item:" .. id), where = "no la encuentro"}
    e.id = id
    local best
    if RT.Botin and RT.Botin.verdict then local ok, b = pcall(RT.Botin.verdict, e.link); best = ok and b or nil end
    if not best then local sell = select(11, GII(id)); best = {k = "vend", v = sell or 0} end
    e.best = best
    out[#out + 1] = e
  end
  table.sort(out, function(a, b) return (a.best.v or 0) > (b.best.v or 0) end)
  return out
end
local function renderJunk()
  local jk = win.junk
  local list = junkEntries()
  local y, total = 0, 0
  for _, r in ipairs(jk.rows) do r:Hide() end
  for j, e in ipairs(list) do
    local r = jk.rows[j]
    if not r then
      r = CreateFrame("Button", nil, jk.list.child); r:SetHeight(34); r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.06)
      r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(26, 26); r.ic:SetPoint("LEFT", 8, 0); r.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      r.t = UI.Text(r, 12, true); r.t:SetPoint("TOPLEFT", 40, -3); r.t:SetPoint("RIGHT", -90, 0); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
      r.w = UI.Text(r, 10, false, C.dim); r.w:SetPoint("TOPLEFT", r.t, "BOTTOMLEFT", 0, -2)
      r.a = UI.Text(r, 11, true); r.a:SetPoint("TOPRIGHT", -8, -3); r.a:SetJustifyH("RIGHT")
      r.v = UI.Text(r, 11, false); r.v:SetPoint("TOPRIGHT", r.a, "BOTTOMRIGHT", 0, -2); r.v:SetJustifyH("RIGHT")
      r:SetScript("OnLeave", function() GameTooltip:Hide() end)
      jk.rows[j] = r
    end
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", jk.list.child, "RIGHT", 0, 0)
    local ok, _, _, _, _, icon = pcall(GIII, e.id)
    r.ic:SetTexture(ok and icon or nil)
    local name, _, q = GII(e.id)
    local qc = UI.Q[q or 1] or UI.Q[1]
    r.t:SetText(name or ("objeto " .. e.id)); r.t:SetTextColor(qc[1], qc[2], qc[3])
    r.w:SetText(e.where)
    local act = ACT[e.best.k] or ACT.vend
    r.a:SetText(act[1]); r.a:SetTextColor(act[2], act[3], act[4])
    r.v:SetText(UI.Money(e.best.v or 0, 10))
    total = total + (e.best.v or 0)
    r:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, e.link); GameTooltip:AddLine("Clic derecho: ya no es basura", 0.5, 0.5, 0.5); GameTooltip:Show() end)
    r:SetScript("OnClick", function(_, btn) if btn == "RightButton" then CDB.junk[e.id] = nil; refresh(); renderJunk() end end)
    r:Show()
    y = y + 35
  end
  jk.list.child:SetHeight(math.max(1, y)); jk.list.Update()
  jk.sum:SetText(#list == 0 and "Clic derecho en una pieza de Armory para marcarla como basura." or ("%d piezas · valen unos %s"):format(#list, UI.Money(total, 11)))
  local atMerchant = MerchantFrame and MerchantFrame:IsShown()
  jk.sell:SetShown(atMerchant and true or false)
  jk.sell:SetScript("OnClick", function()
    local n = 0
    local use = (C_Container and C_Container.UseContainerItem) or UseContainerItem
    for _, e in ipairs(list) do
      if e.bag and e.best.k == "vend" then use(e.bag, e.slot); CDB.junk[e.id] = nil; n = n + 1 end
    end
    RT:Print(n > 0 and ("vendidas " .. n .. " piezas.") or "ninguna de la mochila conviene venderla en la tienda.")
    C_Timer.After(0.5, function() refresh(); renderJunk() end)
  end)
end

refresh = function() if win and win:IsShown() then local ok, err = pcall(render); if not ok then RT:Print("armory: " .. tostring(err)) end end end

-- conjuntos
local function saveSet(name)
  if not name or name == "" then return end
  local inv = inventory()
  local set = {}
  for _, sl in ipairs(SLOTS) do set[sl[1]] = simLink(inv, sl[1]) or false end
  CDB.sets[name] = set
  RT:Print("conjunto «" .. name .. "» guardado.")
end
local function loadSet(name)
  local set = CDB.sets[name]; if not set then return end
  wipe(sim)
  local inv = inventory()
  for slot, link in pairs(set) do if (link or nil) ~= inv[slot].eq then sim[slot] = link end end
  refresh()
end
local function itemID(link) return link and tonumber(link:match("item:(%d+)")) end
local function equipSet(name)
  local set = CDB.sets[name]; if not set then return end
  if InCombatLockdown() then RT:Print("en combate no se puede cambiar el equipo."); return end
  local missing = {}
  for _, sl in ipairs(SLOTS) do
    local link = set[sl[1]]
    if link and itemID(link) ~= itemID(GetInventoryItemLink("player", sl[1])) then
      local inBags = false
      for _, l in ipairs(bagLinks({0, 1, 2, 3, 4})) do if itemID(l) == itemID(link) then inBags = true break end end
      if inBags then EquipItemByName(link, sl[1]) else missing[#missing + 1] = (link:match("%[(.-)%]") or "?") end
    end
  end
  if #missing > 0 then RT:Print("no llevo en la mochila: " .. table.concat(missing, ", ") .. " (¿en el banco?).") else RT:Print("conjunto «" .. name .. "» puesto.") end
  wipe(sim)
  C_Timer.After(0.5, refresh)
end

local function build()
  local W, H = LEFT_W + STAT_W + 10, 38 + 56 + #SLOTS * (ROW_H + 1) + 30
  win = UI.Window("RajneeArmoryFrame", W, H, {title = "Armory", sub = "Todo tu equipo por hueco · clic en una pieza para probarla", icon = "Interface\\Icons\\INV_Chest_Cloth_17", db = DB})
  -- cabecera de la lista
  local OX = STAT_W + 8 -- la lista va a la derecha; las estadísticas, a la izquierda
  local hd = UI.Text(win.body, 10, true, C.dim); hd:SetPoint("TOPLEFT", OX + 8, -10); hd:SetText("HUECO                    PUESTO      MOCHILA Y BANCO  (B banco, 2 otro hueco)")
  local dh = UI.Text(win.body, 10, true, {0.4, 0.7, 1}); dh:SetPoint("TOPLEFT", OX + 4 + WISH_X, -10); dh:SetText("DESEADOS")
  local reset = UI.Button(win.body, "Quitar pruebas", 110, 20, 10); reset:SetPoint("TOPLEFT", OX + LEFT_W - 116, -6)
  reset:SetScript("OnClick", function() wipe(sim); refresh() end)
  -- añadir piezas deseadas: enlace (Shift+clic en cualquier objeto con la caja activa), arrastrar, número o nombre
  local ab = CreateFrame("EditBox", nil, win.body, "InputBoxTemplate"); ab:SetSize(260, 20); ab:SetPoint("TOPLEFT", OX + 14, -30); ab:SetAutoFocus(false)
  local ph = UI.Text(ab, 11, false, C.dim); ph:SetPoint("LEFT", 2, 0); ph:SetText("Añadir deseado: Shift+clic, arrastrar, nº o nombre")
  ab:SetScript("OnTextChanged", function(self) ph:SetShown(self:GetText() == "" and not self:HasFocus()) end)
  ab:SetScript("OnEditFocusGained", function() ph:Hide() end)
  ab:SetScript("OnEditFocusLost", function(self) ph:SetShown(self:GetText() == "") end)
  ab:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus(); win.results:Hide() end)
  local function addWish(id)
    if not id then return end
    for _, v in ipairs(CDB.wish) do if v == id then RT:Print("ya está en deseados."); return end end
    local ok, _, _, _, loc = pcall(GIII, id)
    if not (ok and FITS[loc or ""]) then RT:Print("eso no es una pieza de equipo."); return end
    table.insert(CDB.wish, id)
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    ab:SetText(""); ab:ClearFocus(); win.results:Hide(); refresh()
  end
  win.addWish = addWish
  local function submit()
    local t = (ab:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if t == "" then return end
    local id = idOf(t) or tonumber(t) or tonumber(t:match("item=(%d+)"))
    if id then addWish(id); return end
    local cached = GII(t); if cached then addWish(idOf(select(2, GII(t)))); return end
    win.search(t)
  end
  ab:SetScript("OnEnterPressed", submit)
  ab:SetScript("OnReceiveDrag", function() local kind, id = GetCursorInfo(); if kind == "item" then ClearCursor(); addWish(id) end end)
  ab:SetScript("OnMouseUp", function(self) local kind, id = GetCursorInfo(); if kind == "item" then ClearCursor(); addWish(id) end end)
  -- Shift+clic en un objeto mientras la caja está activa (o justo después de usarla)
  local armedUntil = 0
  ab:HookScript("OnEditFocusGained", function() armedUntil = GetTime() + 30 end)
  local function grab(link)
    if type(link) ~= "string" or not link:find("item:") then return end
    if not (ab:HasFocus() or GetTime() < armedUntil) then return end
    if not (IsModifiedClick and IsModifiedClick("CHATLINK")) and not IsShiftKeyDown() then return end
    ab:SetText(link); submit(); armedUntil = 0
  end
  if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", grab) end
  if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", grab) end
  if HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", grab) end
  local ad = UI.Button(win.body, "Añadir", 60, 20, 10); ad:SetPoint("LEFT", ab, "RIGHT", 6, 0); ad:SetScript("OnClick", submit)
  -- resultados de búsqueda por nombre
  win.results = CreateFrame("Frame", nil, win, "BackdropTemplate"); win.results:SetPoint("TOPLEFT", ab, "BOTTOMLEFT", -6, -2); win.results:SetSize(330, 10)
  win.results:SetFrameStrata("DIALOG"); UI.Solid(win.results, "BACKGROUND", {0.06, 0.05, 0.05}, 0.97):SetAllPoints(); UI.Border(win.results, C.line)
  win.results.rows = {}; win.results:Hide()
  win.search = function(q)
    local hits = RT.ItemDB and RT.ItemDB.search(q, 10) or {}
    local res = win.results
    for _, r in ipairs(res.rows) do r:Hide() end
    if #hits == 0 then RT:Print("no encuentro «" .. q .. "». Prueba con Shift+clic en el objeto (desde el chat, la lista del addon de BiS o la subasta) o con su número."); res:Hide(); return end
    for j, h in ipairs(hits) do
      local r = res.rows[j]
      if not r then
        r = CreateFrame("Button", nil, res); r:SetHeight(22); r:SetPoint("LEFT", 4, 0); r:SetPoint("RIGHT", -4, 0)
        local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.1)
        r.ic = r:CreateTexture(nil, "ARTWORK"); r.ic:SetSize(18, 18); r.ic:SetPoint("LEFT", 2, 0)
        r.t = UI.Text(r, 11, false); r.t:SetPoint("LEFT", 24, 0); r.t:SetPoint("RIGHT", -4, 0); r.t:SetJustifyH("LEFT")
        res.rows[j] = r
      end
      r:ClearAllPoints(); r:SetPoint("TOPLEFT", 4, -4 - (j - 1) * 22); r:SetPoint("RIGHT", res, "RIGHT", -4, 0)
      local ok, _, _, _, _, icon = pcall(GIII, h.id)
      r.ic:SetTexture(ok and icon or nil); r.t:SetText(h.name)
      r:SetScript("OnClick", function() addWish(h.id) end)
      r:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. h.id); GameTooltip:Show() end)
      r:SetScript("OnLeave", function() GameTooltip:Hide() end)
      r:Show()
    end
    res:SetHeight(8 + #hits * 22); res:Show()
  end
  -- basura
  win.junkBtn = UI.Button(win.body, "Basura (0)", 100, 20, 10); win.junkBtn:SetPoint("TOPLEFT", OX + LEFT_W - 106, -30)
  win.junkBtn:SetScript("OnClick", function() if win.junk:IsShown() then win.junk:Hide() else win.junk:Show(); win.renderJunk() end end)
  win.junkBtn:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Basura", 1, 1, 1); GameTooltip:AddLine("Clic derecho en cualquier pieza de la lista para marcarla. Aquí ves todas con lo que más te conviene hacer: vender, subastar o desencantar.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
  win.junkBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local jk = CreateFrame("Frame", "RajneeArmoryJunk", win)
  jk:SetSize(340, 460); jk:SetPoint("TOPRIGHT", win, "TOPRIGHT", -8, -94); jk:SetFrameStrata("DIALOG")
  UI.Solid(jk, "BACKGROUND", C.bg or {0.08, 0.07, 0.06}, 0.97):SetAllPoints(); UI.Border(jk, C.line)
  local jt = UI.Text(jk, 14, true); jt:SetPoint("TOPLEFT", 12, -10); jt:SetText("Basura")
  local jc = CreateFrame("Button", nil, jk, "UIPanelCloseButton"); jc:SetPoint("TOPRIGHT", 2, 2); jc:SetScript("OnClick", function() jk:Hide() end)
  jk.list = UI.Scroll(jk); jk.list:SetPoint("TOPLEFT", 0, -34); jk.list:SetPoint("BOTTOMRIGHT", 0, 64)
  jk.sum = UI.Text(jk, 11, false, C.dim); jk.sum:SetPoint("BOTTOMLEFT", 12, 40); jk.sum:SetPoint("RIGHT", -12, 0); jk.sum:SetJustifyH("LEFT")
  jk.sell = UI.Button(jk, "Vender aquí las de tienda", 200, 22, 10); jk.sell:SetPoint("BOTTOMLEFT", 10, 10)
  jk.rows = {}
  jk:Hide()
  win.junk = jk
  for i = 1, #SLOTS do
    local r = CreateFrame("Frame", nil, win.body)
    r:SetSize(LEFT_W - 8, ROW_H); r:SetPoint("TOPLEFT", OX + 4, -56 - (i - 1) * (ROW_H + 1))
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
    r.label = UI.Text(r, 11, true, C.dim); r.label:SetPoint("LEFT", 8, 0)
    -- lo que llevas: con fondo propio
    r.eqbg = UI.Solid(r, "BORDER", C.accent, 0.18); r.eqbg:SetPoint("TOPLEFT", 110, 0); r.eqbg:SetPoint("BOTTOMLEFT", 110, 0); r.eqbg:SetWidth(ICON + 12)
    r.eq = itemButton(r); r.eq:SetPoint("LEFT", 116, 0); r.eq:SetScript("OnEnter", showTip)
    r.cand = {}
    r.wishBtns = {}
    local wbg = UI.Solid(r, "BORDER", {0.4, 0.7, 1}, 0.06); wbg:SetPoint("TOPLEFT", WISH_X - 6, 0); wbg:SetPoint("BOTTOMRIGHT", 0, 0)
    r.more = UI.Text(r, 11, true, C.dim)
    rows[i] = r
  end
  -- estadísticas
  win.stats = CreateFrame("Frame", nil, win.body)
  win.stats:SetPoint("TOPLEFT", 4, -4); win.stats:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMLEFT", STAT_W + 4, 200)
  UI.Solid(win.stats, "BACKGROUND", C.panel, 0.7):SetAllPoints()
  local st = UI.Text(win.stats, 14, true); st:SetPoint("TOPLEFT", 10, -6); st:SetText("Estadísticas")
  win.statHead = UI.Text(win.stats, 11, true, C.dim); win.statHead:SetPoint("TOPRIGHT", -10, -9)
  win.gameHit = UI.Text(win.stats, 11, false, C.dim); win.gameHit:SetPoint("BOTTOMLEFT", 10, 8); win.gameHit:SetPoint("RIGHT", -10, 0); win.gameHit:SetJustifyH("LEFT")
  win.talentLine = UI.Text(win.stats, 11, false, C.dim); win.talentLine:SetPoint("BOTTOMLEFT", win.gameHit, "TOPLEFT", 0, 4); win.talentLine:SetPoint("RIGHT", -110, 0); win.talentLine:SetJustifyH("LEFT"); win.talentLine:SetWordWrap(true)
  -- golpe extra a mano
  local mh = CreateFrame("EditBox", nil, win.stats, "InputBoxTemplate"); mh:SetSize(40, 20); mh:SetPoint("BOTTOMRIGHT", -12, 26); mh:SetAutoFocus(false)
  local ml = UI.Text(win.stats, 11, false, C.dim); ml:SetPoint("RIGHT", mh, "LEFT", -8, 0); ml:SetText("Golpe a mano %")
  mh:SetText(CDB.manualHit and num(CDB.manualHit) or "0")
  local function saveHit(self) local t = (self:GetText() or ""):gsub(",", "."); CDB.manualHit = tonumber(t) or 0; self:ClearFocus(); refresh() end
  mh:SetScript("OnEnterPressed", saveHit); mh:SetScript("OnEditFocusLost", saveHit)
  mh:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Golpe extra a mano", 1, 1, 1); GameTooltip:AddLine("Se suma al golpe total: por si algún talento, buff o racial no lo leo solo.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
  mh:SetScript("OnLeave", function() GameTooltip:Hide() end)
  win.statRows = {}
  -- conjuntos
  local gs = CreateFrame("Frame", nil, win.body)
  gs:SetPoint("TOPLEFT", win.stats, "BOTTOMLEFT", 0, -6); gs:SetPoint("BOTTOMRIGHT", win.body, "BOTTOMLEFT", STAT_W + 4, 28)
  UI.Solid(gs, "BACKGROUND", C.panel, 0.7):SetAllPoints()
  local gt = UI.Text(gs, 12, true); gt:SetPoint("TOPLEFT", 8, -6); gt:SetText("Conjuntos guardados")
  local eb = CreateFrame("EditBox", nil, gs, "InputBoxTemplate"); eb:SetSize(170, 20); eb:SetPoint("TOPLEFT", 14, -26); eb:SetAutoFocus(false)
  local sv = UI.Button(gs, "Guardar", 90, 20, 10); sv:SetPoint("LEFT", eb, "RIGHT", 8, 0)
  sv:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Guardar conjunto", 1, 1, 1); GameTooltip:AddLine("Guarda lo que ves ahora (lo que llevas más las piezas que estés probando) con este nombre.", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
  sv:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local function doSave() saveSet(eb:GetText()); eb:SetText(""); eb:ClearFocus(); refresh() end
  sv:SetScript("OnClick", doSave); eb:SetScript("OnEnterPressed", doSave)
  win.setRows = {}
  for j = 1, 6 do
    local sr = CreateFrame("Frame", nil, gs); sr:SetHeight(22); sr:SetPoint("TOPLEFT", 8, -52 - (j - 1) * 24); sr:SetPoint("RIGHT", -8, 0)
    sr.t = UI.Text(sr, 11, true); sr.t:SetPoint("LEFT", 4, 0); sr.t:SetPoint("RIGHT", -170, 0); sr.t:SetJustifyH("LEFT")
    local del = UI.Button(sr, "Borrar", 52, 18, 9); del:SetPoint("RIGHT")
    local eq = UI.Button(sr, "Ponerme", 60, 18, 9); eq:SetPoint("RIGHT", del, "LEFT", -4, 0)
    local ld = UI.Button(sr, "Probar", 50, 18, 9); ld:SetPoint("RIGHT", eq, "LEFT", -4, 0)
    ld:SetScript("OnClick", function() loadSet(sr.name) end)
    eq:SetScript("OnClick", function() equipSet(sr.name) end)
    del:SetScript("OnClick", function() CDB.sets[sr.name] = nil; refresh() end)
    sr.ld, sr.eq, sr.del = ld, eq, del
    win.setRows[j] = sr
  end
  win.foot = UI.Footer(win, 24)
  win:SetScript("OnShow", refresh)
  win:HookScript("OnHide", function() win.results:Hide() end)
  win.renderJunk = function() local ok, err = pcall(renderJunk); if not ok then RT:Print("basura: " .. tostring(err)) end end
end

local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Armory = {toggle = toggle, stats = stats, isJunk = function(id) return isJunk(id) end}

SLASH_RAJNEEARMORY1 = "/armory"
SlashCmdList.RAJNEEARMORY = function(msg)
  if (msg or ""):lower():find("talent") then debugTalents(); return end
  if (msg or ""):lower():find("db") then
    RT.ItemDB.rebuild()
    local n, parts = RT.ItemDB.info()
    RT:Print(("buscador de objetos: %d objetos con nombre, sacados de: %s"):format(n, #parts > 0 and table.concat(parts, ", ") or "ningún addon"))
    return
  end
  toggle()
end

local ev = CreateFrame("Frame")
for _, e in ipairs({"BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "GET_ITEM_INFO_RECEIVED", "MERCHANT_SHOW", "MERCHANT_CLOSED"}) do pcall(ev.RegisterEvent, ev, e) end
local pend, bankOpen
ev:SetScript("OnEvent", function(_, e)
  if e == "BANKFRAME_OPENED" then bankOpen = true; C_Timer.After(0.5, function() pcall(scanBank); refresh() end); return end
  if e == "PLAYERBANKSLOTS_CHANGED" or (e == "BAG_UPDATE_DELAYED" and bankOpen and BankFrame and BankFrame:IsShown()) then C_Timer.After(0.3, function() pcall(scanBank) end) end
  if e == "GET_ITEM_INFO_RECEIVED" then wipe(cache) end
  if win and win:IsShown() and not pend then pend = true; C_Timer.After(0.3, function() pend = false; refresh() end) end
end)

RajneeToolsDB = RajneeToolsDB or {}
RajneeToolsDB.armory = RajneeToolsDB.armory or {}
DB = RajneeToolsDB.armory
RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.armory = RajneeCharDB.armory or {}
CDB = RajneeCharDB.armory
CDB.sets = CDB.sets or {}
CDB.junk = CDB.junk or {}
CDB.wish = CDB.wish or {}
end)
