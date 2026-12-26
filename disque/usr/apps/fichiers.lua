local E, F = require("elements"), require("fichiers")
local L, B = systeme.L, systeme.bureau
return function(f, args)
  local a = {}
  local ici = args.dossier or "/home"
  local entrees = {}
  local liste
  local function relire()
    entrees = {}
    if ici ~= "/" then entrees[1] = { nom = "..", dossier = true } end
    for _, e in ipairs(F.liste(ici) or {}) do entrees[#entrees + 1] = e end
    f.titre = L("Fichiers") .. " : " .. ici
    f.salir()
  end
  local function fait(ok, e) if not ok then B.prevenir(tostring(e), true) end relire() end
  local function ouvrir(e)
    if e.dossier then ici = F.joindre(ici, e.nom); liste.i = 1; relire()
    else B.ouvrir("editeur", { chemin = F.joindre(ici, e.nom) }) end
  end
  liste = E.liste({ ligne = function(e) return e.nom .. (e.dossier and "/" or ""), e.dossier and "actif" or nil end, ouvrir = ouvrir })
  local function sur(g) return function() local e = liste:choisi(); if e and e.nom ~= ".." then g(e, F.joindre(ici, e.nom)) end end end
  local function creer(dossier)
    B.demander(dossier and L("Nouveau dossier") or L("Nouveau fichier"), "", function(n)
      if n == "" or n:find("/") then return end
      local p = F.joindre(ici, n)
      if F.existe(p) then B.prevenir(L("Ce nom existe déjà"), true) return end
      if dossier then fait(F.creer_dossier(p)) else fait(F.ecrire(p, "")) end
    end, L("Nom"))
  end
  function a:dessiner(s)
    liste:dessiner(s, entrees, 0, s.h - 5, L("Dossier vide"))
    s:boutons(0, s.h - 4, {
      { L("Ouvrir"), function() local e = liste:choisi(); if e then ouvrir(e) end end, "plein" },
      { L("Nouveau fichier"), function() creer(false) end }, { L("Nouveau dossier"), function() creer(true) end },
      { L("Renommer"), sur(function(e, p) B.demander(L("Renommer"), e.nom, function(n) if n ~= "" and n ~= e.nom and not n:find("/") then fait(F.deplacer(p, F.joindre(ici, n))) end end) end) },
      { L("Déplacer"), sur(function(e, p) B.demander(L("Déplacer %s vers le dossier", e.nom), ici, function(d)
        d = F.joindre(ici, d)
        if not F.dossier(d) then B.prevenir(L("Dossier introuvable : %s", d), true) return end
        fait(F.deplacer(p, F.joindre(d, e.nom))) end) end) },
      { L("Supprimer"), sur(function(e, p) B.confirmer(L("Supprimer"), L("Supprimer %s ? Cette action est définitive.", p), L("Supprimer"), function() fait(F.supprimer(p)) end) end) },
    })
  end
  function a:touche(k)
    if k.nom == "effacer" and ici ~= "/" then ouvrir({ nom = "..", dossier = true }) return true end
    return liste:touche(k)
  end
  function a:molette(d) liste:molette(d) end
  relire()
  return a
end
