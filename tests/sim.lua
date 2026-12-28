-- Simulateur de l'API FicsIt-Networks utilisée par HelmytOS. Il est volontairement strict :
-- méthode inconnue, mauvais type ou appel sans ":" lèvent une erreur.
local Sim = { t = 0, ordis = {}, monde = {}, hash = 1 }

local function verif(cond, m, n) if not cond then error(m, (n or 2) + 1) end end

-- Objets du jeu ---------------------------------------------------------------
-- def = { nom, parents = {...}, props = { nom = "r"|"rw" }, meth = { nom = f } }
local Classes = {}
local ClasseMT = { __tostring = function(c) return "Class " .. c.nom end }
local function classe(nom, parents, props, meth)
  local c = setmetatable({ nom = nom, p = {}, m = {}, est = { [nom] = true } }, ClasseMT)
  for _, q in ipairs(parents or {}) do
    local b = Classes[q]
    for k, v in pairs(b.p) do c.p[k] = v end
    for k, v in pairs(b.m) do c.m[k] = v end
    for k in pairs(b.est) do c.est[k] = true end
  end
  for k, v in pairs(props or {}) do c.p[k] = v end
  for k, v in pairs(meth or {}) do c.m[k] = v end
  Classes[nom] = c
  return c
end
local brut = setmetatable({}, { __mode = "k" })
Sim.brut = brut
local ObjetMT = {}
function ObjetMT.__index(o, k)
  local d = brut[o]
  verif(not d.detruit, "objet détruit")
  local c = d.classe
  if c.m[k] then
    return function(moi, ...)
      verif(moi == o, "appel de '" .. k .. "' sans ':'")
      return c.m[k](d, ...)
    end
  end
  verif(c.p[k], "propriété inconnue : " .. c.nom .. "." .. tostring(k))
  local v = d[k]
  if type(v) == "function" then return v(d) end
  return v
end
function ObjetMT.__newindex(o, k, v)
  local d = brut[o]
  verif(not d.detruit, "objet détruit")
  verif(d.classe.p[k] == "rw", "écriture interdite : " .. d.classe.nom .. "." .. tostring(k))
  verif(type(v) == type(d[k]), "mauvais type pour " .. k)
  if not d.bloque then d[k] = v end
end
ObjetMT.__eq = function(a, b) return brut[a] == brut[b] end

function Sim.objet(nomc, d)
  d = d or {}
  verif(Classes[nomc], "classe absente du simulateur : " .. nomc)
  d.classe = Classes[nomc]
  Sim.hash = Sim.hash + 1
  d.hash = d.hash or Sim.hash
  local o = setmetatable({}, ObjetMT)
  brut[o] = d
  d.moi = o
  return o
end

local function entier(v, n) verif(math.type(v) == "integer", "entier attendu pour " .. n .. ", reçu " .. tostring(v), 3) end
local function nombre(v, n) verif(type(v) == "number" and v == v and math.abs(v) < 1e7, "nombre attendu pour " .. n .. ", reçu " .. tostring(v), 3) end
local function texte(v, n) verif(type(v) == "string" and utf8.len(v), "texte UTF-8 attendu pour " .. n, 3) end
local function vec(v, n) verif(type(v) == "table", "vecteur attendu pour " .. n, 3); nombre(v.x, n .. ".x"); nombre(v.y, n .. ".y") end
local function coul(v) verif(type(v) == "table", "couleur attendue", 3) for _, k in ipairs({ "r", "g", "b", "a" }) do nombre(v[k], "couleur." .. k) end end

classe("Object", nil, { hash = "r", internalName = "r" }, {
  getHash = function(d) return d.hash end,
  getType = function(d) return Sim.objet("Class", { name = d.classe.nom, displayName = d.type or d.classe.nom, internalName = d.classe.nom }) end,
  isA = function(d, c) return d.classe.est[c.nom] == true end,
})
classe("Class", { "Object" }, { name = "r", displayName = "r" })
classe("ItemType", { "Object" }, { name = "r", form = "r" })
classe("Recipe", { "Object" }, { name = "r", duration = "r" }, {
  getProducts = function(d) return d.sorties end, getIngredients = function(d) return d.entrees end })
classe("Inventory", { "Object" }, { itemCount = "r", size = "r" }, {
  getStack = function(d, ...) local r = {} for i, n in ipairs({ ... }) do entier(n, "index"); verif(n >= 0 and n < d.size, "index hors limites"); local s = d.piles[n + 1]; r[i] = s and { count = s[2], item = { type = s[1] } } or { count = 0, item = {} } end return table.unpack(r) end })
classe("PowerCircuit", { "Object" }, { production = "r", consumption = "r", capacity = "r", isFuesed = "r", batteryStore = "r", batteryCapacity = "r" }, {
  resetFuse = function(d) if not d.bloque then d.isFuesed = false end end })
classe("PowerInfo", { "Object" }, { hasPower = "r" })
classe("PowerConnection", { "Object" }, {}, { getCircuit = function(d) return d.circuit end, getPower = function(d) return d.info end })
classe("Actor", { "Object" }, { id = "r", nick = "rw" }, {
  getInventories = function(d) return d.inventaires or {} end, getPowerConnectors = function(d) return d.prises or {} end })
classe("Buildable", { "Actor" })
classe("Factory", { "Buildable" }, { standby = "rw", productivity = "r", progress = "r", potential = "r", minPotential = "r", maxPotential = "r", currentPotential = "r", currentProductionBoost = "r", cycleTime = "r", powerConsumProducing = "r" }, {
  setPotential = function(d, v) nombre(v, "potential"); verif(v >= d.minPotential and v <= d.maxPotential, "potentiel hors limites"); if not d.bloque then d.potential = v end end })
classe("Manufacturer", { "Factory" }, {}, {
  getRecipe = function(d) return d.recette end, getRecipes = function(d) return d.recettes end,
  setRecipe = function(d, r) verif(brut[r], "recette attendue"); if d.bloque then return false end d.recette = r return true end,
  getInputInv = function(d) return d.entree end, getOutputInv = function(d) return d.sortie end })
classe("FGBuildableStorage", { "Factory" })
classe("PowerStorage", { "Buildable" })
classe("CircuitBridge", { "Buildable" })
classe("CircuitSwitch", { "CircuitBridge" }, { isSwitchOn = "r" }, { setIsSwitchOn = function(d, v) verif(type(v) == "boolean", "booléen attendu"); if not d.bloque then d.isSwitchOn = v end end })
classe("Screen", { "Buildable" })
classe("FINComputerScreen", { "Object" })

-- GPU -------------------------------------------------------------------------
local function px(t) return math.floor(t * 96 / 72 + 0.5) end
local GPU = {
  bindScreen = function(d, e) verif(brut[e], "écran attendu"); d.ecran = e end,
  getScreen = function(d) return d.ecran end,
}
classe("FINComputerGPU", { "Object" }, {}, GPU)
local function pret(d) verif(d.ecran, "GPU sans écran", 3) end
local function op(d, ...) pret(d); d.tampon[#d.tampon + 1] = { ... } end
classe("FINComputerGPUT2", { "FINComputerGPU" }, {}, {
  getScreenSize = function(d) pret(d) return { x = d.W, y = d.H } end,
  drawRect = function(d, p, s, c, i, r) vec(p, "position"); vec(s, "size"); coul(c); texte(i, "image"); nombre(r, "rotation"); op(d, "rect", p, s, c) end,
  drawLines = function(d, l, e, c) verif(#l >= 2, "2 points au moins"); for _, p in ipairs(l) do vec(p, "point") end nombre(e, "épaisseur"); coul(c); op(d, "lignes", l, e, c) end,
  drawText = function(d, p, s, t, c, m) vec(p, "position"); texte(s, "texte"); entier(t, "taille"); coul(c); verif(m == true, "monospace"); op(d, "texte", p, s, t, c) end,
  measureText = function(d, s, t, m) texte(s, "texte"); entier(t, "taille"); return { x = utf8.len(s) * math.floor(px(t) * 1200 / 1950 + 0.5), y = math.floor(px(t) * 2400 / 1950 + 0.5) } end,
  getFontHeight = function(d, t, m) entier(t, "taille"); return math.floor(px(t) * 2400 / 1950 + 0.5) end,
  flush = function(d) pret(d); d.image = d.tampon; d.tampon = {}; d.images = d.images + 1 end,
})
local function grille(d) d.g = {} for y = 1, d.h do d.g[y] = {} for x = 1, d.w do d.g[y][x] = { " ", d.av, d.ar } end end end
local function poser(d, x, y, s) for _, c in utf8.codes(s) do if d.g[y + 1] and d.g[y + 1][x + 1] then d.g[y + 1][x + 1] = { utf8.char(c), d.av, d.ar } end x = x + 1 end end
classe("GPUT1", { "FINComputerGPU" }, {}, {
  setSize = function(d, w, h) entier(w, "w"); entier(h, "h"); d.w, d.h = w, h; grille(d) end,
  getSize = function(d) return d.w, d.h end,
  setForeground = function(d, r, g, b, a) coul({ r = r, g = g, b = b, a = a }); d.av = { r, g, b } end,
  setBackground = function(d, r, g, b, a) coul({ r = r, g = g, b = b, a = a }); d.ar = { r, g, b } end,
  setText = function(d, x, y, s) pret(d); entier(x, "x"); entier(y, "y"); texte(s, "texte"); poser(d, x, y, s) end,
  fill = function(d, x, y, w, h, s) pret(d); for _, v in ipairs({ x, y, w, h }) do entier(v, "fill") end verif(utf8.len(s) == 1, "un caractère"); for j = 0, h - 1 do poser(d, x, y + j, s:rep(w)) end end,
  flush = function(d) pret(d); d.images = d.images + 1; d.image = {} for y = 1, d.h do local l = {} for x = 1, d.w do l[x] = d.g[y][x] end d.image[y] = l end end,
})

-- Réseau et Internet ----------------------------------------------------------
local function envoyer(d, dest, port, ...)
  local n = select("#", ...)
  Sim.messages = (Sim.messages or 0) + 1
  if n > 7 then Sim.refuses = (Sim.refuses or 0) + 1 return end
  for i = 1, n do local t = type((select(i, ...))); verif(t == "string" or t == "number" or t == "boolean" or t == "nil", "type interdit dans un message : " .. t) end
  for _, o in ipairs(Sim.ordis) do
    local c = o.carte and brut[o.carte]
    if o.actif and c and c.ports[port] and (not dest or c.id == dest) and not o.coupe and not d.ordi.coupe then
      if not (Sim.pertes and Sim.hasard() < Sim.pertes) then o:signal("NetworkMessage", o.carte, d.id, port, ...) end
    end
  end
end
classe("NetworkCard", { "Object" }, { id = "r" }, {
  open = function(d, p) entier(p, "port"); d.ports[p] = true end, close = function(d, p) d.ports[p] = nil end,
  send = function(d, a, p, ...) texte(a, "destinataire"); entier(p, "port"); envoyer(d, a, p, ...) end,
  broadcast = function(d, p, ...) entier(p, "port"); envoyer(d, nil, p, ...) end })
classe("Future", { "Object" }, {}, {
  poll = function(d) d.fini = Sim.t >= d.quand return d.fini end, canGet = function(d) return d.fini == true end, get = function(d) verif(d.fini, "pas prêt"); return d.code, d.donnees end,
  await = function(d) while Sim.t < d.quand do coroutine.yield("pull", d.quand - Sim.t) end return d.code, d.donnees end })
classe("FINInternetCard", { "Object" }, {}, {
  request = function(d, url, m, corps) texte(url, "url"); texte(m, "méthode"); verif(type(corps) == "string", "corps")
    local r = Sim.web and Sim.web(url)
    return Sim.objet("Future", { quand = Sim.t + 0.05, code = r and 200 or 404, donnees = r or "" }) end })

function Sim.hasard() Sim.graine = ((Sim.graine or 7) * 1103515245 + 12345) % 2147483648; return Sim.graine / 2147483648 end

-- Disque ----------------------------------------------------------------------
local function parent(p) return p:match("^(.*)/[^/]*$") end
local function fs_neuf(o)
  local fs, monte = {}, nil
  local function n(p) verif(type(p) == "string", "chemin attendu", 3); p = ("/" .. p):gsub("/+", "/"):gsub("(.)/$", "%1"); return p end
  local function d() return monte and monte.f or {} end
  local function ecriture()
    if o.panne then
      o.panne = o.panne - 1
      if o.panne <= 0 then o.mort = true; error("coupure de courant") end
    end
  end
  function fs.initFileSystem(p) o.dev = p return true end
  function fs.children(p)
    p = n(p)
    local r, vus = {}, {}
    if p == o.dev then r = { "serial" } for id in pairs(o.disques) do r[#r + 1] = id end return r end
    verif(p == "/" or d()[p] == true, "dossier absent : " .. p)
    for q in pairs(d()) do
      if q ~= "/" and (parent(q) == "" and "/" or parent(q)) == p then r[#r + 1] = q:match("[^/]*$") end
    end
    table.sort(r, function(a, b) return a:reverse() < b:reverse() end)
    return r
  end
  function fs.mount(a, b) local id = a:match("^/dev/(.+)$"); verif(o.disques[id], "périphérique absent"); verif(b == "/", "simulateur : / seulement"); monte = o.disques[id]; return true end
  function fs.unmount() monte = nil return true end
  function fs.exists(p) p = n(p) return p == "/" or d()[p] ~= nil end
  function fs.isDir(p) p = n(p) return p == "/" or d()[p] == true end
  function fs.isFile(p) return type(d()[n(p)]) == "string" end
  function fs.createDir(p, rec)
    p = n(p); ecriture(); verif(monte, "rien de monté")
    if d()[p] then return false end
    local q = parent(p)
    if q ~= "" and d()[q] ~= true then verif(rec, "parent absent"); fs.createDir(q, true) end
    d()[p] = true
    return true
  end
  function fs.remove(p, rec)
    p = n(p); ecriture()
    if d()[p] == nil then return false end
    if d()[p] == true then
      for q in pairs(d()) do if q:sub(1, #p + 1) == p .. "/" then verif(rec, "dossier non vide"); d()[q] = nil end end
    end
    d()[p] = nil
    return true
  end
  -- Comme le mod : déplacement jamais terminé, il échoue toujours (FileSystemRoot.cpp).
  function fs.move() return false end
  -- Relevé en jeu : renvoie true même quand la cible existe et que rien ne bouge.
  function fs.rename(a, nom)
    a = n(a); verif(type(nom) == "string", "nom attendu"); ecriture()
    local b = n(parent(a) .. "/" .. nom)
    if nom == "" or nom:find("/", 1, true) or d()[a] == nil or d()[b] ~= nil then return true end
    local m = {}
    for q, v in pairs(d()) do if q == a or q:sub(1, #a + 1) == a .. "/" then m[q] = v end end
    for q, v in pairs(m) do d()[q] = nil; d()[b .. q:sub(#a + 1)] = v end
    return true
  end
  function fs.open(p, mode)
    p = n(p)
    local s = d()[p]
    verif(mode == "r" or mode == "w" or mode == "a", "mode : " .. tostring(mode))
    verif(s ~= true, "est un dossier : " .. p)
    if mode == "r" then verif(s, "fichier absent : " .. p)
    else ecriture(); verif(monte, "rien de monté"); verif(parent(p) == "" or d()[parent(p)] == true, "dossier absent : " .. p); if mode == "w" or not s then d()[p] = "" end end
    local pos, ouvert = 1, true
    local f = {}
    function f:read(k) verif(self == f and ouvert, "fichier fermé"); entier(k, "taille"); local t = d()[p]; if pos > #t then return nil end local r = t:sub(pos, pos + k - 1); pos = pos + #r; return r end
    function f:write(t) verif(self == f and ouvert and mode ~= "r", "écriture impossible"); ecriture(); d()[p] = d()[p] .. t end
    function f:close() ouvert = false end
    return f
  end
  return fs
end

-- Ordinateur ------------------------------------------------------------------
local Ordi = {}
Ordi.__index = Ordi
-- o : { gpu = "T1"|"T2"|nil, W, H, disque = table de fichiers, eeprom, reseau, internet, acteurs }
function Sim.ordi(o)
  o = setmetatable(o or {}, Ordi)
  o.disques = o.disques or { ["D1-" .. #Sim.ordis] = { f = o.disque or {} } }
  if o.reseau then o.carte = Sim.objet("NetworkCard", { id = "CARTE-" .. #Sim.ordis, ports = {}, ordi = o }) end
  o:monter()
  o.acteurs = o.acteurs or {}
  o.memoire = o.memoire or { 300000, 1000000 }
  o.demarrages = 0
  Sim.ordis[#Sim.ordis + 1] = o
  return o
end
-- Installe les cartes ; à rappeler, ordinateur éteint, après un changement de o.gpu.
function Ordi:monter()
  local o = self
  o.pci = {}
  if o.gpu then o.g = Sim.objet(o.gpu == "T1" and "GPUT1" or "FINComputerGPUT2", { W = o.W or 1440, H = o.H or 900, w = 120, h = 30, images = 0, tampon = {}, av = { 1, 1, 1 }, ar = { 0, 0, 0 } }); o.pci[#o.pci + 1] = o.g end
  if o.gpu == "T1" then grille(brut[o.g]) end
  if o.ecran ~= false then o.pci[#o.pci + 1] = Sim.objet("FINComputerScreen") end
  if o.carte then o.pci[#o.pci + 1] = o.carte end
  if o.internet then o.pci[#o.pci + 1] = Sim.objet("FINInternetCard") end
end
function Ordi:signal(...)
  if #self.file < 1000 then self.file[#self.file + 1] = table.pack(...) else self.perdus = (self.perdus or 0) + 1 end
end

local RESET = {}
-- Une boucle sans fin fige l'ordinateur en jeu. Ici, on l'arrête au bout de Sim.limite secondes réelles.
Sim.limite = 3
local function surveiller(o, co)
  debug.sethook(co, function()
    if os.clock() - (Sim.debut or os.clock()) > Sim.limite then o.fige = true error("ordinateur figé par une boucle sans fin", 0) end
  end, "", 100000)
  return co
end
function Ordi:env()
  local o = self
  local E = {}
  for _, k in ipairs({ "assert", "error", "getmetatable", "ipairs", "next", "pairs", "pcall", "rawequal", "rawget", "rawlen", "rawset", "select", "setmetatable", "tonumber", "tostring", "type", "xpcall" }) do E[k] = _G[k] end
  for _, k in ipairs({ "math", "string", "table", "utf8" }) do E[k] = setmetatable({}, { __index = _G[k] }) end
  E.table = {} for k, v in pairs(table) do E.table[k] = v end
  E._G = E
  E._VERSION = _VERSION
  E.debug = { traceback = debug.traceback, getinfo = debug.getinfo, log = function() end }
  E.coroutine = { create = function(f) return surveiller(o, coroutine.create(f)) end, resume = coroutine.resume, yield = coroutine.yield, status = coroutine.status, running = coroutine.running, isyieldable = coroutine.isyieldable }
  E.load = function(c, n, m, e) return load(c, n, m, e or E) end
  E.print = function(...) o.sortie = table.concat({ ... }, " ") end
  E.filesystem = fs_neuf(o)
  local journal = {}
  o.journal = journal
  E.computer = {
    millis = function() return math.floor(Sim.t * 1000) end,
    magicTime = function() return (Sim.epoque or 1798300800) + math.floor(Sim.t), "", "" end,
    getMemory = function() return o.memoire[1], o.memoire[2] end,
    log = function(v, m) entier(v, "verbosité"); verif(v >= 0 and v <= 4, "verbosité"); journal[#journal + 1] = m end,
    beep = function() end, reset = function() o.reset = true end, stop = function() o.actif = false error(RESET) end,
    getPCIDevices = function(c) verif(getmetatable(c) == ClasseMT, "classe attendue"); local r = {} for _, p in ipairs(o.pci) do if brut[p].classe.est[c.nom] then r[#r + 1] = p end end return r end,
    getEEPROM = function() return o.eeprom end, setEEPROM = function(s) o.eeprom = s end,
  }
  E.classes = setmetatable({}, { __index = function(_, k) return Classes[k] end })
  E.component = {
    findComponent = function(c)
      verif(getmetatable(c) == ClasseMT, "classe attendue")
      local r = {}
      for _, a in ipairs(o.acteurs) do local d = brut[a]; if not d.detruit and d.classe.est[c.nom] then r[#r + 1] = d.id end end
      return r
    end,
    proxy = function(id) for _, a in ipairs(o.acteurs) do if brut[a].id == id and not brut[a].detruit then return a end end end,
  }
  local permis = { event = true, charger = true, require = true, systeme = true }
  setmetatable(E, { __index = function(_, k) error("variable globale inconnue : " .. tostring(k), 2) end,
    __newindex = function(t, k, v) if not permis[k] then error("variable globale créée : " .. tostring(k), 2) end rawset(t, k, v) end })
  local ecoute = {}
  E.event = {
    listen = function(x) verif(brut[x], "objet attendu"); ecoute[brut[x]] = true end, ignoreAll = function() ecoute = {} end, clear = function() o.file = {} end,
    pull = function(t)
      verif(coroutine.running() == o.co, "event.pull hors du programme principal")
      verif(type(t) == "number" and t >= 0, "délai invalide")
      while true do
        while o.reset do coroutine.yield("pull", 0) end
        while o.file[1] do
          local s = table.remove(o.file, 1)
          if ecoute[brut[s[2]]] then return table.unpack(s, 1, s.n) end
        end
        if t <= 0 then o.tours = (o.tours or 0) + 1 coroutine.yield("pull", 0.001) return nil end
        local debut = Sim.t
        coroutine.yield("pull", t)
        t = t - (Sim.t - debut)
        if t <= 0.0005 and not o.file[1] then return nil end
      end
    end,
  }
  return E
end

function Ordi:allumer()
  self.file, self.reset, self.mort, self.actif, self.erreur, self.fige = {}, false, false, true, nil, false
  self.demarrages = self.demarrages + 1
  self.G = self:env()
  local f = assert(load(self.eeprom, "=eeprom", "t", self.G))
  self.co = surveiller(self, coroutine.create(f))
  self.reveil = Sim.t
end
function Ordi:eteindre() self.actif = false end

-- Fait avancer le temps de s secondes.
function Sim.avancer(s)
  local fin = Sim.t + s
  while true do
    local prochain
    for _, o in ipairs(Sim.ordis) do
      if o.actif then
        local r = o.file[1] and Sim.t or o.reveil
        if not prochain or r < prochain then prochain = r end
      end
    end
    if not prochain or prochain > fin then break end
    if prochain > Sim.t then Sim.t = prochain end
    for _, o in ipairs(Sim.ordis) do
      if o.actif and (o.reveil <= Sim.t or o.file[1]) then
        Sim.debut = os.clock()
        local ok, q, d = coroutine.resume(o.co)
        if o.fige then o.actif = false; o.erreur = "ordinateur figé par une boucle sans fin"
        elseif o.mort then o.actif = false
        elseif o.reset then o:allumer()
        elseif not ok then
          if q ~= RESET then o.erreur = type(q) == "string" and q or tostring(q); o.actif = false end
        elseif coroutine.status(o.co) == "dead" then o.actif = false
        else o.reveil = Sim.t + math.max(0.001, d) end
      end
    end
  end
  Sim.t = fin
end

-- Entrées du joueur -----------------------------------------------------------
local CODES = { effacer = 8, tab = 9, entree = 13, pagehaut = 33, pagebas = 34, fin = 35, debut = 36, gauche = 37, haut = 38, droite = 39, bas = 40, suppr = 46, f5 = 116 }
function Ordi:touche(nom, mod)
  self:signal("OnKeyDown", self.g, 0, CODES[nom] or nom:upper():byte(), mod or 0)
  Sim.avancer(0.15)
end
function Ordi:taper(s)
  for _, c in utf8.codes(s) do self:signal("OnKeyChar", self.g, utf8.char(c), 0) end
  Sim.avancer(0.2)
end
function Ordi:souris(nom, x, y)
  if self.gpu == "T1" then self:signal(nom, self.g, x, y, 1)
  else local e = self.G.systeme.ecran; self:signal(nom, self.g, { x = (x + 0.5) * e.cw, y = (y + 0.5) * e.ch }, 1) end
end
function Ordi:clic(x, y) self:souris("OnMouseDown", x, y); self:souris("OnMouseUp", x, y); Sim.avancer(0.2) end
function Ordi:glisser(a, b, c, d) self:souris("OnMouseDown", a, b); Sim.avancer(0.2); self:souris("OnMouseUp", c, d); Sim.avancer(0.2) end

-- Texte visible, ligne par ligne (les cellules viennent des positions réelles de dessin).
function Ordi:lignes()
  local d = brut[self.g]
  local r = {}
  if self.gpu ~= "T1" and not (rawget(self.G, "systeme") and self.G.systeme.ecran) then
    for i, o in ipairs(d.image or {}) do r[#r + 1] = o[1] == "texte" and o[3] or nil end
    return r
  end
  if self.gpu == "T1" then
    for y, l in ipairs(d.image or {}) do local t = {} for x, c in ipairs(l) do t[x] = c[1] end r[y] = table.concat(t) end
    return r
  end
  local e = rawget(self.G, "systeme") and self.G.systeme.ecran
  local cw, ch = e and e.cw or 10, e and e.ch or 24
  for _, o in ipairs(d.image or {}) do
    if o[1] == "rect" then
      local x1, y1 = o[2].x // cw // 1, (o[2].y + ch * 0.3) // ch // 1
      local w, h = (o[3].x + 0.5) // cw // 1, (o[3].y + ch * 0.3) // ch // 1
      for y = y1, y1 + h - 1 do local l = r[y + 1]; if l then for x = x1, x1 + w - 1 do l[x + 1] = nil end end end
    elseif o[1] == "texte" then
      local pas = px(o[4]) * 1200 / 1950
      local x, y = o[2].x / cw, (o[2].y + ch * 0.1) // ch // 1
      r[y + 1] = r[y + 1] or {}
      local i = 0
      for _, c in utf8.codes(o[3]) do local p = (x + 0.01) // 1 + (o[4] > e.taille and i or i); r[y + 1][p + 1] = utf8.char(c); i = i + 1 end
    end
  end
  local t = {}
  for y = 1, d.H // ch + 1 do local l, s = r[y] or {}, {} for x = 1, d.W // cw + 2 do s[x] = l[x] or " " end t[y] = table.concat(s) end
  return t
end
function Ordi:texte() return table.concat(self:lignes(), "\n") end
function Ordi:trouver(s, dernier)
  local X, Y
  for y, l in ipairs(self:lignes()) do
    local i = l:find(s, 1, true)
    if i then X, Y = utf8.len(l:sub(1, i - 1)), y - 1 if not dernier then break end end
  end
  return X, Y
end
function Ordi:cliquer(s, dernier)
  local x, y = self:trouver(s, dernier)
  if not x then error("introuvable à l'écran : " .. s .. "\n" .. self:texte(), 2) end
  self:clic(x + 1, y)
end

-- Dessin réel converti en SVG.
local function hex(c, lin)
  local function f(v) v = math.max(0, math.min(1, v)); if lin then v = v ^ (1 / 2.2) end return math.floor(v * 255 + 0.5) end
  return ("#%02x%02x%02x"):format(f(c.r or c[1]), f(c.g or c[2]), f(c.b or c[3]))
end
local function ech(s) return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub(" ", "&#160;")) end
function Ordi:svg()
  local d = brut[self.g]
  local r = {}
  local W, H = d.W, d.H
  local function t(x, y, s, p, c, av) r[#r + 1] = ('<text x="%.1f" y="%.1f" font-size="%d" fill="%s" textLength="%.1f" lengthAdjust="spacingAndGlyphs">%s</text>'):format(x, y, p, c, av * utf8.len(s), ech(s)) end
  if self.gpu == "T1" then
    W, H = d.w * 10, d.h * 20
    for y, l in ipairs(d.image) do
      for x, c in ipairs(l) do r[#r + 1] = ('<rect x="%d" y="%d" width="10.5" height="20.5" fill="%s"/>'):format((x - 1) * 10, (y - 1) * 20, hex(c[3], true)) end
      for x, c in ipairs(l) do if c[1] ~= " " then t((x - 1) * 10, (y - 1) * 20 + 15, c[1], 16, hex(c[2], true), 10) end end
    end
  else
    for _, o in ipairs(d.image) do
      if o[1] == "rect" then r[#r + 1] = ('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s"/>'):format(o[2].x, o[2].y, o[3].x, o[3].y, hex(o[4]))
      elseif o[1] == "lignes" then
        local p = {} for i, q in ipairs(o[2]) do p[i] = ("%.1f,%.1f"):format(q.x, q.y) end
        r[#r + 1] = ('<polyline points="%s" fill="none" stroke="%s" stroke-width="%.1f"/>'):format(table.concat(p, " "), hex(o[4]), o[3])
      else local p = px(o[4]); t(o[2].x, o[2].y + p * 1800 / 1950, o[3], p, hex(o[5]), math.floor(p * 1200 / 1950 + 0.5)) end
    end
  end
  return ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" xml:space="preserve" font-family="Fira Code, Cascadia Mono, Consolas, monospace"><rect width="100%%" height="100%%" fill="#000"/>'):format(W, H, W, H) .. table.concat(r, "\n") .. "</svg>"
end

-- Usine de test ---------------------------------------------------------------
local objets = {}
function Sim.item(nom, forme) if not objets[nom] then objets[nom] = Sim.objet("ItemType", { name = nom, form = forme or 1 }) end return objets[nom] end
function Sim.recette(nom, duree, entrees, sorties)
  local function l(t) local r = {} for i, e in ipairs(t) do r[i] = { type = Sim.item(e[1]), amount = e[2] } end return r end
  return Sim.objet("Recipe", { name = nom, duration = duree, entrees = l(entrees), sorties = l(sorties) })
end
function Sim.inventaire(taille, l)
  local p, n = {}, 0
  for i, e in ipairs(l) do p[i] = { Sim.item(e[1]), e[2] }; n = n + e[2] end
  return Sim.objet("Inventory", { size = taille, itemCount = n, piles = p })
end
function Sim.circuit(d) return Sim.objet("PowerCircuit", { production = d.production or 0, consumption = d.conso or 0, capacity = d.capacite or 0, isFuesed = d.fusible or false, batteryStore = d.batterie or 0, batteryCapacity = d.batterie_max or 0 }) end
function Sim.prise(c, courant) return { Sim.objet("PowerConnection", { circuit = c, info = Sim.objet("PowerInfo", { hasPower = courant ~= false }) }) } end
local serie = 0
local function id() serie = serie + 1 return ("%08X"):format(serie * 2654435761 % 4294967296) .. "-0000-4000-8000-000000000000" end
function Sim.machine(d)
  return Sim.objet("Manufacturer", { id = id(), nick = d.nom or "", type = d.type or "Constructeur", standby = d.veille or false, productivity = d.prod or 1, progress = 0.5,
    potential = d.cadence or 1, currentPotential = 1, minPotential = 0.01, maxPotential = 2.5, currentProductionBoost = 1, cycleTime = 4, powerConsumProducing = 4,
    recette = d.recette, recettes = d.recettes or { d.recette }, entree = Sim.inventaire(2, d.entree or {}), sortie = Sim.inventaire(1, d.sortie or {}), prises = Sim.prise(d.circuit, d.courant) })
end
function Sim.conteneur(nom, l) return Sim.objet("FGBuildableStorage", { id = id(), nick = nom, type = "Conteneur", standby = false, productivity = 0, potential = 1, cycleTime = 0, inventaires = { Sim.inventaire(24, l) } }) end
-- Bâtiment sans recette : cycle > 0 pour une foreuse, 0 pour une pompe ou une gare.
function Sim.batiment(nom, cycle, prod, c) return Sim.objet("Factory", { id = id(), nick = nom, type = nom, standby = false, productivity = prod, potential = 1, minPotential = 0.01, maxPotential = 1, cycleTime = cycle, prises = Sim.prise(c) }) end
function Sim.interrupteur(nom, allume, c) return Sim.objet("CircuitSwitch", { id = id(), nick = nom, isSwitchOn = allume, prises = Sim.prise(c) }) end

function Sim.usine()
  local vis = Sim.recette("Vis", 6, { { "Tige de fer", 1 } }, { { "Vis", 4 } })
  local tige = Sim.recette("Tige de fer", 4, { { "Lingot de fer", 1 } }, { { "Tige de fer", 1 } })
  local plaque = Sim.recette("Plaque de fer", 6, { { "Lingot de fer", 3 } }, { { "Plaque de fer", 2 } })
  local rotor = Sim.recette("Rotor", 15, { { "Tige de fer", 5 }, { "Vis", 25 } }, { { "Rotor", 1 } })
  local r = { vis, tige, plaque }
  local c = Sim.circuit({ production = 412, conso = 412, capacite = 600, batterie = 60, batterie_max = 100 })
  local u = { circuit = c, recettes = { vis = vis, tige = tige, plaque = plaque, rotor = rotor } }
  local function m(nom, rec, d) d = d or {}; d.nom, d.recette, d.circuit = nom, rec, c; d.recettes = d.recettes or r; d.entree = d.entree or { { "Lingot de fer", 90 } }; return Sim.machine(d) end
  u.vis2 = m("Vis 2", vis, { prod = 0, entree = {} })
  u.vis1 = m("Vis 1", vis, { prod = 0.98 })
  u.plein = m("Plaques 2", plaque, { prod = 0.42, sortie = { { "Plaque de fer", 200 } } })
  u.inter = Sim.interrupteur("Ligne vis", true, c)
  u.acteurs = { u.vis1, u.vis2, m("Plaques 1", plaque, { prod = 1 }), u.plein, m("Tiges 1", tige, { prod = 0.94 }), m("Tiges 2", tige, { veille = true, prod = 0 }),
    m("Rotors 1", rotor, { prod = 0.91, type = "Assembleuse", recettes = { rotor } }),
    Sim.conteneur("Stock fer", { { "Plaque de fer", 200 }, { "Plaque de fer", 180 }, { "Vis", 500 }, { "Vis", 140 }, { "Rotor", 42 } }), u.inter }
  return u
end

return Sim
