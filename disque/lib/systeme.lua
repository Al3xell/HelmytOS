-- Assemble l'OS : réglages, écran, services, puis boucle principale.
local U, F, N, J, L = require("util"), require("fichiers"), require("noyau"), require("journal"), require("langue")
local B, Us, R, A = require("bureau"), require("usine"), require("reseau"), require("alertes")
local K, D, P = require("clavier"), require("donnees"), require("plan")

local M = {
  version = "0.1.0", L = L, noyau = N, bureau = B, usine = Us, reseau = R, alertes = A, plan = P, journal = J,
  pct = U.pct, nombre = U.nombre, duree = U.duree, mesures = { appels = 0, ms = 0, images = 0 },
  etats = { marche = "En marche", ralentie = "Ralentie", arretee = "Arrêtée", veille = "En veille" },
}
systeme = M

local DEFAUTS = {
  langue = "fr", nom = "Ordinateur", zone = "", affichage = "poste", taille = 12, taille_murale = 20,
  decalage = 0, seuil_prod = 0.8, disposition = "accueil", ecran = "", adresse_maj = "",
}
local CHEMIN = "/etc/helmytos.conf"
local mode_dispo

function M.heure()
  local ok, t = pcall(computer.magicTime)
  if not ok or type(t) ~= "number" then return "--:--" end
  local m = (t // 60 + U.arrondir(M.reglages.decalage * 60)) % 1440
  return ("%02d:%02d"):format((m // 60) // 1, (m % 60) // 1)
end
J.heure, A.heure, R.heure = M.heure, M.heure, M.heure

local function ajuster_ecran()
  if not M.ecran or not M.ecran.riche then return end
  local mural = M.reglages.affichage == "mural" or mode_dispo == "mural"
  local t = U.arrondir(mural and M.reglages.taille_murale or M.reglages.taille)
  if M.ecran.demande ~= t then
    M.ecran.demande = t
    M.ecran:mesurer()
    B.tout_salir()
  end
end
function M.affichage(mode) mode_dispo = mode; ajuster_ecran() end

local function appliquer()
  R.nom, R.zone = M.reglages.nom, M.reglages.zone
  Us.seuil_prod = M.reglages.seuil_prod
end

function M.reglage(cle, v)
  M.reglages[cle] = v
  local ok, e = F.ecrire_table(CHEMIN, M.reglages)
  if not ok then B.prevenir(L("Enregistrement impossible : %s", tostring(e)), true) end
  if cle == "langue" then L.choisir(v) end
  appliquer()
  ajuster_ecran()
  if cle == "ecran" then M.choisir_ecran() end
  if cle == "nom" or cle == "zone" then R.saluer() end
  B.tout_salir()
end

function M.basculer(i)
  if not i.allume then Us.ordre(i.id, "interrupteur", true) return end
  B.confirmer(i.nom, L("Couper le courant ? Tout ce qui est derrière s'arrête, peut-être aussi cet ordinateur."), L("Couper"), function()
    Us.ordre(i.id, "interrupteur", false)
  end)
end

function M.redemarrer() pcall(J.vider); computer.reset() end

-- Écrans : ceux de l'ordinateur (Screen Driver), puis ceux du réseau.
function M.ecrans()
  local r = {}
  local ok, l = pcall(function() return computer.getPCIDevices(classes.FINComputerScreen) end)
  for i, e in ipairs(ok and l or {}) do r[#r + 1] = { id = "interne" .. i, nom = L("Écran de l'ordinateur"), objet = e } end
  ok, l = pcall(function() return component.findComponent(classes.Screen) end)
  for _, id in ipairs(ok and l or {}) do
    local e = component.proxy(id)
    if e then
      local n = e.nick
      r[#r + 1] = { id = id, nom = n and n ~= "" and n or L("Écran") .. " " .. id:sub(1, 4), objet = e }
    end
  end
  return r
end
function M.choisir_ecran()
  local l = M.ecrans()
  local e = l[1]
  for _, x in ipairs(l) do if x.id == M.reglages.ecran then e = x end end
  if e and M.gpu then
    M.gpu:bindScreen(e.objet)
    if M.ecran then M.ecran.blocs = nil end
    M.ecran_actuel = e.id
  end
  return e ~= nil
end

local function ouvrir_ecran()
  local t2 = computer.getPCIDevices(classes.FINComputerGPUT2)[1]
  M.gpu = t2 or computer.getPCIDevices(classes.GPUT1)[1]
  if not M.gpu then error("aucune carte graphique (GPU T1 ou T2) dans cet ordinateur", 0) end
  if not M.choisir_ecran() then error("aucun écran : ajoutez un Screen Driver, ou reliez un grand écran", 0) end
  M.ecran = t2 and require("ecran_t2").neuf(t2, U.arrondir(M.reglages.taille)) or require("ecran_t1").neuf(M.gpu)
  B.ecran = M.ecran
  event.listen(M.gpu)
end

B.indicateurs = function()
  local u, c = computer.getMemory()
  local r = { { M.heure() }, { L("mém. %s", U.pct(u / c)), u / c > 0.85 and "alerte" or nil, function() B.ouvrir("processus") end } }
  local n = #A.liste
  if n > 0 then r[#r + 1] = { "! " .. (n == 1 and L("1 alerte") or L("%d alertes", n)), "alerte", function() B.ouvrir("alertes") end } end
  r[#r + 1] = { M.reglages.nom, "doux" }
  return r
end

local function memoire()
  local u, c = computer.getMemory()
  B.memoire_pleine = u / c > 0.92
  if u / c > 0.85 then return { { cle = "memoire", texte = L("Mémoire utilisée à %s : fermez une application", U.pct(u / c)), grave = true } } end
  return {}
end

local ENTREES = {
  OnMouseDown = function(p, b) if type(p) == "number" then B.souris("bas", p, b) else B.souris("bas", M.ecran:cellule(p)) end end,
  OnMouseUp = function(p, b) if type(p) == "number" then B.souris("haut", p, b) else B.souris("haut", M.ecran:cellule(p)) end end,
  OnMouseWheel = function(p, d) local x, y = M.ecran:cellule(p); B.souris("molette", x, y, d) end,
  OnKeyDown = function(c, code, m) B.touche(K.touche(c, code, m)) end,
  OnKeyChar = function(c, m) local t = K.caractere(c, m); if t then B.texte(t) end end,
}

local function traiter(nom, emetteur, ...)
  if nom == "NetworkMessage" then R.recevoir(...)
  elseif nom == "ScreenSizeChanged" then M.ecran:mesurer(); B.tout_salir()
  elseif ENTREES[nom] and emetteur == M.gpu then
    local ok, e = pcall(ENTREES[nom], ...)
    if not ok then J.noter("erreur", nom .. " : " .. tostring(e)); B.sale = true end
  end
end

-- Un tour : un signal au plus, les tâches prêtes, puis l'image si besoin.
local barre, tic, image, taille = "", 0, 0, 0
function M.tour()
  local attente = math.min(N.tour(), 0.2)
  -- pause : durée minimale entre deux images, en ms. Le T1 ne redessine que ce qui change.
  local pause = M.ecran.pause
  if B.sale then attente = math.min(attente, math.max(0, (image + pause - N.ms()) / 1000)) end
  local e = table.pack(event.pull(attente))
  local n = 0
  while e[1] and n < 50 do
    traiter(table.unpack(e, 1, e.n))
    n = n + 1
    e = n < 50 and table.pack(event.pull(0)) or {}
  end
  local t = N.ms()
  if t - tic >= 200 then
    tic = t
    B.tic()
    -- La barre change chaque minute, ou avec la mémoire et les alertes.
    local s = D.texte(B.indicateurs(), true)
    if s ~= barre then barre = s; B.sale = true end
    if t - taille > 2000 then taille = t; if M.ecran:mesurer() then B.tout_salir() end end
  end
  if B.sale and t - image >= pause then
    local debut = N.ms()
    B.dessiner()
    image = N.ms()
    M.mesures.appels, M.mesures.ms, M.mesures.images = M.ecran.appels, image - debut, M.mesures.images + 1
  end
end

function M.preparer()
  for _, d in ipairs({ "/home", "/home/widgets", "/etc", "/var/log" }) do F.creer_dossier(d) end
  M.reglages = U.copie(DEFAUTS)
  local lus, err = F.lire_table(CHEMIN)
  for k, v in pairs(type(lus) == "table" and lus or {}) do
    if math.type(v) and math.type(DEFAUTS[k]) or type(v) == type(DEFAUTS[k]) then M.reglages[k] = v end
  end
  L.choisir(M.reglages.langue)
  appliquer()
  ouvrir_ecran()
  J.noter("systeme", "HelmytOS " .. M.version .. (M.ecran.riche and ", écran T2" or ", écran T1"))
  if not lus and err ~= "absent" then J.noter("alerte", "réglages illisibles : " .. tostring(err)) end

  Us.distants = R.releves
  R.local_ = function() return Us.releve end
  R.alertes_locales = function()
    local r = {}
    for _, a in ipairs(A.liste) do if not a.zone and not a.commune then r[#r + 1] = a end end
    return r
  end
  A.sources = { function() return A.du_releve(Us.releve, Us.seuils) end, R.alertes, P.alertes, memoire }

  R.plan = P
  P.demarrer(Us, R)
  Us.demarrer()
  R.demarrer()
  N.creer("alertes", function() while true do A.calculer(); N.dormir(1) end end, { protege = true, service = true })
  N.creer("journal", function() while true do N.dormir(5); J.vider() end end, { protege = true, service = true })
  for _, s in ipairs({ "usine", "alertes", "reseau", "widgets", "plan" }) do N.abonner(s, function() B.signal(s) end) end
  N.abonner("avis", function(t, a) B.prevenir(t, a) end)
  N.abonner("nouvelle_alerte", function(a)
    J.noter("alerte", (a.zone and a.zone .. " : " or "") .. a.texte)
    if a.grave then B.prevenir((a.zone and a.zone .. " : " or "") .. a.texte, true) end
  end)

  local f = { appli = "accueil", nu = true, espace = B.espaces[1] }
  f.salir = function() B.salir(f) end
  B.accueil = f
  local app = charger("/usr/apps/accueil.lua")(f, {})
  f.app = app
  f.p = N.creer("accueil", nil, { fenetre = f, protege = true, a_la_fin = function(p, e)
    -- L'accueil revient avec la disposition d'origine plutôt que de rester vide.
    J.noter("erreur", "accueil relancé")
    f.p = N.creer("accueil", nil, { protege = true, a_la_fin = p.a_la_fin })
    M.reglages.disposition = "accueil"
    f.app = charger("/usr/apps/accueil.lua")(f, {})
    B.salir(f)
  end })
  table.insert(B.espaces[1].f, 1, f)
  B.catalogue[#B.catalogue + 1] = { "personnaliser", "Personnaliser", 1, "modifier l'accueil" }
  local ouvrir = B.ouvrir
  function B.ouvrir(nom, ...)
    if nom == "personnaliser" then B.aller(1); f.app.personnaliser() return f end
    return ouvrir(nom, ...)
  end

  N.creer("démarrage", function()
    N.dormir(8)
    local m, mal = require("maj").confirmer()
    if m then J.noter("systeme", m); B.prevenir(m, mal) end
  end)
end

function M.lancer()
  M.preparer()
  while true do M.tour() end
end

return M
