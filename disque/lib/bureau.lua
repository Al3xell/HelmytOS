-- Bureau : espaces de travail, fenêtres en mosaïque, barre, lanceur, dialogues.
local N = require("noyau")
local S = require("surface")
local U = require("util")
local L = require("langue")
local J = require("journal")
local E = require("elements")
local M = { courant = 1, espaces = {}, calques = {}, avis = nil, applis = {}, ecran = nil, sale = true }

for i, e in ipairs({ "accueil", "usine", "code", "réseau" }) do
  M.espaces[i] = { nom = e, f = {}, choisi = 1, part = 0.55 }
end

-- Applications : nom affiché, espace d'origine, description.
M.catalogue = {
  { "usine", "Usine", 2, "machines et production" }, { "energie", "Énergie", 2, "circuits et batteries" },
  { "stocks", "Stocks", 2, "conteneurs et seuils" }, { "alertes", "Alertes", 2, "problèmes en cours" },
  { "planification", "Planification", 2, "objectifs de production" },
  { "reseau", "Réseau", 4, "ordinateurs associés" }, { "terminal", "Terminal", 3, "commandes" },
  { "fichiers", "Fichiers", 3, "disque" }, { "editeur", "Éditeur", 3, "scripts Lua" },
  { "processus", "Processus", 3, "mémoire et journal" }, { "reglages", "Réglages", 3, "langue, écran, ordinateur" },
}
local function fiche(nom) for _, c in ipairs(M.catalogue) do if c[1] == nom then return c end end end

function M.espace() return M.espaces[M.courant] end
function M.active()
  if #M.calques > 0 then return M.calques[#M.calques] end
  local e = M.espace()
  return e.f[e.choisi]
end

local function salir(f) f.surf = nil; M.sale = true end
M.salir = salir
function M.tout_salir()
  for _, e in ipairs(M.espaces) do for _, f in ipairs(e.f) do f.surf = nil end end
  for _, c in ipairs(M.calques) do c.surf = nil end
  M.dessin = (M.dessin or 0) + 1 -- périme aussi les dessins gardés par l'accueil
  M.sale = true
end

function M.aller(i)
  if M.espaces[i] then
    M.courant = i
    for _, f in ipairs(M.espace().f) do f.surf = nil end
    M.sale = true
  end
end

local ERREUR = {}
ERREUR.__index = ERREUR
function ERREUR:dessiner(s)
  s:texte(0, 0, "! " .. L("Cette application s'est arrêtée"), "alerte")
  local y = 2
  for _, l in ipairs(U.lignes(self.e, s.w)) do s:texte(0, y, l); y = y + 1 end
  s:boutons(0, y + 1, { { L("Relancer"), function() M.relancer(self.f) end, "plein" }, { L("Fermer"), function() M.fermer(self.f) end } })
end

local function lancer(f)
  f.focus = nil
  local p = N.creer(f.appli, nil, { fenetre = f, a_la_fin = function(p, e)
    if e then
      f.app = setmetatable({ e = e, f = f }, ERREUR)
      f.p = nil
      f.focus = nil
      f.surf = nil
      M.sale = true
    elseif p.tue then f.p = nil; M.fermer(f) end
  end })
  f.p = p
  local def = N.proteger(p, charger, "/usr/apps/" .. f.appli .. ".lua")
  if def then
    f.titre = fiche(f.appli) and L(fiche(f.appli)[2]) or f.appli
    local app = N.proteger(p, def, f, f.args or {})
    if app then f.app = app end
  end
  salir(f)
end

function M.relancer(f) f.app = nil; lancer(f) end

function M.ouvrir(nom, args, ici)
  if M.memoire_pleine and nom ~= "processus" then
    M.prevenir(L("Mémoire presque pleine : fermez une application d'abord"), true)
    return
  end
  local c = fiche(nom)
  local i = M.courant
  if i == 1 and not ici then i = c and c[3] or 2 end
  if not args then
    for k, f in ipairs(M.espaces[i].f) do
      if f.appli == nom then M.aller(i); M.espaces[i].choisi = k; M.sale = true; return f end
    end
  end
  local e = M.espaces[i]
  local f = { appli = nom, args = args, espace = e }
  function f.salir() salir(f) end
  function f.fermer() M.fermer(f) end
  table.insert(e.f, f)
  e.choisi = #e.f
  e.plein = false
  M.aller(i)
  lancer(f)
  return f
end

function M.fermer(f)
  f = f or M.active()
  if not f then return end
  if f.calque then
    for i, c in ipairs(M.calques) do if c == f then table.remove(M.calques, i) end end
    M.sale = true
    return
  end
  if f.nu then return end
  if f.app and f.app.avant_fermer and not f.force and f.p then
    if N.proteger(f.p, f.app.avant_fermer, f.app) == false then return end
  end
  for i, x in ipairs(f.espace.f) do if x == f then table.remove(f.espace.f, i) end end
  f.espace.choisi = U.borner(f.espace.choisi, 1, math.max(1, #f.espace.f))
  f.espace.plein = false
  if f.p then local p = f.p; f.p = nil; if f.app and f.app.fin then N.proteger(p, f.app.fin, f.app) end; N.finir(p) end
  for _, x in ipairs(f.espace.f) do x.surf = nil end
  M.sale = true
end

-- Dialogues -----------------------------------------------------------------
function M.calque(titre, w, h, app)
  local c = { calque = true, titre = titre, lw = w, lh = h, app = app }
  function c.salir() salir(c) end
  function c.fermer() M.fermer(c) end
  app.f = c
  M.calques[#M.calques + 1] = c
  M.sale = true
  return c
end

function M.demander(titre, valeur, f, aide)
  local champ = E.champ(valeur)
  local app = {}
  local function ok() app.f.fermer(); f(champ.t) end
  function app:dessiner(s)
    if aide then s:texte(0, 0, aide, "doux") end
    champ:dessiner(s, 0, 1, s.w)
    s:boutons(0, 3, { { L("Valider"), ok, "plein" }, { L("Annuler"), app.f.fermer } })
  end
  function app:texte(c) champ:texte(c) end
  function app:touche(k) if k.nom == "entree" then ok() return true end return champ:touche(k) end
  M.calque(titre, 60, 8, app)
end

function M.confirmer(titre, texte, action, f)
  local app = {}
  function app:dessiner(s)
    local y = 0
    for _, l in ipairs(U.lignes(texte, s.w)) do s:texte(0, y, l); y = y + 1 end
    s:boutons(0, y + 1, { { action, function() app.f.fermer(); f() end, "plein" }, { L("Annuler"), app.f.fermer } })
  end
  M.calque(titre, 60, 6 + #U.lignes(texte, 54), app)
end

-- l : liste de { nom, detail, valeur }
function M.choisir(titre, l, f)
  local app = {}
  local filtre = E.champ("")
  local liste = E.liste({ ligne = function(e) return e.nom, nil, e.detail end, ouvrir = function(e) app.f.fermer(); f(e) end })
  function app:dessiner(s)
    filtre:dessiner(s, 0, 0, s.w)
    local r = {}
    for _, e in ipairs(l) do if e.nom:lower():find(filtre.t:lower(), 1, true) then r[#r + 1] = e end end
    liste:dessiner(s, r, 2, s.h - 5, L("Aucun résultat"))
    s:boutons(0, s.h - 2, { { L("Annuler"), app.f.fermer } })
  end
  function app:texte(c) filtre:texte(c); liste.i = 1 end
  function app:touche(k) return liste:touche(k) or filtre:touche(k) end
  function app:molette(d) liste:molette(d) end
  M.calque(titre, 64, 22, app)
end

function M.lanceur()
  if M.calques[1] then return end
  local app = {}
  local champ = E.champ("")
  local liste = E.liste({ ligne = function(e) return e.nom, nil, e.detail end, ouvrir = function(e) app.f.fermer(); e.f() end })
  function app:dessiner(s)
    s:texte(0, 0, L("Application, fichier ou commande"), "doux")
    champ:dessiner(s, 0, 1, s.w)
    local r = {}
    local q = champ.t:lower()
    for _, c in ipairs(M.catalogue) do
      if q == "" or L(c[2]):lower():find(q, 1, true) or c[1]:find(q, 1, true) then
        r[#r + 1] = { nom = L(c[2]), detail = L(c[4]), f = function() M.ouvrir(c[1]) end }
      end
    end
    if q ~= "" then
      local F = require("fichiers")
      for _, f in ipairs(F.liste("/home") or {}) do
        if not f.dossier and f.nom:lower():find(q, 1, true) then
          r[#r + 1] = { nom = f.nom, detail = L("fichier"), f = function() M.ouvrir("editeur", { chemin = "/home/" .. f.nom }) end }
        end
      end
      if F.existe("/bin/" .. (q:match("^%S+") or "") .. ".lua") then
        r[#r + 1] = { nom = champ.t, detail = L("commande"), f = function() M.ouvrir("terminal", { commande = champ.t }) end }
      end
    end
    liste:dessiner(s, r, 3, s.h - 6, L("Aucun résultat"))
    s:boutons(0, s.h - 2, { { L("Fermer"), app.f.fermer } })
  end
  function app:texte(c) champ:texte(c); liste.i = 1 end
  function app:touche(k) return liste:touche(k) or champ:touche(k) end
  function app:molette(d) liste:molette(d) end
  M.calque(L("Lanceur"), 70, 20, app)
end

function M.prevenir(texte, alerte)
  M.avis = { t = texte, alerte = alerte, fin = N.ms() + (alerte and 8000 or 4000) }
  M.sale = true
end

-- Dispositions des fenêtres -------------------------------------------------
-- Une principale à gauche, les autres empilées à droite.
function M.places(e)
  local w, h = M.ecran.w, M.ecran.h - 2
  local n = #e.f
  local r = {}
  if n == 0 then return r end
  if e.plein or n == 1 then r[e.plein and e.choisi or 1] = { 0, 2, w, h } return r end
  local a = U.borner(U.arrondir(w * e.part), 24, w - 24)
  r[1] = { 0, 2, a, h }
  local y = 0
  for i = 2, n do
    local b = U.arrondir(h * (i - 1) / (n - 1))
    r[i] = { a, 2 + y, w - a, b - y }
    y = b
  end
  return r
end

local function dessiner_app(f, s)
  if not f.app then return end
  if f.p then N.proteger(f.p, f.app.dessiner, f.app, s) else f.app:dessiner(s) end
end

local function composer(f, x, y, w, h, choisi)
  local function faire()
    local s = S.neuve(M.ecran.w, M.ecran.h, { riche = M.ecran.riche, focus = f.focus })
    local z = s
    if f.nu then z = s:partie(x, y, w, h)
    else z = s:cadre(x, y, w, h, f.titre or f.appli, choisi and "actif" or "normal", function() M.fermer(f) end) end
    local app = f.app
    dessiner_app(f, z)
    return s, app == f.app
  end
  local s, bon = faire()
  if not bon then s = faire() end
  s.r.ordres.place = { x, y, w, h }
  f.surf, f.place, f.actif = s, { x, y, w, h }, choisi
end

local function barre()
  local s = S.neuve(M.ecran.w, M.ecran.h, { riche = M.ecran.riche })
  local w = s.w
  s:fond(0, 0, w, 1, "fond")
  local x = 0
  for i, e in ipairs(M.espaces) do
    local n = " " .. i .. " " .. L(e.nom) .. " "
    s:texte(x, 0, n, i == M.courant and "encre" or "doux", i == M.courant and "actif" or "fond")
    s:zone(x, 0, U.len(n), 1, function() M.aller(i) end, { souris = true })
    x = x + U.len(n)
  end
  local n = " " .. L("Menu") .. " "
  s:texte(x + 1, 0, n, "actif", "fond")
  s:zone(x + 1, 0, U.len(n), 1, M.lanceur, { souris = true })
  x = x + 1 + U.len(n)
  local d = w - 1
  for _, i in ipairs(M.indicateurs()) do
    local l = U.len(i[1])
    if d - l < x + 1 then break end
    s:droite(d, 0, i[1], i[2] or "texte", "fond")
    if i[3] then s:zone(d - l, 0, l, 1, i[3], { souris = true }) end
    d = d - l - 2
  end
  if M.avis then
    local t = (M.avis.alerte and "! " or "") .. M.avis.t
    s:texte(1, 1, U.couper(" " .. t .. " ", w - 2), "encre", M.avis.alerte and "alerte" or "actif")
  end
  s.r.ordres.place = { 0, 0, w, 2 }
  M.surf_barre = s
  return s
end
M.indicateurs = function() return {} end

function M.dessiner()
  if not M.sale then return false end
  M.sale = false
  local e = M.espace()
  local couches = { barre().r.ordres }
  local places = M.places(e)
  for i, f in ipairs(e.f) do
    local p = places[i]
    if p then
      local choisi = i == e.choisi and #M.calques == 0
      local q = f.place
      if not f.surf or not q or q[1] ~= p[1] or q[2] ~= p[2] or q[3] ~= p[3] or q[4] ~= p[4] or f.actif ~= choisi then
        composer(f, p[1], p[2], p[3], p[4], choisi)
      end
      couches[#couches + 1] = f.surf.r.ordres
    end
  end
  if #e.f == 0 then
    local s = S.neuve(M.ecran.w, M.ecran.h, { riche = M.ecran.riche })
    local z = s:cadre(0, 2, s.w, s.h - 2, L(e.nom), "normal")
    z:texte(0, 0, L("Cet espace est vide."))
    z:boutons(0, 2, { { L("Ouvrir une application"), M.lanceur, "plein" } })
    s.r.ordres.place = { 0, 2, s.w, s.h - 2 }
    M.surf_vide = s
    couches[#couches + 1] = s.r.ordres
  else M.surf_vide = nil end
  for _, c in ipairs(M.calques) do
    local w, h = math.min(c.lw, M.ecran.w - 2), math.min(c.lh, M.ecran.h - 3)
    if not c.surf then composer(c, (M.ecran.w - w) // 2, 2 + (M.ecran.h - 2 - h) // 2, w, h, true) end
    couches[#couches + 1] = c.surf.r.ordres
  end
  M.ecran:afficher(couches)
  return true
end

-- Entrées -------------------------------------------------------------------
local function zone_sous(s, x, y)
  local z = s and s.r.zones or {}
  for i = #z, 1, -1 do
    local a = z[i]
    if x >= a[1] and y >= a[2] and x < a[3] and y < a[4] then return a end
  end
end

local function dans(f, nom, ...)
  if not f.app or not f.app[nom] then return end
  salir(f)
  if f.p then return N.proteger(f.p, f.app[nom], f.app, ...) end
  return f.app[nom](f.app, ...)
end

local function activer(f, z)
  salir(f)
  if f.p then N.proteger(f.p, z[5]) else z[5]() end
end

local function sous(x, y)
  if #M.calques > 0 then return M.calques[#M.calques] end
  local e = M.espace()
  for i, p in pairs(M.places(e)) do
    if x >= p[1] and y >= p[2] and x < p[1] + p[3] and y < p[2] + p[4] then return e.f[i], i end
  end
end

function M.souris(genre, x, y, d)
  if genre == "bas" and #M.calques == 0 then
    local z = zone_sous(M.surf_barre, x, y)
    if z then z[5](); M.sale = true; return end
    if M.surf_vide then z = zone_sous(M.surf_vide, x, y); if z then z[5]() end return end
  end
  local f, i = sous(x, y)
  if not f then return end
  if genre == "molette" then dans(f, "molette", d) return end
  if genre == "bas" then
    if i and M.espace().choisi ~= i then M.espace().choisi = i; M.sale = true end
    f.focus = nil
    local z = zone_sous(f.surf, x, y)
    if z then activer(f, z) return end
  end
  if f.app and f.app.souris and f.place then dans(f, "souris", genre, x - f.place[1], y - f.place[2]) end
end

local RACCOURCIS = {
  a = nil,
  d = function() M.lanceur() end,
  t = function() M.ouvrir("terminal") end,
  q = function() M.fermer() end,
  f = function() local e = M.espace(); e.plein = not e.plein; M.tout_salir() end,
}
local function deplacer(sens, porter)
  local e = M.espace()
  local n = #e.f
  if n < 2 then return end
  local j = (e.choisi - 1 + sens) % n + 1
  if porter then e.f[e.choisi], e.f[j] = e.f[j], e.f[e.choisi] end
  e.choisi = j
  M.sale = true
end

function M.touche(k)
  if k.alt and not k.ctrl then
    local n = tonumber(k.nom)
    if n and M.espaces[n] then
      if k.maj then
        local f = M.active()
        if f and not f.calque and not f.nu and n ~= 1 and n ~= M.courant then
          local e = f.espace
          for i, x in ipairs(e.f) do if x == f then table.remove(e.f, i) end end
          e.choisi = math.max(1, math.min(e.choisi, #e.f))
          f.espace = M.espaces[n]
          table.insert(f.espace.f, f)
          f.espace.choisi = #f.espace.f
          M.aller(n)
        end
      elseif #M.calques == 0 then M.aller(n) end
      return
    end
    if RACCOURCIS[k.nom] then RACCOURCIS[k.nom]() return end
    if k.nom == "gauche" or k.nom == "haut" then deplacer(-1, k.maj) return end
    if k.nom == "droite" or k.nom == "bas" then deplacer(1, k.maj) return end
    if k.nom == "pagehaut" or k.nom == "pagebas" then
      local e = M.espace()
      e.part = U.borner(e.part + (k.nom == "pagehaut" and 0.05 or -0.05), 0.25, 0.75)
      M.sale = true
      return
    end
  end
  if k.nom == "echap" and #M.calques > 0 then M.fermer(M.calques[#M.calques]) return end
  local f = M.active()
  if not f then
    if k.nom == "entree" then M.lanceur() end
    return
  end
  if k.nom == "tab" and not (f.app and f.app.garde_tab) then
    local n = f.surf and f.surf.r.n or 0
    if n > 0 then f.focus = ((f.focus or (k.maj and 1 or 0)) - 1 + (k.maj and -1 or 1)) % n + 1 end
    salir(f)
    return
  end
  if k.nom == "entree" and f.focus and f.surf then
    for _, z in ipairs(f.surf.r.zones) do if z.n == f.focus then activer(f, z) return end end
  end
  if dans(f, "touche", k) then f.focus = nil end
end

function M.texte(c)
  local f = M.active()
  if f then f.focus = nil; dans(f, "texte", c) end
end

-- Prévient les applications qui ont demandé ce signal.
function M.signal(nom)
  for i, e in ipairs(M.espaces) do
    for _, f in ipairs(e.f) do
      if f.app and f.app.signaux and f.app.signaux[nom] then
        f.surf = nil
        if i == M.courant then M.sale = true end
      end
    end
  end
  for _, c in ipairs(M.calques) do if c.app.signaux and c.app.signaux[nom] then salir(c) end end
end

-- Appelé 5 fois par seconde environ.
function M.tic()
  if M.avis and N.ms() > M.avis.fin then M.avis = nil; M.sale = true end
  for i, e in ipairs(M.espaces) do
    for _, f in ipairs({ table.unpack(e.f) }) do
      if f.app and f.app.tic and f.p then
        if N.proteger(f.p, f.app.tic, f.app, i == M.courant) then f.surf = nil; if i == M.courant then M.sale = true end end
      end
    end
  end
end

return M
