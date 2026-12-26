-- Service usine : lit les machines par petits groupes, calcule, et envoie les commandes.
local N = require("noyau")
local F = require("fichiers")
local J = require("journal")
local L = require("langue")
local V = require("vue")
local M = {
  releve = { id = "local", machines = {}, circuits = {}, conteneurs = {}, interrupteurs = {} },
  objets = {}, -- id -> composant du mod
  noms = {}, seuils = {}, seuil_prod = 0.8, prets = false, distants = function() return {} end,
}
local CHEMIN = "/etc/machines.conf"
local LOT = 10

local function classe(nom)
  local ok, c = pcall(function() return classes[nom] end)
  return ok and c or nil
end
local function trouver(nom)
  local c = classe(nom)
  if not c then return {} end
  local ok, l = pcall(component.findComponent, c)
  if not ok or type(l) ~= "table" then return {} end
  return l
end
-- Un composant peut être démoli entre deux lectures : chaque accès est protégé.
local function champ(o, k)
  local ok, v = pcall(function() return o[k] end)
  if ok then return v end
end
local function appel(o, k, ...)
  local ok, v = pcall(function(...) return o[k](o, ...) end, ...)
  if ok then return v end
end

local function nommer(o, id)
  local perso = M.noms[id]
  if perso and perso.nom then return perso.nom, perso.groupe end
  local n = champ(o, "nick")
  if not n or n == "" then
    local t = appel(o, "getType")
    n = t and champ(t, "displayName") or champ(o, "internalName") or "?"
    n = n .. " " .. id:sub(1, 4)
  end
  return n, perso and perso.groupe
end

local function fluide(t) local f = champ(t, "form"); return f == 2 or f == 3 end

local function inventaire(inv, pause)
  local t = {}
  local n = inv and champ(inv, "size") or 0
  for i = 0, n - 1 do
    local p = appel(inv, "getStack", i)
    local c = p and champ(p, "count") or 0
    if c > 0 then
      local ty = champ(champ(p, "item") or {}, "type")
      local nom = ty and champ(ty, "name")
      if nom then t[nom] = (t[nom] or 0) + (fluide(ty) and c / 1000 or c) end
    end
    if pause and i % 20 == 19 then N.dormir(0) end
  end
  return t
end

-- Les recettes ne changent pas : on les garde en mémoire.
local recettes = {}
local function lire_recette(r)
  local nom = champ(r, "name")
  if not nom then return end
  if recettes[nom] then return recettes[nom] end
  local function liste(l)
    local t = {}
    for _, a in ipairs(l or {}) do
      local ty = champ(a, "type")
      local q = champ(a, "amount") or 0
      t[#t + 1] = { nom = ty and champ(ty, "name") or "?", n = ty and fluide(ty) and q / 1000 or q }
    end
    return t
  end
  recettes[nom] = { nom = nom, duree = champ(r, "duration") or 0, entrees = liste(appel(r, "getIngredients")), sorties = liste(appel(r, "getProducts")) }
  return recettes[nom]
end

local function lire_machine(id, o)
  local nom, groupe = nommer(o, id)
  local m = { id = id, nom = nom, groupe = groupe }
  local prod = champ(o, "productivity")
  local fab = champ(o, "getRecipe") ~= nil
  -- "Factory" couvre aussi pompes, gares ou générateurs : sans cycle de production, pas d'alerte.
  if prod == nil or not fab and (champ(o, "cycleTime") or 0) <= 0 then return nil end
  m.prod = prod
  m.cadence = champ(o, "potential") or 1
  local rec
  if fab then
    m.reglable = true
    local r = appel(o, "getRecipe")
    rec = r and lire_recette(r)
    if rec then
      m.recette = rec.nom
      local s = rec.sorties[1]
      if s and rec.duree > 0 then
        m.objet = s.nom
        local boost = champ(o, "currentProductionBoost") or 1
        if boost ~= 1 then m.boost = boost end
        m.prevu = s.n * 60 / rec.duree * m.cadence * boost
        m.parmin = m.prevu * prod
      end
    end
  end
  local c = appel(o, "getPowerConnectors")
  local pi = c and c[1] and appel(c[1], "getPower")
  local courant = not pi or champ(pi, "hasPower") ~= false
  if champ(o, "standby") then m.etat = "veille"; m.parmin = m.parmin and 0
  elseif not courant then m.etat = "arretee"; m.cause = "Pas de courant"
  elseif fab and not rec then m.etat = "arretee"; m.cause = "Aucune recette"
  elseif prod < 0.01 then m.etat = "arretee"
  elseif prod < M.seuil_prod then m.etat = "ralentie"
  else m.etat = "marche" end
  if rec and not m.cause and (m.etat == "arretee" or m.etat == "ralentie") then
    local e = inventaire(appel(o, "getInputInv"))
    for _, i in ipairs(rec.entrees) do
      if (e[i.nom] or 0) < i.n then m.cause = "Manque"; m.manque = i.nom; break end
    end
    if not m.cause then
      local s = inventaire(appel(o, "getOutputInv"))
      local x = rec.sorties[1]
      if x and (s[x.nom] or 0) >= x.n * 2 then m.cause = "Sortie pleine" end
    end
  end
  return m
end

local function lire_circuits(sources)
  local r, vus = {}, {}
  for _, o in ipairs(sources) do
    for _, c in ipairs(appel(o, "getPowerConnectors") or {}) do
      local ci = appel(c, "getCircuit")
      local h = ci and champ(ci, "hash")
      if h and not vus[h] then
        vus[h] = true
        r[#r + 1] = {
          id = tostring(h), objet = ci,
          production = champ(ci, "production") or 0, conso = champ(ci, "consumption") or 0,
          capacite = champ(ci, "capacity") or 0, fusible = champ(ci, "isFuesed") or false,
          batterie = champ(ci, "batteryStore") or 0, batterie_max = champ(ci, "batteryCapacity") or 0,
        }
      end
    end
  end
  table.sort(r, function(a, b) return a.capacite > b.capacite end)
  return r
end

function M.scruter()
  local genre, ids = {}, {}
  for _, g in ipairs({ { "FGBuildableStorage", "conteneur" }, { "CircuitSwitch", "interrupteur" }, { "PowerStorage", "batterie" }, { "Factory", "machine" } }) do
    for _, id in ipairs(trouver(g[1])) do
      if not genre[id] then genre[id] = g[2]; ids[#ids + 1] = id end
    end
  end
  table.sort(ids)
  local objets, sources = {}, {}
  local r = { id = "local", machines = {}, conteneurs = {}, interrupteurs = {} }
  for i, id in ipairs(ids) do
    local o = M.objets[id] or component.proxy(id)
    if o then
      objets[id] = o
      sources[#sources + 1] = o
      local g = genre[id]
      if g == "machine" then
        r.machines[#r.machines + 1] = lire_machine(id, o)
      elseif g == "conteneur" then
        local inv = appel(o, "getInventories")
        r.conteneurs[#r.conteneurs + 1] = { id = id, nom = (nommer(o, id)), objets = inventaire(inv and inv[1], true) }
      elseif g == "interrupteur" then
        r.interrupteurs[#r.interrupteurs + 1] = { id = id, nom = (nommer(o, id)), allume = champ(o, "isSwitchOn") and true or false }
      end
    end
    if i % LOT == 0 then N.dormir(0) end
  end
  M.objets = objets
  r.circuits = lire_circuits(sources)
  M.circuits = {}
  for _, c in ipairs(r.circuits) do M.circuits[c.id] = c.objet; c.objet = nil end
  table.sort(r.machines, function(a, b)
    if (a.groupe or "~") ~= (b.groupe or "~") then return (a.groupe or "~") < (b.groupe or "~") end
    return a.nom < b.nom
  end)
  -- Chaque recette n'est notée qu'une fois : les débits s'en déduisent (vue.flux).
  r.recettes = {}
  for _, m in ipairs(r.machines) do if m.recette then r.recettes[m.recette] = recettes[m.recette] end end
  r.t = N.ms()
  M.releve = r
  M.prets = true
  N.emettre("usine")
end

function M.demarrer()
  M.noms = F.lire_table(CHEMIN) or {}
  M.seuils = F.lire_table("/etc/seuils.conf") or {}
  N.creer("usine", function()
    while true do
      local ok, e = pcall(M.scruter)
      if not ok then J.noter("erreur", "lecture de l'usine : " .. tostring(e)) end
      N.dormir(2)
    end
  end, { protege = true, service = true })
end

-- ou : "local" (défaut), "tous", ou l'identifiant d'un ordinateur associé.
function M.vue(ou)
  local l = {}
  if ou ~= "tous" and ou and ou ~= "local" then
    for _, r in ipairs(M.distants()) do if r.id == ou then l[1] = r end end
  else
    l[1] = M.releve
    if ou == "tous" then for _, r in ipairs(M.distants()) do if not r.muet then l[#l + 1] = r end end end
  end
  return V.neuve(l)
end

function M.renommer(id, nom, groupe)
  M.noms[id] = { nom = nom ~= "" and nom or nil, groupe = groupe ~= "" and groupe or nil }
  for _, m in ipairs(M.releve.machines) do
    if m.id == id then m.nom = nommer(M.objets[id], id); m.groupe = M.noms[id].groupe end
  end
  N.emettre("usine")
  return F.ecrire_table(CHEMIN, M.noms)
end

function M.seuil(objet, n)
  M.seuils[objet] = n and n > 0 and n or nil
  return F.ecrire_table("/etc/seuils.conf", M.seuils)
end

function M.recettes(id)
  local o, r = M.objets[id], {}
  for _, x in ipairs(o and appel(o, "getRecipes") or {}) do
    local rec = lire_recette(x)
    if rec then r[#r + 1] = { nom = rec.nom, recette = x, detail = rec } end
  end
  table.sort(r, function(a, b) return a.nom < b.nom end)
  return r
end

function M.limites(id)
  local o = M.objets[id]
  if not o then return 0.01, 1 end
  return champ(o, "minPotential") or 0.01, champ(o, "maxPotential") or 1
end

-- Chaque commande relit l'état réel après coup et ne renvoie true que s'il a changé.
local COMMANDES = {}
function COMMANDES.veille(o, v)
  o.standby = v
  N.dormir(0.2)
  return champ(o, "standby") == v, v and "en veille" or "en marche"
end
function COMMANDES.cadence(o, v, id)
  local a, b = M.limites(id)
  if v < a or v > b then return false, L("la cadence va de %s à %s", ("%d %%"):format(a * 100 // 1), ("%d %%"):format(b * 100 // 1)) end
  o:setPotential(v)
  N.dormir(0.2)
  return math.abs((champ(o, "potential") or -1) - v) < 0.005, L("cadence %s", ("%d %%"):format((v * 100 + 0.5) // 1))
end
function COMMANDES.recette(o, nom)
  local cible
  for _, r in ipairs(appel(o, "getRecipes") or {}) do if champ(r, "name") == nom then cible = r end end
  if not cible then return false, L("recette inconnue : %s", nom) end
  local ok = o:setRecipe(cible)
  N.dormir(0.2)
  local r = appel(o, "getRecipe")
  return ok ~= false and r and champ(r, "name") == nom, L("recette %s", nom)
end
function COMMANDES.interrupteur(o, v)
  o:setIsSwitchOn(v)
  N.dormir(0.2)
  return champ(o, "isSwitchOn") == v, v and "allumé" or "coupé"
end
function COMMANDES.fusible(o)
  o:resetFuse()
  N.dormir(0.5)
  return champ(o, "isFuesed") ~= true, "fusible réarmé"
end

-- Dans une coroutine. Renvoie réussite, message.
function M.commander(id, action, valeur)
  local o = M.objets[id] or (M.circuits or {})[id]
  if not o then return false, L("machine introuvable") end
  local ok, r, m = pcall(COMMANDES[action], o, valeur, id)
  if not ok then J.noter("erreur", action .. " : " .. tostring(r)); return false, L("refusé par le jeu : %s", tostring(r)) end
  J.noter(r and "action" or "alerte", ("%s %s : %s"):format(action, tostring(id):sub(1, 8), r and L(m) or L("sans effet")))
  if r then return true, L(m) end
  return false, L("sans effet : %s", L(m))
end

-- Depuis l'interface : lance la commande et prévient du résultat réel.
function M.ordre(ids, action, valeur, fin)
  if type(ids) ~= "table" then ids = { ids } end
  N.creer("commande " .. action, function()
    local bons, dernier, rate = 0, "", nil
    for _, id in ipairs(ids) do
      local ok, m = M.commander(id, action, valeur)
      if ok then bons = bons + 1; dernier = m else rate = m end
    end
    M.scruter()
    if rate then N.emettre("avis", (#ids > 1 and bons .. " / " .. #ids .. ", " or "") .. rate, true)
    else N.emettre("avis", #ids > 1 and L("%d machines : %s", bons, dernier) or dernier) end
    if fin then fin(rate == nil) end
  end)
end

return M
