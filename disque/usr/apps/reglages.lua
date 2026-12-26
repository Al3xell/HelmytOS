local E, U = require("elements"), require("util")
local L, B = systeme.L, systeme.bureau
return function(f)
  local a = {}
  local R = systeme.reglages
  local function texte(cle, nom, aide) return function() B.demander(nom, R[cle] or "", function(t) systeme.reglage(cle, U.sub(t, 1, 24)) f.salir() end, aide) end end
  local function nombre(cle, nom, bas, haut, fois)
    return function() B.demander(nom, U.nombre(R[cle] * (fois or 1)), function(t)
      local n = tonumber((t:gsub("[%s%%]", ""):gsub(",", ".")))
      if not n or n < bas or n > haut then B.prevenir(L("Entre %d et %d", bas, haut), true) return end
      n = n / (fois or 1)
      systeme.reglage(cle, math.tointeger(n) or n) f.salir()
    end, L("Entre %d et %d", bas, haut)) end
  end
  local function ecran()
    for _, e in ipairs(systeme.ecrans()) do if e.id == systeme.ecran_actuel then return e.nom end end
    return L("aucun")
  end
  local LANGUES = { fr = "Français", en = "English" }
  local liste = E.liste({ ligne = function(e) return e[1], nil, e[2] end, ouvrir = function(e) e[3]() end })
  function a:dessiner(s)
    local l = {
      { L("Langue"), LANGUES[R.langue], function() systeme.reglage("langue", R.langue == "fr" and "en" or "fr") end },
      { L("Nom de cet ordinateur"), R.nom, texte("nom", L("Nom de cet ordinateur"), L("Visible par les autres ordinateurs")) },
      { L("Zone"), R.zone ~= "" and R.zone or L("aucune"), texte("zone", L("Zone"), L("Par exemple : fonderie, pétrole")) },
      { L("Affichage"), R.affichage == "mural" and L("mural, gros texte") or L("poste, dense"), function() systeme.reglage("affichage", R.affichage == "mural" and "poste" or "mural") end },
      { L("Taille du texte, poste"), U.nombre(R.taille), nombre("taille", L("Taille du texte, poste"), 8, 30) },
      { L("Taille du texte, mural"), U.nombre(R.taille_murale), nombre("taille_murale", L("Taille du texte, mural"), 10, 48) },
      { L("Décalage de l'heure"), (R.decalage >= 0 and "+" or "") .. U.nombre(R.decalage) .. " h", nombre("decalage", L("Heures de décalage avec l'heure UTC"), -12, 14) },
      { L("Signaler une machine sous"), U.pct(R.seuil_prod), nombre("seuil_prod", L("Signaler une machine sous (% de productivité)"), 1, 100, 100) },
      { L("Écran"), ecran(), function()
        local l = {}
        for _, e in ipairs(systeme.ecrans()) do l[#l + 1] = { nom = e.nom, valeur = e.id } end
        B.choisir(L("Écran"), l, function(e) systeme.reglage("ecran", e.valeur) end)
      end },
      { L("Adresse de mise à jour"), R.adresse_maj ~= "" and R.adresse_maj or L("aucune"), function()
        B.demander(L("Adresse de mise à jour"), R.adresse_maj, function(t) systeme.reglage("adresse_maj", t) f.salir() end, L("Dossier du projet, en https"))
      end },
      { L("Mise à jour"), systeme.version, function() B.ouvrir("terminal", { commande = "maj" }) end },
      { L("Redémarrer"), "", function() B.confirmer(L("Redémarrer"), L("Redémarrer cet ordinateur ?"), L("Redémarrer"), systeme.redemarrer) end },
    }
    liste:dessiner(s, l, 0, s.h - 3)
    s:boutons(0, s.h - 2, { { L("Modifier"), function() liste:choisi()[3]() end, "plein" } })
  end
  function a:touche(k) return liste:touche(k) end
  function a:molette(d) liste:molette(d) end
  return a
end
