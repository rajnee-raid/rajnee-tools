-- Rajnee Tools · ficha de cada módulo para el menú (nombre, descripción, comandos y controles)
local RT = RajneeTools

RT:RegisterModule({
  key = "grimorio", name = "Grimorio", icon = "Interface\\Icons\\INV_Misc_Book_09",
  tagline = "Valora el equipo y exporta tu personaje",
  desc = "Te dice en el tooltip si un objeto te mejora con los pesos de tu spec (estilo Pawn) y guarda una foto de tu personaje (equipo, bolsas, talentos, profesiones, reputación) para importarla en la web del Grimorio.",
  cmds = {{"/grim", "Exportar el personaje (luego /reload)"}, {"/grim pesos", "Ver o cambiar los pesos"}, {"/grim escarcha | arcano | auto", "Elegir los pesos de la spec"}},
  actions = function()
    return {
      {type = "button", label = "Exportar ahora", fn = function() if SlashCmdList.GRIMORIO then SlashCmdList.GRIMORIO("") end end},
      {type = "button", label = "Recargar para guardar", fn = function() ReloadUI() end},
      {type = "choice", label = "Pesos", options = {{"auto", "Automático"}, {"frost", "Escarcha"}, {"arcane", "Arcano"}},
        get = function() return GrimorioDB and GrimorioDB.spec or "auto" end,
        set = function(v) if SlashCmdList.GRIMORIO then SlashCmdList.GRIMORIO(v == "frost" and "escarcha" or v == "arcane" and "arcano" or "auto") end end},
    }
  end,
  note = "La web lee el archivo WTF\\Account\\<cuenta>\\<reino>\\<personaje>\\SavedVariables\\RajneeTools.lua (antes Grimorio.lua).",
})

RT:RegisterModule({
  key = "questbolsa", name = "QuestBolsa", icon = "Interface\\Icons\\INV_Misc_Bag_10",
  tagline = "Objetos de quest que puedes tirar",
  desc = "Lista los objetos de quest de tus bolsas y te dice cuáles puedes tirar con seguridad (todas sus quests entregadas), cuáles pide una quest que aún no has cogido y cuáles son llaves o herramientas. Usa la base de datos de Questie para Forever.",
  cmds = {{"/qb", "Abrir o cerrar el panel"}, {"/qb auto", "Abrirlo al abrir las bolsas si hay algo que tirar"}, {"/qb reset", "Recolocar la ventana"}},
  actions = function()
    return {
      {type = "button", label = "Abrir panel", fn = function() if RT.QB then RT.QB.toggle() end end},
      {type = "toggle", label = "Abrir solo al abrir las bolsas (si hay algo que tirar)",
        get = function() return QuestBolsaDB and QuestBolsaDB.auto end,
        set = function(v) if QuestBolsaDB then QuestBolsaDB.auto = v end end},
    }
  end,
})

RT:RegisterModule({
  key = "despensa", name = "Despensa", icon = "Interface\\Icons\\INV_Potion_41",
  tagline = "Consumibles con precio y rendimiento por oro",
  desc = "Consumibles de mago por sección con el precio de la subasta (último escaneo de Auctionator o TSM) y cuánto rinde cada oro: Spell Power por hora, maná o daño por cada moneda de oro.",
  cmds = {{"/desp", "Abrir o cerrar la ventana"}, {"/desp reset", "Recolocar la ventana"}},
  actions = function()
    return {
      {type = "button", label = "Abrir Despensa", fn = function() if SlashCmdList.DESPENSA then SlashCmdList.DESPENSA("") end end},
      {type = "choice", label = "Pesos", options = {{"frost", "Escarcha"}, {"arcane", "Arcano"}, {"fire", "Fuego"}},
        get = function() return DespensaDB and DespensaDB.spec or "frost" end,
        set = function(v) if DespensaDB then DespensaDB.spec = v; if Despensa_Refresh then Despensa_Refresh() end end end},
    }
  end,
})

RT:RegisterModule({
  key = "mazmorras", name = "Mazmorras", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Black",
  tagline = "Botón en el panel de personaje con tus mazmorras por prioridad",
  desc = "Abajo a la derecha del panel de personaje aparece un botoncito con el icono de Rajnee Tools. Abre un panel pequeño con las mazmorras ordenadas por lo que te dan para tu lista budget: qué objeto, de qué jefe y cuánto mejora, con el tooltip del objeto. Lo que ya tienes (equipado, bolsas o banco) se oculta solo; con clic derecho lo marcas a mano.",
  cmds = {{"/rt maz", "Abrir o cerrar el panel de mazmorras"}},
  actions = function()
    return {
      {type = "button", label = "Abrir panel", fn = function() if not (CharacterFrame and CharacterFrame:IsShown()) and ToggleCharacter then ToggleCharacter("PaperDollFrame") end if RT.Maz then RT.Maz.toggle() end end},
      {type = "toggle", label = "Mostrar también lo que ya tengo", get = function() return RajneeMazDB and RajneeMazDB.showOwned end,
        set = function(v) if RajneeMazDB then RajneeMazDB.showOwned = v; if RT.Maz then RT.Maz.refresh() end end end},
    }
  end,
  note = "Solo para el mago: la lista es la de la web del Grimorio (budget).",
})
