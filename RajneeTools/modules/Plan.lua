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
    names = {"Tailoring", "Sastrería"}, title = "Sastrería", target = 300, formulas = true,
    steps = {{280, 300, 60, "Runecloth Shoulders", {{BOLT, 7}, {SILK, 2}, {RUGGED, 4}, {RUNETHREAD, 1}}}},
    recipes = {{"Runecloth Shoulders", "Entrenador de Sastrería (Artisan)", nil, 280}},
    bolts = true, -- Bolt of Runecloth: se puede hacer con Runecloth suelto
  },
  enchanting = {
    names = {"Enchanting", "Encantamiento"}, title = "Encantamiento", target = 300, formulas = true,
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
-- Fórmulas de Encantamiento de nivel alto (para cuando ya estás a 300)
-- {nombre de la receta, efecto, dónde, tipo, para mago}
-- tipo: favor (Merchant's Favor), rep (reputación), drop, unknown (sin fuente conocida), raid
-- Fuentes: conquestcapped.com (guía de enchants de Forever) y method.gg (aceites de ZG).
-------------------------------------------------------------------------------
local FORMULAS = {
  -- Merchant's Favor: Beneris (Durotar Supply and Logistics, The Barrens) / Alynsia (Redridge)
  {"Enchant 2H Weapon - Mighty Spell Power", "hasta +55 daño y sanación con hechizos", "Beneris · 240 Favor · Honrado", "favor", true},
  {"Enchant 2H Weapon - Spellblasting", nil, "Beneris · 240 Favor · Honrado", "favor", true},
  {"Enchant Bracer - Greater Spellpower", nil, "Beneris · 240 Favor · Honrado", "favor", true},
  {"Enchant Bracer - Superior Intellect", "+9 Intelecto", "Beneris · 240 Favor · Honrado", "favor", true},
  {"Enchant Gloves - Arcane Power", nil, "Beneris · 240 Favor · Honrado", "favor", true},
  {"Enchant Off Hand - Wisdom", nil, "Beneris · 240 Favor · Honrado", "favor", true},
  {"Enchant 2H Weapon - Mighty Healing Power", "hasta +100 sanación y +34 daño", "Beneris · 240 Favor · Honrado", "favor", false},
  {"Enchant Bracer - Superior Deflection", "+4 defensa", "Beneris · 240 Favor · Honrado", "favor", false},
  {"Enchant Cloak - Agility", nil, "Beneris · 240 Favor · Honrado", "favor", false},
  {"Enchant Gloves - Holy Power", nil, "Beneris · 240 Favor · Honrado", "favor", false},
  {"Enchant Gloves - Natural Power", "hasta +20 daño de Naturaleza", "Beneris · 240 Favor · Honrado", "favor", false},
  {"Enchant Gloves - Superior Strength", "+15 Fuerza", "Beneris · 240 Favor · Honrado", "favor", false},
  {"Enchant Necklace - Spell Power", "hasta +6 daño y sanación", "Beneris · 120 Favor · Amistoso", "favor", true},
  {"Enchant Necklace - Healing Power", "hasta +11 sanación y +4 daño", "Beneris · 120 Favor · Amistoso", "favor", false},
  {"Enchant Necklace - Strength", "+5 Fuerza", "Beneris · 120 Favor · Amistoso", "favor", false},
  {"Enchant Necklace - Agility", "+5 Agilidad", "Beneris · 120 Favor · Amistoso", "favor", false},
  {"Enchant Necklace - Deflection", "+5 defensa", "Beneris · 120 Favor · Amistoso", "favor", false},
  {"Enchant Chest - Absorption", "25 % de absorber 50 de daño al recibir golpes", "Beneris · 120 Favor · Amistoso", "favor", false},
  {"Enchant Weapon - Revelation", "más crítico en el siguiente hechizo tras fallar un crítico", "Beneris · 45 Favor", "favor", true},
  {"Enchant Weapon - Insight", "a veces dobla tu Espíritu 10 s al lanzar", "Beneris · 45 Favor", "favor", true},
  {"Enchant Weapon - Recovery", "cura un 5 % al esquivar o parar", "Beneris · 45 Favor", "favor", false},
  -- reputación y tiendas
  {"Enchant Weapon - Mighty Intellect", nil, "Lokhtos Darkbargainer · Blackrock Depths · Thorium Brotherhood Reverenciado", "rep", true},
  {"Enchant Weapon - Mighty Spirit", nil, "Lokhtos Darkbargainer · Blackrock Depths · Thorium Brotherhood Honrado", "rep", true},
  {"Enchant Bracer - Mana Regeneration", nil, "Intendentes de Argent Dawn (Miranda Breechlock, Light's Hope) · Honrado", "rep", true},
  {"Enchant Chest - Major Stamina", nil, "Qia · Winterspring", "rep", true},
  {"Enchant Weapon - Strength", nil, "Lokhtos Darkbargainer · Blackrock Depths · Thorium Brotherhood Amistoso", "rep", false},
  {"Enchant Weapon - Agility", nil, "Meilosh · Felwood · Timbermaw Hold Honrado", "rep", false},
  {"Enchant 2H Weapon - Agility", nil, "Meilosh · Felwood · Timbermaw Hold Amistoso", "rep", false},
  {"Enchant Bracer - Healing", nil, "Intendentes de Argent Dawn · Reverenciado", "rep", false},
  {"Enchant Cloak - Greater Fire Resistance", nil, "Cenarion Circle · Silithus · Amistoso", "rep", true},
  {"Enchant Cloak - Greater Nature Resistance", nil, "Cenarion Circle · Silithus · Honrado", "rep", true},
  -- drops
  {"Enchant 2H Weapon - Major Intellect", nil, "Crimson Sorcerer · Stratholme", "drop", true},
  {"Enchant Bracer - Greater Intellect", nil, "Vilebranch Shadowcaster · The Hinterlands", "drop", true},
  {"Enchant Chest - Major Intellect", nil, "Scarlet Enchanter · Eastern Plaguelands", "drop", true},
  {"Enchant Chest - Greater Stats", nil, "varios bichos, varias zonas", "drop", true},
  {"Enchant Bracer - Superior Stamina", nil, "varios bichos, varias zonas", "drop", true},
  {"Enchant Boots - Greater Stamina", nil, "varios bichos, varias zonas", "drop", true},
  {"Enchant Boots - Spirit", nil, "varios bichos, varias zonas", "drop", true},
  {"Enchant Cloak - Greater Resistance", nil, "varios bichos, varias zonas", "drop", true},
  {"Enchant Boots - Greater Agility", nil, "varios bichos, varias zonas", "drop", false},
  {"Enchant Weapon - Crusader", nil, "Scarlet Spellbinder · Western Plaguelands", "drop", false},
  {"Enchant Weapon - Fiery Weapon", nil, "Pyromancer Loregrain · Blackrock Depths", "drop", false},
  {"Enchant Weapon - Superior Striking", nil, "Spirestone Warlord · Blackrock Spire", "drop", false},
  {"Enchant 2H Weapon - Superior Impact", nil, "Blackhand Elite · Blackrock Spire", "drop", false},
  {"Enchant Weapon - Icy Chill", nil, "Anguished Highborne · Winterspring", "drop", false},
  {"Enchant Weapon - Unholy Weapon", nil, "Thuzadin Shadowcaster · Stratholme", "drop", false},
  {"Enchant Bracer - Superior Strength", nil, "Deadwind Warlock · Deadwind Pass", "drop", false},
  {"Enchant Bracer - Superior Agility", "+9 Agilidad", "Thuzadin Acolyte · Stratholme (~6 %)", "drop", false},
  {"Enchant Gloves - Greater Agility", nil, "Legashi Rogue · Azshara", "drop", false},
  {"Enchant Gloves - Greater Strength", nil, "Spirestone Mystic · Blackrock Spire", "drop", false},
  {"Enchant 2H Weapon - Strength", "+25 Fuerza", "Spectral Tutor · Scholomance (~4 %)", "drop", false},
  {"Enchant Gloves - Lotus Claw", "a veces Death Lotus al recoger hierbas en Mount Hyjal", "Dala Fairmaw · Mount Hyjal · 10 Deadwood Tribal Beads", "rep", false},
  -- sin fuente conocida todavía
  {"Enchant Off Hand - Superior Intellect", nil, "fuente aún desconocida", "unknown", true},
  {"Enchant Off Hand - Excellent Spirit", nil, "fuente aún desconocida", "unknown", true},
  {"Enchant Weapon - Grand Sorcerer", nil, "fuente aún desconocida", "unknown", true},
  {"Enchant Shield - Excellent Stamina", nil, "fuente aún desconocida", "unknown", false},
  {"Enchant Shield - Critical Strike", nil, "fuente aún desconocida", "unknown", false},
  -- banda
  {"Brilliant Wizard Oil", nil, "Rin'wosho the Trader · Zul'Gurub", "raid", true},
  {"Brilliant Mana Oil", nil, "Rin'wosho the Trader · Zul'Gurub", "raid", true},
  {"Enchant Weapon - Spell Power", nil, "Molten Core", "raid", true},
  {"Enchant Gloves - Fire Power", nil, "Ahn'Qiraj", "raid", true},
  {"Enchant Gloves - Frost Power", nil, "Ahn'Qiraj", "raid", true},
  {"Enchant Gloves - Shadow Power", nil, "Ahn'Qiraj", "raid", false},
  {"Enchant Weapon - Healing Power", nil, "Molten Core", "raid", false},
  {"Enchant Gloves - Superior Agility", nil, "Ahn'Qiraj", "raid", false},
  {"Enchant Gloves - Threat", nil, "Ahn'Qiraj", "raid", false},
}

-- Recetas de Sastrería de nivel alto: {receta, efecto, dónde, tipo, para mago, hueco}
-- Fuentes: zockify.com (recetas de Forever con skill y fuente) y conquestcapped.com.
local TAILORING = {
  {"Robe of the Archmage", nil, "drop en Blackrock Spire", "drop", true, "Pecho"},
  {"Belt of the Archmage", nil, "drop en Dire Maul", "drop", true, "Cintura"},
  {"Gloves of Spell Mastery", nil, "drops de mazmorra", "drop", true, "Manos"},
  {"Wizardweave Robe", nil, "drop de mazmorra", "drop", true, "Pecho"},
  {"Wizardweave Turban", nil, "Dark Caster · Eastern Plaguelands", "drop", true, "Cabeza"},
  {"Inferno Gloves", nil, "drop de mazmorra", "drop", true, "Manos"},
  {"Mooncloth Robe", "lleva 4 Mooncloth", "drop de mazmorra y tienda", "drop", true, "Pecho"},
  {"Mooncloth Circlet", nil, "Molten Core, Blackrock Spire, Zul'Gurub y más", "drop", true, "Cabeza"},
  {"Mooncloth Shoulders", nil, "drop del mundo", "drop", true, "Hombros"},
  {"Mooncloth Vest", nil, "drop del mundo", "drop", true, "Pecho"},
  {"Mooncloth Gloves", nil, "drop de mazmorra", "drop", true, "Manos"},
  {"Truefaith Vestments", nil, "drop en Stratholme", "drop", false, "Pecho"},
  {"Robe of the Void", nil, "drop en Scholomance", "drop", false, "Pecho"},
  {"Felcloth Robe", nil, "drop del mundo", "drop", false, "Pecho"},
  {"Felcloth Shoulders", nil, "drop del mundo", "drop", false, "Hombros"},
  {"Felcloth Gloves", nil, "drop de mazmorra", "drop", false, "Manos"},
  {"Runed Stygian Leggings", nil, "drops", "drop", false, "Piernas"},
  {"Runed Stygian Belt", nil, "drops", "drop", false, "Cintura"},
  {"Runed Stygian Boots", nil, "drops", "drop", false, "Pies"},
  {"Cloak of Warding", nil, "drop de mazmorra", "drop", false, "Capa"},
  {"Ghostweave Hood", nil, "drop de mazmorra", "drop", false, "Cabeza"},
  {"Earthenweave Crown", nil, "Searing Ghoul · Western Plaguelands", "drop", false, "Cabeza"},
  {"Bottomless Bag", "bolsa", "drop del mundo", "drop", true, "Bolsas"},
  {"Big Bag of Enchantment", "bolsa de Encantamiento", "drop de mazmorra", "drop", true, "Bolsas"},
  {"Mooncloth Bag", "bolsa", "drop del mundo", "drop", true, "Bolsas"},
  {"Bottomless Reagent Bag", "bolsa de reactivos", "Venom Belcher · Stratholme (~4 %)", "drop", true, "Bolsas"},
  {"Flarecore Gloves", nil, "Lokhtos Darkbargainer · Blackrock Depths · Thorium Brotherhood Amistoso", "rep", true, "Manos"},
  {"Flarecore Mantle", nil, "Lokhtos Darkbargainer · Blackrock Depths · Thorium Brotherhood Honrado", "rep", true, "Hombros"},
  {"Flarecore Robe", nil, "Lokhtos Darkbargainer · Blackrock Depths · Thorium Brotherhood Honrado", "rep", true, "Pecho"},
  {"Flarecore Leggings", nil, "Lokhtos Darkbargainer · Blackrock Depths · Thorium Brotherhood Reverenciado", "rep", true, "Piernas"},
  {"Wisdom of the Timbermaw", nil, "Timbermaw Hold · Honrado", "rep", true, "Cintura"},
  {"Mantle of the Timbermaw", nil, "Timbermaw Hold · Reverenciado", "rep", true, "Hombros"},
  {"Mooncloth Reagent Bag", "bolsa de reactivos", "Barkskin Burrow Honrado y tienda", "rep", true, "Bolsas"},
  {"Argent Boots", nil, "Argent Dawn · Honrado", "rep", false, "Pies"},
  {"Argent Shoulders", nil, "Argent Dawn · Reverenciado", "rep", false, "Hombros"},
  {"Satchel of Cenarius", "bolsa de hierbas", "Cenarion Circle · Reverenciado", "rep", false, "Bolsas"},
  {"Sylvan Crown", nil, "Mishta · Silithus · Cenarion Circle Honrado", "rep", false, "Cabeza"},
  {"Sylvan Shoulders", nil, "Mishta · Silithus · Cenarion Circle Amistoso", "rep", false, "Hombros"},
  {"Sylvan Vest", nil, "Mishta · Silithus · Cenarion Circle Reverenciado", "rep", false, "Pecho"},
  {"Gaea's Embrace", nil, "Mishta · Silithus · Cenarion Circle Reverenciado", "rep", false, "Capa"},
  {"Manaflare Pants", "pieza de conjunto única", "Aisarra Nightmeadow · necesita 3 Malleable Essence of Nature", "rep", true, "Piernas"},
  {"Manaflare Gloves", "pieza de conjunto única", "Aisarra Nightmeadow · necesita 3 Malleable Essence of Nature", "rep", true, "Manos"},
  {"Manaflare Mantle", "pieza de conjunto única", "Aisarra Nightmeadow · necesita 3 Malleable Essence of Nature", "rep", true, "Hombros"},
  {"Manaflare Boots", "pieza de conjunto única", "Aisarra Nightmeadow · necesita 3 Malleable Essence of Nature", "rep", true, "Pies"},
  {"Robes of Fiery Devastation", "épica de nivel 60", "fuente aún desconocida", "unknown", true, "Pecho"},
  {"Mana-infused Cord", nil, "fuente aún desconocida", "unknown", true, "Cintura"},
  {"Rime-encrusted Boots", nil, "fuente aún desconocida", "unknown", true, "Pies"},
  {"Flarecore Wraps", nil, "fuente aún desconocida", "unknown", true, "Muñecas"},
  {"Fel Cape", nil, "fuente aún desconocida", "unknown", false, "Capa"},
  {"Cloak of Earth and Sky", nil, "fuente aún desconocida", "unknown", false, "Capa"},
  {"Felblood Soul Bag", nil, "fuente aún desconocida", "unknown", false, "Bolsas"},
  {"Core Felcloth Bag", nil, "fuente aún desconocida", "unknown", false, "Bolsas"},
  {"Bloodvine Vest", nil, "Zandalar Tribe · Reverenciado", "raid", true, "Pecho"},
  {"Bloodvine Leggings", nil, "Zandalar Tribe · Honrado", "raid", true, "Piernas"},
  {"Bloodvine Boots", nil, "Zandalar Tribe · Amistoso", "raid", true, "Pies"},
}
local LISTS = {enchanting = FORMULAS, tailoring = TAILORING}

-- números de hechizo (encantamientos) y de objeto (sastrería) para icono y tooltip.
-- Se comprueban en el juego contra el nombre: si no coincide, no se usan.
local SPELL_ID = {
  ["Enchant Weapon - Crusader"] = 20034, ["Enchant Weapon - Mighty Intellect"] = 23804, ["Enchant Weapon - Mighty Spirit"] = 23803,
  ["Enchant Weapon - Strength"] = 23799, ["Enchant Weapon - Agility"] = 23800, ["Enchant Bracer - Mana Regeneration"] = 23801,
  ["Enchant Bracer - Healing"] = 23802, ["Enchant Weapon - Spell Power"] = 22749, ["Enchant Weapon - Healing Power"] = 22750,
  ["Enchant Weapon - Superior Striking"] = 20031, ["Enchant 2H Weapon - Superior Impact"] = 20030, ["Enchant Weapon - Icy Chill"] = 20029,
  ["Enchant Weapon - Unholy Weapon"] = 20033, ["Enchant 2H Weapon - Major Intellect"] = 20036, ["Enchant Weapon - Fiery Weapon"] = 13898,
  ["Enchant Bracer - Greater Intellect"] = 20008, ["Enchant Bracer - Superior Strength"] = 20010, ["Enchant Bracer - Superior Stamina"] = 20011,
  ["Enchant Gloves - Greater Agility"] = 20012, ["Enchant Gloves - Greater Strength"] = 20013, ["Enchant Cloak - Greater Resistance"] = 20014,
  ["Enchant Boots - Greater Stamina"] = 20020, ["Enchant Boots - Greater Agility"] = 20023, ["Enchant Boots - Spirit"] = 20024,
  ["Enchant Chest - Greater Stats"] = 20025, ["Enchant Gloves - Fire Power"] = 25078, ["Enchant Gloves - Frost Power"] = 25074,
  ["Enchant Gloves - Shadow Power"] = 25073, ["Enchant Gloves - Superior Agility"] = 25080, ["Enchant Gloves - Threat"] = 25072,
  ["Enchant Cloak - Greater Fire Resistance"] = 25081, ["Enchant Cloak - Greater Nature Resistance"] = 25082,
  ["Enchant 2H Weapon - Agility"] = 27837, ["Brilliant Wizard Oil"] = 25128, ["Brilliant Mana Oil"] = 25127,
}
local ITEM_ID = {
  ["Robe of the Archmage"] = 14152, ["Robe of the Void"] = 14153, ["Truefaith Vestments"] = 14154, ["Belt of the Archmage"] = 18405,
  ["Felcloth Gloves"] = 18407, ["Inferno Gloves"] = 18408, ["Mooncloth Gloves"] = 18409, ["Cloak of Warding"] = 18413,
  ["Mooncloth Bag"] = 14155, ["Bottomless Bag"] = 14156, ["Big Bag of Enchantment"] = 22249, ["Flarecore Wraps"] = 18263,
  ["Flarecore Gloves"] = 16979, ["Flarecore Mantle"] = 16980, ["Flarecore Robe"] = 19156, ["Flarecore Leggings"] = 19165,
  ["Wisdom of the Timbermaw"] = 19047, ["Mantle of the Timbermaw"] = 19050, ["Sylvan Vest"] = 22756, ["Sylvan Crown"] = 22757,
  ["Sylvan Shoulders"] = 22758, ["Gaea's Embrace"] = 22660, ["Bloodvine Vest"] = 19682, ["Bloodvine Leggings"] = 19683, ["Bloodvine Boots"] = 19684,
  ["Mooncloth Robe"] = 14138, ["Mooncloth Circlet"] = 14140, ["Mooncloth Vest"] = 14139, ["Mooncloth Shoulders"] = 14137,
  ["Wizardweave Robe"] = 14128, ["Wizardweave Turban"] = 14130, ["Felcloth Robe"] = 14106, ["Felcloth Shoulders"] = 14112,
  ["Runed Stygian Leggings"] = 22302, ["Runed Stygian Belt"] = 22301, ["Runed Stygian Boots"] = 22300,
  ["Argent Boots"] = 19056, ["Argent Shoulders"] = 19059, ["Satchel of Cenarius"] = 22252, ["Gloves of Spell Mastery"] = 18454,
  ["Ghostweave Hood"] = 14151,
}
local GENERIC_ICON = {enchanting = "Interface\\Icons\\Trade_Engraving", tailoring = "Interface\\Icons\\Trade_Tailoring"}
local spellName = (C_Spell and C_Spell.GetSpellName) or function(id) return GetSpellInfo and (GetSpellInfo(id)) end
local spellIcon = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
-- {kind = "spell"|"item", id} solo si el número corresponde de verdad a esa receta
local function resolve(name)
  local sid = SPELL_ID[name]
  if sid then
    local ok, n = pcall(spellName, sid)
    if ok and n and (n == name or n:lower() == name:lower() or name:lower():find(n:lower(), 1, true)) then return "spell", sid end
  end
  local iid = ITEM_ID[name]
  if iid then
    local gi = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local n = gi(iid)
    if n == name then return "item", iid end
    if not n and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, iid) end
  end
end
local SOURCES = {enchanting = "conquestcapped.com, method.gg", tailoring = "zockify.com, conquestcapped.com"}
local CAT = {favor = "MERCHANT'S FAVOR", rep = "REPUTACIÓN Y TIENDAS", drop = "DROPS", unknown = "SIN FUENTE CONOCIDA", raid = "BANDA"}
local CAT_ORDER = {"favor", "rep", "drop", "unknown", "raid"}
local CAT_SHORT = {favor = "Favor", rep = "Reputación", drop = "Drop", unknown = "Sin fuente", raid = "Banda"}
local CAT_COL = {favor = {0.93, 0.75, 0.35}, rep = {0.45, 0.75, 1}, drop = {0.55, 0.85, 0.5}, unknown = {0.6, 0.57, 0.52}, raid = {0.8, 0.5, 1}}
local SLOTS = {{"2H Weapon", "Arma a dos manos"}, {"Weapon", "Arma"}, {"Off Hand", "Mano izquierda"}, {"Shield", "Escudo"}, {"Necklace", "Cuello"},
  {"Cloak", "Capa"}, {"Chest", "Pecho"}, {"Bracer", "Muñecas"}, {"Gloves", "Manos"}, {"Boots", "Pies"}}
local ORDER = {"Arma a dos manos", "Arma", "Mano izquierda", "Escudo", "Cabeza", "Cuello", "Hombros", "Capa", "Pecho", "Muñecas", "Manos", "Cintura", "Piernas", "Pies", "Bolsas", "Aceites"}
local function slotOf(f)
  local label = f[6]
  if not label then
    local s = f[1]:match("^Enchant (.-) %- ")
    label = "Aceites"
    for _, sl in ipairs(SLOTS) do if s == sl[1] then label = sl[2] end end
  end
  for i, l in ipairs(ORDER) do if l == label then return i, label end end
  return #ORDER + 1, label
end
-- texto en el que se busca: español e inglés, sin acentos
local EN = {["intelecto"] = "intellect", ["espíritu"] = "spirit", ["fuerza"] = "strength", ["agilidad"] = "agility", ["aguante"] = "stamina",
  ["defensa"] = "defense", ["sanación"] = "healing heal", ["daño"] = "damage spell power", ["naturaleza"] = "nature", ["crítico"] = "critical crit",
  ["honrado"] = "honored", ["reverenciado"] = "revered", ["amistoso"] = "friendly", ["varios bichos"] = "several mobs world drop",
  ["fuente aún desconocida"] = "unknown source", ["intendentes"] = "quartermaster", ["esquivar"] = "dodge", ["parar"] = "parry",
  ["absorber"] = "absorb absorption", ["hierbas"] = "herbs", ["cura"] = "heal"}
local CAT_EN = {favor = "merchant's favor vendor", rep = "reputation vendor", drop = "drop", unknown = "unknown", raid = "raid"}
local function fold(t)
  t = t:lower()
  for a, b in pairs({["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n", ["ü"] = "u"}) do t = t:gsub(a, b) end
  return t
end
local function haystack(f, slotLabel)
  local es = (f[1] .. " " .. (f[2] or "") .. " " .. f[3] .. " " .. slotLabel .. " " .. CAT[f[4]] .. " " .. CAT_SHORT[f[4]]):lower()
  local extra = {CAT_EN[f[4]], f[5] and "mage mago" or ""}
  for k, v in pairs(EN) do if es:find(k, 1, true) then extra[#extra + 1] = v end end
  return fold(es .. " " .. table.concat(extra, " "))
end
local function norm(n)
  n = (n or ""):lower():gsub("^formula: ", ""):gsub("^enchant ", ""):gsub("%s*[%-–]%s*", "-"):gsub("%s+", " ")
  return n
end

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
    r.b:ClearAllPoints(); r.b:SetPoint("RIGHT", -90, 0); r.b:SetJustifyH("RIGHT"); r.b:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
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

-- pestaña Fórmulas: lo que aún no tienes y dónde se consigue
local function renderFormulas()
  local known = {}
  local key = current.key
  for n in pairs(DB.known[key] or {}) do known[norm(n)] = true end
  for n, t in pairs(DB.trainer) do if t.known then known[norm(n)] = true end end
  local haveKnown = next(DB.known[key] or {}) ~= nil
  local mageOnly, showRaid = DB.mageOnly ~= false, DB.showRaid
  local i, y = 0, 0
  local function row(head)
    i = i + 1
    local r = line(i)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT", 0, -y); r:SetPoint("RIGHT", content, "RIGHT", 0, 0)
    r.tip = nil; r.skipKey = nil; r.cb:Hide(); r:SetAlpha(1); r.icon:Hide(); r.c:SetText(""); r.icon:SetDesaturated(false)
    r.h:SetShown(head); r.a:SetShown(not head); r.b:SetShown(not head); r.c:SetShown(not head)
    r.bg:SetColorTexture(1, 1, 1, head and 0 or ((i % 2 == 0) and 0.02 or 0))
    r:SetHeight(head and 26 or 34); y = y + (head and 28 or 35)
    if not head then
      r.icon:ClearAllPoints(); r.icon:SetPoint("LEFT", 10, 0); r.icon:Show()
      r.a:ClearAllPoints(); r.a:SetPoint("TOPLEFT", 40, -4); r.a:SetPoint("RIGHT", r, "RIGHT", -10, 0)
      r.b:ClearAllPoints(); r.b:SetPoint("TOPLEFT", r.a, "BOTTOMLEFT", 0, -2); r.b:SetPoint("RIGHT", r, "RIGHT", -10, 0); r.b:SetJustifyH("LEFT")
      r.a:SetTextColor(C.text[1], C.text[2], C.text[3]); r.b:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
    end
    r:Show()
    return r
  end
  local q = fold(win.search and win.search:GetText() or "")
  local bySlot = DB.groupBy == "slot"
  -- lo que entra en la lista
  local list, owned = {}, 0
  for _, f in ipairs(LISTS[key] or {}) do
    if (f[4] ~= "raid" or showRaid) and (f[5] or not mageOnly) then
      if known[norm(f[1])] then owned = owned + 1
      elseif q == "" or haystack(f, select(2, slotOf(f))):find(q, 1, true) then
        list[#list + 1] = f
      end
    end
  end
  -- grupos
  local groups, order = {}, {}
  for _, f in ipairs(list) do
    local key, label, col
    if bySlot then local si, sl = slotOf(f); key, label, col = si, sl, C.accent
    else for k, c in ipairs(CAT_ORDER) do if c == f[4] then key = k end end; label, col = CAT[f[4]], CAT_COL[f[4]] end
    if not groups[key] then groups[key] = {label = label, col = col, items = {}}; order[#order + 1] = key end
    table.insert(groups[key].items, f)
  end
  table.sort(order)
  local missing = #list
  for gi, key in ipairs(order) do
    local g = groups[key]
    if gi > 1 then y = y + 8 end
    local h = row(true)
    h.h:SetText(g.label:upper() .. "  |cff8a8075·  " .. #g.items .. "|r")
    h.h:SetTextColor(g.col[1], g.col[2], g.col[3])
    h.bg:SetColorTexture(g.col[1], g.col[2], g.col[3], 0.12)
    for _, f in ipairs(g.items) do
      local r = row(false)
      local name = f[1]:gsub("^Enchant ", "")
      if bySlot and not f[6] then name = name:gsub("^.- %- ", "") end
      r.a:SetText(name .. (f[2] and ("  |cff8a8075" .. f[2] .. "|r") or ""))
      local cc = CAT_COL[f[4]]
      r.b:SetText(bySlot and (("|cff%02x%02x%02x%s|r  ·  %s"):format(math.floor(cc[1] * 255), math.floor(cc[2] * 255), math.floor(cc[3] * 255), CAT_SHORT[f[4]], f[3])) or f[3])
      local kind, id = resolve(f[1])
      local ic = kind == "spell" and spellIcon(id) or kind == "item" and ((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))) or nil
      r.icon:SetIcon(ic or GENERIC_ICON[key])
      r.tip = function()
        local shown
        if kind == "spell" then shown = pcall(GameTooltip.SetSpellByID, GameTooltip, id)
        elseif kind == "item" then shown = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. id) end
        if shown then GameTooltip:AddLine(" ") else GameTooltip:SetText(f[1], 1, 1, 1) end
        if f[2] then GameTooltip:AddLine(f[2], 0.8, 0.8, 0.8, true) end
        if not shown then GameTooltip:AddLine("(todavía no tengo los datos del juego para esta receta)", 0.55, 0.55, 0.55, true) end
        GameTooltip:AddLine(f[3], C.accent[1], C.accent[2], C.accent[3], true)
        if f[4] == "favor" then GameTooltip:AddLine("Merchant's Favor: Beneris en Durotar Supply and Logistics (The Barrens). Alianza: Alynsia (Redridge).", 0.7, 0.7, 0.7, true) end
      end
    end
  end
  if missing == 0 then local r = row(false); r.a:SetText(q ~= "" and "Nada coincide con la búsqueda." or "|cff66e673Tienes todas las fórmulas de esta lista.|r"); r.b:SetText("") end
  for j = i + 1, #pool do pool[j]:Hide() end
  content:SetHeight(math.max(1, y)); scroll.Update()
  win.title:SetText(current.plan.title .. "  ·  " .. (key == "tailoring" and "recetas" or "fórmulas"))
  win.lbl:SetText(key == "tailoring" and "RECETAS QUE TE FALTAN" or "FÓRMULAS QUE TE FALTAN")
  win.total:SetText(missing .. (mageOnly and " para mago" or ""))
  win.split:SetText(owned .. " de la lista ya las tienes" .. (showRaid and "" or "   ·   sin banda"))
  win.foot.text:SetText(haveKnown and ("Lo que sabes se lee al abrir " .. current.plan.title .. "  ·  fuentes: " .. SOURCES[key]) or ("|cffe0a070Abre " .. current.plan.title .. " una vez para saber qué recetas ya tienes|r"))
end

local function setTab(tab)
  win.tab = tab
  local f = tab == "formulas"
  win.tabLevel:SetActive(not f); win.tabForm:SetActive(f)
  win.tabForm.text:SetText(current and current.key == "tailoring" and "Recetas" or "Fórmulas")
  for _, b in ipairs(win.levelBtns) do b:SetShown(not f) end
  for _, b in ipairs(win.formBtns) do b:SetShown(f) end
  win.mageBtn:SetText(DB.mageOnly ~= false and "Solo mago: sí" or "Solo mago: no")
  win.raidBtn:SetText(DB.showRaid and "Banda: sí" or "Banda: no")
  win.groupBtn:SetText(DB.groupBy == "slot" and "Agrupar: hueco" or "Agrupar: fuente")
  scroll:ClearAllPoints(); scroll:SetPoint("TOPLEFT", 0, f and -112 or -84); scroll:SetPoint("BOTTOMRIGHT", 0, 24)
end

local function refresh()
  if not win or not win:IsShown() or not current then return end
  local hasF = current.plan.formulas
  win.tabs:SetShown(hasF and true or false)
  if not hasF then win.tab = "level" end
  setTab(win.tab or "level")
  if win.tab == "formulas" then local ok, err = pcall(renderFormulas); if not ok then RT:Print("fórmulas: " .. tostring(err)) end; return end
  win.lbl:SetText("TE FALTA GASTAR")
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
  -- pestañas (solo Encantamiento)
  win.tabs = CreateFrame("Frame", nil, win.body); win.tabs:SetPoint("TOPLEFT"); win.tabs:SetPoint("TOPRIGHT"); win.tabs:SetHeight(26)
  win.tabLevel = UI.Button(win.tabs, "Subir a 300", 110, 22, 11); win.tabLevel:SetPoint("LEFT", 6, 0)
  win.tabForm = UI.Button(win.tabs, "Fórmulas", 110, 22, 11); win.tabForm:SetPoint("LEFT", win.tabLevel, "RIGHT", 6, 0)
  win.tabLevel:SetScript("OnClick", function() win.tab = "level"; refresh() end)
  win.tabForm:SetScript("OnClick", function() win.tab = "formulas"; refresh() end)
  local hd = CreateFrame("Frame", nil, win.body); hd:SetPoint("TOPLEFT", 0, -28); hd:SetPoint("TOPRIGHT", 0, -28); hd:SetHeight(52)
  UI.Solid(hd, "BACKGROUND", C.panel, 0.8):SetAllPoints()
  local l = UI.Text(hd, 10, true, C.dim); l:SetPoint("TOPLEFT", 12, -9); l:SetText("TE FALTA GASTAR"); win.lbl = l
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
  win.levelBtns = {sb, pb, rb}
  win.mageBtn = UI.Button(hd, "Solo mago: sí", 110, 20, 10); win.mageBtn:SetPoint("TOPRIGHT", -10, -8)
  win.mageBtn:SetScript("OnClick", function() DB.mageOnly = DB.mageOnly == false; refresh() end)
  win.raidBtn = UI.Button(hd, "Banda: no", 80, 20, 10); win.raidBtn:SetPoint("RIGHT", win.mageBtn, "LEFT", -6, 0)
  win.raidBtn:SetScript("OnClick", function() DB.showRaid = not DB.showRaid or nil; refresh() end)
  local fb = CreateFrame("Frame", nil, win.body); fb:SetPoint("TOPLEFT", 0, -82); fb:SetPoint("TOPRIGHT", 0, -82); fb:SetHeight(28)
  win.search = CreateFrame("EditBox", nil, fb, "InputBoxTemplate"); win.search:SetSize(220, 20); win.search:SetPoint("LEFT", 14, 0); win.search:SetAutoFocus(false)
  local ph = UI.Text(win.search, 11, false, C.dim); ph:SetPoint("LEFT", 2, 0); ph:SetText("Buscar en español o inglés…")
  win.search:SetScript("OnTextChanged", function(self) ph:SetShown(self:GetText() == ""); refresh() end)
  win.search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
  win.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  win.groupBtn = UI.Button(fb, "Agrupar: fuente", 130, 20, 10); win.groupBtn:SetPoint("RIGHT", -10, 0)
  win.groupBtn:SetScript("OnClick", function() DB.groupBy = DB.groupBy ~= "slot" and "slot" or nil; refresh() end)
  win.fbar = fb
  win.formBtns = {win.mageBtn, win.raidBtn, fb}
  win.foot = UI.Footer(win, 24)
  scroll = UI.Scroll(win.body)
  scroll:SetPoint("TOPLEFT", 0, -84); scroll:SetPoint("BOTTOMRIGHT", 0, 24)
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
  local done = (rank or 0) >= plan.target
  if done and not plan.formulas then if win and win.auto then win:Hide() end return end -- ya a 300 y no hay nada más que enseñar
  if not win then build() end
  win.tab = done and "formulas" or "level"
  local pf = profFrame()
  win.docked = pf ~= nil
  if pf then
    local x, top, bottom = pf == TradeSkillFrame and -30 or 4, pf == TradeSkillFrame and -12 or 0, pf == TradeSkillFrame and 72 or 0
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", pf, "TOPRIGHT", x, top)
    win:SetPoint("BOTTOMLEFT", pf, "BOTTOMRIGHT", x, bottom) -- mismo alto que la ventana de la profesión
  end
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
  win.tab = (plan.formulas and (rank >= plan.target or msg:find("form") or msg:find("recet"))) and "formulas" or "level"
  win.auto = false
  if win.docked then win.docked = false; win:ClearAllPoints(); if DB.pos then win:SetPoint(DB.pos[1], UIParent, DB.pos[2], DB.pos[3], DB.pos[4]) else win:SetPoint("CENTER") end end
  win:Show(); refresh()
end

RajneeCharDB = RajneeCharDB or {}
RajneeCharDB.plan = RajneeCharDB.plan or {}
DB = RajneeCharDB.plan
DB.known, DB.reag, DB.trainer = DB.known or {}, DB.reag or {}, DB.trainer or {}
end)
