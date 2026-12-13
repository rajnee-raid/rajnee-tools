-- Rajnee Tools · Planificador de profesiones (solo Rajnee):
-- al abrir Sastrería o Encantamiento, una ventana con lo que falta para llegar a 300:
-- materiales (bolsas + banco), recetas por comprar y cuánto oro cuesta todo.
local RT = RajneeTools
RT:ModuleBody("plan", function()
local UI, C = RT.UI, RT.C
local DB

-- Objetos
local RUNECLOTH, BOLT, SILK, RUGGED, RUNETHREAD = 14047, 14048, 14227, 8170, 14341
local VISION, DREAM, LOTUS, VIAL, FIREBLOOM, ILLUSION, GEE, SBS, LBS, AROD, PEARL =
  11137, 11176, 8831, 8925, 4625, 16204, 16203, 14343, 14344, 16206, 13926
-- Precio de vendedor (cobre) de lo que se compra en tiendas
local VENDOR = {[RUNETHREAD] = 5000, [VIAL] = 500}

-- Planes. steps: {desde, hasta, crafts, receta, {{id, cantidad por craft}, ...}}
-- recipes: {nombre, dónde, coste en cobre (según la guía; se corrige al abrir el entrenador), nivel de profesión para aprenderla}
local PLANS = {
  tailoring = {
    names = {"Tailoring", "Sastrería"}, title = "Sastrería", target = 300,
    steps = {{280, 300, 60, "Runecloth Shoulders", {{BOLT, 7}, {SILK, 2}, {RUGGED, 4}, {RUNETHREAD, 1}}}},
    recipes = {{"Runecloth Shoulders", "Entrenador de Sastrería (Artisan)", nil, 280}},
    bolts = true, -- Bolt of Runecloth: se puede hacer con Runecloth suelto
  },
  enchanting = {
    names = {"Enchanting", "Encantamiento"}, title = "Encantamiento", target = 300,
    guide = "Guía de wow-professions.com (Forever)",
    steps = {
      {225, 250, 37, "Enchant Gloves - Agility", {{VISION, 1}}},
      {250, 270, 26, "Lesser Mana Oil", {{DREAM, 1}, {LOTUS, 1}, {VIAL, 1}}},
      {270, 275, 5, "Enchant Shield - Greater Stamina", {{DREAM, 6}}},
      {275, 295, 26, "Wizard Oil", {{ILLUSION, 3}, {FIREBLOOM, 2}, {VIAL, 1}}},
      {295, 299, 8, "Enchant Shield - Greater Stamina", {{DREAM, 6}}},
      {299, 300, 1, "Runed Arcanite Rod", {{AROD, 1}, {PEARL, 1}, {ILLUSION, 10}, {GEE, 4}, {SBS, 4}, {LBS, 2}}},
    },
    recipes = {
      {"Enchant Gloves - Agility", "Entrenador de Encantamiento", nil, 225},
      -- Annora (Uldaman): todo de una vez para no volver
      {"Artisan Enchanting", "Annora · Uldaman", 50000, 200},
      {"Enchant Chest - Superior Intellect", "Annora · Uldaman", 5400, 230},
      {"Enchant Shield - Greater Spirit", "Annora · Uldaman", 5400, 230},
      {"Enchant Boots - Agility", "Annora · Uldaman", 5800, 235},
      {"Enchant 2H Weapon - Greater Impact", "Annora · Uldaman", 6200, 240},
      {"Enchant Bracer - Greater Strength", "Annora · Uldaman", 6200, 240},
      {"Enchant Chest - Stats", "Annora · Uldaman", 6200, 245},
      {"Enchant Weapon - Greater Striking", "Annora · Uldaman", 6200, 245},
      {"Enchant Gloves - Minor Haste", "Annora · Uldaman", 6500, 250},
      {"Enchanted Leather", "Annora · Uldaman", 100, 250},
      {"Enchanted Thorium", "Annora · Uldaman", 100, 250},
      -- Fórmulas de vendedor de la guía
      {"Lesser Mana Oil", "Kania · Silithus (posada, arriba)", 10000, 250},
      {"Wizard Oil", "Kania · Silithus (posada, arriba)", 20000, 275},
      {"Enchant Shield - Greater Stamina", "Daniel Bartlett · Undercity", 12000, 265},
      {"Runed Arcanite Rod", "Lorelae Wintersong · Moonglade", 22000, 290},
    },
  },
}

-------------------------------------------------------------------------------
-- Leer la ventana de profesión abierta: nombre, nivel, recetas conocidas y reactivos
-------------------------------------------------------------------------------
local function openProfession()
  if GetCraftDisplaySkillLine and CraftFrame and CraftFrame:IsShown() then
    local name, rank = GetCraftDisplaySkillLine()
    if name then return name, rank, "craft" end
  end
  if GetTradeSkillLine and TradeSkillFrame and TradeSkillFrame:IsShown() then
    local name, rank = GetTradeSkillLine()
    if name and name ~= "UNKNOWN" then return name, rank, "trade" end
  end
  if C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo and ProfessionsFrame and ProfessionsFrame:IsShown() then
    local p = C_TradeSkillUI.GetBaseProfessionInfo()
    if p and p.professionName then return p.professionName, p.skillLevel, "modern" end
  end
end
local function knownRecipes(kind)
  local t = {}
  if kind == "craft" and GetNumCrafts then
    for i = 1, GetNumCrafts() do local n, _, k = GetCraftInfo(i); if n and k ~= "header" then t[n] = i end end
  elseif kind == "trade" and GetNumTradeSkills then
    for i = 1, GetNumTradeSkills() do local n, k = GetTradeSkillInfo(i); if n and k ~= "header" and k ~= "subheader" then t[n] = i end end
  elseif kind == "modern" and C_TradeSkillUI and C_TradeSkillUI.GetAllRecipeIDs then
    for _, rid in ipairs(C_TradeSkillUI.GetAllRecipeIDs() or {}) do
      local r = C_TradeSkillUI.GetRecipeInfo(rid); if r and r.learned then t[r.name] = rid end
    end
  end
  return t
end
-- reactivos reales de una receta conocida: {{id, n}, ...}
local function idFromLink(l) return l and tonumber(l:match("item:(%d+)")) end
local function reagents(kind, idx)
  local out = {}
  if kind == "craft" and GetCraftNumReagents then
    for r = 1, GetCraftNumReagents(idx) do
      local _, _, n = GetCraftReagentInfo(idx, r)
      local id = idFromLink(GetCraftReagentItemLink and GetCraftReagentItemLink(idx, r))
      if id and n then out[#out + 1] = {id, n} end
    end
  elseif kind == "trade" and GetTradeSkillNumReagents then
    for r = 1, GetTradeSkillNumReagents(idx) do
      local _, _, n = GetTradeSkillReagentInfo(idx, r)
      local id = idFromLink(GetTradeSkillReagentItemLink and GetTradeSkillReagentItemLink(idx, r))
      if id and n then out[#out + 1] = {id, n} end
    end
  end
  return #out > 0 and out or nil
end

local function planFor(name)
  if not name then return end
  local l = name:lower()
  for key, p in pairs(PLANS) do for _, n in ipairs(p.names) do if n:lower() == l then return key, p end end end
end

-------------------------------------------------------------------------------
-- Cálculo
-------------------------------------------------------------------------------
local function unitPrice(id)
  if VENDOR[id] then return VENDOR[id], "tienda" end
  local p = RT:AHPrice(id)
  return p, p and "subasta" or nil
end

local function compute(key, plan, rank, kind)
  local known = knownRecipes(kind)
  if kind and next(known) then DB.known[key] = known else known = DB.known[key] or {} end
  local need, steps = {}, {}
  for _, st in ipairs(plan.steps) do
    local from, to, crafts, recipe, mats = st[1], st[2], st[3], st[4], st[5]
    if to > rank then
      local n = crafts
      if rank > from then n = math.ceil(crafts * (to - rank) / (to - from)) end
      -- si la receta es conocida y la ventana está abierta, uso sus reactivos reales
      local real = kind and known[recipe] and reagents(kind, known[recipe])
      if real then DB.reag[recipe] = real end
      mats = DB.reag[recipe] or mats
      steps[#steps + 1] = {from = math.max(from, rank), to = to, n = n, recipe = recipe}
      for _, m in ipairs(mats) do need[m[1]] = (need[m[1]] or 0) + m[2] * n end
    end
  end
  -- materiales
  local rows, matCost = {}, 0
  local boltRatio = 5
  if plan.bolts then
    local real = kind and known["Bolt of Runecloth"] and reagents(kind, known["Bolt of Runecloth"])
    if real then DB.reag["Bolt of Runecloth"] = real end
    local r = DB.reag["Bolt of Runecloth"]
    if r and r[1] and r[1][1] == RUNECLOTH then boltRatio = r[1][2] end
  end
  for id, n in pairs(need) do
    local _, have = UI.Count(id)
    local row = {id = id, need = n, have = have}
    if plan.bolts and id == BOLT then
      -- bolts que ya tienes + los que salen del Runecloth suelto
      local _, cloth = UI.Count(RUNECLOTH)
      row.cloth, row.ratio = cloth, boltRatio
      local fromCloth = math.floor(cloth / boltRatio)
      row.haveEq = have + fromCloth
      row.miss = math.max(0, n - row.haveEq)
      -- comprar bolts o Runecloth, lo más barato
      local pb, pc = RT:AHPrice(BOLT), RT:AHPrice(RUNECLOTH)
      local perBolt, via = pb, "Bolt"
      if pc and (not pb or pc * boltRatio < pb) then perBolt, via = pc * boltRatio, "Runecloth" end
      row.unit, row.via = perBolt, via
      row.cost = perBolt and row.miss * perBolt
    else
      row.miss = math.max(0, n - have)
      local p, src = unitPrice(id)
      row.unit, row.src = p, src
      row.cost = p and row.miss * p
    end
    if row.cost then matCost = matCost + row.cost end
    rows[#rows + 1] = row
  end
  table.sort(rows, function(a, b) return (a.cost or 0) > (b.cost or 0) end)
  -- recetas
  local recs, recCost = {}, 0
  for _, r in ipairs(plan.recipes) do
    local name, where, cost, skill = r[1], r[2], r[3], r[4]
    local isKnown = known[name] ~= nil or (DB.trainer[name] and DB.trainer[name].known)
    if name:find("^Artisan") and rank and rank > 225 then isKnown = true end
    local c = (DB.trainer[name] and DB.trainer[name].cost) or cost
    recs[#recs + 1] = {name = name, where = where, cost = c, known = isKnown, real = DB.trainer[name] ~= nil, skill = skill}
    if not isKnown then recCost = recCost + (c or 0) end
  end
  table.sort(recs, function(a, b) return (a.skill or 0) < (b.skill or 0) end)
  return {steps = steps, rows = rows, matCost = matCost, recs = recs, recCost = recCost}
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local win, scroll, content, pool = nil, nil, nil, {}
local GREEN = {0.40, 0.90, 0.45}
local W = 420
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function iname(id) return GII(id) or ("objeto " .. id) end
local function iicon(id)
  if C_Item and C_Item.GetItemIconByID then local ok, v = pcall(C_Item.GetItemIconByID, id); if ok and v then return v end end
  return GetItemIcon and GetItemIcon(id)
end

local current -- {key, plan, rank, kind}
-- lo que has quitado del total, por profesión
local function skipSet()
  local k = current and current.key or "?"
  DB.skip = DB.skip or {}
  DB.skip[k] = DB.skip[k] or {}
  return DB.skip[k]
end
local function line(i)
  if pool[i] then return pool[i] end
  local r = CreateFrame("Button", nil, content)
  r:SetHeight(26)
  r.bg = r:CreateTexture(nil, "BACKGROUND"); r.bg:SetAllPoints()
  r.icon = UI.Icon(r, 20); r.icon:SetPoint("LEFT", 8, 0)
  r.a = UI.Text(r, 12, false); r.a:SetPoint("LEFT", 34, 0); r.a:SetPoint("RIGHT", r, "RIGHT", -170, 0); r.a:SetWordWrap(false)
  r.b = UI.Text(r, 11, false, C.dim); r.b:SetPoint("RIGHT", -90, 0); r.b:SetJustifyH("RIGHT")
  r.c = UI.Text(r, 12, true); r.c:SetPoint("RIGHT", -8, 0); r.c:SetJustifyH("RIGHT")
  r.h = UI.Text(r, 11, true, C.accent); r.h:SetPoint("LEFT", 10, 0)
  -- casilla para elegir qué cuenta en el total
  r.cb = CreateFrame("Button", nil, r); r.cb:SetSize(16, 16); r.cb:SetPoint("LEFT", 8, 0)
  r.cb.box = UI.Solid(r.cb, "BACKGROUND", {0.06, 0.05, 0.05}, 1); r.cb.box:SetAllPoints()
  UI.Border(r.cb, C.line)
  r.cb.tick = r.cb:CreateTexture(nil, "ARTWORK"); r.cb.tick:SetPoint("TOPLEFT", -2, 2); r.cb.tick:SetPoint("BOTTOMRIGHT", 2, -2); r.cb.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  r.cb:SetScript("OnClick", function(self) local rr = self:GetParent(); if rr.skipKey then local sk = skipSet(); sk[rr.skipKey] = not sk[rr.skipKey] or nil; RT.Plan.refresh() end end)
  r.cb:Hide()
  r:SetScript("OnEnter", function(self)
    if self.tip then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); self.tip(); GameTooltip:Show() end
  end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  pool[i] = r
  return r
end

local function render(key, plan, rank, res)
  local i, y = 0, 0
  local function add(kind)
    i = i + 1
    local r = line(i)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    r.tip = nil; r.skipKey = nil; r.cb:Hide(); r:SetAlpha(1)
    r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", 8, 0)
    r.icon:SetShown(kind == "item"); r.a:SetShown(kind ~= "head"); r.b:SetShown(kind ~= "head"); r.c:SetShown(kind ~= "head"); r.h:SetShown(kind == "head")
    r.a:ClearAllPoints(); r.a:SetPoint("LEFT", kind == "item" and 34 or 12, 0); r.a:SetPoint("RIGHT", r, "RIGHT", -170, 0)
    r.a:SetTextColor(C.text[1], C.text[2], C.text[3]); r.c:SetTextColor(1, 1, 1)
    r.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.02 or 0)
    r:SetHeight(kind == "head" and 24 or 26)
    y = y + (kind == "head" and 26 or 27)
    r:Show()
    return r
  end
  local sk = skipSet()
  local pick = win.pick
  local matSel, recSel, units, nrec = 0, 0, 0, 0
  -- casilla en la línea (modo elegir): devuelve si cuenta
  local function choose(r, skipKey)
    r.skipKey = skipKey
    local on = not sk[skipKey]
    if pick then
      r.cb:Show(); r.cb.tick:SetShown(on)
      r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", 30, 0)
      r.a:ClearAllPoints(); r.a:SetPoint("LEFT", r.icon:IsShown() and 56 or 32, 0); r.a:SetPoint("RIGHT", r, "RIGHT", -170, 0)
    end
    if not on then r:SetAlpha(0.45) end
    return on
  end
  -- pasos
  local h = add("head"); h.h:SetText("PASOS"); h.bg:SetColorTexture(0, 0, 0, 0)
  if #res.steps == 0 then local r = add("text"); r.a:SetText("|cff66e673¡Ya estás en " .. plan.target .. "!|r"); r.b:SetText(""); r.c:SetText("") end
  for _, st in ipairs(res.steps) do
    local r = add("text")
    r.a:SetText(st.n .. "×  " .. st.recipe); r.b:SetText(st.from .. " – " .. st.to); r.c:SetText("")
  end
  -- materiales
  y = y + 6
  h = add("head"); h.h:SetText("MATERIALES  ·  necesitas / tienes / te falta"); h.bg:SetColorTexture(0, 0, 0, 0)
  for _, m in ipairs(res.rows) do
    local r = add("item")
    r.icon:SetIcon(iicon(m.id))
    local nm = iname(m.id)
    if m.cloth then
      r.a:SetText(nm .. "  |cff8a8075(" .. m.have .. " + " .. m.cloth .. " Runecloth = " .. m.haveEq .. ")|r")
    else
      r.a:SetText(nm)
    end
    if choose(r, "m:" .. m.id) and m.miss > 0 then matSel = matSel + (m.cost or 0); units = units + m.miss end
    r.b:SetText(m.need .. " / " .. (m.haveEq or m.have) .. " / " .. (m.miss > 0 and ("|cffffffff" .. m.miss .. "|r") or "|cff66e6730|r"))
    if m.miss == 0 then r.c:SetText("|TInterface\\RaidFrame\\ReadyCheck-Ready:13:13|t")
    elseif m.cost then r.c:SetText(UI.Money(m.cost, 11))
    else r.c:SetText("|cffaa8866sin precio|r") end
    r.tip = function()
      pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. m.id)
      GameTooltip:AddLine(" ")
      if m.unit then GameTooltip:AddDoubleLine("Precio por unidad", UI.Money(m.unit), 0.8, 0.8, 0.8, 1, 1, 1) end
      if m.src == "tienda" then GameTooltip:AddLine("Se compra en tiendas (precio de vendedor).", 0.7, 0.7, 0.7) end
      if m.cloth then
        GameTooltip:AddLine(("1 Bolt = %d Runecloth. Tienes %d bolts y %d Runecloth sueltos."):format(m.ratio, m.have, m.cloth), 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine("Lo que falta sale más barato comprando " .. (m.via == "Bolt" and "Bolts hechos." or "Runecloth y haciéndolos tú."), C.accent[1], C.accent[2], C.accent[3], true)
      end
      if not m.unit then GameTooltip:AddLine("Sin precio de subasta: búscalo una vez con Auctionator.", 0.7, 0.7, 0.7, true) end
    end
  end
  -- recetas
  if #res.recs > 0 then
    y = y + 6
    h = add("head"); h.h:SetText("RECETAS  ·  [nivel para aprenderla]"); h.bg:SetColorTexture(0, 0, 0, 0)
    for _, rc in ipairs(res.recs) do
      local r = add("text")
      if choose(r, "r:" .. rc.name) and not rc.known then recSel = recSel + (rc.cost or 0); nrec = nrec + 1 end
      local col = rc.known and "8a8075" or ((rc.skill and rank and rank >= rc.skill) and "66e673" or "e0a050")
      r.a:SetText(rc.skill and ("|cff%s[%d]|r  %s"):format(col, rc.skill, rc.name) or rc.name)
      if rc.known then r.a:SetTextColor(0.5, 0.47, 0.42) else r.a:SetTextColor(C.text[1], C.text[2], C.text[3]) end
      r.b:SetText(rc.where)
      r.c:SetText(rc.known and "|cff66e673la tienes|r |TInterface\\RaidFrame\\ReadyCheck-Ready:13:13|t" or (rc.cost and (UI.Money(rc.cost, 11) .. (rc.real and "" or " |cff8a8075*|r")) or "|cffaa8866¿precio?|r"))
      r.tip = function()
        GameTooltip:SetText(rc.name, 1, 1, 1)
        GameTooltip:AddLine(rc.where, C.accent[1], C.accent[2], C.accent[3])
        if rc.skill then
          local ok = rank and rank >= rc.skill
          GameTooltip:AddLine(("Se aprende con %d de profesión%s"):format(rc.skill, rc.known and "" or (ok and ": ya puedes." or (" (te faltan " .. (rc.skill - (rank or 0)) .. ")."))), ok and 0.4 or 0.88, ok and 0.9 or 0.63, ok and 0.45 or 0.31, true)
        end
        GameTooltip:AddLine(rc.real and "Precio leído del entrenador." or "* Precio según la guía: se corrige solo cuando abras el entrenador.", 0.7, 0.7, 0.7, true)
      end
    end
  end
  for j = i + 1, #pool do pool[j]:Hide() end
  content:SetHeight(math.max(1, y)); scroll.Update()
  local total = matSel + recSel
  win.title:SetText(plan.title .. "  " .. rank .. " / " .. plan.target)
  win.total:SetText(UI.Money(total, 14))
  local nskip = 0; for _ in pairs(sk) do nskip = nskip + 1 end
  win.split:SetText(("materiales %s (%d uds)   ·   recetas %s (%d)%s"):format(UI.Money(matSel, 10), units, UI.Money(recSel, 10), nrec,
    nskip > 0 and ("   ·   |cffe0a070%d quitado%s|r"):format(nskip, nskip > 1 and "s" or "") or ""))
  local bank = RajneeCharDB and RajneeCharDB.bankTime
  win.foot.text:SetText((bank and "Banco contado (última vez que lo abriste)" or "|cffe0a070Abre el banco una vez para contar lo que guardas|r") .. (plan.guide and ("  ·  " .. plan.guide) or ""))
  win.res, win.plan = res, plan
end

local function refresh()
  if not win or not win:IsShown() or not current then return end
  local ok, res = pcall(compute, current.key, current.plan, current.rank, current.kind)
  if ok then pcall(render, current.key, current.plan, current.rank, res) else RT:Print("planificador: " .. tostring(res)) end
end

-- Lista de la compra en Auctionator (si su API lo permite)
local function shoppingList()
  local A = Auctionator and Auctionator.API and Auctionator.API.v1
  if not (A and A.CreateShoppingList and win.res) then RT:Print("Auctionator no permite crear listas desde otros addons en esta versión."); return end
  local terms = {}
  for _, m in ipairs(win.res.rows) do
    if m.miss > 0 and m.src ~= "tienda" and not skipSet()["m:" .. m.id] then
      local nm = m.via == "Runecloth" and iname(RUNECLOTH) or iname(m.id)
      terms[#terms + 1] = '"' .. nm .. '"'
    end
  end
  local ok, err = pcall(A.CreateShoppingList, "RajneeTools", "Rajnee · " .. win.plan.title, terms)
  RT:Print(ok and ("lista «Rajnee · " .. win.plan.title .. "» creada en Auctionator (pestaña Shopping).") or ("no he podido crear la lista: " .. tostring(err)))
end

local function build()
  win = UI.Window("RajneePlanFrame", W, 520, {title = "Profesiones", sub = "Lo que te falta para llegar a 300", icon = RT.media .. "icon", db = DB, noPoint = true})
  win:SetPoint("CENTER")
  local hd = CreateFrame("Frame", nil, win.body); hd:SetPoint("TOPLEFT"); hd:SetPoint("TOPRIGHT"); hd:SetHeight(52)
  UI.Solid(hd, "BACKGROUND", C.panel, 0.8):SetAllPoints()
  local l = UI.Text(hd, 10, true, C.dim); l:SetPoint("TOPLEFT", 12, -9); l:SetText("TE FALTA GASTAR")
  win.total = UI.Text(hd, 20, true, {1, 1, 1}); win.total:SetPoint("TOPLEFT", 12, -22)
  win.split = UI.Text(hd, 10, false, C.dim); win.split:SetPoint("BOTTOMRIGHT", -10, 8); win.split:SetJustifyH("RIGHT")
  local sb = UI.Button(hd, "Lista en Auctionator", 140, 20, 10); sb:SetPoint("TOPRIGHT", -10, -8)
  sb.tip = "Crea una lista de la compra en Auctionator con lo que te falta"
  sb:SetScript("OnClick", shoppingList)
  local pb = UI.Button(hd, "Elegir", 64, 20, 10); pb:SetPoint("RIGHT", sb, "LEFT", -6, 0)
  pb:SetScript("OnClick", function(self)
    win.pick = not win.pick
    self.text:SetText(win.pick and "Listo" or "Elegir")
    refresh()
  end)
  pb:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Elegir qué compras", 1, 1, 1); GameTooltip:AddLine("Muestra una casilla en cada material y receta. Lo que desmarques no cuenta en el total ni en la lista de Auctionator (se recuerda).", 0.8, 0.8, 0.8, true); GameTooltip:Show() end)
  pb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local rb = UI.Button(hd, "Todo", 50, 20, 10); rb:SetPoint("RIGHT", pb, "LEFT", -6, 0)
  rb:SetScript("OnClick", function() wipe(skipSet()); refresh() end)
  rb:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Volver a marcar todo", 1, 1, 1); GameTooltip:Show() end)
  rb:SetScript("OnLeave", function() GameTooltip:Hide() end)
  win.foot = UI.Footer(win, 24)
  scroll = UI.Scroll(win.body)
  scroll:SetPoint("TOPLEFT", 0, -56); scroll:SetPoint("BOTTOMRIGHT", 0, 24)
  content = scroll.child; content:SetWidth(W - 10)
  win:SetScript("OnShow", refresh)
end

local function profFrame()
  if CraftFrame and CraftFrame:IsShown() then return CraftFrame end
  if TradeSkillFrame and TradeSkillFrame:IsShown() then return TradeSkillFrame end
  if ProfessionsFrame and ProfessionsFrame:IsShown() then return ProfessionsFrame end
end

local function onProfession()
  local name, rank, kind = openProfession()
  local key, plan = planFor(name)
  if not key then if win and win.auto then win:Hide() end return end
  current = {key = key, plan = plan, rank = rank or 0, kind = kind}
  if not win then build() end
  local pf = profFrame()
  win.docked = pf ~= nil
  if pf then win:ClearAllPoints(); win:SetPoint("TOPLEFT", pf, "TOPRIGHT", pf == TradeSkillFrame and -30 or 4, pf == TradeSkillFrame and -12 or 0) end
  win.auto = true
  win:Show(); refresh()
end

RT.Plan = {refresh = refresh}

-- Entrenador: apuntar precios reales y lo que ya sabes
local function readTrainer()
  if not GetNumTrainerServices then return end
  for i = 1, GetNumTrainerServices() do
    local name, _, cat = GetTrainerServiceInfo(i)
    if name then
      local cost = GetTrainerServiceCost and GetTrainerServiceCost(i)
      DB.trainer[name] = {cost = cost, known = cat == "used"}
    end
  end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({"TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE", "CRAFT_SHOW", "CRAFT_UPDATE", "CRAFT_CLOSE",
  "TRADE_SKILL_LIST_UPDATE", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED", "TRAINER_SHOW", "TRAINER_UPDATE", "GET_ITEM_INFO_RECEIVED"}) do pcall(ev.RegisterEvent, ev, e) end
local pend
ev:SetScript("OnEvent", function(_, e)
  if e == "TRAINER_SHOW" or e == "TRAINER_UPDATE" then pcall(readTrainer); return end
  if e == "TRADE_SKILL_CLOSE" or e == "CRAFT_CLOSE" then
    C_Timer.After(0.1, function() if win and win.auto and not profFrame() then win:Hide() end end); return
  end
  if e == "TRADE_SKILL_SHOW" or e == "CRAFT_SHOW" then C_Timer.After(0.2, function() pcall(onProfession) end); return end
  if win and win:IsShown() and not pend then
    pend = true
    C_Timer.After(0.4, function() pend = false; local name, rank, kind = openProfession(); if current and name then current.rank, current.kind = rank or current.rank, kind end; refresh() end)
  end
end)

SLASH_RAJNEEPLAN1 = "/plan"
SlashCmdList.RAJNEEPLAN = function(msg)
  msg = (msg or ""):lower()
  local key = (msg:find("ench") or msg:find("enc")) and "enchanting" or (msg:find("tail") or msg:find("sas")) and "tailoring" or nil
  if not key then RT:Print("/plan sastreria  o  /plan encantamiento (o abre la profesión)"); return end
  local plan = PLANS[key]
  local rank = RT:Skill(plan.names[1], plan.names[2]) or plan.steps[1][1]
  if rank == 1 then rank = plan.steps[1][1] end
  current = {key = key, plan = plan, rank = rank, kind = nil}
  if not win then build() end
  win.auto = false
  if win.docked then win.docked = false; win:ClearAllPoints(); if DB.pos then win:SetPoint(DB.pos[1], UIParent, DB.pos[2], DB.pos[3], DB.pos[4]) else win:SetPoint("CENTER") end end
  win:Show(); refresh()
end

RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.plan = RajneeCharDB.plan or {}
DB = RajneeCharDB.plan
DB.known, DB.reag, DB.trainer = DB.known or {}, DB.reag or {}, DB.trainer or {}
end)
