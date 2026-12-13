-- Rajnee Tools · Teclas: perfiles de teclas por spec, con un teclado para verlos y editarlos,
-- arrastrar hechizos, aplicarlos de golpe (atajos y, si quieres, barras) y copiar/pegar.
local RT = RajneeTools
RT:ModuleBody("teclas", function()
local UI, C = RT.UI, RT.C

-- generado desde las teclas de la web del Grimorio
local DEFAULTS = {
  ["Arcano"] = {
    ["1"] = {t = "spell", n = "Fire Blast"},
    ["2"] = {t = "spell", n = "Arcane Wrath"},
    ["3"] = {t = "spell", n = "Arcane Explosion"},
    ["4"] = {t = "spell", n = "Fireball", r = 1},
    ["5"] = {t = "cmd", c = "INTERACTTARGET", n = "Interactuar"},
    ["C"] = {t = "spell", n = "Frost Nova", r = 1},
    ["CTRL-1"] = {t = "spell", n = "Presence of Mind"},
    ["CTRL-2"] = {t = "macro", n = "RT Abalorio", body = "#showtooltip 13\n/use 13"},
    ["CTRL-3"] = {t = "spell", n = "Flamestrike"},
    ["CTRL-4"] = {t = "spell", n = "Blizzard"},
    ["CTRL-C"] = {t = "cmd", c = "TOGGLECHARACTER0", n = "Panel de personaje"},
    ["CTRL-D"] = {t = "macro", n = "RT Conjurar", body = "#showtooltip Conjure Mana Ruby\n/castsequence reset=30 Conjure Mana Ruby, Conjure Mana Citrine, Conjure Mana Jade"},
    ["CTRL-E"] = {t = "spell", n = "Polymorph"},
    ["CTRL-F"] = {t = "spell", n = "Rapid Regeneration"},
    ["CTRL-BUTTON3"] = {t = "todo", n = "Poción de daño"},
    ["CTRL-BUTTON4"] = {t = "todo", n = "Mana Potion"},
    ["CTRL-BUTTON5"] = {t = "todo", n = "Healing Potion"},
    ["CTRL-Q"] = {t = "spell", n = "Frostbolt", r = 1},
    ["CTRL-R"] = {t = "spell", n = "Remove Lesser Curse"},
    ["CTRL-V"] = {t = "spell", n = "Mana Shield"},
    ["CTRL-X"] = {t = "spell", n = "Dampen Magic"},
    ["CTRL-`"] = {t = "cmd", c = "CLEARFOCUS", n = "Quitar foco"},
    ["E"] = {t = "spell", n = "Pyroblast"},
    ["F"] = {t = "spell", n = "Blink"},
    ["G"] = {t = "todo", n = "Portales (OPie)"},
    ["BUTTON4"] = {t = "todo", n = "Beber (agua conjurada)"},
    ["BUTTON5"] = {t = "todo", n = "Comer"},
    ["Q"] = {t = "spell", n = "Arcane Blast"},
    ["R"] = {t = "spell", n = "Shoot"},
    ["SHIFT-1"] = {t = "spell", n = "Blizzard", r = 1},
    ["SHIFT-4"] = {t = "spell", n = "Fireball"},
    ["SHIFT-C"] = {t = "spell", n = "Slow Fall"},
    ["SHIFT-D"] = {t = "macro", n = "RT Gemas", body = "#showtooltip\n/use Mana Ruby\n/use Mana Citrine\n/use Mana Jade"},
    ["SHIFT-E"] = {t = "spell", n = "Scorch"},
    ["SHIFT-F"] = {t = "spell", n = "Berserking"},
    ["SHIFT-G"] = {t = "item", id = 6948},
    ["SHIFT-BUTTON4"] = {t = "spell", n = "Conjure Water"},
    ["SHIFT-BUTTON5"] = {t = "spell", n = "Conjure Food"},
    ["SHIFT-Q"] = {t = "spell", n = "Arcane Missiles"},
    ["SHIFT-R"] = {t = "spell", n = "Evocation"},
    ["SHIFT-SPACE"] = {t = "todo", n = "Montura"},
    ["SHIFT-T"] = {t = "spell", n = "Arcane Brilliance"},
    ["SHIFT-V"] = {t = "spell", n = "Ice Armor"},
    ["SHIFT-X"] = {t = "spell", n = "Amplify Magic"},
    ["SHIFT-`"] = {t = "cmd", c = "FOCUSTARGET", n = "Foco"},
    ["T"] = {t = "spell", n = "Arcane Intellect"},
    ["V"] = {t = "spell", n = "Mage Armor"},
    ["X"] = {t = "spell", n = "Cone of Cold"},
    ["Z"] = {t = "macro", n = "RT Arcane Power", body = "#showtooltip Arcane Power\n/use 13\n/cast Arcane Power"},
    ["`"] = {t = "spell", n = "Counterspell"},
  },
  ["Escarcha"] = {
    ["1"] = {t = "spell", n = "Fire Blast"},
    ["2"] = {t = "spell", n = "Arcane Wrath"},
    ["3"] = {t = "spell", n = "Arcane Explosion"},
    ["4"] = {t = "spell", n = "Fireball", r = 1},
    ["5"] = {t = "cmd", c = "INTERACTTARGET", n = "Interactuar"},
    ["C"] = {t = "spell", n = "Frost Nova"},
    ["CTRL-1"] = {t = "spell", n = "Cold Snap"},
    ["CTRL-2"] = {t = "macro", n = "RT Abalorio", body = "#showtooltip 13\n/use 13"},
    ["CTRL-3"] = {t = "spell", n = "Flamestrike"},
    ["CTRL-4"] = {t = "spell", n = "Blizzard"},
    ["CTRL-C"] = {t = "cmd", c = "TOGGLECHARACTER0", n = "Panel de personaje"},
    ["CTRL-D"] = {t = "macro", n = "RT Conjurar", body = "#showtooltip Conjure Mana Ruby\n/castsequence reset=30 Conjure Mana Ruby, Conjure Mana Citrine, Conjure Mana Jade"},
    ["CTRL-E"] = {t = "spell", n = "Polymorph"},
    ["CTRL-F"] = {t = "spell", n = "Rapid Regeneration"},
    ["CTRL-BUTTON3"] = {t = "todo", n = "Poción de daño"},
    ["CTRL-BUTTON4"] = {t = "todo", n = "Mana Potion"},
    ["CTRL-BUTTON5"] = {t = "todo", n = "Healing Potion"},
    ["CTRL-Q"] = {t = "spell", n = "Frostbolt", r = 1},
    ["CTRL-R"] = {t = "spell", n = "Remove Lesser Curse"},
    ["CTRL-V"] = {t = "spell", n = "Mana Shield"},
    ["CTRL-X"] = {t = "spell", n = "Dampen Magic"},
    ["CTRL-`"] = {t = "cmd", c = "CLEARFOCUS", n = "Quitar foco"},
    ["E"] = {t = "spell", n = "Ice Lance"},
    ["F"] = {t = "spell", n = "Blink"},
    ["G"] = {t = "todo", n = "Portales (OPie)"},
    ["BUTTON3"] = {t = "spell", n = "Ice Block"},
    ["BUTTON4"] = {t = "todo", n = "Beber (agua conjurada)"},
    ["BUTTON5"] = {t = "todo", n = "Comer"},
    ["Q"] = {t = "spell", n = "Frostbolt"},
    ["R"] = {t = "spell", n = "Shoot"},
    ["SHIFT-1"] = {t = "spell", n = "Blizzard", r = 1},
    ["SHIFT-4"] = {t = "spell", n = "Fireball"},
    ["SHIFT-C"] = {t = "spell", n = "Slow Fall"},
    ["SHIFT-D"] = {t = "macro", n = "RT Gemas", body = "#showtooltip\n/use Mana Ruby\n/use Mana Citrine\n/use Mana Jade"},
    ["SHIFT-E"] = {t = "spell", n = "Scorch"},
    ["SHIFT-F"] = {t = "spell", n = "Berserking"},
    ["SHIFT-G"] = {t = "item", id = 6948},
    ["SHIFT-BUTTON4"] = {t = "spell", n = "Conjure Water"},
    ["SHIFT-BUTTON5"] = {t = "spell", n = "Conjure Food"},
    ["SHIFT-R"] = {t = "spell", n = "Evocation"},
    ["SHIFT-SPACE"] = {t = "todo", n = "Montura"},
    ["SHIFT-T"] = {t = "spell", n = "Arcane Brilliance"},
    ["SHIFT-V"] = {t = "spell", n = "Ice Armor"},
    ["SHIFT-X"] = {t = "spell", n = "Amplify Magic"},
    ["SHIFT-`"] = {t = "cmd", c = "FOCUSTARGET", n = "Foco"},
    ["T"] = {t = "spell", n = "Arcane Intellect"},
    ["V"] = {t = "spell", n = "Mage Armor"},
    ["X"] = {t = "spell", n = "Cone of Cold"},
    ["Z"] = {t = "spell", n = "Ice Barrier"},
    ["`"] = {t = "spell", n = "Counterspell"},
  },
}

-------------------------------------------------------------------------------
-- Datos
-------------------------------------------------------------------------------
local DB -- RajneeToolsDB.keys = {profiles = {[nombre] = {[tecla] = entrada}}, order = {...}}
local CDB -- RajneeCharDB (perfil activo por personaje)

local LAYERS = {{"", "Sin modificador"}, {"SHIFT-", "Shift"}, {"CTRL-", "Ctrl"}, {"ALT-", "Alt"}}
local ROWS = {
  {x = 0,  keys = {"`", "1", "2", "3", "4", "5", "6"}},
  {x = 32, keys = {"TAB", "Q", "W", "E", "R", "T"}},
  {x = 48, keys = {"A", "S", "D", "F", "G"}},
  {x = 64, keys = {"Z", "X", "C", "V", "B"}},
  {x = 0,  keys = {"SPACE", "BUTTON3", "BUTTON4", "BUTTON5"}},
}
local MOVE = {W = true, A = true, S = true, D = true, SPACE = true}
local LABEL = {BUTTON3 = "Ratón 3", BUTTON4 = "Ratón 4", BUTTON5 = "Ratón 5", SPACE = "Espacio", TAB = "Tab"}

local function allKeys()
  local t = {}
  for _, ly in ipairs(LAYERS) do for _, row in ipairs(ROWS) do for _, k in ipairs(row.keys) do t[#t + 1] = ly[1] .. k end end end
  return t
end

-------------------------------------------------------------------------------
-- Libro de hechizos: nombre -> {max = id, ranks = {[n] = id}, icon}
-------------------------------------------------------------------------------
local book, bookList
local function spellIcon(id)
  if C_Spell and C_Spell.GetSpellTexture then local ok, v = pcall(C_Spell.GetSpellTexture, id); if ok and v then return v end end
  if GetSpellTexture then return GetSpellTexture(id) end
end
local function scanBook()
  book, bookList = {}, {}
  local function add(name, sub, id)
    if not name or not id then return end
    local r = sub and tonumber(sub:match("(%d+)")) or nil
    local b = book[name]
    if not b then b = {ranks = {}, name = name}; book[name] = b; bookList[#bookList + 1] = b end
    if r then b.ranks[r] = id; if not b.top or r > b.top then b.top = r; b.max = id end
    elseif not b.max then b.max = id end
    b.icon = b.icon or spellIcon(id)
  end
  if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    for t = 1, C_SpellBook.GetNumSpellBookSkillLines() do
      local info = C_SpellBook.GetSpellBookSkillLineInfo(t)
      if info and not info.isGuild then
        for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
          local it = C_SpellBook.GetSpellBookItemInfo(i, bank)
          if it and it.spellID and (not Enum.SpellBookItemType or it.itemType == Enum.SpellBookItemType.Spell) and not it.isPassive then
            add(it.name, it.subName, it.spellID)
          end
        end
      end
    end
  elseif GetNumSpellTabs then
    for t = 1, GetNumSpellTabs() do
      local _, _, offset, num = GetSpellTabInfo(t)
      for i = offset + 1, offset + num do
        local name, sub = GetSpellBookItemName(i, BOOKTYPE_SPELL or "spell")
        local kind, id = GetSpellBookItemInfo(i, BOOKTYPE_SPELL or "spell")
        local passive = IsPassiveSpell and IsPassiveSpell(i, BOOKTYPE_SPELL or "spell")
        if kind == "SPELL" and not passive then add(name, sub, id) end
      end
    end
  end
  table.sort(bookList, function(a, b) return a.name < b.name end)
end

-------------------------------------------------------------------------------
-- Entradas: icono, nombre y cómo se aplican
-------------------------------------------------------------------------------
local GII = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local function spellOf(e)
  if not book then scanBook() end
  local b = book[e.n]; if not b then return end
  if e.r then return b.ranks[e.r] or b.max, e.r end
  return b.max, b.top
end
local function entryIcon(e)
  if not e then return nil end
  if e.t == "spell" then local id = spellOf(e); return (id and spellIcon(id)) or (book[e.n] and book[e.n].icon) or 134400
  elseif e.t == "item" then
    if C_Item and C_Item.GetItemIconByID then local ok, v = pcall(C_Item.GetItemIconByID, e.id); if ok and v then return v end end
    return GetItemIcon and GetItemIcon(e.id) or 134400
  elseif e.t == "macro" then local _, icon = GetMacroInfo(e.n); return icon or 134400
  elseif e.t == "cmd" then return "Interface\\Icons\\INV_Misc_Key_03"
  else return "Interface\\Icons\\INV_Misc_QuestionMark" end
end
local function entryName(e)
  if not e then return "" end
  if e.t == "spell" then return e.n .. (e.r and (" (R" .. e.r .. ")") or "")
  elseif e.t == "item" then return GII(e.id) or ("objeto " .. e.id)
  else return e.n or e.c or "?" end
end

-- Macros que trae el perfil: se crean si no existen
local function ensureMacro(e)
  if e.t ~= "macro" or not e.body or GetMacroIndexByName(e.n) > 0 then return true end
  local ok = pcall(CreateMacro, e.n, "INV_MISC_QUESTIONMARK", e.body:gsub("\\n", "\n"), nil)
  return ok
end

-------------------------------------------------------------------------------
-- Aplicar: atajos de teclado y, si quieres, también en las barras
-------------------------------------------------------------------------------
-- Barras tal y como las numera el modo edición: 1 principal … 7. Las 8 y 9 no se tocan nunca.
local BARS = {
  {slot = 1,   bind = "ACTIONBUTTON",          name = "Barra 1 (principal)", rule = "sin modificador"},
  {slot = 61,  bind = "MULTIACTIONBAR1BUTTON", name = "Barra 2",             rule = "Shift"},
  {slot = 49,  bind = "MULTIACTIONBAR2BUTTON", name = "Barra 3",             rule = "Ctrl"},
  {slot = 25,  bind = "MULTIACTIONBAR3BUTTON", name = "Barra 4",             rule = "Alt"},
  {slot = 37,  bind = "MULTIACTIONBAR4BUTTON", name = "Barra 5",             rule = "lo que no cabe"},
  {slot = 145, bind = "MULTIACTIONBAR5BUTTON", name = "Barra 6",             rule = "lo que no cabe"},
  {slot = 157, bind = "MULTIACTIONBAR6BUTTON", name = "Barra 7",             rule = "consumibles"},
}
-- orden dentro de cada barra: la fila de números primero (la barra 1 empieza en 1 y acaba en C)
local ORDER = {"1", "2", "3", "4", "5", "6", "Q", "W", "E", "R", "T", "A", "S", "D", "F", "G", "Z", "X", "C", "V", "B", "`", "TAB", "SPACE", "BUTTON3", "BUTTON4", "BUTTON5"}
local function isCons(e) return e.t == "item" or e.cons or e.n == "RT Gemas" end
local function short(k) return (k:gsub("SHIFT%-", "S"):gsub("CTRL%-", "C"):gsub("ALT%-", "A"):gsub("BUTTON", "M"):gsub("SPACE", "Esp")) end

-- plan: qué va en cada hueco de cada barra, y qué se queda como atajo directo
local function planBars(prof)
  local bars = {}
  for i = 1, #BARS do bars[i] = {} end
  local direct, cmds, todo = {}, {}, {}
  local overflow = {}
  local mods = {"", "SHIFT-", "CTRL-", "ALT-"}
  local consumables = {}
  for li, m in ipairs(mods) do
    for _, b in ipairs(ORDER) do
      local k = m .. b
      local e = prof[k]
      if e then
        if e.t == "todo" then todo[#todo + 1] = k
        elseif e.t == "cmd" then cmds[#cmds + 1] = k
        elseif isCons(e) then consumables[#consumables + 1] = k
        elseif #bars[li] < 12 then bars[li][#bars[li] + 1] = k
        else overflow[#overflow + 1] = k end
      end
    end
  end
  for _, k in ipairs(consumables) do if #bars[7] < 12 then bars[7][#bars[7] + 1] = k else overflow[#overflow + 1] = k end end
  for _, k in ipairs(overflow) do
    if #bars[5] < 12 then bars[5][#bars[5] + 1] = k elseif #bars[6] < 12 then bars[6][#bars[6] + 1] = k else direct[#direct + 1] = k end
  end
  return bars, direct, cmds, todo
end

local function pickup(e)
  ClearCursor()
  if e.t == "spell" then local id = spellOf(e); if not id then return end
    if C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(id) else PickupSpell(id) end
  elseif e.t == "item" then local f = (C_Item and C_Item.PickupItem) or PickupItem; if f then f(e.id) end
  elseif e.t == "macro" then PickupMacro(e.n) end
  return GetCursorInfo() ~= nil
end

local function bindDirect(k, e)
  if e.t == "cmd" then return SetBinding(k, e.c)
  elseif e.t == "spell" then return SetBindingSpell(k, e.r and (e.n .. "(Rank " .. e.r .. ")") or e.n) -- vale aunque aún no lo tengas
  elseif e.t == "item" then return SetBindingItem(k, "item:" .. e.id)
  elseif e.t == "macro" then return SetBindingMacro(k, e.n) end
end

local function apply(prof, withBars)
  if InCombatLockdown() then RT:Print("no se pueden cambiar teclas en combate."); return end
  if not book then scanBook() end
  local done, skipped = 0, {}
  for _, k in ipairs(allKeys()) do local e = prof[k]; if e and e.t ~= "todo" then ensureMacro(e) end end
  if withBars then
    local bars, direct = planBars(prof)
    for bi, list in ipairs(bars) do
      local B = BARS[bi]
      for i = 1, 12 do
        local slot, k = B.slot + i - 1, list[i]
        -- vacío el hueco y pongo lo que toca (los huecos sin plan quedan vacíos para que no se descuadre)
        if HasAction(slot) then PickupAction(slot); ClearCursor() end
        if k then
          local e = prof[k]
          if pickup(e) then PlaceAction(slot); ClearCursor(); if SetBinding(k, B.bind .. i) then done = done + 1 else skipped[#skipped + 1] = k end
          elseif bindDirect(k, e) then done = done + 1 else skipped[#skipped + 1] = k .. " (" .. entryName(e) .. ")" end
        end
      end
    end
    for _, k in ipairs(direct) do if bindDirect(k, prof[k]) then done = done + 1 else skipped[#skipped + 1] = k end end
    for _, k in ipairs(allKeys()) do local e = prof[k]; if e and e.t == "cmd" then if bindDirect(k, e) then done = done + 1 end end end
  else
    for _, k in ipairs(allKeys()) do
      local e = prof[k]
      if e and e.t ~= "todo" then if bindDirect(k, e) then done = done + 1 else skipped[#skipped + 1] = k .. " (" .. entryName(e) .. ")" end end
    end
  end
  ClearCursor()
  SaveBindings(GetCurrentBindingSet and GetCurrentBindingSet() or 1)
  local todo = 0; for _, e in pairs(prof) do if e.t == "todo" then todo = todo + 1 end end
  RT:Print(("perfil aplicado: %d teclas%s%s."):format(done, todo > 0 and (", " .. todo .. " pendientes sin asignar") or "",
    #skipped > 0 and (" · no he podido: " .. table.concat(skipped, ", ")) or ""))
end

-------------------------------------------------------------------------------
-- Capturar las teclas que tienes ahora
-------------------------------------------------------------------------------
local function fromAction(slot)
  local kind, id = GetActionInfo(slot)
  if kind == "spell" then
    local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id))
    if not name then return end
    if not book then scanBook() end
    local b, r = book[name], nil
    if b then for rr, sid in pairs(b.ranks) do if sid == id and rr ~= b.top then r = rr end end end
    return {t = "spell", n = name, r = r}
  elseif kind == "item" then return {t = "item", id = id}
  elseif kind == "macro" then local name = GetMacroInfo(id); return name and {t = "macro", n = name} end
end
local function capture()
  local prof = {}
  for _, k in ipairs(allKeys()) do
    local a = GetBindingAction(k)
    if a and a ~= "" then
      local n
      local ab = a:match("^ACTIONBUTTON(%d+)$"); if ab then prof[k] = fromAction(tonumber(ab)) end
      for _, b in ipairs(BARS) do
        n = a:match("^" .. b.bind .. "(%d+)$"); if n and b.bind ~= "ACTIONBUTTON" then prof[k] = fromAction(b.slot + tonumber(n) - 1) end
      end
      n = a:match("^CLICK BT4Button(%d+):"); if n then prof[k] = fromAction(tonumber(n)) end
      local sp = a:match("^SPELL (.+)$")
      if sp then local name, r = sp:match("^(.-)%(Rank (%d+)%)$"); prof[k] = {t = "spell", n = name or sp, r = r and tonumber(r)} end
      local it = a:match("^ITEM (.+)$")
      if it then local id = tonumber(it:match("item:(%d+)")) or (C_Item and C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(it)); if id then prof[k] = {t = "item", id = id} end end
      local mc = a:match("^MACRO (.+)$"); if mc then prof[k] = {t = "macro", n = mc} end
      if not prof[k] and not a:find("^CLICK") and not a:find("BUTTON%d+$") then
        local label = _G["BINDING_NAME_" .. a]
        prof[k] = {t = "cmd", c = a, n = label or a}
      end
    end
  end
  return prof
end

-------------------------------------------------------------------------------
-- Copiar y pegar
-------------------------------------------------------------------------------
local function esc(s) return (tostring(s or ""):gsub("[%%^;|\n]", function(c) return ("%%%02X"):format(c:byte()) end)) end
local function unesc(s) return (s:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)) end
local function export(name, prof)
  local parts = {}
  for _, k in ipairs(allKeys()) do
    local e = prof[k]
    if e then
      local a, b = "", ""
      if e.t == "spell" then a, b = e.n, e.r or ""
      elseif e.t == "item" then a = e.id
      elseif e.t == "macro" then a, b = e.n, e.body or ""
      elseif e.t == "cmd" then a, b = e.c, e.n or ""
      else a = e.n end
      parts[#parts + 1] = esc(k) .. "^" .. e.t .. "^" .. esc(a) .. "^" .. esc(b)
    end
  end
  return "RTKEYS1|" .. esc(name) .. "|" .. table.concat(parts, ";")
end
local function import(str)
  str = (str or ""):match("^%s*(.-)%s*$")
  local name, body = str:match("^RTKEYS1|([^|]*)|(.*)$")
  if not name then return nil end
  local prof = {}
  for part in body:gmatch("[^;]+") do
    local k, t, a, b = part:match("^([^%^]*)%^([^%^]*)%^([^%^]*)%^?(.*)$")
    if k then
      k, a, b = unesc(k), unesc(a), unesc(b or "")
      if t == "spell" then prof[k] = {t = t, n = a, r = tonumber(b)}
      elseif t == "item" then prof[k] = {t = t, id = tonumber(a)}
      elseif t == "macro" then prof[k] = {t = t, n = a, body = b ~= "" and b or nil}
      elseif t == "cmd" then prof[k] = {t = t, c = a, n = b ~= "" and b or a}
      else prof[k] = {t = "todo", n = a} end
    end
  end
  return unesc(name), prof
end

-------------------------------------------------------------------------------
-- Ventana
-------------------------------------------------------------------------------
local win, cells, listRows, filter, showRanks = nil, {}, {}, "", false
local CELL, GAP = 42, 4
local BLOCK_W, BLOCK_H = 7 * (CELL + GAP) + 70, 5 * (CELL + GAP) + 26
local current -- nombre del perfil

local function prof() return current and DB.profiles[current] end
local refresh

local function setEntry(k, e)
  local p = prof(); if not p then return end
  p[k] = e; refresh()
end

-- lo que hay en el cursor del juego (arrastrado del libro de hechizos, barras, bolsas o de la lista)
local function fromCursor()
  local kind, a, b, c = GetCursorInfo()
  if kind == "spell" then
    local id = c or b
    if type(id) ~= "number" then id = a end
    local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id))
    if not name then return end
    if not book then scanBook() end
    local bk, r = book[name], nil
    if bk then for rr, sid in pairs(bk.ranks) do if sid == id and rr ~= bk.top then r = rr end end end
    return {t = "spell", n = name, r = r}
  elseif kind == "item" then return {t = "item", id = a}
  elseif kind == "macro" then local name = GetMacroInfo(a); return name and {t = "macro", n = name} end
end

local function keyLabel(k) return LABEL[k] or k end

local function cellTip(self)
  local e = prof() and prof()[self.key]
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText((self.layer > 1 and (LAYERS[self.layer][2] .. " + ") or "") .. keyLabel(self.base), 1, 1, 1)
  if e then
    GameTooltip:AddLine(entryName(e), C.accent[1], C.accent[2], C.accent[3])
    if e.t == "todo" then GameTooltip:AddLine("Pendiente: arrastra aquí el objeto o la macro que uses.", 1, 0.6, 0.3, true) end
    if e.t == "macro" and e.body and GetMacroIndexByName(e.n) == 0 then GameTooltip:AddLine("La macro se creará al aplicar el perfil.", 0.7, 0.7, 0.7, true) end
    GameTooltip:AddLine("Arrastra para moverla · clic derecho para quitarla", 0.5, 0.5, 0.5)
  else
    GameTooltip:AddLine("Libre: arrastra aquí un hechizo, objeto o macro.", 0.6, 0.6, 0.6, true)
  end
  GameTooltip:Show()
end

local function makeCell(parent)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(CELL, CELL)
  b.bg = UI.Solid(b, "BACKGROUND", {0.12, 0.10, 0.09}, 1); b.bg:SetAllPoints()
  UI.Border(b, C.line)
  b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetPoint("TOPLEFT", 4, -4); b.icon:SetPoint("BOTTOMRIGHT", -4, 4); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  b.shade = b:CreateTexture(nil, "ARTWORK", nil, 1); b.shade:SetPoint("TOPLEFT", 4, -4); b.shade:SetSize(22, 13); b.shade:SetColorTexture(0, 0, 0, 0.6)
  b.k = UI.Text(b, 10, true, {1, 1, 1}, "OVERLAY"); b.k:SetPoint("TOPLEFT", 5, -4)
  b.n = UI.Text(b, 9, false, {0.55, 0.5, 0.45}, "OVERLAY"); b.n:SetPoint("CENTER", 0, -6)
  local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.12)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  local function drop(self)
    local e = fromCursor()
    if e then ClearCursor(); setEntry(self.key, e); return true end
  end
  b:SetScript("OnReceiveDrag", drop)
  b:SetScript("OnClick", function(self, btn)
    if btn == "RightButton" then setEntry(self.key, nil) return end
    if drop(self) then return end
    if win.held then setEntry(self.key, win.held); win.held = nil; win.heldTxt:SetText("") end
  end)
  b:SetScript("OnDragStart", function(self)
    local e = prof() and prof()[self.key]
    if e and e.t ~= "todo" and e.t ~= "cmd" and pickup(e) then setEntry(self.key, nil) end
  end)
  b:SetScript("OnEnter", cellTip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return b
end

local function paintCells()
  local p = prof() or {}
  local n = 0
  for _, c in ipairs(cells) do
    c.key = LAYERS[c.layer][1] .. c.base
    local e = p[c.key]
    c.k:SetText((keyLabel(c.base):gsub("Ratón ", "R"):gsub("Espacio", "Esp")))
    c.shade:SetWidth(math.max(14, (c.k:GetStringWidth() or 10) + 4))
    local blocked = c.layer == 1 and MOVE[c.base]
    if e then
      n = n + 1
      c.icon:SetTexture(entryIcon(e)); c.icon:Show()
      c.icon:SetDesaturated(e.t == "todo")
      c.n:SetText("")
      if e.t == "todo" then c:SetBorderColor(1, 0.55, 0.2) else c:SetBorderColor(C.accent[1], C.accent[2], C.accent[3]) end
    else
      c.icon:Hide(); c.n:SetText(blocked and "mover" or "")
      c:SetBorderColor(C.line[1], C.line[2], C.line[3])
    end
    c:SetAlpha(blocked and not e and 0.45 or 1)
  end
  win.count:SetText(n .. " teclas asignadas")
end

local function paintList()
  if not book then scanBook() end
  local items = {}
  local f = filter:lower()
  for _, b in ipairs(bookList) do
    if f == "" or b.name:lower():find(f, 1, true) then
      items[#items + 1] = {t = "spell", n = b.name, icon = b.icon}
      if showRanks then
        local rs = {}
        for r in pairs(b.ranks) do if r ~= b.top then rs[#rs + 1] = r end end
        table.sort(rs)
        for _, r in ipairs(rs) do items[#items + 1] = {t = "spell", n = b.name, r = r, icon = b.icon} end
      end
    end
  end
  local nm = GetNumMacros and select(1, GetNumMacros()) or 0
  for i = 1, nm + (MAX_ACCOUNT_MACROS and 0 or 0) do
    local name, icon = GetMacroInfo(i)
    if name and (f == "" or name:lower():find(f, 1, true)) then items[#items + 1] = {t = "macro", n = name, icon = icon} end
  end
  local y = 0
  for i, it in ipairs(items) do
    local r = listRows[i]
    if not r then
      r = CreateFrame("Button", nil, win.list.child); r:SetHeight(24)
      r.ic = UI.Icon(r, 20); r.ic:SetPoint("LEFT", 4, 0)
      r.tx = UI.Text(r, 11, false); r.tx:SetPoint("LEFT", 28, 0); r.tx:SetPoint("RIGHT", -4, 0); r.tx:SetWordWrap(false)
      local hl = r:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.07)
      r:RegisterForDrag("LeftButton")
      r:SetScript("OnDragStart", function(self) pickup(self.e) end)
      r:SetScript("OnClick", function(self) win.held = self.e; win.heldTxt:SetText("Elegido: |cffffffff" .. entryName(self.e) .. "|r · haz clic en una tecla") end)
      r:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local id = self.e.t == "spell" and spellOf(self.e)
        if id then pcall(GameTooltip.SetSpellByID, GameTooltip, id) else GameTooltip:SetText(entryName(self.e), 1, 1, 1) end
        GameTooltip:AddLine("Arrastra a una tecla o a tus barras · clic para elegir", 0.5, 0.5, 0.5)
        GameTooltip:Show()
      end)
      r:SetScript("OnLeave", function() GameTooltip:Hide() end)
      listRows[i] = r
    end
    r.e = {t = it.t, n = it.n, r = it.r}
    r.ic:SetIcon(it.icon)
    r.tx:SetText(it.n .. (it.r and ("  |cff8a8075Rango " .. it.r .. "|r") or "") .. (it.t == "macro" and "  |cff8a8075macro|r" or ""))
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", win.list.child, "RIGHT", 0, 0)
    r:Show(); y = y + 25
  end
  for i = #items + 1, #listRows do listRows[i]:Hide() end
  win.list.child:SetHeight(math.max(1, y)); win.list.Update()
end

local function paintProfiles()
  for _, b in ipairs(win.profBtns) do b:Hide() end
  local x = 0
  for i, name in ipairs(DB.order) do
    local b = win.profBtns[i]
    if not b then b = UI.Button(win.profBar, "", 90, 22, 11); win.profBtns[i] = b
      b:SetScript("OnClick", function(self) current = self.name; CDB.keyProfile = current; refresh() end)
    end
    b.name = name; b:SetText(name)
    local w = math.max(70, (b.text:GetStringWidth() or 60) + 20); b:SetWidth(w)
    b:ClearAllPoints(); b:SetPoint("LEFT", x, 0); x = x + w + 4
    b:SetActive(name == current); b:Show()
  end
  win.title:SetText("Teclas" .. (current and ("  ·  " .. current) or ""))
end

refresh = function()
  if not win or not win:IsShown() then return end
  paintProfiles(); paintCells()
end

-- ventanita para copiar/pegar
local share
local function shareBox(text, isImport)
  if not share then
    share = UI.Window("RajneeKeysShare", 520, 220, {title = "Copiar / pegar perfil", icon = RT.media .. "icon"})
    share:SetFrameStrata("DIALOG")
    local sf = CreateFrame("ScrollFrame", nil, share.body, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -10); sf:SetPoint("BOTTOMRIGHT", -30, 44)
    local eb = CreateFrame("EditBox", nil, sf); eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetWidth(470)
    eb:SetFontObject(ChatFontNormal); eb:SetScript("OnEscapePressed", function() share:Hide() end)
    sf:SetScrollChild(eb); share.eb = eb
    share.hint = UI.Text(share.body, 11, false, C.dim); share.hint:SetPoint("BOTTOMLEFT", 12, 16)
    share.ok = UI.Button(share.body, "Importar", 110, 24); share.ok:SetPoint("BOTTOMRIGHT", -10, 10)
    share.ok:SetScript("OnClick", function()
      local name, p = import(share.eb:GetText())
      if not name then RT:Print("eso no parece un perfil de Rajnee Tools (empieza por RTKEYS1)."); return end
      local n, i = name, 2
      while DB.profiles[n] do n = name .. " " .. i; i = i + 1 end
      DB.profiles[n] = p; DB.order[#DB.order + 1] = n; current = n; CDB.keyProfile = n
      share:Hide(); refresh(); RT:Print("perfil «" .. n .. "» importado.")
    end)
  end
  share.eb:SetText(text or "")
  share.ok:SetShown(isImport)
  share.hint:SetText(isImport and "Pega aquí el texto del perfil (Ctrl+V)" or "Ctrl+C para copiar · pásaselo a quien quieras")
  share:Show(); share.eb:SetFocus(); share.eb:HighlightText()
end

-- vista previa: cómo quedarán las barras antes de aplicar
local preview
local function showPreview()
  local p = prof(); if not p then return end
  if not preview then
    preview = UI.Window("RajneeBarsPreview", 12 * 38 + 190, 7 * 46 + 38 + 150, {title = "Así quedarán tus barras", icon = "Interface\\Icons\\INV_Misc_Key_03"})
    preview:SetFrameStrata("DIALOG")
    preview.rows = {}
    for bi, B in ipairs(BARS) do
      local r = CreateFrame("Frame", nil, preview.body); r:SetSize(12 * 38 + 170, 42); r:SetPoint("TOPLEFT", 10, -8 - (bi - 1) * 46)
      r.n = UI.Text(r, 12, true, {1, 1, 1}); r.n:SetPoint("TOPLEFT", 0, -6); r.n:SetText(B.name)
      r.r = UI.Text(r, 10, false, C.dim); r.r:SetPoint("TOPLEFT", r.n, "BOTTOMLEFT", 0, -2); r.r:SetText(B.rule)
      r.cells = {}
      for i = 1, 12 do
        local c = CreateFrame("Frame", nil, r); c:SetSize(36, 36); c:SetPoint("LEFT", 150 + (i - 1) * 38, 0)
        UI.Solid(c, "BACKGROUND", {0.12, 0.10, 0.09}, 1):SetAllPoints(); UI.Border(c, C.line)
        c.ic = c:CreateTexture(nil, "ARTWORK"); c.ic:SetPoint("TOPLEFT", 2, -2); c.ic:SetPoint("BOTTOMRIGHT", -2, 2); c.ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        c.k = UI.Text(c, 10, true, {1, 1, 1}, "OVERLAY"); c.k:SetPoint("TOPRIGHT", -2, -2); c.k:SetJustifyH("RIGHT")
        c:EnableMouse(true)
        c:SetScript("OnEnter", function(self) if self.key then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.key, 1, 1, 1); GameTooltip:AddLine(self.what, C.accent[1], C.accent[2], C.accent[3]); GameTooltip:Show() end end)
        c:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.cells[i] = c
      end
      preview.rows[bi] = r
    end
    preview.info = UI.Text(preview.body, 11, false, C.dim); preview.info:SetPoint("TOPLEFT", 10, -8 - 7 * 46 - 4); preview.info:SetPoint("RIGHT", -10, 0); preview.info:SetWordWrap(true)
    local ok = UI.Button(preview.body, "Aplicar así", 140, 26, 12); ok:SetPoint("BOTTOMRIGHT", -10, 10); ok:SetActive(true)
    ok:SetScript("OnClick", function() preview:Hide(); apply(prof(), true) end)
    local no = UI.Button(preview.body, "Cancelar", 100, 26, 12); no:SetPoint("RIGHT", ok, "LEFT", -6, 0)
    no:SetScript("OnClick", function() preview:Hide() end)
  end
  local bars, direct, cmds, todo = planBars(p)
  for bi, r in ipairs(preview.rows) do
    for i, c in ipairs(r.cells) do
      local k = bars[bi][i]
      c.key, c.what = k, k and entryName(p[k])
      if k then c.ic:SetTexture(entryIcon(p[k])); c.ic:Show(); c.k:SetText(short(k)) else c.ic:Hide(); c.k:SetText("") end
    end
  end
  local function list(t) local o = {}; for _, k in ipairs(t) do o[#o + 1] = short(k) end; return table.concat(o, ", ") end
  preview.info:SetText(
    "|cffffffffBarras 8 y 9:|r no se tocan.  ·  Los huecos vacíos de las barras 1-7 se vacían.\n" ..
    (#cmds > 0 and ("|cffffffffAtajos sin barra|r (comandos): " .. list(cmds) .. "\n") or "") ..
    (#direct > 0 and ("|cffffffffNo caben en barras|r (atajo directo): " .. list(direct) .. "\n") or "") ..
    (#todo > 0 and ("|cffe0a070Pendientes|r (no se aplican): " .. list(todo)) or ""))
  preview:Show()
end

-- confirmación de aplicar
StaticPopupDialogs.RAJNEE_KEYS_APPLY = {
  text = "¿Aplicar el perfil «%s»?\n\nCambia tus atajos de teclado%s.", button1 = "Aplicar", button2 = "Cancelar",
  OnAccept = function(self, data) apply(prof(), data) end, timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
StaticPopupDialogs.RAJNEE_KEYS_NEW = {
  text = "Nombre del perfil nuevo:", button1 = "Crear", button2 = "Cancelar", hasEditBox = true,
  OnAccept = function(self, data)
    local eb = self.editBox or self.EditBox
    local name = eb and eb:GetText() or ""
    if name == "" or DB.profiles[name] then return end
    DB.profiles[name] = data == "capture" and capture() or {}
    DB.order[#DB.order + 1] = name; current = name; CDB.keyProfile = name; refresh()
  end,
  timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
StaticPopupDialogs.RAJNEE_KEYS_DEL = {
  text = "¿Borrar el perfil «%s»?", button1 = "Borrar", button2 = "Cancelar",
  OnAccept = function()
    DB.profiles[current] = nil
    for i, n in ipairs(DB.order) do if n == current then table.remove(DB.order, i) break end end
    current = DB.order[1]; CDB.keyProfile = current; refresh()
  end, timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

local function build()
  win = UI.Window("RajneeKeysFrame", 240 + 2 * BLOCK_W + 64, 38 + 44 + 2 * BLOCK_H + 12 + 34 + 44, {title = "Teclas", sub = "Tus teclas por spec · arrastra hechizos a las teclas", icon = "Interface\\Icons\\INV_Misc_Key_03", db = DB})
  -- izquierda: lista de hechizos y macros
  local left = CreateFrame("Frame", nil, win.body); left:SetPoint("TOPLEFT", 0, 0); left:SetPoint("BOTTOMLEFT", 0, 0); left:SetWidth(240)
  UI.Solid(left, "BACKGROUND", {0.08, 0.07, 0.06}, 1):SetAllPoints()
  local ln = UI.Solid(left, "ARTWORK", C.line, 1); ln:SetWidth(1); ln:SetPoint("TOPRIGHT"); ln:SetPoint("BOTTOMRIGHT")
  local sb = CreateFrame("EditBox", nil, left, "InputBoxTemplate"); sb:SetSize(140, 22); sb:SetPoint("TOPLEFT", 16, -10); sb:SetAutoFocus(false)
  sb:SetScript("OnTextChanged", function(self) filter = self:GetText() or ""; paintList() end)
  local ph = UI.Text(sb, 11, false, C.dim); ph:SetPoint("LEFT", 2, 0); ph:SetText("Buscar…")
  sb:SetScript("OnEditFocusGained", function() ph:Hide() end); sb:SetScript("OnEditFocusLost", function(self) ph:SetShown((self:GetText() or "") == "") end)
  local rk = UI.Button(left, "Rangos", 64, 22, 10); rk:SetPoint("TOPRIGHT", -8, -10)
  rk.tip = "Mostrar también los rangos bajos (downranking)"
  rk:SetScript("OnClick", function(self) showRanks = not showRanks; self:SetActive(showRanks); paintList() end)
  win.list = UI.Scroll(left); win.list:SetPoint("TOPLEFT", 0, -40); win.list:SetPoint("BOTTOMRIGHT", -2, 4)
  win.list.child:SetWidth(230)
  -- derecha
  local right = CreateFrame("Frame", nil, win.body); right:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0); right:SetPoint("BOTTOMRIGHT")
  win.profBar = CreateFrame("Frame", nil, right); win.profBar:SetPoint("TOPLEFT", 16, -10); win.profBar:SetSize(500, 22); win.profBtns = {}
  local nb = UI.Button(right, "+ Nuevo", 70, 22, 11); nb:SetPoint("TOPRIGHT", -16, -10)
  nb:SetScript("OnClick", function() StaticPopup_Show("RAJNEE_KEYS_NEW", nil, nil, "empty") end)
  local cb = UI.Button(right, "Capturar mis teclas", 130, 22, 11); cb:SetPoint("RIGHT", nb, "LEFT", -6, 0)
  cb.tip = "Crea un perfil nuevo con las teclas que tienes puestas ahora"
  cb:SetScript("OnClick", function() StaticPopup_Show("RAJNEE_KEYS_NEW", nil, nil, "capture") end)
  -- los cuatro teclados a la vez: sin modificador y Shift arriba, Ctrl y Alt abajo
  for li, ly in ipairs(LAYERS) do
    local col, row = (li - 1) % 2, math.floor((li - 1) / 2)
    local blk = CreateFrame("Frame", nil, right)
    blk:SetSize(BLOCK_W, BLOCK_H); blk:SetPoint("TOPLEFT", 16 + col * (BLOCK_W + 20), -44 - row * (BLOCK_H + 12))
    local t = UI.Text(blk, 12, true, li == 1 and {1, 1, 1} or C.accent); t:SetPoint("TOPLEFT", 0, 0); t:SetText(ly[2]:upper())
    local ln2 = UI.Solid(blk, "ARTWORK", C.line, 1); ln2:SetHeight(1); ln2:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4); ln2:SetPoint("RIGHT", blk, "RIGHT", -10, 0)
    for r, rw in ipairs(ROWS) do
      for i, k in ipairs(rw.keys) do
        local c = makeCell(blk); c.base, c.layer = k, li
        local x = math.floor(rw.x * 0.7) + (i - 1) * (CELL + GAP) + (r == 5 and i > 1 and (CELL + GAP + 20) or 0)
        c:SetPoint("TOPLEFT", x, -22 - (r - 1) * (CELL + GAP))
        if k == "SPACE" then c:SetWidth(CELL * 2 + GAP) end
        cells[#cells + 1] = c
      end
    end
  end
  local kb = right
  win.heldTxt = UI.Text(right, 11, false, C.dim); win.heldTxt:SetPoint("BOTTOMLEFT", 16, 52)
  win.count = UI.Text(right, 11, false, C.dim); win.count:SetPoint("BOTTOMRIGHT", -16, 52); win.count:SetJustifyH("RIGHT")
  -- pie
  local ft = UI.Footer(win, 44)
  local function fb(label, w, tip, fn) local b = UI.Button(ft, label, w, 26, 12); b.tip = tip; b:SetScript("OnClick", fn); return b end
  local apb = fb("Aplicar teclas", 130, "Pone tus atajos de teclado como en el perfil", function() if prof() then StaticPopup_Show("RAJNEE_KEYS_APPLY", current, "", false) end end)
  apb:SetPoint("RIGHT", -10, 0); apb:SetActive(true)
  local apbars = fb("Ver barras y aplicar", 150, "Te enseña cómo quedarán las barras 1-7 (la 8 y la 9 no se tocan) antes de aplicarlo", function()
    if prof() then showPreview() end end)
  apbars:SetPoint("RIGHT", apb, "LEFT", -6, 0)
  local ex = fb("Copiar", 80, "Saca el perfil como texto para pegarlo a otro", function() if prof() then shareBox(export(current, prof()), false) end end)
  ex:SetPoint("LEFT", 10, 0)
  local im = fb("Pegar", 80, "Importa un perfil a partir de un texto", function() shareBox("", true) end)
  im:SetPoint("LEFT", ex, "RIGHT", 6, 0)
  local del = fb("Borrar perfil", 100, "Borra el perfil que estás viendo", function() if current then StaticPopup_Show("RAJNEE_KEYS_DEL", current) end end)
  del:SetPoint("LEFT", im, "RIGHT", 16, 0)
  ft.text:ClearAllPoints(); ft.text:SetPoint("LEFT", del, "RIGHT", 12, 0); ft.text:SetPoint("RIGHT", apbars, "LEFT", -10, 0)
  ft.text:SetText("Clic derecho en una tecla para vaciarla. Las naranjas están pendientes.")
  win:SetScript("OnShow", function() scanBook(); paintList(); refresh() end)
end

local function toggle()
  if not win then build() end
  win:SetShown(not win:IsShown())
end
RT.Keys = {toggle = toggle, preview = function() showPreview() end}
SLASH_RAJNEEKEYS1 = "/teclas"
SlashCmdList.RAJNEEKEYS = toggle

local ev = CreateFrame("Frame")
ev:RegisterEvent("SPELLS_CHANGED")
ev:RegisterEvent("UPDATE_MACROS")
ev:SetScript("OnEvent", function() book = nil; if win and win:IsShown() then scanBook(); paintList(); refresh() end end)

RajneeToolsDB.keys = RajneeToolsDB.keys or {profiles = {}, order = {}}
DB = RajneeToolsDB.keys
RajneeCharDB = RajneeCharDB or {}
CDB = RajneeCharDB
-- tus perfiles de la web del Grimorio, la primera vez (solo Rajnee)
if RT.IsRajnee() and not DB.seeded then
  DB.seeded = true
  for _, name in ipairs({"Arcano", "Escarcha"}) do
    if not DB.profiles[name] then
      local p = {}; for k, e in pairs(DEFAULTS[name]) do local c = {}; for a, b in pairs(e) do c[a] = b end; p[k] = c end
      DB.profiles[name] = p; DB.order[#DB.order + 1] = name
    end
  end
end
current = CDB.keyProfile and DB.profiles[CDB.keyProfile] and CDB.keyProfile or DB.order[1]
end)
