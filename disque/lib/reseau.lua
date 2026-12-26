-- Réseau d'ordinateurs : découverte, association, relevés partagés.
-- Un message du mod porte 7 valeurs simples au plus : les relevés partent en morceaux de texte.
local N = require("noyau")
local D = require("donnees")
local F = require("fichiers")
local J = require("journal")
local L = require("langue")
local M = { port = 4700, vus = {}, amis = {}, donnees = {}, demandes = {}, carte = nil, plan = { objets = {}, fusionner = function() end } }
local CHEMIN = "/etc/noeuds.conf"
local MARQUE, TAILLE, MUET, PERIODE = "FOS1", 900, 20000, 4
local MAX_MORCEAUX = 400
local numero = 0
local recus = {}

local function envoyer(a, ...)
  if M.carte then
    local ok, e = pcall(M.carte.send, M.carte, a, M.port, MARQUE, ...)
    if not ok then J.noter("erreur", "envoi réseau : " .. tostring(e)) end
  end
end

function M.saluer()
  if M.carte then pcall(M.carte.broadcast, M.carte, M.port, MARQUE, "bonjour", M.nom, M.zone) end
end

local function enregistrer() return F.ecrire_table(CHEMIN, M.amis) end

-- L'association demande l'accord des deux côtés : ici on demande, l'autre joueur accepte.
function M.associer(id)
  if M.demandes[id] then return M.accepter(id) end
  M.vus[id] = M.vus[id] or {}
  M.vus[id].demande = true
  envoyer(id, "associer", M.nom, M.zone)
  N.emettre("reseau")
end
function M.accepter(id)
  local d = M.demandes[id]
  if not d then return end
  M.demandes[id] = nil
  M.amis[id] = { nom = d.nom, zone = d.zone }
  enregistrer()
  envoyer(id, "accepter", M.nom, M.zone)
  J.noter("réseau", "associé à " .. d.nom)
  N.emettre("reseau")
end
function M.refuser(id) M.demandes[id] = nil; envoyer(id, "refuser"); N.emettre("reseau") end
function M.oublier(id)
  M.amis[id] = nil
  M.donnees[id] = nil
  enregistrer()
  envoyer(id, "oublier")
  N.emettre("reseau")
end

-- Ne garde que ce qui sert à la vue globale.
local function resume()
  local r = M.local_()
  local m = {}
  for _, x in ipairs(r.machines) do
    m[#m + 1] = { id = x.id, nom = x.nom, groupe = x.groupe, etat = x.etat, prod = x.prod, objet = x.objet, parmin = x.parmin, prevu = x.prevu, cause = x.cause, manque = x.manque, recette = x.recette, cadence = x.cadence, boost = x.boost }
  end
  local a = {}
  for _, x in ipairs(M.alertes_locales()) do a[#a + 1] = { cle = x.cle, texte = x.texte, heure = x.heure } end
  return { v = 1, machines = m, recettes = r.recettes, plan = M.plan.objets, circuits = r.circuits, conteneurs = r.conteneurs, interrupteurs = r.interrupteurs, alertes = a }
end

function M.publier()
  if not M.carte or not next(M.amis) then return end
  local s = D.texte(resume(), true)
  numero = numero + 1
  local n = math.max(1, math.ceil(#s / TAILLE))
  for id in pairs(M.amis) do
    for i = 1, n do
      envoyer(id, "releve", numero, i, n, s:sub((i - 1) * TAILLE + 1, i * TAILLE))
      if i % 20 == 0 then N.dormir(0) end
    end
  end
end

local function liste_sure(l, texte)
  local r = {}
  for _, e in ipairs(type(l) == "table" and l or {}) do
    if type(e) == "table" and type(e[texte]) == "string" then r[#r + 1] = e end
  end
  return r
end
-- Un autre ordinateur peut avoir une autre version : on ne garde que des champs du bon type.
local TYPES = { nom = "string", groupe = "string", etat = "string", prod = "number", objet = "string", parmin = "number", prevu = "number", cause = "string", manque = "string", recette = "string", cadence = "number", boost = "number", production = "number", conso = "number", capacite = "number", batterie = "number", batterie_max = "number", heure = "string", texte = "string", cle = "string", id = "string" }
local function nettoyer(l)
  for _, e in ipairs(l) do
    for k, t in pairs(TYPES) do if e[k] ~= nil and type(e[k]) ~= t then e[k] = nil end end
  end
  return l
end

local function recettes_sures(t)
  local r = {}
  local function liste(l)
    local s = {}
    for _, e in ipairs(liste_sure(l, "nom")) do if type(e.n) == "number" then s[#s + 1] = { nom = e.nom, n = e.n } end end
    return s
  end
  for n, x in pairs(type(t) == "table" and t or {}) do
    if type(n) == "string" and type(x) == "table" and type(x.duree) == "number" then
      r[n] = { nom = n, duree = x.duree, entrees = liste(x.entrees), sorties = liste(x.sorties) }
    end
  end
  return r
end

local function recevoir_releve(id, num, i, n, s)
  if math.type(num) ~= "integer" or math.type(i) ~= "integer" or math.type(n) ~= "integer" or type(s) ~= "string" then return end
  if n < 1 or n > MAX_MORCEAUX or i < 1 or i > n then return end
  local p = recus[id]
  if not p or p.num ~= num or p.n ~= n then p = { num = num, n = n, k = 0, t = {} }; recus[id] = p end
  if not p.t[i] then p.t[i] = s; p.k = p.k + 1 end
  if p.k < n then return end
  recus[id] = nil
  local d, e = D.lire(table.concat(p.t))
  if type(d) ~= "table" then J.noter("alerte", "relevé illisible de " .. M.amis[id].nom .. " : " .. tostring(e)); return end
  local r = {
    id = id, t = N.ms(), heure = M.heure(),
    machines = nettoyer(liste_sure(d.machines, "nom")), circuits = nettoyer(liste_sure(d.circuits, "id")),
    recettes = recettes_sures(d.recettes), conteneurs = liste_sure(d.conteneurs, "id"), interrupteurs = nettoyer(liste_sure(d.interrupteurs, "id")), alertes = nettoyer(liste_sure(d.alertes, "texte")),
  }
  for _, c in ipairs(r.conteneurs) do
    local o = {}
    for k, v in pairs(type(c.objets) == "table" and c.objets or {}) do
      if type(k) == "string" and type(v) == "number" then o[k] = v end
    end
    c.objets = o
  end
  M.donnees[id] = r
  M.plan.fusionner(d.plan)
  N.emettre("reseau")
end

local function court(s, defaut) return type(s) == "string" and s ~= "" and require("util").sub(s, 1, 24) or defaut end

function M.recevoir(id, port, marque, genre, a, b, c, d)
  if port ~= M.port or marque ~= MARQUE or type(id) ~= "string" or (M.carte and id == M.carte.id) then return end
  local ami = M.amis[id]
  if genre == "bonjour" then
    local v = M.vus[id] or {}
    local neuf = not v.t
    M.vus[id] = v
    v.nom, v.zone, v.t = court(a, "?"), court(b, ""), N.ms()
    if ami and (ami.nom ~= v.nom or ami.zone ~= v.zone) then ami.nom, ami.zone = v.nom, v.zone; enregistrer(); neuf = true end
    if neuf then N.emettre("reseau") end
  elseif genre == "associer" then
    if ami then envoyer(id, "accepter", M.nom, M.zone) return end
    local nouvelle = not M.demandes[id]
    M.demandes[id] = { nom = court(a, "?"), zone = court(b, "") }
    if M.vus[id] and M.vus[id].demande then M.accepter(id) return end
    if nouvelle then N.emettre("avis", L("%s demande à s'associer", M.demandes[id].nom)); N.emettre("reseau") end
  elseif genre == "accepter" then
    -- Refusé si rien n'a été demandé d'ici.
    if M.vus[id] and M.vus[id].demande then
      M.vus[id].demande = nil
      M.amis[id] = { nom = court(a, "?"), zone = court(b, "") }
      enregistrer()
      N.emettre("avis", L("Associé à %s", M.amis[id].nom))
      N.emettre("reseau")
    end
  elseif genre == "refuser" then
    if M.vus[id] and M.vus[id].demande then M.vus[id].demande = nil; N.emettre("avis", L("Association refusée"), true); N.emettre("reseau") end
  elseif genre == "oublier" then
    if ami then M.amis[id] = nil; M.donnees[id] = nil; enregistrer(); N.emettre("avis", L("%s a retiré l'association", ami.nom), true); N.emettre("reseau") end
  elseif genre == "releve" and ami then recevoir_releve(id, a, b, c, d) end
end

-- Relevés des ordinateurs associés, avec leur état.
function M.releves()
  local r = {}
  for _, id in ipairs(require("util").trie(M.amis, function(a, b) return M.amis[a].nom .. a < M.amis[b].nom .. b end)) do
    local d = M.donnees[id] or { id = id, machines = {}, circuits = {}, conteneurs = {}, interrupteurs = {}, alertes = {} }
    d.nom, d.zone = M.amis[id].nom, M.amis[id].zone
    d.muet = not d.t or N.ms() - d.t > MUET
    r[#r + 1] = d
  end
  return r
end

function M.alertes()
  local t = {}
  for _, r in ipairs(M.releves()) do
    if r.muet and (r.t or N.ms() - M.debut > MUET) then
      t[#t + 1] = { cle = "muet", zone = r.nom, noeud = r.id, heure = r.heure,
        texte = r.heure and L("L'ordinateur ne répond plus") or L("Aucune donnée reçue"), grave = true }
    elseif not r.muet then
      for _, a in ipairs(r.alertes) do t[#t + 1] = { cle = a.cle or a.texte, zone = r.nom, texte = a.texte, heure = a.heure, noeud = r.id } end
    end
  end
  return t
end

function M.demarrer()
  M.debut = N.ms()
  M.amis = F.lire_table(CHEMIN) or {}
  local ok, c = pcall(function() return computer.getPCIDevices(classes.NetworkCard)[1] end)
  M.carte = ok and c or nil
  if not M.carte then return end
  event.listen(M.carte)
  M.carte:open(M.port)
  N.creer("réseau", function()
    local n = 0
    while true do
      if n % 2 == 0 then M.saluer() end
      M.publier()
      n = n + 1
      N.dormir(PERIODE)
    end
  end, { protege = true, service = true })
end

return M
