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
  {"shit", "Golpe con hechizos", "%"}, {"hit", "Golpe", "%"}, {"scrit", "Crítico con hechizos", "%"}, {"crit", "Crítico", "%"},
  {"int", "Intelecto"}, {"sta", "Aguante"}, {"spi", "Espíritu"}, {"str", "Fuerza"}, {"agi", "Agilidad"}, {"armor", "Armadura"},
  {"sp", "Poder con hechizos"}, {"sp_fire", "Daño de Fuego"}, {"sp_frost", "Daño de Escarcha"}, {"sp_arcane", "Daño Arcano"},
  {"sp_shadow", "Daño de Sombras"}, {"sp_nature", "Daño de Naturaleza"}, {"sp_holy", "Daño Sagrado"}, {"heal", "Sanación"},
  {"mp5", "Maná cada 5 s"}, {"pen", "Penetración de hechizos"}, {"ap", "Poder de ataque"}, {"def", "Defensa"},
  {"r_fire", "Resist. Fuego"}, {"r_frost", "Resist. Escarcha"}, {"r_arcane", "Resist. Arcana"}, {"r_shadow", "Resist. Sombras"}, {"r_nature", "Resist. Naturaleza"},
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
local SCHOOL_ES = {arcane = "Arcano", fire = "Fuego", frost = "Escarcha", shadow = "Sombras", nature = "Naturaleza", holy = "Sagrado", all = "todo"}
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
              if not schools then v = lt:match("chance to hit with spells by ([%d%.]+)%%"); if v then schools = "all" end end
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
      end
    end
  end
  return out, found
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
local ROW_H, ICON, LEFT_W, STAT_W = 36, 30, 690, 320
local refresh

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
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end
local function paintButton(b, link, where)
  b.link = link
  if not link then b.ic:SetTexture(nil); b.q:SetColorTexture(0, 0, 0, 0); b.tag:SetText(""); return end
  local ok, _, _, _, _, icon = pcall(GIII, link)
  b.ic:SetTexture(ok and icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  local _, _, quality = GII(link)
  local qc = UI.Q[quality or 1] or UI.Q[1]
  b.q:SetColorTexture(qc[1], qc[2], qc[3], 0.9)
  b.tag:SetText(where == "banco" and "B" or where == "otro hueco" and "2" or "")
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
  if not self.link then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  pcall(GameTooltip.SetHyperlink, GameTooltip, self.link)
  if self.vs ~= nil then
    local d = deltaLines(stats(self.vs or nil), stats(self.link))
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(self.vs and "Comparado con lo que llevas:" or "Ahora no llevas nada en este hueco:", 1, 0.82, 0.3)
    if #d == 0 then GameTooltip:AddLine("sin cambios en estadísticas", 0.6, 0.6, 0.6) end
    for _, l in ipairs(d) do GameTooltip:AddDoubleLine(l[1], fmtDelta(l[2], l[3])) end
    if self.where then GameTooltip:AddLine("En: " .. self.where, 0.6, 0.6, 0.6) end
    GameTooltip:AddLine(self.isSim and "Clic: volver a lo que llevas" or "Clic: probar esta pieza", 0.5, 0.8, 1)
    GameTooltip:AddLine("Alt+clic: ver en el chat qué estadísticas leo", 0.5, 0.5, 0.5)
  end
  GameTooltip:Show()
end

local function render()
  local inv = inventory()
  local maxCand = math.floor((LEFT_W - 150 - 14) / (ICON + 4))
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
      b:SetScript("OnClick", function() if IsAltKeyDown() then debugItem(c.link) return end if sim[slot] == c.link then sim[slot] = nil else sim[slot] = c.link end; refresh() end)
      b:Show(); shown = j
    end
    r.more:SetText(#d.list > maxCand and ("+" .. (#d.list - maxCand)) or (#d.list == 0 and "|cff5a5550nada más|r" or ""))
    r.more:ClearAllPoints(); r.more:SetPoint("LEFT", r.eq, "RIGHT", 18 + shown * (ICON + 4), 0)
    r.bg:SetColorTexture(1, 1, 1, changed and 0.06 or ((i % 2 == 0) and 0.02 or 0))
  end
  -- estadísticas
  local a, b = totals(inv, false), totals(inv, true)
  local any = next(sim) ~= nil
  local n = 0
  for _, st in ipairs(STATS) do
    local va, vb = a[st[1]] or 0, b[st[1]] or 0
    if va ~= 0 or vb ~= 0 or st[1] == "shit" then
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
  local th = talentHit()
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
    l.n:SetText("|cff66e673Golpe total|r" .. (sch ~= "all" and (" · " .. SCHOOL_ES[sch]) or ""))
    l.a:SetText(num(va) .. "%"); l.b:SetText(any and (num(vb) .. "%") or ""); l.d:SetText(any and fmtDelta(vb - va, "%") or "")
    l:Show()
  end
  for j = n + 1, #win.statRows do win.statRows[j]:Hide() end
  local _, found = talentHit()
  win.talentLine:SetText((#found > 0 and ("Talentos: " .. table.concat(found, " · ")) or "Talentos: no veo ninguno que dé golpe") .. (manual ~= 0 and ("  ·  a mano: " .. num(manual) .. "%") or ""))
  win.statHead:SetText(any and "Llevas      Prueba     Dif." or "Llevas")
  local gm = GetSpellHitModifier and GetSpellHitModifier()
  win.gameHit:SetText(gm and ("El juego te da |cffffffff%s%%|r de golpe con hechizos por equipo y talentos"):format(gm) or "")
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
  local W, H = LEFT_W + STAT_W + 10, 38 + 30 + #SLOTS * (ROW_H + 1) + 30
  win = UI.Window("RajneeArmoryFrame", W, H, {title = "Armory", sub = "Todo tu equipo por hueco · clic en una pieza para probarla", icon = "Interface\\Icons\\INV_Chest_Cloth_17", db = DB})
  -- cabecera de la lista
  local OX = STAT_W + 8 -- la lista va a la derecha; las estadísticas, a la izquierda
  local hd = UI.Text(win.body, 10, true, C.dim); hd:SetPoint("TOPLEFT", OX + 8, -10); hd:SetText("HUECO                    PUESTO      EN LA MOCHILA Y EL BANCO  (B = banco, 2 = del otro hueco)")
  local reset = UI.Button(win.body, "Quitar pruebas", 110, 20, 10); reset:SetPoint("TOPLEFT", OX + LEFT_W - 116, -6)
  reset:SetScript("OnClick", function() wipe(sim); refresh() end)
  for i = 1, #SLOTS do
    local r = CreateFrame("Frame", nil, win.body)
    r:SetSize(LEFT_W - 8, ROW_H); r:SetPoint("TOPLEFT", OX + 4, -30 - (i - 1) * (ROW_H + 1))
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
    r.label = UI.Text(r, 11, true, C.dim); r.label:SetPoint("LEFT", 8, 0)
    -- lo que llevas: con fondo propio
    r.eqbg = UI.Solid(r, "BORDER", C.accent, 0.18); r.eqbg:SetPoint("TOPLEFT", 110, 0); r.eqbg:SetPoint("BOTTOMLEFT", 110, 0); r.eqbg:SetWidth(ICON + 12)
    r.eq = itemButton(r); r.eq:SetPoint("LEFT", 116, 0); r.eq:SetScript("OnEnter", showTip)
    r.cand = {}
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
  local function saveHit(self) CDB.manualHit = tonumber((self:GetText() or ""):gsub(",", ".")) or 0; self:ClearFocus(); refresh() end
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
end

local function toggle()
  if not win then build() end
  if win:IsShown() then win:Hide() else win:Show() end
end
RT.Armory = {toggle = toggle, stats = stats}

SLASH_RAJNEEARMORY1 = "/armory"
SlashCmdList.RAJNEEARMORY = toggle

local ev = CreateFrame("Frame")
for _, e in ipairs({"BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "GET_ITEM_INFO_RECEIVED"}) do pcall(ev.RegisterEvent, ev, e) end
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
end)
