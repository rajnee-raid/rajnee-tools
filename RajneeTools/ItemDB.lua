-- Rajnee Tools · ItemDB: buscar objetos por nombre aprovechando los datos que ya traen
-- otros addons instalados (listas de BiS, AtlasLoot…). Se construye la primera vez que buscas.
local RT = RajneeTools
local ItemDB = {}
RT.ItemDB = ItemDB

local index, sources
local KEYWORDS = {"bis", "forever", "leveling", "atlasloot", "gear", "loot", "item", "4ever"}

local function fold(t)
  t = (t or ""):lower()
  for a, b in pairs({["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n", ["’"] = "'"}) do t = t:gsub(a, b) end
  return t
end

local function build()
  index, sources = {}, {}
  local seen, visits = {}, 0
  local function add(id, name, src)
    if type(id) ~= "number" or id < 1 or id > 400000 or type(name) ~= "string" or #name < 3 or seen[id] then return end
    if name:find("^Interface") or name:find("[\\/]") then return end
    seen[id] = true
    index[#index + 1] = {id = id, name = name, key = fold(name)}
    sources[src] = (sources[src] or 0) + 1
  end
  local walked = {}
  local function walk(t, depth, src)
    if walked[t] or visits > 400000 then return end
    walked[t] = true
    if type(rawget(t, 0)) == "userdata" then return end -- es un marco, no datos
    for k, v in pairs(t) do
      visits = visits + 1
      if visits > 400000 then return end
      local tv = type(v)
      if tv == "table" then
        local id = rawget(v, "id") or rawget(v, "itemID") or rawget(v, "itemId") or rawget(v, "ItemID") or rawget(v, "item")
        local nm = rawget(v, "name") or rawget(v, "itemName") or rawget(v, "Name")
        if type(id) == "number" and type(nm) == "string" then add(id, nm, src)
        elseif type(k) == "number" and type(nm) == "string" then add(k, nm, src)
        elseif type(rawget(v, 1)) == "number" and type(rawget(v, 2)) == "string" then add(rawget(v, 1), rawget(v, 2), src) end
        if depth < 6 then walk(v, depth + 1, src) end
      elseif tv == "string" and type(k) == "number" and k > 100 then
        add(k, v, src)
      end
    end
  end
  for k, v in pairs(_G) do
    if type(k) == "string" and type(v) == "table" and not k:find("^Rajnee") and k ~= "_G" then
      -- primero los que suenan a datos de objetos; luego el resto de tablas globales de addons
      local lk = k:lower()
      for _, w in ipairs(KEYWORDS) do
        if lk:find(w, 1, true) then pcall(walk, v, 0, k); break end
      end
    end
  end
end

local function buildAll()
  build()
  if #index < 50 then
    -- nada con nombre conocido: mirar todas las tablas globales (una vez)
    local seen = {}
    for _, e in ipairs(index) do seen[e.id] = true end
    local before = #index
    for k, v in pairs(_G) do
      if type(k) == "string" and type(v) == "table" and not k:find("^Rajnee") and k ~= "_G" and k:find("^%u") then
        local tmp = index
        pcall(function()
          local walkedLocal = {}
          local visits = 0
          local function w(t, d)
            if walkedLocal[t] or visits > 200000 or type(rawget(t, 0)) == "userdata" then return end
            walkedLocal[t] = true
            for kk, vv in pairs(t) do
              visits = visits + 1
              if type(vv) == "table" then
                local id = rawget(vv, "id") or rawget(vv, "itemID") or rawget(vv, "itemId")
                local nm = rawget(vv, "name") or rawget(vv, "itemName")
                if type(id) == "number" and type(nm) == "string" and not seen[id] then seen[id] = true; tmp[#tmp + 1] = {id = id, name = nm, key = fold(nm)}; sources[k] = (sources[k] or 0) + 1 end
                if d < 5 then w(vv, d + 1) end
              end
            end
          end
          w(v, 0)
        end)
      end
    end
  end
end

function ItemDB.search(q, n)
  if not index then buildAll() end
  q = fold(q)
  local out = {}
  for _, e in ipairs(index) do
    if e.key:find(q, 1, true) then
      out[#out + 1] = e
      if #out >= (n or 10) then break end
    end
  end
  table.sort(out, function(a, b) return #a.name < #b.name end)
  return out
end

function ItemDB.info()
  if not index then buildAll() end
  local parts = {}
  for src, c in pairs(sources) do parts[#parts + 1] = src .. " (" .. c .. ")" end
  table.sort(parts)
  return #index, parts
end

function ItemDB.rebuild() index = nil end
