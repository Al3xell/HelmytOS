-- Usine fictive qui évolue, et fonctions appelées par la page (app.js).
-- L'OS n'en sait rien : il ne voit que l'API du mod, imitée par tests/sim.lua.
local P = { ordis = {} }
local brut = Sim.brut
local function b(o) return brut[o] end

-- JSON minimal : tables, textes, nombres, booléens.
local function json(v)
  local t = type(v)
  if t == "string" then return '"' .. v:gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end) .. '"' end
  if t == "number" then return math.type(v) == "integer" and tostring(v) or ("%.2f"):format(v) end
  if t ~= "table" then return tostring(v) end
  local r = {}
  if #v > 0 or next(v) == nil then for i, x in ipairs(v) do r[i] = json(x) end return "[" .. table.concat(r, ",") .. "]" end
  for k, x in pairs(v) do r[#r + 1] = json(tostring(k)) .. ":" .. json(x) end
  return "{" .. table.concat(r, ",") .. "}"
end

-- Usine -----------------------------------------------------------------------
local MAX = 1200
local function recettes()
  local R = Sim.recette
  return {
    vis = R("Vis", 6, { { "Tige de fer", 1 } }, { { "Vis", 4 } }),
    tige = R("Tige de fer", 4, { { "Lingot de fer", 1 } }, { { "Tige de fer", 1 } }),
    plaque = R("Plaque de fer", 6, { { "Lingot de fer", 3 } }, { { "Plaque de fer", 2 } }),
    rotor = R("Rotor", 15, { { "Tige de fer", 5 }, { "Vis", 25 } }, { { "Rotor", 1 } }),
    plastique = R("Plastique", 6, { { "Pétrole brut", 3 } }, { { "Plastique", 2 } }),
    caoutchouc = R("Caoutchouc", 6, { { "Pétrole brut", 3 } }, { { "Caoutchouc", 2 } }),
  }
end
-- { nom, recette, cadence, puissance en MW, sur la ligne de l'interrupteur }
local PLANS = {
  { matiere = "Lingot de fer", source = "Foreuse de fer", choix = { "vis", "tige", "plaque" }, stock = { Vis = 640, ["Plaque de fer"] = 380, ["Tige de fer"] = 120, Rotor = 42 },
    sorties = { ["Plaque de fer"] = 35, Rotor = 2 }, ligne = "Ligne vis", conteneur = "Stock fer",
    { "Tiges 1", "tige", 1, 4 }, { "Tiges 2", "tige", 1.25, 4 }, { "Vis 1", "vis", 1, 4, true }, { "Vis 2", "vis", 1, 4, true }, { "Plaques 1", "plaque", 1, 4 }, { "Plaques 2", "plaque", 1, 4, bloquee = true }, { "Rotors 1", "rotor", 0.6, 15 } },
  { matiere = "Lingot de fer", source = "Foreuse nord", choix = { "vis", "tige", "plaque" }, stock = { ["Plaque de fer"] = 900, ["Tige de fer"] = 300 },
    sorties = { ["Plaque de fer"] = 70, ["Tige de fer"] = 25 }, ligne = "Ligne plaques", conteneur = "Stock nord",
    { "Plaques A", "plaque", 1, 4, true }, { "Plaques B", "plaque", 1, 4, true }, { "Plaques C", "plaque", 1.5, 4, true }, { "Tiges A", "tige", 1, 4 }, { "Tiges B", "tige", 1, 4 } },
  { matiere = "Pétrole brut", source = "Extracteur", choix = { "plastique", "caoutchouc" }, stock = { Plastique = 510, Caoutchouc = 220 },
    sorties = { Plastique = 38, Caoutchouc = 18 }, ligne = "Ligne raffinage", conteneur = "Stock pétrole",
    { "Raffinerie 1", "plastique", 1, 30, true }, { "Raffinerie 2", "plastique", 1, 30, true }, { "Raffinerie 3", "caoutchouc", 1, 30 } },
}

local function piles(inv, t)
  local l, n = {}, 0
  local d = b(inv)
  for nom, q in pairs(t) do
    q = q // 1
    while q > 0 and #l < d.size do local x = math.min(q, 200); l[#l + 1] = { Sim.item(nom), x }; q = q - x; n = n + x end
  end
  d.piles, d.itemCount = l, n
end

local function batir(plan)
  local R = recettes()
  local u = { plan = plan, machines = {}, stock = {}, arrivee = true, acteurs = {} }
  for k, v in pairs(plan.stock) do u.stock[k] = v end
  u.stock[plan.matiere] = 200
  u.circuit = Sim.circuit({ capacite = plan[1][4] > 20 and 150 or 60 })
  local choix = {}
  for i, k in ipairs(plan.choix) do choix[i] = R[k] end
  for i, x in ipairs(plan) do
    local o = Sim.machine({ nom = x[1], recette = R[x[2]], recettes = x[2] == "rotor" and { R.rotor } or choix, cadence = x[3], circuit = u.circuit, prod = 0.9, type = x[4] > 20 and "Raffinerie" or x[4] > 4 and "Assembleuse" or "Constructeur" })
    u.machines[i] = { o = o, nom = x[1], mw = x[4], ligne = x[5], bloquee = x.bloquee, coupee = false, ent = {}, sor = 0, p = 0 }
    b(b(o).entree).size = 4
    u.acteurs[i] = o
  end
  u.source = Sim.batiment(plan.source, 1, 1, u.circuit)
  u.conteneur = Sim.conteneur(plan.conteneur, {})
  u.inter = Sim.interrupteur(plan.ligne, true, u.circuit)
  for _, o in ipairs({ u.source, u.conteneur, u.inter }) do u.acteurs[#u.acteurs + 1] = o end
  return u
end

local function vivre(u, dt)
  local c, plan, st = b(u.circuit), u.plan, u.stock
  local lisse = 1 - math.exp(-dt / 8)
  local courant = not c.isFuesed
  local src = b(u.source)
  local extrait = courant and u.arrivee and not src.standby
  if extrait then st[plan.matiere] = math.min(MAX, st[plan.matiere] + 150 / 60 * dt) end
  src.productivity = src.productivity + ((extrait and 1 or 0) - src.productivity) * lisse
  b(b(src.prises[1]).info).hasPower = courant
  local conso = courant and 5 or 0
  for _, m in ipairs(u.machines) do
    local d = b(m.o)
    if not d.detruit then
      local r = b(d.recette)
      if m.r ~= d.recette then m.r, m.ent, m.sor, m.p = d.recette, {}, 0, 0 end
      local alim = courant and (not m.ligne or b(u.inter).isSwitchOn)
      b(b(d.prises[1]).info).hasPower = alim
      local pret = true
      for _, e in ipairs(r.entrees) do
        local nom = b(e.type).name
        local a = m.ent[nom] or 0
        if not m.coupee then
          local q = math.max(0, math.min(e.amount * 3 - a, st[nom] or 0))
          a = a + q
          st[nom] = (st[nom] or 0) - q
        end
        m.ent[nom] = a
        if a < e.amount then pret = false end
      end
      local s = r.sorties[1]
      local obj = b(s.type).name
      if not m.bloquee and (st[obj] or 0) < MAX then st[obj] = (st[obj] or 0) + m.sor; m.sor = 0 end
      if m.sor >= s.amount * 3 then pret = false end
      local marche = alim and pret and not d.standby
      if marche then
        m.p = m.p + dt * d.potential / r.duration
        while m.p >= 1 do
          m.p = m.p - 1
          m.sor = m.sor + s.amount
          for _, e in ipairs(r.entrees) do local n = b(e.type).name; m.ent[n] = math.max(0, m.ent[n] - e.amount) end
        end
        conso = conso + m.mw * d.potential ^ 1.32
      end
      d.progress = m.p
      d.productivity = d.productivity + ((marche and 1 or 0) - d.productivity) * lisse
      if d.standby then d.productivity = 0 end
      piles(d.entree, m.ent)
      piles(d.sortie, { [obj] = m.sor })
    end
  end
  for nom, parmin in pairs(plan.sorties) do st[nom] = math.max(0, (st[nom] or 0) - parmin / 60 * dt) end
  local vu = {}
  for k, v in pairs(st) do if k ~= plan.matiere then vu[k] = v end end
  piles(b(u.conteneur).inventaires[1], vu)
  if conso > c.capacity then c.isFuesed = true; conso = 0 end
  c.consumption, c.production = conso, conso
end

-- Ordinateurs -----------------------------------------------------------------
local NOMS = { { "Accueil", "base" }, { "Fonderie", "nord" }, { "Pétrole", "sud" } }
local function disque(i, sauve, decalage)
  local f = { ["/"] = true }
  local function mettre(p, s)
    local d = p:match("^(.*)/[^/]*$")
    while d ~= "" do f[d] = true; d = d:match("^(.*)/[^/]*$") end
    f[p] = s
  end
  for p, s in pairs(DISQUE) do mettre(p, s) end
  mettre("/etc/helmytos.conf", ('{ nom = "%s", zone = "%s", decalage = %s, adresse_maj = "https://depot.exemple" }'):format(NOMS[i][1], NOMS[i][2], decalage))
  -- Accueil et Fonderie sont déjà associés ; Pétrole reste à associer.
  if i == 1 then mettre("/etc/noeuds.conf", '{ ["CARTE-1"] = { nom = "Fonderie", zone = "nord" } }') end
  if i == 2 then mettre("/etc/noeuds.conf", '{ ["CARTE-0"] = { nom = "Accueil", zone = "base" } }') end
  if i == 1 then mettre("/home/bonjour.lua", 'for i = 1, 3 do\n  print("Vis en stock : " .. systeme.usine.vue().stock("Vis"))\n  sleep(1)\nend\n') end
  if i == 1 then mettre("/home/widgets/rotors.lua", EXEMPLE) end
  for p, s in (sauve or ""):gmatch("([^\1\2]+)\1([^\2]*)\2") do if p:match("^/etc/") or p:match("^/home/") then mettre(p, s) end end
  return f
end

function P.demarrer(sauves, decalage, epoque)
  Sim.epoque = epoque // 1
  for i = 1, 3 do
    local u = batir(PLANS[i])
    for _ = 1, 40 do vivre(u, 1) end
    local o = Sim.ordi({ gpu = i == 2 and "T1" or "T2", W = 960, H = 600, eeprom = EEPROM, acteurs = u.acteurs, disque = disque(i, sauves[i], decalage), reseau = true, internet = true })
    o.u, o.vue = u, -1
    P.ordis[i] = o
    o:allumer()
  end
end

local ouvrir
function P.avancer(dt)
  for _, o in ipairs(P.ordis) do
    vivre(o.u, dt)
    -- Mémoire estimée : un socle, plus une part par processus. Le curseur de la page la remplace.
    local n = 0
    local s = o.actif and rawget(o.G, "systeme")
    if s then for _ in pairs(s.noyau.liste) do n = n + 1 end end
    o.memoire[1] = ((o.mem or 0.22 + n * 0.02) * o.memoire[2]) // 1
  end
  ouvrir()
  Sim.avancer(dt)
end

local function hex(c, lin)
  local function f(v) v = math.max(0, math.min(1, v)); if lin then v = v ^ (1 / 2.2) end return (v * 255 + 0.5) // 1 end
  return ("#%02x%02x%02x"):format(f(c.r or c[1]), f(c.g or c[2]), f(c.b or c[3]))
end
-- Image de l'ordinateur i si elle a changé, sinon nil.
function P.image(i, force)
  local o = P.ordis[i]
  local d = b(o.g)
  if not d.image or (o.vue == d.images and not force) then return nil end
  o.vue = d.images
  local r = {}
  if o.gpu == "T1" then
    for y, l in ipairs(d.image) do
      local x = 1
      while x <= #l do
        local c, t, z = l[x], {}, x
        while l[z] and l[z][2] == c[2] and l[z][3] == c[3] do t[#t + 1] = l[z][1]; z = z + 1 end
        r[#r + 1] = { x - 1, y - 1, table.concat(t), hex(c[2], true), hex(c[3], true) }
        x = z
      end
    end
    return json({ t1 = true, w = d.w, h = d.h, o = r })
  end
  for k, q in ipairs(d.image) do
    if q[1] == "rect" then r[k] = { 0, q[2].x, q[2].y, q[3].x, q[3].y, hex(q[4]) }
    elseif q[1] == "lignes" then
      local p = {}
      for _, v in ipairs(q[2]) do p[#p + 1] = v.x; p[#p + 1] = v.y end
      r[k] = { 1, q[3], hex(q[4]), p }
    else
      local px = (q[4] * 96 / 72 + 0.5) // 1
      r[k] = { 2, q[2].x, q[2].y, q[3], px, hex(q[5]), (px * 1200 / 1950 + 0.5) // 1 }
    end
  end
  return json({ w = d.W, h = d.H, o = r })
end

function P.etat(i)
  local o = P.ordis[i]
  local u, c = o.u, b(o.u.circuit)
  local m = {}
  for k, x in ipairs(u.machines) do
    local d = b(x.o)
    m[k] = { nom = d.nick, detruit = d.detruit or false, veille = d.standby, prod = d.productivity, recette = b(d.recette).name, coupee = x.coupee or false, bloquee = x.bloquee or false }
  end
  local a = {}
  for k, x in ipairs(P.ordis) do a[k] = x.actif or false end
  local s = o.actif and rawget(o.G, "systeme")
  return json({ m = m, conso = c.consumption, cap = c.capacity, fusible = c.isFuesed, arrivee = u.arrivee, source = u.plan.source, inter = b(u.inter).isSwitchOn, ligne = u.plan.ligne,
    actif = o.actif or false, fige = o.fige or false, erreur = o.erreur or "", gpu = o.gpu, mem = o.memoire[1] / o.memoire[2], allumes = a, version = s and s.version or "" , perte = (Sim.pertes or 0) > 0 })
end

-- Actions de la page.
local A = {}
function A.taille(o, w, h) local d = b(o.g); d.W, d.H = w, h; o.W, o.H = w, h end
function A.gpu(o, g) o:eteindre(); o.gpu = g; o:monter(); o.vue = -1; o:allumer() end
function A.eteindre(o) o:eteindre() end
function A.allumer(o) o.vue = -1; o:allumer() end
function A.memoire(o, v) o.mem = v > 0 and v or nil end
function A.capacite(o, v) b(o.u.circuit).capacity = v end
function A.fusible(o) b(o.u.circuit).isFuesed = true end
function A.arrivee(o) o.u.arrivee = not o.u.arrivee end
function A.entree(o, k) local m = o.u.machines[k]; m.coupee = not m.coupee; if m.coupee then m.ent = {} end end
function A.sortie(o, k) local m = o.u.machines[k]; m.bloquee = not m.bloquee end
function A.demolir(o, k) b(o.u.machines[k].o).detruit = true end
function A.neuve(o) local u = batir(o.u.plan); for _ = 1, 40 do vivre(u, 1) end o.u, o.acteurs = u, u.acteurs end
function A.pertes(_, v) Sim.pertes = v > 0 and v or nil end
-- Fausse version 0.2.0 à l'adresse de mise à jour ; cassee = 1 : elle ne démarre pas.
function A.publier(_, cassee)
  local U = assert(load(DISQUE["/lib/util.lua"]))()
  local f, l = {}, {}
  for p, s in pairs(DISQUE) do
    if p ~= "/manifeste.txt" then
      if p == "/lib/systeme.lua" then s = s:gsub('version = "[^"]+"', 'version = "0.2.0"', 1) end
      if cassee == 1 and p == "/lib/noyau.lua" then s = "panne (" end
      f[p] = s
      l[#l + 1] = ("fichier %d %d %s"):format(#s, U.adler(s), p:sub(2))
    end
  end
  table.sort(l)
  f["/manifeste.txt"] = "version 0.2.0\n" .. table.concat(l, "\n") .. "\n"
  Sim.web = function(u) local p = u:match("^https://depot%.exemple/disque(/.*)$"); return p and f[p] end
end
function P.agir(i, nom, x, y) return A[nom](P.ordis[i], x, y) end

-- Entrées, avec les mêmes signaux que le mod.
function P.touche(i, code, mod) local o = P.ordis[i]; if o.actif then o:signal("OnKeyDown", o.g, 0, code, mod) end end
function P.texte(i, c, mod) local o = P.ordis[i]; if o.actif then o:signal("OnKeyChar", o.g, c, mod) end end
function P.souris(i, nom, x, y, d)
  local o = P.ordis[i]
  if not o.actif then return end
  if o.gpu == "T1" then if nom ~= "OnMouseWheel" then o:signal(nom, o.g, x // 10, y // 20, 1) end
  elseif nom == "OnMouseWheel" then o:signal(nom, o.g, { x = x, y = y }, d, 0)
  else o:signal(nom, o.g, { x = x, y = y }, 1) end
end

-- Ouvre une application comme le ferait le menu ; attend la fin du démarrage si besoin.
function P.ouvrir(i, nom, chemin, commande)
  P.attente = { P.ordis[i], nom, chemin ~= "" and { chemin = chemin } or commande ~= "" and { commande = commande } or nil }
end
function ouvrir()
  local a = P.attente
  local s = a and a[1].actif and rawget(a[1].G, "systeme")
  if s and s.bureau.accueil and s.bureau.accueil.app then P.attente = nil; s.bureau.ouvrir(a[2], a[3]) end
end

-- Fichiers du joueur, gardés par le navigateur.
function P.fichiers(i)
  local r = {}
  for p, s in pairs(P.ordis[i].disques[next(P.ordis[i].disques)].f) do
    if type(s) == "string" and (p:match("^/etc/") or p:match("^/home/")) and not s:find("[\1\2]") then r[#r + 1] = p .. "\1" .. s .. "\2" end
  end
  table.sort(r)
  return table.concat(r)
end

return P
