-- Módulo de Rajnee Tools (generado a partir del addon independiente)
local RT = RajneeTools
RT:ModuleBody("questbolsa", function()
-- QuestBolsa 2.0 · Objetos de quest en tus bolsas
-- Usa la base de datos de QuestieDB (Forever) para saber a qué quests pertenece cada objeto.
-- Regla de oro: solo marca "Se puede tirar" cuando TODAS sus quests (de tu facción/clase) están entregadas.
-- Si no hay datos, nunca te dice que lo tires.

local DB
local ADDON = "RajneeTools"
local function GetItemInfo(x) local f = (C_Item and C_Item.GetItemInfo) or _G.GetItemInfo; if f then return f(x) end end

local ST = {
  SOBRA = {order = 1, label = "Se puede tirar", color = {1, 0.35, 0.35}},
  PEND  = {order = 2, label = "Quest pendiente", color = {1, 0.82, 0.2}},
  INICIA= {order = 3, label = "Inicia quest", color = {1, 0.6, 0.15}},
  HERR  = {order = 4, label = "Herramienta/llave", color = {0.45, 0.75, 1}},
  NODATA= {order = 5, label = "Sin datos", color = {0.6, 0.6, 0.6}},
  USO   = {order = 6, label = "En uso", color = {0.35, 1, 0.35}},
}

-------------------------------------------------------------------------------
-- Utilidades de API (Forever / Classic)
-------------------------------------------------------------------------------
local CC = C_Container
local function bagSlots(b) if CC and CC.GetContainerNumSlots then return CC.GetContainerNumSlots(b) or 0 end return GetContainerNumSlots and GetContainerNumSlots(b) or 0 end
local function freeSlots(b) if CC and CC.GetContainerNumFreeSlots then return (CC.GetContainerNumFreeSlots(b)) or 0 end return (GetContainerNumFreeSlots and GetContainerNumFreeSlots(b)) or 0 end
local function bagItem(b, s)
  if CC and CC.GetContainerItemInfo then
    local i = CC.GetContainerItemInfo(b, s)
    if i then return i.itemID, i.stackCount, i.hyperlink, i.iconFileID end
    return
  end
  local tex, count, _, _, _, _, link, _, _, id = GetContainerItemInfo(b, s)
  return id, count, link, tex
end
local function pickup(b, s) if CC and CC.PickupContainerItem then CC.PickupContainerItem(b, s) else PickupContainerItem(b, s) end end
local function itemClass(id)
  local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not f then return end
  local _, _, _, _, _, classID = f(id)
  return classID
end
local function isDone(q)
  if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then return C_QuestLog.IsQuestFlaggedCompleted(q) end
  if IsQuestFlaggedCompleted then return IsQuestFlaggedCompleted(q) end
  return false
end
local function hasBit(mask, idx) -- mask puede pasar de 32 bits: aritmética, no bit.band
  if not mask or mask == 0 or not idx then return true end
  return math.floor(mask / 2 ^ (idx - 1)) % 2 == 1
end
local _, myClass, myClassId = UnitClass("player")
local _, _, myRaceId = UnitRace("player")

-- XP en Forever: 100% hasta 5 niveles por encima, luego 80/60/50% (fórmula de Questie para Forever)
local function adjXP(base, qlvl)
  if not base or base <= 0 then return 0 end
  local lvl = UnitLevel("player")
  if GetMaxPlayerLevel and lvl >= GetMaxPlayerLevel() then return 0 end
  local m = 2 * ((qlvl or lvl) - lvl) + 20
  if m < 5 then m = 5 elseif m > 10 then m = 10 end
  local xp = base * m / 10
  if xp <= 100 then xp = 5 * math.floor((xp + 2) / 5)
  elseif xp <= 500 then xp = 10 * math.floor((xp + 5) / 10)
  elseif xp <= 1000 then xp = 25 * math.floor((xp + 12) / 25)
  else xp = 50 * math.floor((xp + 25) / 50) end
  return xp
end
local function fmtNum(n)
  local s = tostring(math.floor(n))
  while true do local k; s, k = s:gsub("^(%d+)(%d%d%d)", "%1.%2"); if k == 0 then break end end
  return s
end

-------------------------------------------------------------------------------
-- Registro de quests
-------------------------------------------------------------------------------
local LOG = {ids = {}, text = {}, byName = {}}
local function readLog()
  local ids, text, byName = {}, {}, {}
  local modern = C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo
  local n = modern and C_QuestLog.GetNumQuestLogEntries() or (GetNumQuestLogEntries and GetNumQuestLogEntries()) or 0
  local prevSel = GetQuestLogSelection and GetQuestLogSelection()
  for i = 1, n do
    local title, isHeader, qid, level
    if modern then
      local info = C_QuestLog.GetInfo(i)
      if info then title, isHeader, qid, level = info.title, info.isHeader, info.questID, info.level end
    else
      local h, id, l
      title, l, _, h, _, _, _, id = GetQuestLogTitle(i)
      isHeader, qid, level = h, id, l
    end
    if title and not isHeader then
      local t = {title}
      if modern and qid and C_QuestLog.GetQuestObjectives then
        for _, o in ipairs(C_QuestLog.GetQuestObjectives(qid) or {}) do t[#t + 1] = o.text or "" end
      elseif GetNumQuestLeaderBoards then
        for j = 1, (GetNumQuestLeaderBoards(i) or 0) do t[#t + 1] = (GetQuestLogLeaderBoard(j, i)) or "" end
      end
      pcall(function()
        if SelectQuestLogEntry and GetQuestLogQuestText then
          SelectQuestLogEntry(i)
          local d, o = GetQuestLogQuestText()
          t[#t + 1] = d or ""; t[#t + 1] = o or ""
        end
      end)
      local entry = {id = qid, title = title, level = level, blob = table.concat(t, "\n"):lower()}
      if qid then ids[qid] = entry end
      text[#text + 1] = entry
      byName[title] = entry
    end
  end
  if prevSel and SelectQuestLogEntry then pcall(SelectQuestLogEntry, prevSel) end
  LOG.ids, LOG.text, LOG.byName = ids, text, byName
end

-------------------------------------------------------------------------------
-- Clasificación
-------------------------------------------------------------------------------
local function questFor(q)
  local d = QB_QUESTS and QB_QUESTS[q]
  if not d then return end
  if not hasBit(d[5], myRaceId) or not hasBit(d[6], myClassId) then return end -- otra facción/clase
  return d
end
local function exclusiveDone(d)
  for _, e in ipairs(d[7] or {}) do if isDone(e) or LOG.ids[e] then return true end end
end

-- Devuelve: estado, lista de {q, nombre, nivel, xp, estado}, quest principal
local function classify(id, name)
  local rel = QB_ITEMS and QB_ITEMS[id]
  local start = QB_START and QB_START[id]
  local rewardOf = QB_REWARD and QB_REWARD[id]
  local list, inLog, pending, mainQ = {}, false, false, nil

  local function addQ(q, tag)
    local d = questFor(q)
    if not d then return end
    local st
    if LOG.ids[q] then st = "log"; inLog = true
    elseif isDone(q) then st = "done"
    elseif exclusiveDone(d) then st = "closed"
    else st = "todo"; pending = true end
    if d[8] == 1 and st ~= "log" then st = "rep"; pending = true end
    local e = {q = q, name = d[1], lvl = d[2], req = d[3], xp = adjXP(d[4], d[2]), st = st, tag = tag}
    list[#list + 1] = e
    local rank = {log = 1, todo = 2, rep = 3, done = 4, closed = 5}
    if not mainQ or rank[st] < rank[mainQ.st] then mainQ = e end
  end

  if rel then for _, q in ipairs(rel) do addQ(q) end end
  if start and not (rel and tContains and tContains(rel, start)) then addQ(start, "inicia") end

  if #list > 0 then
    if inLog then return "USO", list, mainQ end
    if start then
      local d = questFor(start)
      if d and not isDone(start) and not LOG.ids[start] and not exclusiveDone(d) then return "INICIA", list, mainQ end
    end
    if pending then return "PEND", list, mainQ end
    return "SOBRA", list, mainQ
  end

  if rewardOf then
    local d = QB_QUESTS[rewardOf]
    return "HERR", {{q = rewardOf, name = d and d[1] or "?", lvl = d and d[2], st = "reward"}}, nil
  end

  -- Sin datos en la base: buscamos el nombre en el texto de tus quests activas
  if name then
    local low = name:lower()
    for _, e in ipairs(LOG.text) do
      if e.blob:find(low, 1, true) then
        local m = {q = e.id, name = e.title, lvl = e.level, st = "log"}
        return "USO", {m}, m
      end
    end
  end
  return "NODATA", {}, nil
end

-------------------------------------------------------------------------------
-- Escaneo de bolsas
-------------------------------------------------------------------------------
local RESULTS, FREE, TOTAL, NSOBRA = {}, 0, 0, 0
local function scan()
  readLog()
  local res, seen = {}, {}
  FREE, TOTAL = 0, 0
  for b = 0, (NUM_BAG_SLOTS or 4) do
    local n = bagSlots(b)
    TOTAL = TOTAL + n
    FREE = FREE + freeSlots(b)
    for s = 1, n do
      local id, count, link, icon = bagItem(b, s)
      if id then
        local cls = itemClass(id)
        local known = (QB_ITEMS and QB_ITEMS[id]) or (QB_START and QB_START[id]) or (QB_REWARD and QB_REWARD[id])
        if cls == 12 or known then
          local name = link and link:match("%[(.-)%]") or (GetItemInfo(id))
          local st, list, mainQ = classify(id, name)
          local key = id
          if seen[key] then
            seen[key].count = seen[key].count + (count or 1)
          else
            local r = {id = id, bag = b, slot = s, count = count or 1, link = link, icon = icon, name = name or ("item " .. id), st = st, list = list, main = mainQ}
            seen[key] = r
            res[#res + 1] = r
          end
        end
      end
    end
  end
  table.sort(res, function(a, b)
    local oa, ob = ST[a.st].order, ST[b.st].order
    if oa ~= ob then return oa < ob end
    return a.name < b.name
  end)
  NSOBRA = 0
  for _, r in ipairs(res) do if r.st == "SOBRA" then NSOBRA = NSOBRA + 1 end end
  RESULTS = res
  return res
end

-------------------------------------------------------------------------------
-- Interfaz
-------------------------------------------------------------------------------
local frame, rows, header, foot, scroll
local ROWH, NROWS = 34, 13
local offset = 0
local UI, C = RT.UI, RT.C

local function stText(e)
  if e.st == "log" then return "|cff55ff55en tu registro|r"
  elseif e.st == "done" then return "|cff888888entregada|r"
  elseif e.st == "closed" then return "|cff888888ya no disponible|r"
  elseif e.st == "rep" then return "|cffffd133repetible|r"
  elseif e.st == "reward" then return "|cff73bfffrecompensa de esta quest|r"
  end
  return "|cffffd133no la tienes aún|r"
end

local function xpInfo(e)
  if not e or not e.xp or e.xp <= 0 then return "" end
  local max = UnitXPMax("player") or 0
  local pct = max > 0 and (e.xp / max * 100) or 0
  return string.format("%s XP · %.1f%% nivel", fmtNum(e.xp), pct), pct
end

local function rowTooltip(self)
  local r = self.data
  if not r then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  if r.link then GameTooltip:SetHyperlink(r.link) else GameTooltip:SetText(r.name) end
  GameTooltip:AddLine(" ")
  local c = ST[r.st].color
  GameTooltip:AddLine("QuestBolsa: " .. ST[r.st].label, c[1], c[2], c[3])
  for _, e in ipairs(r.list or {}) do
    local x = xpInfo(e)
    GameTooltip:AddDoubleLine((e.tag == "inicia" and "Inicia: " or "") .. (e.name or "?") .. (e.lvl and (" [" .. e.lvl .. "]") or ""), stText(e), 1, 1, 1)
    if x ~= "" and e.st ~= "done" and e.st ~= "closed" then GameTooltip:AddLine("   " .. x, 0.8, 0.8, 0.8) end
  end
  if r.st == "SOBRA" then GameTooltip:AddLine("Todas sus quests están entregadas. Clic derecho: destruir.", 1, 0.5, 0.5, true)
  elseif r.st == "NODATA" then GameTooltip:AddLine("No aparece en la base de datos (quizá contenido nuevo de Forever). No lo tires sin mirar.", 0.7, 0.7, 0.7, true)
  elseif r.st == "HERR" then GameTooltip:AddLine("Te lo dio una quest y no consta que haga falta para otra. Puede ser una llave o una herramienta: decide tú.", 0.6, 0.8, 1, true)
  elseif r.st == "PEND" then GameTooltip:AddLine("Lo pide una quest que aún no tienes. Guárdalo si piensas hacerla.", 1, 0.85, 0.3, true)
  end
  GameTooltip:AddLine("Clic izquierdo: coger el objeto.", 0.6, 0.6, 0.6)
  GameTooltip:Show()
end

local function confirmDestroy(r)
  StaticPopupDialogs["QUESTBOLSA_DESTROY"] = StaticPopupDialogs["QUESTBOLSA_DESTROY"] or {
    text = "¿Destruir %s?\n|cff999999Todas sus quests están entregadas.|r",
    button1 = YES or "Sí", button2 = NO or "No",
    OnAccept = function(_, data)
      local id = bagItem(data.bag, data.slot)
      if id ~= data.id then print("|cffffd100QuestBolsa|r: el objeto se ha movido, vuelve a intentarlo."); return end
      ClearCursor(); pickup(data.bag, data.slot)
      if CursorHasItem and CursorHasItem() then DeleteCursorItem() end
    end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
  }
  local d = StaticPopup_Show("QUESTBOLSA_DESTROY", r.link or r.name)
  if d then d.data = {bag = r.bag, slot = r.slot, id = r.id} end
end

local function refresh()
  if not frame or not frame:IsShown() then return end
  scan()
  local maxOff = math.max(0, #RESULTS - NROWS)
  if offset > maxOff then offset = maxOff end
  header.free:SetText(string.format("%d/%d", FREE, TOTAL))
  header.drop:SetText(NSOBRA)
  header.drop:SetTextColor(NSOBRA > 0 and 1 or C.dim[1], NSOBRA > 0 and 0.42 or C.dim[2], NSOBRA > 0 and 0.38 or C.dim[3])
  for i = 1, NROWS do
    local row, r = rows[i], RESULTS[i + offset]
    row.data = r
    if r then
      row.icon:SetIcon(r.icon or (GetItemIcon and GetItemIcon(r.id)) or 134400)
      row.icon.count:SetText(r.count > 1 and r.count or "")
      row.name:SetText(r.name)
      local e = r.main
      local info = ""
      if e then
        local x = xpInfo(e)
        local lc = (e.lvl and e.lvl <= UnitLevel("player") - 6) and "|cff8a8075" or "|cffd4a24c"
        info = (e.lvl and (lc .. "Nv " .. e.lvl .. "|r") or "") .. ((x ~= "" and e.st ~= "done" and e.st ~= "closed") and ("   " .. x) or "")
        if e.name then info = info .. (info ~= "" and "   ·   " or "") .. e.name end
      end
      row.info:SetText(info)
      local c = ST[r.st].color
      row.status:SetText(ST[r.st].label)
      row.status:SetTextColor(c[1], c[2], c[3])
      row.pill:SetBorderColor(c[1], c[2], c[3], 0.6)
      row.pill.bg:SetColorTexture(c[1], c[2], c[3], 0.14)
      row.pill:SetWidth(math.max(70, (row.status:GetStringWidth() or 60) + 16))
      row.stripe:SetColorTexture(c[1], c[2], c[3], 1)
      row.stripe:SetShown(r.st == "SOBRA")
      row.bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.025 or 0)
      row:Show()
    else
      row:Hide()
    end
  end
  -- barra de scroll
  if maxOff > 0 then
    local h = scroll:GetHeight() or (NROWS * ROWH)
    local th = math.max(20, h * NROWS / #RESULTS)
    scroll.thumb:SetHeight(th); scroll.thumb:ClearAllPoints(); scroll.thumb:SetPoint("TOP", scroll, "TOP", 0, -(h - th) * offset / maxOff)
    scroll:Show()
  else scroll:Hide() end
  foot.text:SetText(#RESULTS == 0 and "No tienes objetos de quest en las bolsas." or "Clic: coger el objeto  ·  clic derecho en «Se puede tirar»: destruir  ·  pasa el ratón para ver sus quests")
end

local function build()
  frame = UI.Window("QuestBolsaFrame", 520, 38 + 34 + NROWS * ROWH + 28, {title = "Objetos de quest", sub = "QuestBolsa · qué puedes tirar y qué no", icon = "Interface\\Icons\\INV_Misc_Bag_10", db = DB, noPoint = true})
  if not DB.pos then frame:SetPoint("CENTER", UIParent, "CENTER", -300, 0) end
  -- resumen
  header = CreateFrame("Frame", nil, frame.body); header:SetPoint("TOPLEFT", 0, 0); header:SetPoint("TOPRIGHT", 0, 0); header:SetHeight(34)
  local function stat(x, label)
    local l = UI.Text(header, 10, true, C.dim); l:SetPoint("LEFT", x, 0); l:SetText(label:upper())
    local v = UI.Text(header, 16, true, {1, 1, 1}); v:SetPoint("LEFT", l, "RIGHT", 8, 0)
    return v
  end
  header.free = stat(14, "Huecos libres")
  header.drop = stat(190, "Se pueden tirar")
  local ln = UI.Solid(header, "ARTWORK", C.line, 1); ln:SetHeight(1); ln:SetPoint("BOTTOMLEFT", 8, 0); ln:SetPoint("BOTTOMRIGHT", -8, 0)
  foot = UI.Footer(frame, 26)
  -- filas
  local list = CreateFrame("Frame", nil, frame.body)
  list:SetPoint("TOPLEFT", 0, -36); list:SetPoint("BOTTOMRIGHT", 0, 26)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, d) offset = math.max(0, offset - d * 3); refresh() end)
  scroll = CreateFrame("Frame", nil, list); scroll:SetPoint("TOPRIGHT", -3, -2); scroll:SetPoint("BOTTOMRIGHT", -3, 2); scroll:SetWidth(3)
  UI.Solid(scroll, "BACKGROUND", C.line, 0.35):SetAllPoints()
  scroll.thumb = UI.Solid(scroll, "ARTWORK", C.accent, 0.85); scroll.thumb:SetWidth(3)
  rows = {}
  for i = 1, NROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetHeight(ROWH - 1)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * ROWH); row:SetPoint("RIGHT", list, "RIGHT", -8, 0)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.bg = row:CreateTexture(nil, "BACKGROUND"); row.bg:SetAllPoints()
    local hl = row:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.05)
    row.stripe = row:CreateTexture(nil, "ARTWORK"); row.stripe:SetPoint("TOPLEFT"); row.stripe:SetPoint("BOTTOMLEFT"); row.stripe:SetWidth(3)
    row.icon = UI.Icon(row, 28); row.icon:SetPoint("LEFT", 10, 0)
    row.name = UI.Text(row, 13, true, {1, 1, 1}); row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 9, -1); row.name:SetPoint("RIGHT", row, "RIGHT", -140, 0); row.name:SetWordWrap(false)
    row.info = UI.Text(row, 10, false, C.dim); row.info:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 9, 1); row.info:SetPoint("RIGHT", row, "RIGHT", -140, 0); row.info:SetWordWrap(false)
    row.pill = CreateFrame("Frame", nil, row); row.pill:SetSize(110, 20); row.pill:SetPoint("RIGHT", -8, 0)
    row.pill.bg = row.pill:CreateTexture(nil, "BACKGROUND"); row.pill.bg:SetAllPoints()
    UI.Border(row.pill, C.line)
    row.status = UI.Text(row.pill, 11, true); row.status:SetPoint("CENTER"); row.status:SetJustifyH("CENTER")
    row:SetScript("OnEnter", rowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", function(self, btn)
      local r = self.data; if not r then return end
      if btn == "LeftButton" then
        if IsModifiedClick and IsModifiedClick("CHATLINK") and r.link then ChatEdit_InsertLink(r.link) return end
        pickup(r.bag, r.slot)
      elseif btn == "RightButton" and r.st == "SOBRA" then
        confirmDestroy(r)
      end
    end)
    rows[i] = row
  end
  frame:SetScript("OnShow", function() offset = 0; refresh() end)
end

local function toggle()
  if not frame then build() end
  if frame:IsShown() then frame:Hide() else frame:Show() end
end

-------------------------------------------------------------------------------
-- Tooltip de objetos en bolsas
-------------------------------------------------------------------------------
local function addTip(tt, id)
  if not id then return end
  local known = (QB_ITEMS and QB_ITEMS[id]) or (QB_START and QB_START[id]) or (QB_REWARD and QB_REWARD[id])
  if not known and itemClass(id) ~= 12 then return end
  if not next(LOG.ids) then readLog() end
  local name = GetItemInfo(id)
  local st, list, mainQ = classify(id, name)
  local c = ST[st].color
  local txt = "QuestBolsa: " .. ST[st].label
  if mainQ and mainQ.name then txt = txt .. " · " .. mainQ.name end
  tt:AddLine(txt, c[1], c[2], c[3])
  tt:Show()
end
local function hookTips()
  if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
      if tt ~= GameTooltip or not data then return end
      pcall(addTip, tt, data.id)
    end)
  else
    GameTooltip:HookScript("OnTooltipSetItem", function(tt)
      local _, link = tt:GetItem()
      local id = link and tonumber(link:match("item:(%d+)"))
      pcall(addTip, tt, id)
    end)
  end
end

-------------------------------------------------------------------------------
-- Eventos y comandos
-------------------------------------------------------------------------------
local nudged = false
local function onBagsOpened()
  if DB.auto then
    if not frame then build() end
    scan()
    if NSOBRA > 0 then frame:Show() end
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("QUEST_LOG_UPDATE")
ev:RegisterEvent("QUEST_TURNED_IN")
local pending = false
ev:SetScript("OnEvent", function(_, e, arg)
  if e == "PLAYER_LOGIN" then
    hookTips()
    for _, fn in ipairs({"OpenAllBags", "ToggleAllBags", "OpenBackpack", "ToggleBackpack"}) do
      if _G[fn] then hooksecurefunc(fn, onBagsOpened) end
    end
  else
    if pending then return end
    pending = true
    C_Timer.After(0.4, function()
      pending = false
      if frame and frame:IsShown() then refresh() end
      if e == "BAG_UPDATE_DELAYED" then
        local free = 0
        for b = 0, (NUM_BAG_SLOTS or 4) do free = free + freeSlots(b) end
        if free <= 4 and not nudged then
          nudged = true
          scan()
          if NSOBRA > 0 then print(string.format("|cffffd100QuestBolsa|r: te quedan %d huecos y tienes %d objetos de quest que se pueden tirar. Escribe |cffffffff/qb|r.", free, NSOBRA)) end
        elseif free > 8 then nudged = false end
      end
    end)
  end
end)

RT.QB = {toggle = function() toggle() end}
SLASH_QUESTBOLSA1 = "/qb"
SLASH_QUESTBOLSA2 = "/questbolsa"
SlashCmdList.QUESTBOLSA = function(msg)
  msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if msg == "auto" then
    DB.auto = not DB.auto
    print("|cffffd100QuestBolsa|r: abrir al abrir bolsas (si hay algo que tirar) " .. (DB.auto and "|cff55ff55activado|r" or "|cffff5555desactivado|r"))
  elseif msg == "reset" then
    DB.pos = nil
    if frame then frame:ClearAllPoints(); frame:SetPoint("CENTER", UIParent, "CENTER", -300, 0) end
  else
    toggle()
  end
end

QuestBolsaDB = QuestBolsaDB or {}
DB = QuestBolsaDB
end)
