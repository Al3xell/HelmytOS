local E, U = require("elements"), require("util")
local L, B, P = systeme.L, systeme.bureau, systeme.plan
return function(f, args)
  local a = { signaux = { usine = true, reseau = true, plan = true } }
  local vise, vue_detail = args.objet, args.objet ~= nil
  local dernier, liste = 0, nil

  local function parmin(v) return L("%s / min", U.nombre(v)) end
  local function demander(objet, n)
    B.demander(L("Objectif pour %s", objet), n and tostring(n) or "", function(t)
      local v = tonumber((t:gsub("%s", ""):gsub(",", ".")))
      if not v or v <= 0 then B.prevenir(L("Un nombre plus grand que zéro est attendu"), true) return end
      local ok, e = P.fixer(objet, v)
      if not ok then B.prevenir(tostring(e), true) end
      vise = objet
      f.salir()
    end, L("Unités par minute, après consommation par vos autres machines"))
  end
  local function ajouter()
    local l, vus = {}, {}
    local flux = P.etat().flux
    for o, x in pairs(flux) do vus[o] = parmin(x.produit - x.consomme) end
    for o in pairs(systeme.usine.vue("tous").stocks()) do vus[o] = vus[o] or L("en stock") end
    for _, o in ipairs(U.trie(vus)) do l[#l + 1] = { nom = o, detail = vus[o], valeur = o } end
    l[#l + 1] = { nom = L("Autre objet…"), detail = L("pas encore produit") }
    B.choisir(L("Objet à planifier"), l, function(e)
      if e.valeur then demander(e.valeur) return end
      B.demander(L("Autre objet…"), "", function(t)
        t = t:match("^%s*(.-)%s*$")
        if t ~= "" then demander(t) end
      end, L("Nom exact, comme dans le jeu"))
    end)
  end
  local function retirer(e)
    B.confirmer(L("Retirer l'objectif"), L("Retirer l'objectif de %s, ici et sur les ordinateurs associés ?", e.nom), L("Retirer"), function()
      P.fixer(e.nom, 0)
      vue_detail = false
    end)
  end

  liste = E.liste({
    ligne = function(e)
      local mal = e.etat ~= "tenu"
      return (mal and "! " or "") .. e.nom, mal and "alerte" or nil, ("%s / %s"):format(U.nombre(e.net), U.nombre(e.n))
    end,
    ouvrir = function() vue_detail = true end,
  })

  local function raison(e)
    if e.etat == "tenu" then return L("Production suffisante") end
    if e.etat == "absent" then return L("Aucune machine reliée avec une recette ne produit cet objet.") end
    if e.etat == "veille" then return L("Remettre en marche les machines en veille suffirait.") end
    if e.etat == "machines" then return L("Assez de machines, mais elles tournent à %s de leur capacité.", U.pct(e.prevu > 0 and e.produit / e.prevu or 0)) end
    if e.ajouter then return L("Pas assez de machines : ajoutez-en environ %d à 100 %%.", e.ajouter) end
    return L("Pas assez de machines.")
  end

  local function details(s, e, retour)
    if not e then return end
    local mal = e.etat ~= "tenu"
    local c = mal and "alerte" or "actif"
    s:texte(0, 0, e.nom, "actif")
    local y = 1 + s:gros(0, 1, L("%s / min", U.nombre(e.net)), c)
    s:barre(0, y, s.w, e.n > 0 and e.net / e.n or 0, c)
    y = y + 1
    local function ligne(nom, v, coul) s:texte(0, y, nom, "doux"); s:droite(s.w, y, v, coul); y = y + 1 end
    ligne(L("objectif"), parmin(e.n))
    ligne(L("écart"), (e.ecart > 0 and "+" or "") .. parmin(e.ecart), mal and "alerte" or nil)
    ligne(L("produit"), parmin(e.produit))
    ligne(L("consommé par vos machines"), parmin(e.consomme))
    ligne(L("capacité installée"), parmin(e.prevu))
    if e.veille > 0 then ligne(L("en veille"), parmin(e.veille)) end
    y = y + 1
    for _, t in ipairs(U.lignes((mal and "! " or "") .. raison(e), s.w)) do s:texte(0, y, t, mal and "alerte" or nil); y = y + 1 end
    local bas = s.h - (s.riche and 3 or 2)
    for i, p in ipairs(e.causes) do
      if y >= bas - 1 and i < #e.causes then s:texte(0, y, L("et %d autres", #e.causes - i + 1), "doux"); y = y + 1 break end
      local m = p.m
      s:texte(0, y, (p.zone and p.zone .. " : " or "") .. m.nom)
      s:droite(s.w, y, m.cause and L(m.cause) .. (m.manque and " " .. m.manque or "") or L(systeme.etats[m.etat] or m.etat), "doux")
      y = y + 1
    end
    local b = { { L("Modifier"), function() demander(e.nom, e.n) end, "plein" }, { L("Retirer"), function() retirer(e) end } }
    if retour then b[#b + 1] = { L("Retour"), function() vue_detail = false end } end
    s:boutons(0, y + 1, b)
  end

  local function entete(s, r)
    local y = 1
    s:texte(0, 0, L("Objectifs tenus : %d sur %d", r.tenus, #r.liste), "doux")
    s:droite(s.w, 0, L("net / objectif, par min"), "doux")
    if #r.absents > 0 then
      for _, t in ipairs(U.lignes("! " .. L("Total incomplet, sans %s", table.concat(r.absents, ", ")), s.w)) do s:texte(0, y, t, "alerte"); y = y + 1 end
    end
    return s:boutons(0, y, { { L("Ajouter un objectif"), ajouter, #r.liste == 0 and "plein" or nil } })
  end

  function a:dessiner(s)
    if not systeme.usine.prets then s:texte(0, 0, L("Recherche des machines…"), "doux") return end
    local r = P.etat()
    if vise then
      for i, e in ipairs(r.liste) do if e.nom == vise then liste.i = i; vise = nil break end end
    end
    local vide = L("Aucun objectif. Choisissez un objet et la quantité voulue par minute : l'écran dira si l'usine suit.")
    if s.w >= 80 then
      local w = s.w // 2
      local g = s:partie(0, 0, w, s.h)
      liste:dessiner(g, r.liste, entete(g, r), nil, vide)
      details(s:partie(w + 2, 0, s.w - w - 2, s.h), r.liste[liste.i])
    elseif vue_detail and #r.liste > 0 then details(s, r.liste[U.borner(liste.i, 1, #r.liste)], true)
    else liste:dessiner(s, r.liste, entete(s, r), nil, vide) end
  end
  function a:touche(k)
    if vue_detail and k.nom == "effacer" then vue_detail = false return true end
    return liste:touche(k)
  end
  function a:molette(d) liste:molette(d) end
  function a:tic() -- le silence d'un ordinateur n'envoie pas de signal
    if systeme.noyau.ms() - dernier < 2000 then return false end
    dernier = systeme.noyau.ms()
    return true
  end
  return a
end
