-- Rajnee Tools · ficha de cada módulo para el menú (nombre, descripción, comandos y controles)
local RT = RajneeTools

RT:RegisterModule({
  key = "grimorio", private = true, name = "Grimorio", icon = "Interface\\Icons\\INV_Misc_Book_09",
  tagline = "Valora el equipo y exporta tu personaje",
  desc = "Te dice en el tooltip si un objeto te mejora con los pesos de tu spec (estilo Pawn) y guarda una foto de tu personaje (equipo, bolsas, talentos, profesiones, reputación) para importarla en la web del Grimorio.",
  cmds = {{"/grim", "Exportar el personaje (luego /reload)"}, {"/grim pesos", "Ver o cambiar los pesos"}, {"/grim escarcha | arcano | auto", "Elegir los pesos de la spec"}},
  actions = function()
    return {
      {type = "button", label = "Exportar ahora", fn = function() if SlashCmdList.GRIMORIO then SlashCmdList.GRIMORIO("") end end},
      {type = "button", label = "Recargar para guardar", fn = function() ReloadUI() end},
      {type = "toggle", label = "Comparación en el tooltip", get = function() return not (GrimorioDB and GrimorioDB.tooltip == false) end,
        set = function(v) if GrimorioDB then GrimorioDB.tooltip = v end end},
      {type = "choice", label = "Pesos", options = {{"auto", "Automático"}, {"frost", "Escarcha"}, {"arcane", "Arcano"}, {"fire", "Fuego"}},
        get = function() return GrimorioDB and GrimorioDB.spec or "auto" end,
        set = function(v) if SlashCmdList.GRIMORIO then SlashCmdList.GRIMORIO(v == "frost" and "escarcha" or v == "arcane" and "arcano" or v == "fire" and "fuego" or "auto") end end},
    }
  end,
  note = "La web lee el archivo WTF\\Account\\<cuenta>\\<reino>\\<personaje>\\SavedVariables\\RajneeTools.lua (antes Grimorio.lua).",
})

RT:RegisterModule({
  key = "questbolsa", embed = true, name = "QuestBolsa", icon = "Interface\\Icons\\INV_Misc_Bag_10",
  tagline = "Objetos de quest que puedes tirar",
  desc = "Lista los objetos de quest de tus bolsas y te dice cuáles puedes tirar con seguridad (todas sus quests entregadas), cuáles pide una quest que aún no has cogido y cuáles son llaves o herramientas. Usa la base de datos de Questie para Forever.",
  cmds = {{"/qb", "Abrir o cerrar el panel"}, {"/qb auto", "Abrirlo al abrir las bolsas si hay algo que tirar"}, {"/qb reset", "Recolocar la ventana"}},
  actions = function()
    return {
      {type = "button", label = "Abrir", fn = function() if RT.QB then RT:OpenHere("QuestBolsaFrame", RT.QB.toggle) end end},
      {type = "toggle", label = "Abrir solo al abrir las bolsas (si hay algo que tirar)",
        get = function() return QuestBolsaDB and QuestBolsaDB.auto end,
        set = function(v) if QuestBolsaDB then QuestBolsaDB.auto = v end end},
    }
  end,
})

RT:RegisterModule({
  key = "despensa", embed = true, name = "Despensa", icon = "Interface\\Icons\\INV_Potion_41",
  tagline = "Consumibles con precio y rendimiento por oro",
  desc = "Consumibles de mago por sección con el precio de la subasta (último escaneo de Auctionator o TSM) y cuánto rinde cada oro: Spell Power por hora, maná o daño por cada moneda de oro.",
  cmds = {{"/desp", "Abrir o cerrar la ventana"}, {"/desp reset", "Recolocar la ventana"}},
  actions = function()
    return {
      {type = "button", label = "Abrir", fn = function() if SlashCmdList.DESPENSA then RT:OpenHere("DespensaFrame", function() SlashCmdList.DESPENSA("") end) end end},
      {type = "choice", label = "Pesos", options = {{"frost", "Escarcha"}, {"arcane", "Arcano"}, {"fire", "Fuego"}},
        get = function() return DespensaDB and DespensaDB.spec or "frost" end,
        set = function(v) if DespensaDB then DespensaDB.spec = v; if Despensa_Refresh then Despensa_Refresh() end end end},
    }
  end,
})

RT:RegisterModule({
  key = "mazmorras", private = true, name = "Mazmorras", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_Black",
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

RT:RegisterModule({
  key = "tier", embed = true, name = "Tier", icon = "Interface\\Icons\\INV_Chest_Cloth_47",
  tagline = "Qué piezas de tu conjunto de mazmorra (T0 y T0.5) ya tienes",
  desc = "Ventana con las 8 piezas del conjunto de tu clase: Magister's (T0) y Sorcerer's (T0.5) en el mago, Wildheart y Feralheart en el druida. Te dice si cada una la llevas puesta, está en la mochila o en el banco, o te falta, y de qué jefe cae. Solo cuentan las piezas del conjunto: Magister Cowl, por ejemplo, no. El banco se apunta cada vez que lo abres.",
  cmds = {{"/tier", "Abrir o cerrar la ventana"}},
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Tier then RT:OpenHere("RajneeTierFrame", RT.Tier.toggle) end end}} end,
})

RT:RegisterModule({
  key = "portales", embed = true, private = true, class = "MAGE", name = "Portales", icon = "Interface\\Icons\\Spell_Arcane_PortalUndercity",
  tagline = "Vender portales y agua en las capitales",
  desc = "En Orgrimmar, Undercity y Thunder Bluff escucha el chat: cuando alguien que no es mago pide portal o agua, lo invita al grupo al momento y lo pone en la cola con su destino. El botón grande ya lleva el portal del siguiente cliente (un clic tuyo lo lanza). Cuando lanzas el portal, lo saca del grupo a los 15 s. Anuncio personalizable que se envía al canal que elijas con un clic, y ganancias del día por comercio.",
  cmds = {{"/portales", "Abrir o cerrar la ventana"}},
  note = "Sin susurros automáticos. Si no dijo el destino, elígelo con los botones de debajo del portal. Clic derecho en un cliente lo quita; Shift+clic derecho, no volver a invitarle.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Portales then RT:OpenHere("RajneePortalesFrame", RT.Portales.toggle) end end}} end,
})

RT:RegisterModule({
  key = "flip", embed = true, name = "Flip", icon = "Interface\\Icons\\INV_Misc_Coin_17",
  tagline = "Oportunidades en la subasta con poca inversión y mucho retorno",
  desc = "Usa el historial de precios de tu casa de subastas (EU · PvP · Horda), con los datos de Umbral Market que vienen con el addon (14 días de historial y ventas por día), más tu Auctionator cuando escaneas, y te ordena las oportunidades: Flips (lo que ahora está a menos del 70 % de su precio normal, para revender), Vendedor (lo que en la AH cuesta menos de lo que paga el vendedor: ganancia segura), Desencantar (verdes y azules que valen menos que sus materiales, con la tabla de WoW Forever por nivel requerido) y Craftear (tus recetas cuyo producto vale más que los materiales). «Mejores» las junta todas, ordenadas por retorno y fiabilidad. Ventas: lo que has vendido y lo que ganaste respecto a lo que pagaste. Nunca compra ni vende.",
  cmds = {{"/flip", "Abrir o cerrar"}},
  note = "Data by Umbral Market — umbralmarket.com/forever (precios de la AH de WoW Forever, se actualizan con cada versión del addon). Si escaneas hoy con Auctionator, su precio manda. Para Craftear, abre una vez cada profesión; los precios de vendedor (hilos, tintes…) se apuntan al abrir un vendedor.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Flip then RT:OpenHere("RajneeFlipFrame", RT.Flip.toggle) end end}} end,
})

RT:RegisterModule({
  key = "vendas", name = "Vendas", icon = "Interface\\Icons\\INV_Misc_Bandage_12",
  tagline = "Cuándo sale a cuenta hacer vendas para el vendedor",
  desc = "Al abrir First Aid aparece al lado una ventanita: por cada venda, a partir de qué precio de la tela ganas dinero haciéndola y vendiéndola al vendedor (por ejemplo, Heavy Silk Bandage: gana si Silk Cloth < 2s). Si Auctionator tiene precio de la tela, también cuánto ganas o pierdes por venda.",
  note = "Pasa el ratón por una venda para ver el desglose: lo que paga el vendedor y lo que cuesta cada material.",
})

RT:RegisterModule({
  key = "oro", name = "Oro", icon = "Interface\\Icons\\INV_Misc_Coin_01",
  tagline = "Cuánto tendrás al cobrar lo vendido y si se vende todo",
  desc = "Encima de la casa de subastas y del buzón sale una barra: lo que tienes, lo que tendrás al cobrar lo ya vendido (correo sin recoger + ventas que aún no han llegado) y lo que tendrías si además se vendiera todo lo que tienes puesto. Pasa el ratón para ver el desglose. Ya descuenta el 5 % de la casa de subastas.",
  cmds = {{"/oro", "El resumen en el chat, desde cualquier sitio"}},
  note = "El correo se apunta cada vez que abres el buzón y la subasta cada vez que la abres; en el desglose ves hace cuánto.",
})

RT:RegisterModule({
  key = "precios", embed = true, name = "Subasta portátil", icon = "Interface\\Icons\\INV_Misc_Coin_02",
  tagline = "El precio de cualquier cosa, sin ir a la subasta",
  desc = "Busca entre todo lo que Auctionator ha visto en tu reino: escribe parte del nombre (en inglés) y salen los objetos con su precio y cuándo lo vio. Al elegir uno ves su precio, lo que te da el vendedor, cuántos tienes en mochila y banco y cómo ha ido el precio los últimos días. Filtros por consumibles, materiales, equipo y recetas. Solo consulta: para comprar, el botón lo añade a una lista de Auctionator.",
  cmds = {{"F11", "Abrir o cerrar (si F11 está libre; si no, en cuanto la liberes)"}, {"/precio texto", "Abrir buscando ese texto"}, {"/precio f11", "Poner F11 aunque esté ocupada"}},
  note = "La primera vez tarda unos segundos en cargar los nombres (Auctionator solo guarda números). Los precios se actualizan cada vez que Auctionator escanea la subasta.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Precios then RT:OpenHere("RajneePreciosFrame", RT.Precios.toggle) end end}} end,
})

RT:RegisterModule({
  key = "twink", embed = true, private = true, name = "Twink", icon = "Interface\\Icons\\Ability_Druid_CatForm",
  tagline = "Lo mejor para el druida feral en la casa de subastas",
  desc = "Al abrir la casa de subastas con el druida (por debajo de 60) aparece al lado una ventana. Con el mago, la patita de gato al lado de la pestaña Despensa abre lo mismo para tu druida (con el equipo y nivel que tenía la última vez que entraste con él). Con «Buscar» mira todas las armas y armaduras que puede llevar un druida, desde 6 niveles por debajo hasta 5 por encima del tuyo, y te enseña por hueco las 3 que más mejoran lo que llevas puesto, con su precio. Valor feral = Fuerza + Agilidad + Poder de ataque / 2: en forma de oso o gato el daño del arma no cuenta, solo sus estadísticas. «ya» = la puedes llevar; «nivel N» = a partir de ese nivel.",
  cmds = {{"/twink", "Abrir o cerrar la ventana"}, {"/twink buscar", "Mirar la subasta (con ella abierta)"}},
  note = "Clic en una pieza: la busca en la subasta para comprarla. Shift+clic: la enlaza en el chat. Anillos y abalorios se comparan con el peor de los dos que llevas.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Twink then RT:OpenHere("RajneeTwinkFrame", RT.Twink.toggle) end end}} end,
})

RT:RegisterModule({
  key = "buffs", embed = true, name = "Recordatorios", icon = "Interface\\Icons\\INV_Potion_97",
  tagline = "Los consumibles de banda que te faltan, a un clic",
  desc = "Añade tus consumibles (frascos, elixires, comida, aceites…). Fuera de combate y en banda (o donde elijas) aparece una barra con los iconos de los que no llevas puestos; clic en uno y lo usas. Si no te queda ninguno sale en gris. Debajo de cada icono, lo que hace («+400 HP»), que puedes cambiar. En combate la barra se esconde sola.",
  cmds = {{"/recordatorios", "Abrir o cerrar la configuración"}},
  note = "La barra se mueve con la opción «Barra desbloqueada». Si un consumible no se detecta como puesto, escribe en «Efecto a buscar» el nombre exacto del buff.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Buffs then RT:OpenHere("RajneeBuffsFrame", RT.Buffs.toggle) end end}} end,
})

RT:RegisterModule({
  key = "armory", embed = true, name = "Armory", icon = "Interface\\Icons\\INV_Chest_Cloth_17",
  tagline = "Todo tu equipo por hueco, probar piezas y guardar conjuntos",
  desc = "Un renglón por hueco: a la izquierda, con fondo propio, lo que llevas puesto; a la derecha, todas las piezas que podrías ponerte de la mochila y el banco, con su tooltip y la diferencia respecto a lo que llevas. Clic en una pieza para probarla: el panel de estadísticas compara lo que llevas con el conjunto de prueba (intelecto, aguante, espíritu, poder con hechizos y por escuela, golpe y crítico con hechizos, maná cada 5 s, resistencias…). Puedes guardar conjuntos con nombre, volver a probarlos y ponértelos.",
  cmds = {{"/armory", "Abrir o cerrar la ventana"}},
  note = "Las estadísticas se leen del tooltip de cada pieza (con sus encantamientos). No cuenta bonus de conjunto. El banco se apunta al abrirlo.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Armory then RT:OpenHere("RajneeArmoryFrame", RT.Armory.toggle) end end}} end,
})

RT:RegisterModule({
  key = "reputacion", embed = true, name = "Reputación", icon = "Interface\\Icons\\INV_Misc_Note_02",
  tagline = "Llegar a Honrado con tu campamento de comercio por lo más barato",
  desc = "Lee tu reputación con Durotar Supply and Logistics (o la Azeroth Commerce Authority) y te dice, paso a paso, lo que te falta para Honrado: primero los Sealed Writs que lleves en la mochila, luego cuánto Merchant's Favor necesitas, cuántos Forged Delivery Receipt (15 Favor, +50 de reputación cada uno) y cuántas Waylaid Crate vacías comprar. El Favor lo calcula con la caja Artisan más barata de llenar ahora mismo (módulo Cajas). El paso en el que estás sale resaltado y se actualiza solo.",
  cmds = {{"/repu", "Abrir o cerrar la ventana"}},
  note = "Reputación de los writs según lo que has visto en el juego (Journeyman 75, Expert 125, Artisan 200; +10 % con Legacy). Recibos: 15 Favor y +50, según varias guías de Forever.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Rep then RT:OpenHere("RajneeRepFrame", RT.Rep.toggle) end end}} end,
})

RT:RegisterModule({
  key = "cajas", embed = true, name = "Cajas Artisan", icon = "Interface\\Icons\\INV_Crate_04",
  tagline = "Qué Waylaid Crate Artisan llenar y con qué, al menor coste",
  desc = "Las 8 Waylaid Crates de nivel Artisan con todas sus opciones de relleno. Para cada caja calcula lo que te falta de cada opción (contando mochila y banco) y lo que cuesta en la subasta, y marca la más barata. Las cajas se ordenan de más fácil a más difícil: primero las que ya puedes llenar con lo que tienes, después por lo que te cuesta cada punto de Merchant's Favor. Clic en una caja para ver todas sus opciones.",
  cmds = {{"/cajas", "Abrir o cerrar la ventana"}},
  note = "Opciones de relleno de timesaver.gg. El Favor de las cajas Artisan (20 y 40) son informes de jugadores. Precios de Auctionator o TSM.",
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Cajas then RT:OpenHere("RajneeCajasFrame", RT.Cajas.toggle) end end}} end,
})

RT:RegisterModule({
  key = "botin", name = "Vender o desencantar", icon = "Interface\\Icons\\INV_Enchant_DustIllusion",
  tagline = "Una línea en el tooltip: qué da más oro",
  desc = "En el tooltip de armas y armaduras verdes, azules y moradas añade una sola línea con lo que más oro te da: |cffffffffblanco|r para vender al vendedor, |cffffd100amarillo|r para desencantar y |cff59bfffazul|r para subastar (descontando el 5 % de la subasta). Desencantar solo aparece si tienes Encantamiento, y subastar solo si el objeto no está ligado. El valor de desencantar sale de TSM si lo tienes; si no, de las tablas de desencantar de Classic con los precios de Auctionator.",
})

RT:RegisterModule({
  key = "moonwells", name = "Moonwells", icon = "Interface\\Icons\\INV_Fabric_Moonrag_01",
  tagline = "Los Moonwells para hacer Mooncloth, en el mapa",
  desc = "Si el personaje tiene Sastrería, marca en el mapa del mundo los Moonwells donde se puede hacer Mooncloth: verde si no hay guardias, naranja si hay bichos hostiles y rojo si es un pueblo de la Alianza. Pasa el ratón por encima para ver el sitio y las coordenadas.",
  note = "Coordenadas de la guía de Moonwells de WoW Forever (conquestcapped.com).",
})

RT:RegisterModule({
  key = "plan", embed = true, private = true, name = "Profesiones", icon = "Interface\\Icons\\INV_Misc_Note_01",
  tagline = "Lo que falta para subir Sastrería y Encantamiento a 300",
  desc = "Al abrir Sastrería o Encantamiento aparece una ventana al lado con los pasos que te quedan, los materiales que necesitas, cuántos tienes entre bolsas y banco y cuántos te faltan, las recetas por comprar y el oro total. Sastrería: 60 Runecloth Shoulders para 280-300 (el Runecloth suelto cuenta como Bolts). Encantamiento: la guía de wow-professions para Forever, con todas las recetas de Annora en Uldaman.",
  cmds = {{"/plan sastreria", "Ver el plan sin abrir la profesión"}, {"/plan encantamiento", "Ídem para Encantamiento"}},
  actions = function() return {
    {type = "button", label = "Plan de Sastrería", fn = function() RT:OpenHere("RajneePlanFrame", function() SlashCmdList.RAJNEEPLAN("sastreria") end, true) end},
    {type = "button", label = "Plan de Encantamiento", fn = function() RT:OpenHere("RajneePlanFrame", function() SlashCmdList.RAJNEEPLAN("encantamiento") end, true) end},
  } end,
  note = "Los reactivos se leen de la propia receta cuando abres la profesión, y los precios de las recetas de Annora cuando abres su entrenador. Abre el banco una vez para contar lo que guardas.",
})

RT:RegisterModule({
  key = "teclas", embed = true, name = "Teclas", icon = "Interface\\Icons\\INV_Misc_Key_03",
  tagline = "Perfiles de teclas por spec, con teclado y copiar/pegar",
  desc = "Una ventana con un teclado (sin modificador, Shift, Ctrl y Alt) que enseña qué hace cada tecla en tu perfil. Arrastra hechizos o macros de la lista (o de tu libro de hechizos, barras o bolsas) a una tecla; clic derecho para vaciarla. «Aplicar teclas» pone tus atajos como en el perfil; «Aplicar + barras» además coloca cada cosa en tus barras de acción. «Copiar» y «Pegar» pasan perfiles como texto. «Capturar mis teclas» crea un perfil con lo que tienes puesto.",
  cmds = {{"/teclas", "Abrir o cerrar la ventana"}},
  actions = function() return {{type = "button", label = "Abrir", fn = function() if RT.Keys then RT:OpenHere("RajneeKeysFrame", RT.Keys.toggle) end end}} end,
  note = "Los druidas con teclas distintas por forma aún no están soportados: el perfil es el mismo en todas las formas.",
})
