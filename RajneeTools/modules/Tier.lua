-- Rajnee Tools · Tier: tus dos conjuntos de mazmorra (T0 y T0.5) y por dónde vas en la cadena de la T0.5
local RT = RajneeTools
RT:ModuleBody("tier", function()
local UI, C = RT.UI, RT.C
local DB

-- {hueco, id T0, id T0.5, de dónde sale la T0}
local SETS = {
  MAGE = {t0 = "Magister's Regalia", t05 = "Sorcerer's Regalia", p0 = "Magister's ", p5 = "Sorcerer's ", pieces = {
    {"Cabeza", 16686, 22065, "Darkmaster Gandling · Scholomance", dun = "Scholomance", boss = "Darkmaster Gandling"},
    {"Hombros", 16689, 22068, "Gyth · Upper Blackrock Spire", dun = "Upper Blackrock Spire", boss = "Gyth"},
    {"Pecho", 16688, 22069, "General Drakkisath · Upper Blackrock Spire", dun = "Upper Blackrock Spire", boss = "General Drakkisath"},
    {"Muñecas", 16683, 22063},
    {"Manos", 16684, 22066},
    {"Cintura", 16685, 22062},
    {"Piernas", 16687, 22067, "Baron Rivendare · Stratholme (no-muertos)", dun = "Stratholme (no-muertos)", boss = "Baron Rivendare"},
    {"Pies", 16682, 22064, "Hearthsinger Forresten · Stratholme (vivos)", dun = "Stratholme (vivos)", boss = "Hearthsinger Forresten"},
  }},
  DRUID = {t0 = "Wildheart Raiment", t05 = "Feralheart Raiment", p0 = "Wildheart ", p5 = "Feralheart ", pieces = {
    {"Cabeza", 16720, 22109}, {"Hombros", 16718, 22112}, {"Pecho", 16706, 22113}, {"Muñecas", 16714, 22108},
    {"Manos", 16717, 22110}, {"Cintura", 16716, 22106}, {"Piernas", 16719, 22111}, {"Pies", 16715, 22107},
  }},
}
local SLOT_OF = {INVTYPE_HEAD = "Cabeza", INVTYPE_SHOULDER = "Hombros", INVTYPE_CHEST = "Pecho", INVTYPE_ROBE = "Pecho",
  INVTYPE_WRIST = "Muñecas", INVTYPE_HAND = "Manos", INVTYPE_WAIST = "Cintura", INVTYPE_LEGS = "Piernas", INVTYPE_FEET = "Pies"}

-------------------------------------------------------------------------------
-- La cadena de la T0.5 (Deliana / Mokvar). q: id de la misión; {a, h} por facción;
-- any: vale cualquiera (pasos en los que Bodley da una de cuatro). give: huecos que se mejoran.
-------------------------------------------------------------------------------
local CLASSQ = {
  MAGE  = {earnest = {8907, 8915}, just = {8932, 8939}, parting = {8953, 9018}, best = {9001, 9014}},
  DRUID = {earnest = {8905, 8913}, just = {8926, 8927}, parting = {8951, 9016}, best = {8999, 9007}},
}
local STAGES = {"Muñecas", "Cintura y manos", "Anthion · pies, piernas y hombros", "Valthalak · cabeza y pecho"}
-- dinero total aproximado: 20 g + 40 g (destilador) + 40 g (vara) + unos 127 g (Hallowed Brazier)
local STEPS = {
  {1, "An Earnest Proposition", cls = "earnest", give = {"Muñecas"}, d = "Mokvar, Valley of Wisdom en Orgrimmar (35.0, 38.3); Deliana en Ironforge. Entrega la T0 de muñecas, 15 Silithus Venom Samples (arañas y escorpiones de Silithus; Alianza: sangre de Winterspring) y 20 g. Guarda una T0 aparte si la quieres para transfiguración: cada entrega gasta la pieza."},
  {2, "A Supernatural Device", q = {8922, 8923}, d = "Lleva el Sealed Venom Container a Mux Manascrambler, Gadgetzan, Tanaris (52.4, 27.2)."},
  {2, "The Ectoplasmic Distiller", q = 8921, d = "Mux pide Delicate Arcanite Converter, 4 Greater Eternal Essence, 10 Stonescale Oil, 25 Volcanic Ash (charcos de lava de Burning Steppes, hacia 45, 42) y 40 g. El conversor lleva una Arcanite Bar (cooldown de Alquimia o subasta)."},
  {2, "Hunting for Ectoplasm", q = 8924, d = "Solo. Mata fantasmas cerca del destilador (si mueren fuera de rango no cuentan). 12 Scorched (Tortured Druid y Tortured Sentinel, Silithus), 12 Frozen (Anguished y Suffering Highborne, Winterspring) y 12 Stable (fantasmas de Eastern Plaguelands como Death Singer y Hate Shrieker). Compra Goblin Rocket Fuel de sobra a Mux antes de salir."},
  {2, "A Portable Power Source", q = 8925, d = "Mata a Magma Lord Bokk en Burning Steppes para el Magma Core."},
  {2, "A Shifty Merchant", q = 8928, d = "Vi'el, el diablillo de Darkwhisper Gorge (Winterspring), te vende la Fel Elemental Rod por 40 g."},
  {2, "Return to Deliana / Mokvar", q = {8977, 8978}, d = "Vuelve con Mokvar en Orgrimmar con el Extra-Dimensional Ghost Revealer de Mux."},
  {2, "Just Compensation", cls = "just", give = {"Cintura", "Manos"}, d = "Entrega la T0 de cintura y de manos y elige tu caja del conjunto."},
  {3, "In Search of Anthion", q = {8929, 8930}, d = "Puerta principal de Stratholme, Eastern Plaguelands (26.1, 11.3). Usa el Ghost Revealer y habla con Anthion Harmon. Ponte Honrado con Argent Dawn antes de la etapa 4."},
  {3, "Dead Man's Plea", q = 8945, d = "Stratholme no-muertos con grupo que conozca la ruta: el temporizador de 45 minutos empieza en la puerta del Gauntlet. Mata a Baron Rivendare a tiempo para salvar a Ysida; si no, otra run. Ysida te da su Satchel."},
  {3, "Proof of Life", q = 8946, d = "Lleva el Ysida's Locket a Anthion Harmon."},
  {3, "Anthion's Strange Request", q = 8947, d = "3 Dark Iron Bar (se funden en la Black Forge de Blackrock Depths), 20 Enchanted Leather, 3 Mooncloth y 4 Cured Rugged Hide. Mooncloth, Cured Rugged Hide y Enchanted Leather tienen cooldown: empieza días antes o compra en subasta."},
  {3, "Anthion's Old Friend", q = 8948, d = "Biblioteca de Dire Maul (necesitas la Crescent Key). Usa el Incomplete Banner of Provocation en Falrin Treeshaper."},
  {3, "Falrin's Vendetta", q = 8949, d = "25 Ogre Warbeads: los sueltan los ogros de Dire Maul y Blackrock Spire. Elige Beads of Ogre Might o de Ogre Mojo."},
  {3, "The Instigator's Enchantment", q = 8950, d = "1 Jeering Spectre's Essence (Dire Maul West), 4 Dark Rune (Scourge de Scholomance y Stratholme) y 8 Large Brilliant Shard (desencantando azules y morados de nivel 56+)."},
  {3, "The Challenge", q = 9015, d = "Ring of Law, Blackrock Depths. Planta el Banner of Provocation mientras High Justice Grimstone lee la sentencia y saldrá Theldren con sus gladiadores. Mata primero al sanador y aleja la pelea de las gradas. Lleva la parte de arriba del amuleto de Valthalak a Anthion."},
  {3, "Anthion's Parting Words", cls = "parting", give = {"Pies", "Piernas", "Hombros"}, d = "Entrega la T0 de pies, piernas y hombros (Anthion y luego Mokvar) y elige tu caja."},
  {4, "Bodley's Unfortunate Fate", q = {8960, 9032}, d = "Blackrock Mountain, junto a la entrada de Blackrock Spire. Usa el Ghost Revealer para ver a Bodley."},
  {4, "Three Kings of Flame", q = 8961, d = "Incendicite of Incendius (Lord Incendius, Blackrock Depths), Ember of Emberseer (Pyroguard Emberseer, UBRS), Ash of Asharell (Executor Asharell, élite 62 en una cueva del sur de Burning Steppes hacia 74, 66: grupo de 5, la ceniza cae para todos) y un Hallowed Brazier (intendentes de Argent Dawn en Honrado, unos 127 g)."},
  {4, "Components of Importance", any = {8962, 8963, 8964, 8965}, d = "Un relicario a elegir: Druidical Remains (silítidos de Hive'Regal, Silithus), Starbreeze Village Relic (gigantes Frostmaul, Winterspring), Brilliant Sword of Zealotry (Scarlet Praetorian, Tyr's Hand) o Soul Ashes of the Banished (fantasmas de Purgation Isle, Hillsbrad)."},
  {4, "The Left Piece of Lord Valthalak's Amulet", any = {8966, 8967, 8968, 8969}, d = "Enciende un Brazier of Beckoning en la sala del jefe (límpiala antes; el invocado pega a todo el grupo): Mor Grayhoof (LBRS, sala de War Master Voone), Isalien (Dire Maul East, sala de Alzzin), Jarien y Sothos (Stratholme escarlata, sala de Balnazzar) o Kormok (Scholomance, sala de Ras Frostwhisper)."},
  {4, "I See Alcaz Island In Your Future...", q = 8970, d = "Alcaz Island, Dustwallow Marsh: 20 Bloodkelp de los nagas Strashaz."},
  {4, "More Components of Importance", any = {8985, 8986, 8987, 8988}, d = "Otro relicario de la lista anterior. Elige Bloodkelp Elixir of Dodging o of Resistance."},
  {4, "The Right Piece of Lord Valthalak's Amulet", any = {8989, 8990, 8991, 8992}, d = "Invoca otra vez a uno de los cuatro jefes y trae la parte derecha."},
  {4, "Final Preparations", q = 8994, d = "40 Blackrock Bracers (orcos de LBRS y UBRS) y 1 Flask of Supreme Power (Alquimia o subasta; tiene cooldown)."},
  {4, "Mea Culpa, Lord Valthalak", q = 8995, d = "UBRS con grupo completo, tanque y sanador de verdad. Limpia a The Beast y enciende el brasero en su sala. Salen Spectral Assassins y la Shadow of Lord Valthalak: mátalos rápido y protege al sanador. Usa el amuleto en su cuerpo y devuélvelo al espíritu; si te vas sin hacerlo, hay que invocarlo otra vez."},
  {4, "Return to Bodley", q = 8996, d = "Bodley te da el Brazier of Invocation (para volver a invocar a los jefes) y su manual."},
  {4, "Back to the Beginning", q = {8997, 8998}, d = "Vuelve con Mokvar."},
  {4, "Saving the Best for Last", cls = "best", give = {"Cabeza", "Pecho"}, d = "Entrega la T0 de cabeza y de pecho a Mokvar y elige tu caja. Cuenta para el logro Lord Valthalak Laid to Rest (1 punto Legacy)."},
}

-- en qué entrega (y paso) sale cada pieza de la T0.5
local WAVE = {}
for i, st in ipairs(STEPS) do if st.give then for _, slot in ipairs(st.give) do WAVE[slot] = {stage = st[1], step = i, quest = st[2]} end end end

local GREEN, BLUE, PURPLE = {0.40, 0.90, 0.45}, UI.Q[3], UI.Q[4]
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function GIII(x) local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant; return f(x) end
local function myClass() return select(2, UnitClass("player")) end
local function icon(id)
  if C_Item and C_Item.GetItemIconByID then local ok, v = pcall(C_Item.GetItemIconByID, id); if ok and v then return v end end
  return GetItemIcon and GetItemIcon(id)
end

-------------------------------------------------------------------------------
-- Qué tienes. Se busca por nombre y hueco (no por número de objeto): Forever
-- puede dar la pieza con otro id y aun así se reconoce.
-------------------------------------------------------------------------------
local function classify(set, link)
  if not link then return end
  local name = link:match("%[(.-)%]") or (GII(link))
  if not name then return end
  local which = (name:sub(1, #set.p5) == set.p5 and "t5") or (name:sub(1, #set.p0) == set.p0 and "t0")
  if not which then return end
  local ok, id, _, _, loc = pcall(GIII, link)
  local slot = ok and SLOT_OF[loc or ""]
  if slot then return which .. ":" .. slot, id end
end
local function bagLink(bag, slot)
  if C_Container and C_Container.GetContainerItemLink then return C_Container.GetContainerItemLink(bag, slot) end
  return GetContainerItemLink and GetContainerItemLink(bag, slot)
end
local function bagSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then return C_Container.GetContainerNumSlots(bag) or 0 end
  return GetContainerNumSlots and GetContainerNumSlots(bag) or 0
end
local function scanBags(set, bags, out, label)
  for _, bag in ipairs(bags) do
    local ok, n = pcall(bagSlots, bag)
    for s = 1, (ok and n or 0) do
      local okL, link = pcall(bagLink, bag, s)
      local key, id = classify(set, okL and link)
      if key and not out[key] then out[key] = {w = label, id = id} end
    end
  end
end
local function owned(set)
  local have = {}
  for s = 1, 19 do
    local link = GetInventoryItemLink and GetInventoryItemLink("player", s)
    local key, id = classify(set, link)
    if key then have[key] = {w = "puesto", id = id} end
  end
  scanBags(set, {0, 1, 2, 3, 4}, have, "mochila")
  for key, id in pairs(DB.bankHave or {}) do if not have[key] then have[key] = {w = "banco", id = id} end end
  -- respaldo por número de objeto
  for _, pc in ipairs(set.pieces) do
    for k, id in pairs({t0 = pc[2], t5 = pc[3]}) do
      local key = k .. ":" .. pc[1]
      if not have[key] then
        local w
        if IsEquippedItem and IsEquippedItem(id) then w = "puesto" elseif UI.Count(id) > 0 then w = "mochila" elseif DB.bank[id] then w = "banco" end
        if w then have[key] = {w = w, id = id} end
      end
    end
  end
  return have
end

-- el banco solo se conoce con la ventana del banco abierta: lo apunto al abrirlo
local function scanBank()
  local set = SETS[myClass()]; if not set then return end
  local bags = {-1}
  for b = 5, 12 do bags[#bags + 1] = b end
  if Enum and Enum.BagIndex and Enum.BagIndex.Bank then bags[1] = Enum.BagIndex.Bank end
  local found = {}
  scanBags(set, bags, found, "banco")
  DB.bankHave = {}
  for key, v in pairs(found) do DB.bankHave[key] = v.id or true end
  for _, pc in ipairs(set.pieces) do
    for _, id in ipairs({pc[2], pc[3]}) do local bags2, all = UI.Count(id); DB.bank[id] = (all - bags2) > 0 or nil end
  end
  DB.bankSeen = date and date("%d/%m %H:%M") or "sí"
end

-------------------------------------------------------------------------------
-- Estado de la cadena
-------------------------------------------------------------------------------
local function questDone(id) return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) end
local function questOn(id)
  if C_QuestLog and C_QuestLog.IsOnQuest then return C_QuestLog.IsOnQuest(id) end
  if C_QuestLog and C_QuestLog.GetLogIndexForQuestID then local i = C_QuestLog.GetLogIndexForQuestID(id); return i and i > 0 end
end
local function stepIDs(st)
  local horde = UnitFactionGroup and UnitFactionGroup("player") == "Horde"
  if st.any then return st.any end
  local q = st.q
  if st.cls then q = (CLASSQ[myClass()] or {})[st.cls] end
  if type(q) == "table" then return {q[horde and 2 or 1]} end
  return {q}
end
-- devuelve por paso: "done", "on" (en el registro) o nil, y el índice del siguiente paso
local function chain(have)
  local st, last = {}, 0
  for i, s in ipairs(STEPS) do
    for _, id in ipairs(stepIDs(s)) do
      if id and questDone(id) then st[i] = "done" elseif id and questOn(id) then st[i] = st[i] or "on" end
    end
    -- si ya tienes la pieza mejorada, ese paso está hecho
    if s.give and have then for _, slot in ipairs(s.give) do if have["t5:" .. slot] then st[i] = "done" end end end
    if st[i] == "done" then last = i end
  end
  for i = 1, last do if st[i] ~= "done" then st[i] = "done" end end
  local nextI
  for i = 1, #STEPS do if st[i] ~= "done" then nextI = i; break end end
  return st, nextI
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local win, rows, qrows = nil, {}, {}
local LABEL = {puesto = "Puesta", mochila = "Mochila", banco = "Banco"}
local SLOT_W, CELL_W, QW, RH = 62, 196, 236, 24

local function paint(c, id, w, isT5, set, pc, upgraded)
  c.id, c.piece, c.isT5 = id, pc, isT5
  local wv = isT5 and WAVE[pc[1]]
  c.wave = wv
  c.wbg:SetShown(wv and true or false); c.wn:SetText(wv and wv.stage or "")
  c.where:ClearAllPoints(); c.where:SetPoint("RIGHT", c, "RIGHT", wv and -26 or -6, 0)
  c.icon:SetIcon(icon(id)); c.icon:SetDesaturated(not w)
  local nm = GII(id) or pc[1]
  local pre = isT5 and set.p5 or set.p0
  if nm:sub(1, #pre) == pre then nm = nm:sub(#pre + 1) end
  c.name:SetText(nm)
  local qc = w and (isT5 and PURPLE or BLUE) or {0.45, 0.42, 0.38}
  c.name:SetTextColor(qc[1], qc[2], qc[3])
  if w then
    c.where:SetText(LABEL[w]); c.where:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
    c.stripe:Show(); c.bg:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 0.06)
  elseif upgraded then
    c.where:SetText("Mejorada"); c.where:SetTextColor(0.6, 0.55, 0.75)
    c.stripe:Hide(); c.bg:SetColorTexture(1, 1, 1, 0)
  else
    c.where:SetText("Falta")
    c.where:SetTextColor(0.55, 0.5, 0.45)
    c.stripe:Hide(); c.bg:SetColorTexture(1, 1, 1, 0)
  end
end

local refresh
local function refreshQuests(have)
  local st, nextI = chain(have)
  local y, n = 0, 0
  local stage = 0
  local q = win.qlist.child
  for _, r in ipairs(qrows) do r:Hide() end
  local function row()
    n = n + 1
    local r = qrows[n]
    if not r then
      r = CreateFrame("Button", nil, q); r:SetPoint("LEFT"); r:SetPoint("RIGHT")
      r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
      local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.05)
      r:SetScript("OnClick", function(self) if self.i then win.open[self.i] = not win.open[self.i] or nil; refresh() end end)
      r.mark = r:CreateTexture(nil, "ARTWORK"); r.mark:SetSize(12, 12); r.mark:SetPoint("TOPLEFT", 8, -5)
      r.t = UI.Text(r, 11, false); r.t:SetPoint("TOPLEFT", 26, -4); r.t:SetPoint("RIGHT", -6, 0); r.t:SetJustifyH("LEFT"); r.t:SetWordWrap(false)
      r.d = UI.Text(r, 10, false, C.dim); r.d:SetPoint("TOPLEFT", r.t, "BOTTOMLEFT", 0, -2); r.d:SetPoint("RIGHT", -8, 0); r.d:SetJustifyH("LEFT"); r.d:SetWordWrap(true)
      qrows[n] = r
    end
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", q, "RIGHT", 0, 0)
    r.mark:Show(); r.d:SetText(""); r.d:Hide(); r.bg:SetColorTexture(0, 0, 0, 0); r.i = nil; r:EnableMouse(false)
    r:Show()
    return r
  end
  local doneN = 0
  for i, s in ipairs(STEPS) do
    if s[1] ~= stage then
      stage = s[1]
      local h = row(); h:SetHeight(24); h.mark:Hide()
      h.t:ClearAllPoints(); h.t:SetPoint("BOTTOMLEFT", 6, 3); h.t:SetPoint("RIGHT", -6, 0)
      UI.SetFont(h.t, 11, true); h.t:SetText(("%d · %s"):format(stage, STAGES[stage])); h.t:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
      y = y + 24
    end
    local r = row()
    r.i = i; r:EnableMouse(true)
    r.t:ClearAllPoints(); r.t:SetPoint("TOPLEFT", 26, -4); r.t:SetPoint("RIGHT", -6, 0)
    UI.SetFont(r.t, 11, i == nextI or s.give ~= nil)
    r.t:SetText(i .. ". " .. s[2])
    local current = i == nextI or st[i] == "on"
    local lines = {}
    if s.give then lines[#lines + 1] = "|cffb35aff» T0.5: " .. table.concat(s.give, ", ") .. "|r" end
    if current or win.open[i] then lines[#lines + 1] = (st[i] == "on" and "|cff66e070En tu registro.|r " or "") .. s.d end
    if st[i] == "done" then
      doneN = doneN + 1
      r.mark:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready"); r.t:SetTextColor(0.5, 0.75, 0.5)
    elseif current then
      r.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"); r.t:SetTextColor(1, 0.85, 0.4)
      r.bg:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.12)
    else
      r.mark:SetTexture("Interface\\COMMON\\Indicator-Gray"); r.t:SetTextColor(0.6, 0.57, 0.52)
      if win.open[i] then r.bg:SetColorTexture(1, 1, 1, 0.04) end
    end
    local hgt = 20
    if #lines > 0 then
      r.d:SetText(table.concat(lines, "\n")); r.d:Show()
      hgt = 22 + math.max(12, r.d:GetStringHeight() or 12)
    end
    r:SetHeight(hgt); y = y + hgt
  end
  q:SetHeight(y + 6)
  win.qlist.Update()
  win.qcount:SetText(("%d/%d"):format(doneN, #STEPS))
end

function refresh()
  if not win or not win:IsShown() then return end
  local set = SETS[myClass()]
  if not set then win.sub:SetText("Este personaje aún no tiene conjunto configurado"); return end
  win.h0:SetText(set.t0); win.h5:SetText(set.t05)
  local have = owned(set)
  local n0, n5 = 0, 0
  for i, pc in ipairs(set.pieces) do
    local r = rows[i]
    local h0, h5 = have["t0:" .. pc[1]], have["t5:" .. pc[1]]
    if h0 then n0 = n0 + 1 end
    if h5 then n5 = n5 + 1 end
    r.slot:SetText(pc[1])
    r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.025 or 0)
    paint(r.c0, h0 and h0.id or pc[2], h0 and h0.w, false, set, pc, h5 ~= nil)
    paint(r.c5, h5 and h5.id or pc[3], h5 and h5.w, true, set, pc)
  end
  win.n0:SetText(("%d/8"):format(n0)); win.n5:SetText(("%d/8"):format(n5))
  pcall(refreshQuests, have)
  local st = chain(have)
  for k = 1, 4 do
    local f = win.waves[k]
    for i, s in ipairs(STEPS) do
      if s.give and s[1] == k then
        f.t:SetText(table.concat(s.give, ", "))
        f.s:SetText(("paso %d de %d · %s"):format(i, #STEPS, s[2]))
        f.ok:SetShown(st[i] == "done")
        f.t:SetTextColor(st[i] == "done" and GREEN[1] or C.text[1], st[i] == "done" and GREEN[2] or C.text[2], st[i] == "done" and GREEN[3] or C.text[3])
      end
    end
  end
  win.foot.text:SetText(DB.bankSeen and ("Banco revisado el " .. DB.bankSeen) or "|cffe0a070Abre el banco una vez para contar lo que tienes guardado|r")
end

local function cell(r, x)
  local c = CreateFrame("Button", nil, r)
  c:SetSize(CELL_W, RH); c:SetPoint("LEFT", x, 0)
  c.bg = c:CreateTexture(nil, "BACKGROUND"); c.bg:SetAllPoints()
  local hl = c:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.05)
  c.stripe = UI.Solid(c, "ARTWORK", GREEN, 1); c.stripe:SetPoint("TOPLEFT"); c.stripe:SetPoint("BOTTOMLEFT"); c.stripe:SetWidth(3)
  c.icon = UI.Icon(c, 20); c.icon:SetPoint("LEFT", 6, 0)
  c.wbg = UI.Solid(c, "ARTWORK", PURPLE, 0.85); c.wbg:SetSize(14, 14); c.wbg:SetPoint("RIGHT", c, "RIGHT", -6, 0)
  c.wn = UI.Text(c, 10, true, {1, 1, 1}, "OVERLAY"); c.wn:SetPoint("CENTER", c.wbg, "CENTER", 0, 0)
  c.where = UI.Text(c, 10, false, C.dim); c.where:SetPoint("RIGHT", c, "RIGHT", -6, 0); c.where:SetJustifyH("RIGHT")
  c.name = UI.Text(c, 11, true); c.name:SetPoint("LEFT", c.icon, "RIGHT", 6, 0); c.name:SetPoint("RIGHT", c.where, "LEFT", -4, 0); c.name:SetJustifyH("LEFT"); c.name:SetWordWrap(false)
  c:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. self.id)
    if not self.isT5 and self.piece and self.piece[4] then GameTooltip:AddLine(" "); GameTooltip:AddLine("Cae de: " .. self.piece[4], 0.86, 0.6, 0.42, true) end
    if self.isT5 and self.wave then GameTooltip:AddLine(" "); GameTooltip:AddLine(("Entrega %d de 4 · paso %d de %d: %s"):format(self.wave.stage, self.wave.step, #STEPS, self.wave.quest), 0.7, 0.45, 1, true) end
    GameTooltip:Show()
  end)
  c:SetScript("OnLeave", function() GameTooltip:Hide() end)
  c:SetScript("OnClick", function(self)
    if IsModifiedClick and IsModifiedClick("CHATLINK") then local _, link = GII(self.id); if link then ChatEdit_InsertLink(link) end end
  end)
  return c
end

local function build()
  local W = SLOT_W + 2 * CELL_W + 14 + QW
  win = UI.Window("RajneeTierFrame", W, 520, {title = "Conjunto de tier", sub = "Tus dos conjuntos de mazmorra y la cadena de la T0.5", icon = "Interface\\Icons\\INV_Chest_Cloth_47", db = DB})
  local hd = CreateFrame("Frame", nil, win.body); hd:SetPoint("TOPLEFT"); hd:SetPoint("TOPRIGHT", -QW, 0); hd:SetHeight(24)
  win.h0 = UI.Text(hd, 11, true, BLUE); win.h0:SetPoint("LEFT", SLOT_W + 6, 0)
  win.n0 = UI.Text(hd, 12, true); win.n0:SetPoint("LEFT", win.h0, "RIGHT", 8, 0)
  win.h5 = UI.Text(hd, 11, true, PURPLE); win.h5:SetPoint("LEFT", SLOT_W + CELL_W + 10, 0)
  win.n5 = UI.Text(hd, 12, true); win.n5:SetPoint("LEFT", win.h5, "RIGHT", 8, 0)
  local ln = UI.Solid(hd, "ARTWORK", C.line, 1); ln:SetHeight(1); ln:SetPoint("BOTTOMLEFT", 8, 0); ln:SetPoint("BOTTOMRIGHT", -8, 0)
  win.foot = UI.Footer(win, 26)
  for i = 1, 8 do
    local r = CreateFrame("Frame", nil, win.body)
    r:SetHeight(RH); r:SetPoint("TOPLEFT", 0, -24 - (i - 1) * (RH + 1)); r:SetWidth(SLOT_W + 2 * CELL_W + 8)
    r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
    r.slot = UI.Text(r, 10, true, C.dim); r.slot:SetPoint("LEFT", 10, 0)
    r.c0 = cell(r, SLOT_W)
    r.c5 = cell(r, SLOT_W + CELL_W + 4)
    rows[i] = r
  end
  -- a la derecha: la cadena de misiones
  local qp = CreateFrame("Frame", nil, win.body)
  qp:SetPoint("TOPRIGHT", 0, 0); qp:SetPoint("BOTTOMRIGHT", 0, 28); qp:SetWidth(QW - 6)
  UI.Solid(qp, "BACKGROUND", C.panel or {0.1, 0.09, 0.08}, 0.6):SetAllPoints()
  local vl = UI.Solid(qp, "ARTWORK", C.line, 1); vl:SetWidth(1); vl:SetPoint("TOPLEFT"); vl:SetPoint("BOTTOMLEFT")
  local qt = UI.Text(qp, 12, true); qt:SetPoint("TOPLEFT", 12, -8); qt:SetText("Cadena de la T0.5")
  win.qcount = UI.Text(qp, 12, true, C.accent); win.qcount:SetPoint("LEFT", qt, "RIGHT", 8, 0)
  local qs = UI.Text(qp, 10, false, C.dim); qs:SetPoint("TOPLEFT", qt, "BOTTOMLEFT", 0, -2)
  qs:SetText(((UnitFactionGroup and UnitFactionGroup("player") == "Horde") and "Mokvar, Orgrimmar" or "Deliana, Ironforge") .. " · nivel 58 · unos 230 g en total")
  win.qlist = UI.Scroll(qp); win.qlist:SetPoint("TOPLEFT", 4, -44); win.qlist:SetPoint("BOTTOMRIGHT", -2, 4)
  -- debajo: las cuatro entregas de la T0.5
  local wy = -24 - 8 * (RH + 1) - 14
  local wt = UI.Text(win.body, 11, true, C.accent); wt:SetPoint("TOPLEFT", 10, wy); wt:SetText("Entregas de la T0.5 (el número morado de cada pieza)")
  win.waves = {}
  for k = 1, 4 do
    local f = CreateFrame("Frame", nil, win.body); f:SetSize(SLOT_W + 2 * CELL_W, 30); f:SetPoint("TOPLEFT", 6, wy - 18 - (k - 1) * 32)
    f.bg = UI.Solid(f, "BACKGROUND", {1, 1, 1}, 0.03); f.bg:SetAllPoints()
    f.nb = UI.Solid(f, "ARTWORK", PURPLE, 0.85); f.nb:SetSize(18, 18); f.nb:SetPoint("LEFT", 6, 0)
    f.n = UI.Text(f, 11, true, {1, 1, 1}, "OVERLAY"); f.n:SetPoint("CENTER", f.nb, "CENTER", 0, 0); f.n:SetText(k)
    f.t = UI.Text(f, 11, true); f.t:SetPoint("TOPLEFT", 32, -3)
    f.s = UI.Text(f, 10, false, C.dim); f.s:SetPoint("TOPLEFT", f.t, "BOTTOMLEFT", 0, -1)
    f.ok = f:CreateTexture(nil, "ARTWORK"); f.ok:SetSize(14, 14); f.ok:SetPoint("RIGHT", -8, 0); f.ok:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
    win.waves[k] = f
  end
  win.open = {}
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
  for _, set in pairs(SETS) do
    for _, pc in ipairs(set.pieces) do if pc[2] == id or pc[3] == id then return true end end
    local ok, key = pcall(classify, set, select(2, GII(id)))
    if ok and key then return true end
  end
end
-- piezas de mazmorra que te faltan (ni la T0 ni su mejora) y de las que sé dónde caen
local function missing()
  local set = SETS[myClass()]
  local out = {}
  if not set or not DB then return out end
  local have = owned(set)
  for _, pc in ipairs(set.pieces) do
    if pc.dun and not have["t0:" .. pc[1]] and not have["t5:" .. pc[1]] then
      out[#out + 1] = {slot = pc[1], id = pc[2], dun = pc.dun, boss = pc.boss, set = set.t0}
    end
  end
  return out
end
RT.Tier = {toggle = toggle, dock = dock, isTier = isTier, missing = missing,
  hideDocked = function() if win and win.docked then win:Hide() end end,
  shown = function() return win and win:IsShown() and win.docked end,
  frame = function() return win end}

-- /tier buscar: qué piezas de conjunto ve el addon y dónde
local function search()
  local set = SETS[myClass()]; if not set then return end
  local lines = {}
  local function look(link, where)
    local name = link and link:match("%[(.-)%]")
    if name and (name:find(set.p0:sub(1, 5), 1, true) or name:find(set.p5:sub(1, 5), 1, true)) then
      local ok, id, _, _, loc = pcall(GIII, link)
      lines[#lines + 1] = ("%s · %s · id %s · %s · %s"):format(where, name, tostring(ok and id), tostring(ok and loc), classify(set, link) or "no reconocida")
    end
  end
  for sl = 1, 19 do look(GetInventoryItemLink and GetInventoryItemLink("player", sl), "puesta") end
  for _, bag in ipairs({0, 1, 2, 3, 4}) do local ok, n = pcall(bagSlots, bag); for sl = 1, (ok and n or 0) do look(bagLink(bag, sl), "mochila") end end
  RT:Print(#lines > 0 and "piezas de conjunto encontradas:" or "no veo ninguna pieza de conjunto en lo que llevas puesto ni en la mochila")
  for _, l in ipairs(lines) do RT:Print(l) end
  local nb = 0; for _ in pairs(DB.bankHave or {}) do nb = nb + 1 end
  RT:Print(("banco: %d piezas apuntadas (revisado %s)"):format(nb, DB.bankSeen or "nunca"))
end

SLASH_RAJNEETIER1 = "/tier"
SlashCmdList.RAJNEETIER = function(msg) if (msg or ""):lower():find("buscar") then search() else toggle() end end

local ev = CreateFrame("Frame")
for _, e in ipairs({"PLAYER_LOGIN", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED", "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_LOG_UPDATE"}) do pcall(ev.RegisterEvent, ev, e) end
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
    local set = SETS[myClass()]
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
DB.bankHave = DB.bankHave or {}
end)
