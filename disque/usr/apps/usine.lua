local E, U = require("elements"), require("util")
local L, B, Us = systeme.L, systeme.bureau, systeme.usine
return function(f, args)
  local a = { signaux = { usine = true } }
  local filtre, vue_detail = nil, args.machine ~= nil
  local liste, details
  local function vue() return Us.vue("local") end
  local function donnees()
    local r = {}
    for _, m in ipairs(vue().machines()) do
      if not filtre or m.groupe == filtre then r[#r + 1] = m end
    end
    return r
  end
  liste = E.liste({
    ligne = function(m)
      local mal = m.etat == "arretee" or m.etat == "ralentie"
      return (mal and "! " or "") .. m.nom, mal and "alerte" or m.etat == "veille" and "doux" or nil,
        m.etat == "veille" and L("En veille") or m.parmin and U.nombre(m.parmin) .. " / min" or U.pct(m.prod)
    end,
    ouvrir = function() vue_detail = true end,
  })
  if args.machine then
    for i, m in ipairs(donnees()) do if m.id == args.machine then liste.i = i end end
  end

  local function recette(m)
    local l = {}
    for _, r in ipairs(Us.recettes(m.id)) do
      local s = {}
      for _, i in ipairs(r.detail.entrees) do s[#s + 1] = U.nombre(i.n) .. " " .. i.nom end
      l[#l + 1] = { nom = r.nom, detail = table.concat(s, ", ") }
    end
    B.choisir(L("Recette de %s", m.nom), l, function(e)
      B.confirmer(L("Changer de recette"), L("Passer %s à « %s » ? Les objets déjà dans la machine peuvent être déplacés ou perdus.", m.nom, e.nom), L("Changer"), function()
        Us.ordre(m.id, "recette", e.nom)
      end)
    end)
  end
  local function cadence(m)
    local b, c = Us.limites(m.id)
    b, c = math.ceil(b * 100 - 0.001), math.floor(c * 100 + 0.001)
    B.demander(L("Cadence de %s", m.nom), tostring(U.arrondir(m.cadence * 100)), function(t)
      local n = tonumber((t:gsub("[%s%%]", ""):gsub(",", ".")))
      if not n then B.prevenir(L("Un nombre est attendu"), true) return end
      Us.ordre(m.id, "cadence", n / 100)
    end, L("De %d à %d %%", b, c))
  end
  local function nommer(m)
    B.demander(L("Nom de la machine"), m.nom, function(n)
      B.demander(L("Groupe"), m.groupe or "", function(g) Us.renommer(m.id, n, g) end, L("Laisser vide pour aucun groupe"))
    end)
  end
  local function veille(ids, v) Us.ordre(ids, "veille", v) end
  local function du_groupe(g)
    local ids = {}
    for _, m in ipairs(vue().machines()) do if m.groupe == g then ids[#ids + 1] = m.id end end
    return ids
  end

  function details(s, m, retour)
    if not m then return end
    local y = 0
    s:texte(0, y, m.nom, "actif")
    if m.groupe then s:droite(s.w, y, m.groupe, "doux") end
    y = y + 1
    local mal = m.etat == "arretee" or m.etat == "ralentie"
    s:texte(0, y, (mal and "! " or "") .. L(systeme.etats[m.etat]) .. (m.cause and " : " .. L(m.cause) .. (m.manque and " " .. m.manque or "") or ""), mal and "alerte" or "texte")
    y = y + 2
    if s.riche and s.h >= 26 then
      s:anneau(0, y, s.w, 10, { { nom = L("productivité"), v = m.prod, c = mal and "alerte" or "actif" } }, U.pct(m.prod), L("productivité"))
      y = y + 11
    else
      s:texte(0, y, L("productivité"), "doux"); s:droite(s.w, y, U.pct(m.prod))
      s:barre(0, y + 1, s.w, m.prod, mal and "alerte" or "actif")
      y = y + 3
    end
    if m.reglable then
      s:texte(0, y, L("recette"), "doux"); s:droite(s.w, y, m.recette or L("Aucune recette")); y = y + 1
      if m.objet then s:texte(0, y, L("produit"), "doux"); s:droite(s.w, y, ("%s / %s par min"):format(U.nombre(m.parmin), U.nombre(m.prevu))); y = y + 1 end
    end
    s:texte(0, y, L("cadence"), "doux"); s:droite(s.w, y, U.pct(m.cadence)); y = y + 2
    local b = { { m.etat == "veille" and L("Remettre en marche") or L("Mettre en veille"), function() veille(m.id, m.etat ~= "veille") end, "plein" } }
    if m.reglable then b[#b + 1] = { L("Recette"), function() recette(m) end } end
    b[#b + 1] = { L("Cadence"), function() cadence(m) end }
    b[#b + 1] = { L("Nommer"), function() nommer(m) end }
    if m.groupe then
      b[#b + 1] = { L("Veille du groupe"), function() local i = du_groupe(m.groupe); B.confirmer(L("Groupe %s", m.groupe), L("Mettre %d machines en veille ?", #i), L("Mettre en veille"), function() veille(i, true) end) end }
      b[#b + 1] = { L("Marche du groupe"), function() veille(du_groupe(m.groupe), false) end }
    end
    if retour then b[#b + 1] = { L("Retour"), function() vue_detail = false end } end
    s:boutons(0, y, b)
  end

  local function entete(s, w)
    local p, n = vue().productivite()
    local m, t = vue().en_marche()
    s:texte(0, 0, L("%d machines sur %d en marche", m, t), "doux")
    s:droite(w, 0, U.pct(p))
    local g, vus = {}, {}
    for _, x in ipairs(vue().machines()) do if x.groupe and not vus[x.groupe] then vus[x.groupe] = true; g[#g + 1] = x.groupe end end
    if #g > 0 then
      s:bouton(0, 1, filtre and L("Groupe : %s", filtre) or L("Tous les groupes"), function()
        local l = { { nom = L("Tous les groupes") } }
        for _, x in ipairs(g) do l[#l + 1] = { nom = x, valeur = x } end
        B.choisir(L("Groupe"), l, function(e) filtre = e.valeur; f.salir() end)
      end)
      return 3
    end
    return 2
  end

  function a:dessiner(s)
    local l = donnees()
    if not Us.prets then s:texte(0, 0, L("Recherche des machines…"), "doux") return end
    local vide = L("Aucune machine sur ce réseau. Reliez-les à cet ordinateur avec des câbles réseau.")
    if s.w >= 80 then
      local w = s.w * 55 // 100
      local g = s:partie(0, 0, w, s.h)
      liste:dessiner(g, l, entete(g, w), nil, vide)
      details(s:partie(w + 2, 0, s.w - w - 2, s.h), l[liste.i])
    elseif vue_detail and l[liste.i] then details(s, l[U.borner(liste.i, 1, #l)], true)
    else liste:dessiner(s, l, entete(s, s.w), nil, vide) end
  end
  function a:touche(k)
    if vue_detail and f.surf and k.nom == "effacer" then vue_detail = false return true end
    return liste:touche(k)
  end
  function a:molette(d) liste:molette(d) end
  return a
end
