-- Módulo de Rajnee Tools (generado a partir del addon independiente)
local RT = RajneeTools
RT:ModuleBody("grimorio", function()
-- Grimorio: valoración de objetos estilo Pawn + exportación del personaje
local DB
local TAG = "|cff9f7fffGrimorio|r"

-------------------------------------------------------------------------------
-- Pesos (1 punto de daño de hechizos = 1)
-------------------------------------------------------------------------------
local WEIGHTS = {
  frost  = {sp = 1, school = "Frost",  int = 0.35, spi = 0.30, sta = 0.10, crit = 8, hit = 9, mp5 = 0.6, dps = 0.8},
  arcane = {sp = 1, school = "Arcane", int = 0.65, spi = 0.20, sta = 0.10, crit = 8, hit = 9, mp5 = 0.7, dps = 0.8},
  fire   = {sp = 1, school = "Fire",   int = 0.45, spi = 0.20, sta = 0.10, crit = 9, hit = 9, mp5 = 0.6, dps = 0.8},
}
local SPEC_ES = {frost = "Escarcha", arcane = "Arcano", fire = "Fuego"}
local detect
local lastDetect = 0
-- nombre para mostrar: Arcano/Fuego si es un híbrido con 10+ puntos en Fuego
local function specLabel(sp)
  if sp == "arcane" and DB and DB.hybrid == "fire" then return "Arcano/Fuego" end
  if sp == "fire" and DB and DB.hybrid == "arcane" then return "Fuego/Arcano" end
  return SPEC_ES[sp] or sp
end

local function weights()
  local sp = DB and DB.spec or "auto"
  if sp == "auto" then
    -- si al entrar los talentos aún no estaban cargados, vuelve a mirar (como mucho cada 15 s)
    if DB and detect and (not DB.detected or DB.zeroPts) and GetTime and GetTime() - lastDetect > 15 then detect() end
    sp = (DB and DB.detected) or "arcane"
  end
  local w = {}
  for k, v in pairs(WEIGHTS[sp] or WEIGHTS.arcane) do w[k] = v end
  if DB and DB.hybrid and DB.hybrid ~= sp then w.school2 = WEIGHTS[DB.hybrid] and WEIGHTS[DB.hybrid].school end
  for k, v in pairs((DB and DB.custom and DB.custom[sp]) or {}) do w[k] = v end
  return w, sp
end

-------------------------------------------------------------------------------
-- Leer líneas de tooltip (API moderna, o tooltip oculto como respaldo)
-------------------------------------------------------------------------------
local scanTT = CreateFrame("GameTooltip", "GrimorioScanTT", nil, "GameTooltipTemplate")
scanTT:SetOwner(WorldFrame, "ANCHOR_NONE")
local function fromData(data)
  if not data or not data.lines then return end
  local t = {}
  for _, l in ipairs(data.lines) do
    local s = l.leftText
    if s and s ~= "" then
      if l.rightText and l.rightText ~= "" then s = s .. " | " .. l.rightText end
      t[#t + 1] = s
    end
  end
  return t
end
local function scanWith(method, ...)
  scanTT:ClearLines()
  if not scanTT[method] then return {} end
  scanTT[method](scanTT, ...)
  local t = {}
  for i = 1, scanTT:NumLines() do
    local l, r = _G["GrimorioScanTTTextLeft" .. i], _G["GrimorioScanTTTextRight" .. i]
    local s = l and l:GetText()
    if s and s ~= "" then
      local rs = r and r:IsShown() and r:GetText()
      t[#t + 1] = (rs and rs ~= "") and (s .. " | " .. rs) or s
    end
  end
  return t
end
local TI = C_TooltipInfo
local function linesInv(slot)
  if TI and TI.GetInventoryItem then local d = fromData(TI.GetInventoryItem("player", slot)); if d then return d end end
  return scanWith("SetInventoryItem", "player", slot)
end
local function linesBag(b, s)
  if TI and TI.GetBagItem then local d = fromData(TI.GetBagItem(b, s)); if d then return d end end
  return scanWith("SetBagItem", b, s)
end
local function linesLink(link)
  if TI and TI.GetHyperlink then local d = fromData(TI.GetHyperlink(link)); if d then return d end end
  return scanWith("SetHyperlink", link)
end

-------------------------------------------------------------------------------
-- Stats de un objeto a partir de su tooltip
-------------------------------------------------------------------------------
local STATWORD = {Intellect = "int", Spirit = "spi", Stamina = "sta"}
local function parse(lines)
  local st = {}
  local function add(k, v) st[k] = (st[k] or 0) + (tonumber(v) or 0) end
  for _, raw in ipairs(lines or {}) do
    local s = raw:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if not s:find("^Set:") and not s:find("^%(%d") or s:find("damage per second") then
      local n, w = s:match("^%+(%d+) (%a+)$")
      if n and STATWORD[w] then add(STATWORD[w], n) end
      if s:find("^Enchanted:") then
        for w2, n2 in s:gmatch("(%a+) %+(%d+)") do if STATWORD[w2] then add(STATWORD[w2], n2) end end
        for n2, w2 in s:gmatch("%+(%d+) (%a+)") do if STATWORD[w2] then add(STATWORD[w2], n2) end end
        local sp2 = s:match("Spell Power %+(%d+)") or s:match("%+(%d+) Spell Power") or s:match("Spell Damage %+(%d+)")
        if sp2 then add("sp", sp2) end
      end
      local v = s:match("Increases damage and healing done by magical spells and effects by up to (%d+)")
             or s:match("damage done by up to (%d+) for all magical spells")
             or s:match("^%+(%d+) Spell Power") or s:match("^%+(%d+) Spell Damage")
      if v then add("sp", v) end
      local school, sv = s:match("Increases damage done by (%a+) spells and effects by up to (%d+)")
      if not school then sv, school = s:match("^%+(%d+) (%a+) Spell Damage") end
      if school and sv then add("sch_" .. school, sv) end
      v = s:match("critical strike with spells by ([%d%.]+)%%") or s:match("chance to get a critical strike by ([%d%.]+)%%"); if v then add("crit", v) end
      v = s:match("chance to hit with spells by ([%d%.]+)%%") or s:match("chance to hit by ([%d%.]+)%%"); if v then add("hit", v) end
      v = s:match("Restores (%d+) [Mm]ana per 5 sec"); if v then add("mp5", v) end
      v = s:match("%((%d+%.?%d*) damage per second%)"); if v then add("dps", v) end
      if s:find("| Wand$") or s == "Wand" then st.wand = true end
    end
  end
  return st
end
local function value(st, w)
  local v = (st.sp or 0) * w.sp + (st["sch_" .. w.school] or 0) * w.sp
  if w.school2 then v = v + (st["sch_" .. w.school2] or 0) * w.sp * 0.5 end
  v = v + (st.int or 0) * w.int + (st.spi or 0) * w.spi + (st.sta or 0) * w.sta
  v = v + (st.crit or 0) * w.crit + (st.hit or 0) * w.hit + (st.mp5 or 0) * w.mp5 + (st.wand and (st.dps or 0) * w.dps or 0)
  return v
end

-------------------------------------------------------------------------------
-- Qué puede llevar un mago y en qué hueco
-------------------------------------------------------------------------------
local SLOTS = {
  INVTYPE_HEAD = {1}, INVTYPE_NECK = {2}, INVTYPE_SHOULDER = {3}, INVTYPE_CHEST = {5}, INVTYPE_ROBE = {5},
  INVTYPE_WAIST = {6}, INVTYPE_LEGS = {7}, INVTYPE_FEET = {8}, INVTYPE_WRIST = {9}, INVTYPE_HAND = {10},
  INVTYPE_FINGER = {11, 12}, INVTYPE_TRINKET = {13, 14}, INVTYPE_CLOAK = {15},
  INVTYPE_WEAPON = {16}, INVTYPE_WEAPONMAINHAND = {16}, INVTYPE_2HWEAPON = {16}, INVTYPE_HOLDABLE = {17},
  INVTYPE_RANGED = {18}, INVTYPE_RANGEDRIGHT = {18},
}
local WEAPON_OK = {[7] = true, [15] = true, [10] = true, [19] = true} -- espada 1M, daga, bastón, varita
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo
local function canUse(id)
  local _, _, _, equipLoc, _, classID, subID = GetItemInfoInstant(id)
  if not SLOTS[equipLoc] then return false end
  if classID == 4 then return subID == 0 or subID == 1 end
  if classID == 2 then return WEAPON_OK[subID] == true end
  return false
end

local eqCache
local function equipped()
  if eqCache then return eqCache end
  local w = weights()
  eqCache = {}
  for slot = 1, 18 do
    local id = GetInventoryItemID("player", slot)
    if id then
      local st = parse(linesInv(slot))
      eqCache[slot] = {id = id, link = GetInventoryItemLink("player", slot), v = value(st, w), st = st}
    end
  end
  return eqCache
end

local function fmt(n) return (("%.1f"):format(n)):gsub("%.", ",") end

local function judge(tt, id, link, lines)
  if not id or not canUse(id) then return end
  local _, _, _, equipLoc = GetItemInfoInstant(id)
  local slots = SLOTS[equipLoc]
  local w, sp = weights()
  local mine = value(parse(lines or linesLink(link)), w)
  local eq = equipped()
  local cur, curName, worn = nil, nil, false
  for _, s in ipairs(slots) do
    local e = eq[s]
    if e and e.id == id then worn = true end
    local ev = e and e.v or 0
    if equipLoc == "INVTYPE_2HWEAPON" and s == 16 then ev = ev + ((eq[17] and eq[17].v) or 0) end
    if cur == nil or ev < cur then cur = ev; curName = e and e.link or "hueco vacío" end
  end
  if equipLoc ~= "INVTYPE_2HWEAPON" and slots[1] == 16 and eq[16] then
    local _, _, _, loc16 = GetItemInfoInstant(eq[16].id)
    if loc16 == "INVTYPE_2HWEAPON" then curName = curName .. " (a dos manos: suma una mano izquierda)" end
  end
  if equipLoc == "INVTYPE_HOLDABLE" and eq[16] then
    local _, _, _, loc16 = GetItemInfoInstant(eq[16].id)
    if loc16 == "INVTYPE_2HWEAPON" then cur = nil end
  end
  if DB.tooltip == false then return end
  -- una sola línea: Grimorio (spec): MEJORA/PEOR/IGUAL  · frente a lo que llevas
  local head = TAG .. " |cff8a8075(" .. specLabel(sp) .. ")|r "
  if worn then
    tt:AddLine(head .. "|cffaaaaaalo llevas puesto · " .. fmt(mine) .. "|r")
  elseif cur == nil then
    tt:AddLine(head .. "|cffaaaaaano cabe con tu arma a dos manos|r")
  else
    local d = mine - cur
    local req = select(5, GetItemInfo(id))
    local lvl = (req and req > UnitLevel("player")) and ("  |cffff9933(a nivel " .. req .. ")|r") or ""
    local verdict
    if d > 0.5 then verdict = "|cff33ff33MEJORA +" .. fmt(d) .. "|r"
    elseif d < -0.5 then verdict = "|cffff4444PEOR " .. fmt(d) .. "|r"
    else verdict = "|cffffff00IGUAL|r" end
    local vs = (curName or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
    tt:AddLine(head .. verdict .. lvl .. "  |cff8a8075vs " .. vs .. "|r")
  end
  tt:Show()
end

local function hookTooltips()
  local function ok(tt) return tt == GameTooltip or tt == ItemRefTooltip end
  if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if not ok(tt) or not data then return end
      local _, link = tt:GetItem()
      pcall(judge, tt, data.id, link, fromData(data))
    end)
  else
    local function f(tt) local _, link = tt:GetItem(); local id = link and tonumber(link:match("item:(%d+)")); if link then pcall(judge, tt, id, link) end end
    GameTooltip:HookScript("OnTooltipSetItem", f)
    ItemRefTooltip:HookScript("OnTooltipSetItem", f)
  end
end

-------------------------------------------------------------------------------
-- Especialización activa (árbol con más puntos)
-------------------------------------------------------------------------------
local function talentAt(t, i)
  if C_SpecializationInfo and C_SpecializationInfo.GetTalentInfo then
    local ok, info = pcall(C_SpecializationInfo.GetTalentInfo, {specializationIndex = t, talentIndex = i})
    if ok and type(info) == "table" and info.name then return info.name, info.tier, info.column, info.rank, info.maxRank end
  end
  if GetTalentInfo then
    local a = {GetTalentInfo(t, i)}
    if type(a[1]) == "string" then return a[1], a[3], a[4], a[5], a[6] end
    if type(a[2]) == "string" then return a[2], a[4], a[5], a[6] or a[7], a[7] end -- variante con id delante
  end
end
local function talents()
  local out, pts = {}, {0, 0, 0}
  local nt = (GetNumTalentTabs and GetNumTalentTabs()) or 3
  for t = 1, nt do
    local n = (GetNumTalents and GetNumTalents(t)) or 0
    for i = 1, n do
      local name, tier, col, rank, maxRank = talentAt(t, i)
      if name and tonumber(rank) and rank > 0 then
        out[#out + 1] = {tree = t, name = name, rank = rank, max = maxRank, tier = tier, col = col}
        pts[t] = (pts[t] or 0) + rank
      end
    end
    if n == 0 and GetTalentTabInfo then
      local a = {GetTalentTabInfo(t)}
      for k = 3, 6 do if type(a[k]) == "number" and a[k] > 0 and a[k] <= 61 then pts[t] = a[k]; break end end
    end
  end
  return out, pts
end
detect = function()
  lastDetect = GetTime and GetTime() or 0
  local ok, _, pts = pcall(talents)
  if not ok or not pts then return end
  local a, f, fr = pts[1] or 0, pts[2] or 0, pts[3] or 0
  if a + f + fr == 0 then DB.zeroPts = true; return end -- talentos aún sin cargar: no toco lo detectado
  DB.zeroPts = nil
  local best, key = a, "arcane"
  if f > best then best, key = f, "fire" end
  if fr > best then best, key = fr, "frost" end
  DB.detected = key
  -- híbrido: el segundo árbol con 10 o más puntos (p. ej. Arcano/Fuego)
  DB.hybrid = nil
  if key == "arcane" and f >= 10 and f >= fr then DB.hybrid = "fire"
  elseif key == "fire" and a >= 10 and a >= fr then DB.hybrid = "arcane"
  elseif key == "frost" and a >= 10 then DB.hybrid = "arcane" end
  eqCache = nil
end

-------------------------------------------------------------------------------
-- Exportación
-------------------------------------------------------------------------------
local CC = C_Container
local function bagSlots(b) if CC and CC.GetContainerNumSlots then return CC.GetContainerNumSlots(b) or 0 end return GetContainerNumSlots and GetContainerNumSlots(b) or 0 end
local function bagItem(b, s)
  if CC and CC.GetContainerItemInfo then local i = CC.GetContainerItemInfo(b, s); if i then return i.itemID, i.stackCount, i.hyperlink end return end
  local _, count, _, _, _, _, link, _, _, id = GetContainerItemInfo(b, s); return id, count, link
end
local SLOTNAME = {"Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Finger1", "Finger2", "Trinket1", "Trinket2", "Back", "MainHand", "OffHand", "Ranged", "Tabard"}

local function itemRow(id, count, link, lines)
  local name, _, quality, ilvl, req, _, _, _, equipLoc = GetItemInfo(link or id)
  local r = {id = id, name = name or (link and link:match("%[(.-)%]")), count = count, q = quality, ilvl = ilvl, req = req, loc = equipLoc ~= "" and equipLoc or nil}
  if lines then r.tip = lines end
  return r
end

local function readBags(from, to)
  local items = {}
  for b = from, to do
    for s = 1, bagSlots(b) do
      local id, count, link = bagItem(b, s)
      if id then
        local lines
        local _, _, _, equipLoc = GetItemInfoInstant(id)
        if equipLoc and equipLoc ~= "" then lines = linesBag(b, s) end
        local r = itemRow(id, count, link, lines); r.bag = b
        items[#items + 1] = r
      end
    end
  end
  return items
end

local function readSpells()
  local list = {}
  if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    for t = 1, C_SpellBook.GetNumSpellBookSkillLines() do
      local info = C_SpellBook.GetSpellBookSkillLineInfo(t)
      if info then
        for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
          local n, sub = C_SpellBook.GetSpellBookItemName(i, bank)
          if n then list[#list + 1] = {tab = info.name, name = n, rank = sub ~= "" and sub or nil} end
        end
      end
    end
  elseif GetNumSpellTabs then
    for t = 1, GetNumSpellTabs() do
      local tabName, _, offset, num = GetSpellTabInfo(t)
      for i = offset + 1, offset + num do
        local n, sub = GetSpellBookItemName(i, BOOKTYPE_SPELL or "spell")
        if n then list[#list + 1] = {tab = tabName, name = n, rank = sub ~= "" and sub or nil} end
      end
    end
  end
  return list
end

local function readSkills()
  local list = {}
  if GetNumSkillLines then
    for i = 1, GetNumSkillLines() do
      local name, isHeader, _, rank, _, mod, max = GetSkillLineInfo(i)
      if name and not isHeader then list[#list + 1] = {name = name, rank = rank, mod = mod, max = max} end
    end
  elseif GetProfessions then
    for _, idx in ipairs({GetProfessions()}) do
      if idx then local name, _, rank, max = GetProfessionInfo(idx); list[#list + 1] = {name = name, rank = rank, max = max} end
    end
  end
  return list
end

local function readRep()
  local list = {}
  if C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex then
    for i = 1, C_Reputation.GetNumFactions() do
      local f = C_Reputation.GetFactionDataByIndex(i)
      if f and not f.isHeader then list[#list + 1] = {name = f.name, standing = f.reaction, value = f.currentStanding, min = f.currentReactionThreshold, max = f.nextReactionThreshold} end
    end
  elseif GetNumFactions then
    for i = 1, GetNumFactions() do
      local name, _, standing, bmin, bmax, val, _, _, isHeader, _, hasRep = GetFactionInfo(i)
      if name and (not isHeader or hasRep) then list[#list + 1] = {name = name, standing = standing, value = val, min = bmin, max = bmax} end
    end
  end
  return list
end

-- Recetas: se guardan cada vez que abres la ventana de una profesión
local function saveRecipes()
  DB.recipes = DB.recipes or {}
  if C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs and C_TradeSkillUI.GetBaseProfessionInfo then
    local p = C_TradeSkillUI.GetBaseProfessionInfo()
    local prof = p and p.professionName
    if prof then
      local t = {}
      for _, rid in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
        local r = C_TradeSkillUI.GetRecipeInfo(rid)
        if r and r.learned then t[#t + 1] = {name = r.name, diff = r.relativeDifficulty} end
      end
      if #t > 0 then DB.recipes[prof] = {time = time(), list = t} end
    end
  end
  if GetNumTradeSkills and GetTradeSkillLine then
    local prof = GetTradeSkillLine()
    if prof and prof ~= "UNKNOWN" then
      local t = {}
      for i = 1, GetNumTradeSkills() do
        local n, kind = GetTradeSkillInfo(i)
        if n and kind ~= "header" and kind ~= "subheader" then t[#t + 1] = {name = n, diff = kind} end
      end
      if #t > 0 then DB.recipes[prof] = {time = time(), list = t} end
    end
  end
  if GetNumCrafts and GetCraftDisplaySkillLine then
    local prof = GetCraftDisplaySkillLine()
    if prof then
      local t = {}
      for i = 1, GetNumCrafts() do
        local n, _, kind = GetCraftInfo(i)
        if n and kind ~= "header" then t[#t + 1] = {name = n, diff = kind} end
      end
      if #t > 0 then DB.recipes[prof] = {time = time(), list = t} end
    end
  end
end

-- Quests: completadas (por id) y registro actual con objetivos
local function readQuestsDone()
  local ids = {}
  if C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs then
    for _, id in ipairs(C_QuestLog.GetAllCompletedQuestIDs() or {}) do ids[#ids + 1] = id end
  elseif GetQuestsCompleted then
    local t = {}; GetQuestsCompleted(t)
    for id in pairs(t) do ids[#ids + 1] = id end
  end
  table.sort(ids)
  return ids
end
local function readQuestLog()
  local list, zone = {}, nil
  pcall(function() if ExpandQuestHeader then ExpandQuestHeader(0) end end)
  local modern = C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo
  local n = modern and C_QuestLog.GetNumQuestLogEntries() or (GetNumQuestLogEntries and GetNumQuestLogEntries()) or 0
  for i = 1, n do
    local title, level, isHeader, qid, complete
    if modern then
      local info = C_QuestLog.GetInfo(i)
      if info then title, level, isHeader, qid = info.title, info.level, info.isHeader, info.questID end
      complete = qid and C_QuestLog.IsComplete and C_QuestLog.IsComplete(qid) or false
    else
      local _, comp, id, h
      title, level, _, h, _, comp, _, id = GetQuestLogTitle(i)
      isHeader, qid, complete = h, id, comp == 1 or comp == true
    end
    if isHeader then zone = title
    elseif title then
      local q = {id = qid, title = title, level = level, zone = zone, complete = complete and true or false, obj = {}}
      if modern and qid and C_QuestLog.GetQuestObjectives then
        for _, o in ipairs(C_QuestLog.GetQuestObjectives(qid) or {}) do q.obj[#q.obj + 1] = (o.finished and "[x] " or "[ ] ") .. (o.text or "") end
      elseif GetNumQuestLeaderBoards then
        for j = 1, (GetNumQuestLeaderBoards(i) or 0) do local t, _, done = GetQuestLogLeaderBoard(j, i); q.obj[#q.obj + 1] = (done and "[x] " or "[ ] ") .. (t or "") end
      end
      list[#list + 1] = q
    end
  end
  return list
end

local function snapshot(quiet)
  local out = {time = time(), date = date("%Y-%m-%d %H:%M"), errors = {}}
  local function try(key, fn) local ok, res = pcall(fn); if ok then out[key] = res else out.errors[key] = tostring(res) end end
  try("char", function()
    local _, class = UnitClass("player")
    return {name = UnitName("player"), level = UnitLevel("player"), class = class, race = select(2, UnitRace("player")), money = GetMoney(), realm = GetRealmName(), spec = DB.detected}
  end)
  try("stats", function()
    local s = {}
    for i, k in ipairs({"str", "agi", "sta", "int", "spi"}) do s[k] = select(2, UnitStat("player", i)) end
    s.health, s.mana = UnitHealthMax("player"), UnitPowerMax("player", 0)
    s.spellCrit = GetSpellCritChance and GetSpellCritChance(5)
    s.spellHit = GetSpellHitModifier and GetSpellHitModifier()
    if GetSpellBonusDamage then s.spFrost, s.spArcane, s.spFire = GetSpellBonusDamage(5), GetSpellBonusDamage(7), GetSpellBonusDamage(3) end
    return s
  end)
  try("talents", function() local t, pts = talents(); return {points = pts, list = t} end)
  try("equipped", function()
    local t = {}
    for slot = 1, 19 do
      local id = GetInventoryItemID("player", slot)
      if id then local r = itemRow(id, 1, GetInventoryItemLink("player", slot), linesInv(slot)); r.slot = SLOTNAME[slot]; t[#t + 1] = r end
    end
    return t
  end)
  try("bags", function() return readBags(0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) end)
  out.bank = DB.bank
  try("spells", readSpells)
  try("skills", readSkills)
  try("reputation", readRep)
  try("questsDone", readQuestsDone)
  try("questLog", readQuestLog)
  try("xp", function()
    return {cur = UnitXP("player"), max = UnitXPMax("player"), rested = GetXPExhaustion and GetXPExhaustion() or 0,
      zone = GetZoneText and GetZoneText() or nil, played = DB.played, levelUps = DB.levelUps}
  end)
  out.recipes = DB.recipes
  try("weights", function() local w, sp = weights(); return {spec = sp, w = w} end)
  DB.export = out
  if not quiet then
    local n = 0; for _ in pairs(out.errors) do n = n + 1 end
    print(TAG .. ": personaje guardado" .. (n > 0 and (" (|cffff9933" .. n .. " apartados con error|r)") or "") .. ". Haz |cffffff00/reload|r para escribir el archivo.")
    local miss = {}
    for _, p in ipairs({"Tailoring", "Enchanting", "Cooking"}) do if not (DB.recipes and DB.recipes[p]) then miss[#miss + 1] = p end end
    if #miss > 0 then print(TAG .. ": abre una vez la ventana de " .. table.concat(miss, ", ") .. " para guardar tus recetas.") end
  end
end

-------------------------------------------------------------------------------
-- Eventos y comandos
-------------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local function reg(e) pcall(ev.RegisterEvent, ev, e) end
for _, e in ipairs({"PLAYER_LOGIN", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_TALENT_UPDATE", "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED",
  "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_UPDATE", "CRAFT_SHOW", "CRAFT_UPDATE", "BANKFRAME_OPENED", "PLAYER_LOGOUT", "UNIT_INVENTORY_CHANGED", "TIME_PLAYED_MSG", "PLAYER_LEVEL_UP"}) do reg(e) end
local recipeTimer
ev:SetScript("OnEvent", function(_, e, unit, ...)
  if e == "PLAYER_LOGIN" then
    GrimorioDB = GrimorioDB or {}; DB = GrimorioDB
    DB.spec = DB.spec or "auto"
    if not DB.mig2 then DB.spec = "auto"; DB.mig2 = true end -- vuelve a automático tras añadir Fuego
    detect(); pcall(hookTooltips)
    C_Timer.After(5, function() detect() end)
    local _, sp = weights()
    print(TAG .. " cargado · pesos de " .. specLabel(sp) .. " · /grim para exportar, /grim ayuda")
  elseif not DB then return
  elseif e == "PLAYER_EQUIPMENT_CHANGED" or (e == "UNIT_INVENTORY_CHANGED" and unit == "player") then eqCache = nil
  elseif e == "PLAYER_TALENT_UPDATE" or e == "CHARACTER_POINTS_CHANGED" or e == "ACTIVE_TALENT_GROUP_CHANGED" then detect()
  elseif e:find("^TRADE_SKILL") or e:find("^CRAFT") then
    if not recipeTimer then recipeTimer = true; C_Timer.After(0.5, function() recipeTimer = nil; pcall(saveRecipes) end) end
  elseif e == "BANKFRAME_OPENED" then
    C_Timer.After(0.5, function()
      pcall(function()
        local t = readBags(-1, -1)
        local first = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
        for _, r in ipairs(readBags(first, first + (NUM_BANKBAGSLOTS or 7) - 1)) do t[#t + 1] = r end
        DB.bank = {time = time(), items = t}
      end)
    end)
  elseif e == "TIME_PLAYED_MSG" then
    local total, atLevel = unit, ...
    DB.played = {total = total, level = atLevel, xp = UnitXP("player"), lvl = UnitLevel("player"), t = time()}
  elseif e == "PLAYER_LEVEL_UP" then
    DB.levelUps = DB.levelUps or {}; DB.levelUps[#DB.levelUps + 1] = {lvl = unit, t = time()}
  elseif e == "PLAYER_LOGOUT" then pcall(snapshot, true)
  end
end)

SLASH_GRIMORIO1 = "/grim"
SLASH_GRIMORIO2 = "/grimorio"
SlashCmdList.GRIMORIO = function(msg)
  msg = (msg or ""):lower()
  local cmd, a, b = msg:match("^(%S*)%s*(%S*)%s*(%S*)")
  if cmd == "" or cmd == "export" or cmd == "exportar" then
    if RequestTimePlayed then RequestTimePlayed() end
    C_Timer.After(1, snapshot)
  elseif cmd == "escarcha" or cmd == "frost" then DB.spec = "frost"; eqCache = nil; print(TAG .. ": pesos de Escarcha")
  elseif cmd == "arcano" or cmd == "arcane" then DB.spec = "arcane"; eqCache = nil; print(TAG .. ": pesos de Arcano")
  elseif cmd == "fuego" or cmd == "fire" then DB.spec = "fire"; eqCache = nil; print(TAG .. ": pesos de Fuego")
  elseif cmd == "auto" then DB.spec = "auto"; detect(); local _, sp = weights(); print(TAG .. ": spec automática (ahora " .. specLabel(sp) .. ")")
  elseif cmd == "pesos" or cmd == "peso" then
    local w, sp = weights()
    if a ~= "" and b ~= "" and w[a] ~= nil and tonumber((b:gsub(",", "."))) then
      DB.custom = DB.custom or {}; DB.custom[sp] = DB.custom[sp] or {}
      DB.custom[sp][a] = tonumber((b:gsub(",", "."))); eqCache = nil
      print(TAG .. (": %s = %s en %s"):format(a, b, SPEC_ES[sp]))
    elseif a == "reset" then
      if DB.custom then DB.custom[sp] = nil end; eqCache = nil; print(TAG .. ": pesos de " .. SPEC_ES[sp] .. " restablecidos")
    else
      print(TAG .. (" · pesos de %s (1 de daño de hechizos = 1): int %s · spi %s · sta %s · crit %s por 1%% · hit %s por 1%% · mp5 %s · dps de varita %s")
        :format(SPEC_ES[sp], w.int, w.spi, w.sta, w.crit, w.hit, w.mp5, w.dps))
      print(TAG .. ": cambia uno con /grim pesos int 0,4 · vuelve a los de serie con /grim pesos reset")
    end
  elseif cmd == "debug" then
    local nt = GetNumTalentTabs and GetNumTalentTabs()
    print(TAG .. " debug: GetNumTalentTabs=" .. tostring(nt) .. " GetNumTalents(3)=" .. tostring(GetNumTalents and GetNumTalents(3)))
    if GetTalentInfo then local a = {pcall(GetTalentInfo, 3, 1)}; for k = 1, 8 do a[k] = tostring(a[k]) end; print("GetTalentInfo(3,1): " .. table.concat(a, ", ", 1, 8)) end
    if GetTalentTabInfo then local a = {pcall(GetTalentTabInfo, 3)}; for k = 1, 8 do a[k] = tostring(a[k]) end; print("GetTalentTabInfo(3): " .. table.concat(a, ", ", 1, 8)) end
    print("C_SpecializationInfo.GetTalentInfo=" .. tostring(C_SpecializationInfo and C_SpecializationInfo.GetTalentInfo) .. " C_ClassTalents=" .. tostring(C_ClassTalents ~= nil))
    local _, pts = talents(); print("Puntos: " .. table.concat(pts, "/"))
  else
    print(TAG .. ": /grim exporta el personaje · /grim pesos · /grim escarcha | arcano | auto")
  end
end


end)
