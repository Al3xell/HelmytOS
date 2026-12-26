-- Planification : objectifs de production par objet, comparés à toutes les zones.
-- Les objectifs sont partagés entre ordinateurs associés : la dernière modification l'emporte.
local N = require("noyau")
local F = require("fichiers")
local J = require("journal")
local L = require("langue")
local U = require("util")
-- objets : objet -> { n = par minute (0 = retiré), v = date de la modification }
local M = { objets = {}, usine = nil, reseau = nil }
local CHEMIN = "/etc/plan.conf"
local DELAI, MARGE, MAX_OBJETS, MAX_NOM = 60000, 0.01, 200, 80
local depuis = {}
local cache, cache_t

local function valide(o, e)
  return type(o) == "string" and o ~= "" and #o <= MAX_NOM and type(e) == "table"
    and type(e.n) == "number" and e.n >= 0 and e.n <= 1e6 and math.type(e.v) == "integer" and e.v > 0 and e.v < 2 ^ 52
end

local function change()
  cache = nil
  local ok, e = F.ecrire_table(CHEMIN, M.objets)
  if not ok then J.noter("erreur", "objectifs non enregistrés : " .. tostring(e)) end
  N.emettre("plan")
  return ok, e
end

-- Garde l'objectif le plus récent. Renvoie true si quelque chose a changé.
function M.fusionner(t)
  if type(t) ~= "table" then return false end
  local neuf, places = false, MAX_OBJETS - #U.trie(M.objets)
  for o, e in pairs(t) do
    if valide(o, e) then
      local a = M.objets[o]
      if a and (e.v > a.v or e.v == a.v and e.n > a.n) or not a and places > 0 then
        if not a then places = places - 1 end
        M.objets[o] = { n = e.n, v = e.v }
        depuis[o] = nil
        neuf = true
      end
    end
  end
  if neuf then change() end
  return neuf
end

-- n : unités par minute ; 0 retire l'objectif. Le retrait reste noté, sinon un autre ordinateur le ramènerait.
function M.fixer(o, n)
  n = math.tointeger(n) or tonumber(("%.6g"):format(n))
  local ok, t = pcall(computer.magicTime)
  local a = M.objets[o]
  local e = { n = n, v = math.max(ok and type(t) == "number" and math.floor(t) or 1, a and a.v + 1 or 1) }
  if not valide(o, e) then return nil, L("Objectif refusé") end
  if not a and #U.trie(M.objets) >= MAX_OBJETS then return nil, L("Trop d'objectifs") end
  M.objets[o] = e
  depuis[o] = nil
  return change()
end

-- Compare un objectif à ce que font les machines.
local function comparer(nom, n, f)
  local e = { nom = nom, n = n, produit = f.produit, consomme = f.consomme, net = f.produit - f.consomme,
    prevu = f.prevu, besoin = f.besoin, veille = f.veille, machines = #f.producteurs, causes = {} }
  e.ecart = e.net - n
  if e.net >= n * (1 - MARGE) then e.etat = "tenu" return e end
  if e.machines == 0 then e.etat = "absent" return e end
  local total = 0
  for _, p in ipairs(f.producteurs) do
    total = total + p.parmin / math.max(0.01, p.m.cadence or 1)
    if p.m.etat ~= "marche" then e.causes[#e.causes + 1] = p end
  end
  -- Ce qui manque même si toutes les machines en marche tournaient à plein, consommateurs compris.
  local manque = n + f.besoin - f.prevu
  if manque <= n * MARGE then e.etat = "machines"
  elseif manque <= f.veille + n * MARGE then e.etat = "veille"
  else
    e.etat = "capacite"
    local une = total / e.machines
    e.ajouter = une > 0 and math.ceil((manque - f.veille) / une - 0.001) or nil
  end
  return e
end

-- Renvoie { liste, tenus, absents }. absents : ordinateurs associés sans données récentes.
function M.etat()
  if cache and N.ms() - cache_t < 1000 then return cache end
  local r = { liste = {}, tenus = 0, absents = {}, flux = M.usine.vue("tous").flux() }
  for _, x in ipairs(M.reseau.releves()) do if x.muet then r.absents[#r.absents + 1] = x.nom end end
  local rien = { produit = 0, consomme = 0, prevu = 0, besoin = 0, veille = 0, producteurs = {} }
  for _, o in ipairs(U.trie(M.objets)) do
    if M.objets[o].n > 0 then
      local e = comparer(o, M.objets[o].n, r.flux[o] or rien)
      if e.etat == "tenu" then r.tenus = r.tenus + 1 end
      r.liste[#r.liste + 1] = e
    end
  end
  cache, cache_t = r, N.ms()
  return r
end

-- Un écart bref est normal. Sans les données d'un ordinateur, on ne peut pas conclure.
function M.alertes()
  local t = {}
  if not M.usine.prets then return t end
  local s = M.etat()
  for _, e in ipairs(s.liste) do
    if e.etat == "tenu" or #s.absents > 0 then depuis[e.nom] = nil
    else
      depuis[e.nom] = depuis[e.nom] or N.ms()
      if N.ms() - depuis[e.nom] >= DELAI then
        -- commune : chaque ordinateur la calcule, elle n'est donc pas envoyée aux autres.
        t[#t + 1] = { cle = "plan " .. e.nom, texte = L("Objectif non tenu : %s, %s par min", e.nom, U.nombre(e.n)), plan = e.nom, commune = true }
      end
    end
  end
  return t
end

function M.demarrer(usine, reseau)
  M.usine, M.reseau = usine, reseau
  local lus, err = F.lire_table(CHEMIN)
  if type(lus) == "table" then
    for o, e in pairs(lus) do if valide(o, e) then M.objets[o] = { n = e.n, v = e.v } end end
  elseif err ~= "absent" then J.noter("alerte", "objectifs illisibles : " .. tostring(err)) end
  for _, s in ipairs({ "usine", "reseau" }) do N.abonner(s, function() cache = nil end) end
end

return M
