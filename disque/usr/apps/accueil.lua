-- Accueil : widgets sur grille, et mode Personnaliser.
local W, U, D, E, F = require("widgets"), require("util"), require("donnees"), require("elements"), require("fichiers")
local N, L = systeme.noyau, systeme.L
local PANNEAU = 44

return function(f, args)
  local a = { edition = false, signaux = { widgets = true } }
  local dispo, etats, prochain = nil, {}, 0
  local avant, histoire = nil, {}
  local choisi, page, taille, champs, porte
  local liste

  local function etat(w)
    local e = etats[w]
    if not e then e = { w = w }; etats[w] = e; W.actualiser(e, systeme.usine.vue(W.reglages(w).ordinateur)) end
    return e
  end
  local function ouvrir(nom)
    a.nom = nom
    dispo = W.lire_disposition(nom)
    etats, choisi, page, histoire = {}, nil, "liste", {}
    avant = U.copie(dispo)
    systeme.affichage(dispo.mural and "mural" or nil)
    f.salir()
  end
  a.ouvrir_disposition = ouvrir
  local function modifier(g)
    histoire[#histoire + 1] = D.texte(dispo, true)
    if #histoire > 30 then table.remove(histoire, 1) end
    g()
    etats = {}
    f.salir()
  end
  local function defaire()
    local h = table.remove(histoire)
    if h then dispo = D.lire(h); choisi, page, etats = nil, "liste", {} ; f.salir() end
  end
  local function bouger(w, x, y)
    local tw, th = W.taille(w)
    if (x ~= w.x or y ~= w.y) and W.libre(dispo, x, y, tw, th, w) then
      modifier(function() w.x, w.y = x, y end)
      return true
    end
  end
  -- Cherche dans une direction la première place libre, en sautant par-dessus les autres.
  local function pousser(w, dx, dy)
    for i = 1, 12 do if bouger(w, w.x + dx * i, w.y + dy * i) then return end end
    systeme.bureau.prevenir(L("Pas de place libre de ce côté"), true)
  end
  local function choisir(w) choisi = w; page = w and "reglages" or "liste"; f.salir() end
  local function retirer(w)
    modifier(function() for i, x in ipairs(dispo.widgets) do if x == w then table.remove(dispo.widgets, i) break end end end)
    choisir(nil)
  end
  local function ajouter(id, t, reglages)
    local x, y = W.place(dispo, t)
    if not x then
      local autre
      for _, u in ipairs(W.defs[id].tailles) do if u ~= t and W.place(dispo, u) then autre = u end end
      systeme.bureau.prevenir(autre and L("Pas de place : essayez la taille %s", L(W.NOMS_TAILLES[autre]))
        or L("Pas de place : retirez un widget ou créez une disposition"), true)
      return
    end
    local w = { widget = id, x = x, y = y, taille = t, reglages = reglages and U.copie(reglages) or {} }
    modifier(function() dispo.widgets[#dispo.widgets + 1] = w end)
    choisir(w)
  end
  local function enregistrer()
    local ok, e = W.ecrire_disposition(a.nom, dispo)
    if not ok then systeme.bureau.prevenir(L("Enregistrement impossible : %s", tostring(e)), true) return end
    systeme.reglage("disposition", a.nom)
    a.edition = false
    avant = U.copie(dispo)
    choisi = nil
    systeme.affichage(dispo.mural and "mural" or nil)
    systeme.bureau.prevenir(L("Disposition enregistrée"))
    f.salir()
  end
  local function annuler() dispo = U.copie(avant); a.edition = false; choisi, etats, histoire = nil, {}, {}; f.salir() end
  local function changer(nom)
    local function aller() ouvrir(nom); systeme.reglage("disposition", nom) end
    if #histoire > 0 then systeme.bureau.confirmer(L("Disposition"), L("Les changements non enregistrés seront perdus."), L("Continuer"), aller) else aller() end
  end
  local function nouvelle()
    systeme.bureau.demander(L("Nouvelle disposition"), "", function(n)
      n = n:gsub("[^%w%-_ éèêàâùûîïôç]", "")
      if n == "" then return end
      if F.existe("/etc/dispositions/" .. n .. ".conf") or W.FOURNIES[n] then systeme.bureau.prevenir(L("Ce nom existe déjà"), true) return end
      W.ecrire_disposition(n, { widgets = {} })
      changer(n)
    end, L("Nom"))
  end

  function a.personnaliser()
    W.charger()
    etats = {}
    a.edition, page, choisi, histoire = true, "liste", nil, {}
    avant = U.copie(dispo)
    f.salir()
  end

  local function choix_reglage(r, w)
    local function mettre(v) modifier(function() w.reglages = w.reglages or {}; w.reglages[r.id] = v end) end
    local v = systeme.usine.vue(r.type == "objet" and "tous" or "local")
    local l = {}
    if r.type == "objet" then
      local vus = {}
      for o, n in pairs(v.stocks()) do vus[o] = U.nombre(n) end
      for _, p in ipairs(v.production()) do vus[p.nom] = vus[p.nom] or U.nombre(p.parmin) .. " / min" end
      for _, o in ipairs(U.trie(vus)) do l[#l + 1] = { nom = o, detail = vus[o], valeur = o } end
    elseif r.type == "machine" then
      for _, m in ipairs(v.machines()) do l[#l + 1] = { nom = m.nom, detail = m.recette, valeur = m.id } end
    elseif r.type == "interrupteur" then
      for _, m in ipairs(v.interrupteurs()) do l[#l + 1] = { nom = m.nom, valeur = m.id } end
    elseif r.type == "ordinateur" then
      l = { { nom = L("Cet ordinateur"), valeur = "local" }, { nom = L("Tous"), valeur = "tous" } }
      for _, x in ipairs(systeme.reseau.releves()) do l[#l + 1] = { nom = x.nom, valeur = x.id } end
    elseif r.type == "choix" then
      for _, c in ipairs(r.choix or {}) do l[#l + 1] = { nom = L(c), valeur = c } end
    elseif r.type == "oui_non" then l = { { nom = L("Oui"), valeur = true }, { nom = L("Non"), valeur = false } }
    else
      systeme.bureau.demander(L(r.nom or r.id), tostring(W.reglages(w)[r.id] or ""), function(t)
        if r.type == "nombre" then
          local n = tonumber((t:gsub("%s", ""):gsub(",", ".")))
          if not n then systeme.bureau.prevenir(L("Un nombre est attendu"), true) return end
          t = math.tointeger(n) or n
        end
        mettre(t)
      end)
      return
    end
    systeme.bureau.choisir(L(r.nom or r.id), l, function(e) mettre(e.valeur) end)
  end
  local function valeur_reglage(r, v)
    if v == nil then return L("à choisir") end
    if r.type == "ordinateur" then
      if v == "local" then return L("Cet ordinateur") elseif v == "tous" then return L("Tous") end
      return systeme.reseau.amis[v] and systeme.reseau.amis[v].nom or L("à choisir")
    elseif r.type == "machine" then local m = systeme.usine.vue().machine(v); return m and m.nom or L("machine introuvable")
    elseif r.type == "interrupteur" then
      for _, i in ipairs(systeme.usine.vue().interrupteurs()) do if i.id == v then return i.nom end end
      return L("interrupteur introuvable")
    elseif r.type == "oui_non" then return v and L("Oui") or L("Non")
    elseif type(v) == "number" then return U.nombre(v) end
    return L(tostring(v))
  end

  local function panneau(s)
    if page == "liste" then
      local l = {}
      for _, id in ipairs(U.trie(W.defs, function(x, y) return L(W.defs[x].nom) < L(W.defs[y].nom) end)) do l[#l + 1] = W.defs[id] end
      liste = liste or E.liste({
        ligne = function(d) return L(d.nom), d.erreur and "alerte" or nil, d.erreur and "!" or L(d.description or "") end,
        ouvrir = function(d) taille = d.tailles[1]; ajouter(d.id, taille) end,
      })
      s:texte(0, 0, L("Choisissez, puis Entrée :"), "doux")
      liste:dessiner(s, l, 1, math.max(3, s.h - 5))
      s:boutons(0, s.h - 3, { { L("Ajouter"), function() liste.ouvrir(liste:choisi()) end, "plein" } })
      return
    end
    local w = choisi
    local d = W.defs[w.widget] or { nom = w.widget, tailles = { w.taille } }
    local y = 0
    local v = W.reglages(w)
    for _, r in ipairs(d.reglages or {}) do
      if y > s.h - 8 then break end
      s:texte(0, y, L(r.nom or r.id), "doux")
      local ici = s:zone(0, y + 1, s.w, 1, function() choix_reglage(r, w) end)
      s:texte(0, y + 1, U.remplir(" " .. valeur_reglage(r, v[r.id]), s.w), ici and "encre" or "texte", ici and "texte" or "piste")
      y = y + 2
    end
    y = y + 1
    if #d.tailles > 1 then
      s:texte(0, y, L("Taille"), "doux")
      local b = {}
      for _, t in ipairs(d.tailles) do
        b[#b + 1] = { L(W.NOMS_TAILLES[t]), function()
          local dims = W.TAILLES[t]
          if t == w.taille then return end
          if W.libre(dispo, w.x, w.y, dims[1], dims[2], w) then modifier(function() w.taille = t end) return end
          systeme.bureau.prevenir(L("Pas assez de place ici pour cette taille"), true)
        end, t == w.taille and "plein" or nil }
      end
      y = s:boutons(0, y + 1, b) + 1
    end
    s:boutons(0, y, { { L("Terminé"), function() choisir(nil) end, "plein" },
      { L("Dupliquer"), function() ajouter(w.widget, w.taille, w.reglages) end },
      { L("Retirer"), function() retirer(w) end } })
  end

  -- Dessine un widget dans un bloc, gardé tant que rien ne change pour lui.
  local function poser(s, w, style)
    local e, r = etat(w), s.r
    local cle = table.concat({ s.ox, s.oy, s.w, s.h, style, systeme.bureau.dessin or 0 }, " ")
    local g = e.garde
    local focus = r.focus and r.focus - r.n
    if not g or g.cle ~= cle or g.sig ~= e.sig or g.def ~= W.defs[w.widget] or focus and focus >= 1 and focus <= g.n then
      local z = require("surface").neuve(s.w, s.h, { riche = s.riche, focus = focus })
      z.ox, z.oy, z.x0, z.y0, z.x1, z.y1 = s.ox, s.oy, s.x0, s.y0, s.x1, s.y1
      W.dessiner(z, e, style)
      local tw, th = W.taille(w)
      local cx, cy, cw, ch = W.cases(s.w, s.h, w.x, w.y, tw, th)
      g = { cle = cle, sig = e.sig, def = W.defs[w.widget], n = z.r.n, zones = z.r.zones,
        bloc = { "bloc", s.ox + cx, s.oy + cy, cw, ch, z.r.ordres } }
      e.garde = not (focus and focus >= 1 and focus <= g.n) and g or nil
    end
    s:ordre(g.bloc)
    -- Les zones des widgets ne servent pas en édition.
    if a.edition then return end
    for _, z in ipairs(g.zones) do
      r.zones[#r.zones + 1] = { z[1], z[2], z[3], z[4], function() e.garde = nil; z[5]() end, n = z.n and r.n + z.n }
    end
    r.n = r.n + g.n
  end

  function a:dessiner(s)
    if not a.edition then
      for _, w in ipairs(dispo.widgets) do poser(s, w, "normal") end
      if #dispo.widgets == 0 then
        local z = s:cadre(0, 0, s.w, s.h, L("accueil : %s", systeme.reglages.nom))
        z:texte(0, 0, L("Cette disposition est vide."))
        z:boutons(0, 2, { { L("Ajouter un widget"), a.personnaliser, "plein" } })
      end
      return
    end
    local gw, gh = s.w - math.min(PANNEAU, s.w // 2), s.h - 5
    a.gw, a.gh = gw, gh
    local g = s:partie(0, 0, gw, gh)
    for y = 0, W.LIGNES - 1 do
      for x = 0, W.COLS - 1 do
        if W.libre(dispo, x, y, 1, 1) then
          local cx, cy, cw, ch = W.cases(gw, gh, x, y, 1, 1)
          if ch > 1 then g:fond(cx, cy, cw - 1, ch - 1, "piste") else g:texte(cx, cy, "·", "trait", "fond") end
        end
      end
    end
    for _, w in ipairs(dispo.widgets) do poser(g, w, w == choisi and "actif" or "normal") end
    local p = s:cadre(gw, 0, s.w - gw, s.h, page == "liste" and L("ajouter un widget") or L("réglages : %s", L((W.defs[choisi.widget] or { nom = choisi.widget }).nom)), "actif")
    panneau(p)
    local bas = s:partie(1, gh, gw - 2, 5)
    s:fond(0, gh, gw, 5, "fond")
    local b = {}
    for _, n in ipairs(W.dispositions()) do b[#b + 1] = { W.FOURNIES[n] and L(n) or n, function() if n ~= a.nom then changer(n) end end, n == a.nom and "plein" or nil } end
    b[#b + 1] = { L("Nouvelle"), nouvelle }
    local y = bas:boutons(0, 0, b)
    bas:boutons(0, y, { { L("Enregistrer"), enregistrer, "plein" }, { L("Annuler tout"), annuler }, { L("Défaire"), defaire },
      { dispo.mural and L("Taille murale : oui") or L("Taille murale : non"), function() modifier(function() dispo.mural = not dispo.mural or nil end) end } })
  end

  local function case_sous(x, y)
    if not a.gw or x < 0 or y < 0 or x >= a.gw or y >= a.gh then return end
    return x * W.COLS // a.gw, y * W.LIGNES // a.gh
  end
  function a:souris(genre, x, y)
    if not a.edition then return end
    local cx, cy = case_sous(x, y)
    if not cx then if genre == "haut" then porte = nil end return end
    if genre == "bas" then
      for _, w in ipairs(dispo.widgets) do
        local tw, th = W.taille(w)
        if cx >= w.x and cy >= w.y and cx < w.x + tw and cy < w.y + th then
          porte = { w = w, dx = cx - w.x, dy = cy - w.y }
          choisir(w)
          return
        end
      end
      choisir(nil)
    elseif genre == "haut" and porte then
      local p = porte
      porte = nil
      local x2, y2 = cx - p.dx, cy - p.dy
      if (x2 ~= p.w.x or y2 ~= p.w.y) and not bouger(p.w, x2, y2) then systeme.bureau.prevenir(L("La place n'est pas libre"), true) end
    end
  end
  function a:molette(d) if a.edition and page == "liste" and liste then liste:molette(d) end end
  function a:touche(k)
    if not a.edition then return false end
    if page == "reglages" and choisi then
      local v = ({ gauche = { -1, 0 }, droite = { 1, 0 }, haut = { 0, -1 }, bas = { 0, 1 } })[k.nom]
      if v then pousser(choisi, v[1], v[2]) return true end
      if k.nom == "suppr" then retirer(choisi) return true end
      return false
    end
    if k.ctrl and k.nom == "z" then defaire() return true end
    return liste and liste:touche(k)
  end
  function a:tic(visible)
    if not visible or N.ms() < prochain then return false end
    prochain = N.ms() + 1000
    local change = false
    for _, w in ipairs(dispo.widgets) do
      local e = etats[w]
      if e and W.actualiser(e, systeme.usine.vue(W.reglages(w).ordinateur)) then change = true end
    end
    return change
  end

  W.charger()
  ouvrir(systeme.reglages.disposition or "accueil")
  return a
end
