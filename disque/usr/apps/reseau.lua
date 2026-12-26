local E, U = require("elements"), require("util")
local L, B, R, Us = systeme.L, systeme.bureau, systeme.reseau, systeme.usine
return function(f)
  local a = { signaux = { reseau = true, usine = true } }
  local dernier = 0
  local liste
  local function donnees()
    local l = { { genre = "local", nom = systeme.reglages.nom, zone = systeme.reglages.zone, id = "local" } }
    for _, r in ipairs(R.releves()) do l[#l + 1] = { genre = "ami", nom = r.nom, zone = r.zone, id = r.id, muet = r.muet, heure = r.heure } end
    for _, id in ipairs(U.trie(R.demandes)) do l[#l + 1] = { genre = "demande", nom = R.demandes[id].nom, zone = R.demandes[id].zone, id = id } end
    for _, id in ipairs(U.trie(R.vus)) do
      if R.vus[id].nom and not R.amis[id] and not R.demandes[id] then l[#l + 1] = { genre = "vu", nom = R.vus[id].nom, zone = R.vus[id].zone, id = id, attend = R.vus[id].demande } end
    end
    return l
  end
  liste = E.liste({ ligne = function(e)
    local n = e.nom .. (e.zone ~= "" and e.zone and " (" .. e.zone .. ")" or "")
    if e.genre == "local" then return n, nil, L("cet ordinateur") end
    if e.genre == "ami" then return (e.muet and "! " or "") .. n, e.muet and "alerte" or nil, e.muet and L("muet, %s", e.heure or "-") or L("associé") end
    if e.genre == "demande" then return "! " .. n, "alerte", L("demande à s'associer") end
    return n, "doux", e.attend and L("en attente de réponse") or L("non associé")
  end })
  local function zone(s, e)
    if e.genre == "vu" or e.genre == "demande" then
      for i, t in ipairs(U.lignes(e.genre == "vu" and L("Cet ordinateur n'échange aucune donnée avec vous. L'autre écran devra accepter la demande.") or L("Une fois acceptée, chaque ordinateur voit les relevés de l'autre."), s.w)) do s:texte(0, i - 1, t, "doux") end
      return
    end
    local v = Us.vue(e.id)
    local m, t = v.en_marche()
    local en = v.energie()
    if e.muet then s:texte(0, 0, "! " .. (e.heure and L("Dernières données à %s", e.heure) or L("Aucune donnée reçue")), "alerte") end
    s:texte(0, 1, L("%d machines sur %d en marche", m, t)); s:droite(s.w, 1, U.pct((v.productivite())))
    s:texte(0, 2, L("énergie")); s:droite(s.w, 2, ("%s / %s MW"):format(U.nombre(en.conso), U.nombre(en.capacite)))
    local y = 4
    for _, p in ipairs(v.production()) do
      if y >= s.h then break end
      s:texte(0, y, (p.alerte and "! " or "") .. p.nom, p.alerte and "alerte" or nil)
      s:droite(s.w, y, U.nombre(p.parmin) .. " / min", p.alerte and "alerte" or nil)
      y = y + 1
    end
  end
  function a:dessiner(s)
    local v = Us.vue("tous")
    local m, t = v.en_marche()
    local e = v.energie()
    s:texte(0, 0, L("Toutes les zones"), "actif")
    s:texte(0, 1, L("machines en marche"), "doux")
    local h = s:gros(0, 2, m .. " / " .. t)
    local x = s.w // 2
    s:texte(x, 1, L("énergie"), "doux")
    s:gros(x, 2, ("%s / %s MW"):format(U.nombre(e.conso), U.nombre(e.capacite)))
    local y = 2 + h
    local absents = {}
    for _, r in ipairs(R.releves()) do if r.muet then absents[#absents + 1] = r.nom end end
    if #absents > 0 then s:texte(0, y, L("! Sans %s : pas de données récentes", table.concat(absents, ", ")), "alerte"); y = y + 1 end
    s:trait(0, y, s.w)
    y = y + 1
    if not R.carte then
      for i, l in ipairs(U.lignes(L("Pas de Network Card dans cet ordinateur. Ajoutez-en une pour relier d'autres ordinateurs."), s.w)) do s:texte(0, y, l, "doux"); y = y + 1 end
    end
    local l = donnees()
    local haut = math.min(#l + 1, math.max(3, (s.h - y) // 2))
    liste:dessiner(s, l, y, haut)
    y = y + haut
    local c = l[liste.i]
    local b = {}
    if c.genre == "vu" and not c.attend then b[1] = { L("Associer"), function() R.associer(c.id) end, "plein" }
    elseif c.genre == "demande" then b = { { L("Accepter"), function() R.accepter(c.id) end, "plein" }, { L("Refuser"), function() R.refuser(c.id) end } }
    elseif c.genre == "ami" then b[1] = { L("Retirer l'association"), function()
      B.confirmer(L("Réseau"), L("Ne plus échanger de données avec %s ?", c.nom), L("Retirer"), function() R.oublier(c.id) end) end }
    else b[1] = { L("Nommer cet ordinateur"), function() B.ouvrir("reglages") end } end
    y = s:boutons(0, y, b)
    if s.h - y > 2 then zone(s:partie(0, y, s.w, s.h - y), c) end
  end
  function a:touche(k) return liste:touche(k) end
  function a:molette(d) liste:molette(d) end
  function a:tic() -- le silence d'un ordinateur n'envoie pas de signal
    if systeme.noyau.ms() - dernier < 2000 then return false end
    dernier = systeme.noyau.ms()
    return true
  end
  return a
end
