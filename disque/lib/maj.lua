-- Mise à jour par Internet Card. Tout est téléchargé et vérifié dans /maj avant de toucher
-- au système ; /ancien garde la version en place. L'EEPROM annule une bascule coupée.
local F, U, N, L = require("fichiers"), require("util"), require("noyau"), require("langue")
local M = { DOSSIERS = { "boot", "bin", "lib", "usr" } }

function M.manifeste(t)
  local r = { fichiers = {}, version = t:match("^version (%S+)") }
  if not r.version then return nil, L("Liste des fichiers illisible") end
  for taille, somme, p in t:gmatch("fichier (%d+) (%d+) (%S+)") do
    local d = p:match("^(%a+)/")
    local bon = false
    for _, x in ipairs(M.DOSSIERS) do if d == x then bon = true end end
    if not bon or p:find("..", 1, true) then return nil, L("Chemin refusé : %s", p) end
    r.fichiers[#r.fichiers + 1] = { p = p, taille = tonumber(taille), somme = tonumber(somme) }
  end
  if #r.fichiers == 0 then return nil, L("Liste des fichiers illisible") end
  return r
end

local function prendre(carte, url)
  local dernier
  for _ = 1, 3 do
    local ok, code, d = pcall(function()
      local q = carte:request(url, "GET", "")
      -- La requête n'avance que si on la sonde ; canGet() ne fait que lire l'état.
      if not N.attendre(function() return (q:poll()) end, 30) then return 0, "" end
      return q:get()
    end)
    if ok and code == 200 then return d end
    dernier = ok and code or tostring(code)
    N.dormir(0.5)
  end
  return nil, L("Téléchargement impossible (%s) : %s", tostring(dernier), url)
end

function M.preparer(dire)
  local base = systeme.reglages.adresse_maj
  if base == "" then return nil, L("Aucune adresse de mise à jour. Indiquez-la dans les réglages.") end
  if base:sub(-1) ~= "/" then base = base .. "/" end
  local carte = computer.getPCIDevices(classes.FINInternetCard)[1]
  if not carte then return nil, L("Pas d'Internet Card dans cet ordinateur.") end
  if F.lire("/maj/etat") == "essai2" then return nil, L("Attendez la fin du premier démarrage.") end
  local t, e = prendre(carte, base .. "disque/manifeste.txt")
  if not t then return nil, e end
  local m, e2 = M.manifeste(t)
  if not m then return nil, e2 end
  if m.version == systeme.version then return "a jour" end
  if F.existe("/maj") then F.supprimer("/maj") end
  for i, f in ipairs(m.fichiers) do
    local d = F.lire("/" .. f.p)
    if not (d and #d == f.taille and U.adler(d) == f.somme) then
      dire(("%d / %d  %s"):format(i, #m.fichiers, f.p))
      d, e = prendre(carte, base .. "disque/" .. f.p)
      if not d then return nil, e end
      if #d ~= f.taille or U.adler(d) ~= f.somme then return nil, L("Fichier abîmé : %s", f.p) end
    end
    local ok, e3 = F.ecrire("/maj/" .. f.p, d)
    if not ok then return nil, e3 end
    N.dormir(0)
  end
  F.ecrire("/maj/version", m.version)
  return m.version
end

function M.basculer()
  if not F.existe("/maj/version") then return nil, L("Aucune mise à jour prête.") end
  F.supprimer("/ancien")
  for _, d in ipairs(M.DOSSIERS) do
    local ok, e = F.copier("/" .. d, "/ancien/" .. d)
    if not ok then return nil, e end
    N.dormir(0)
  end
  local ok, e = F.ecrire("/ancien/complet", systeme.version)
  if not ok then return nil, e end
  -- À partir d'ici, une coupure fait revenir l'EEPROM à /ancien.
  ok, e = F.ecrire("/maj/etat", "bascule")
  if not ok then return nil, e end
  for _, d in ipairs(M.DOSSIERS) do
    F.supprimer("/" .. d)
    ok, e = F.copier("/maj/" .. d, "/" .. d)
    if not ok then systeme.redemarrer() return nil, e end
  end
  F.ecrire("/maj/etat", "essai")
  systeme.redemarrer()
  return true
end

-- Le premier démarrage a réussi : la nouvelle version est gardée.
function M.confirmer()
  local e = F.lire("/maj/etat")
  if e == "essai2" then F.ecrire("/maj/etat", "ok"); return L("Mise à jour réussie : version %s", systeme.version) end
  if e == "annulee" then F.ecrire("/maj/etat", "ok"); return L("Version précédente rétablie : %s", systeme.version), true end
end

function M.retour()
  if not F.existe("/ancien/complet") then return nil, L("Aucune version précédente sur ce disque.") end
  F.ecrire("/maj/etat", "essai2")
  systeme.redemarrer()
  return true
end

return M
