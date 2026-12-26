local test, egal, demarrer, voit, voit_pas, sain, image = T.test, T.egal, T.demarrer, T.voit, T.voit_pas, T.sain, T.image
local function d(o) return Sim.brut[o] end
local function pres(a, b, m) if math.abs(a - b) > 0.01 then error((m or "") .. " attendu : " .. b .. ", reçu : " .. a, 2) end end
local function nomme(n) return { ["/etc/ficsitos.conf"] = ('{ nom = "%s" }'):format(n) } end
local function lier(a, b, na, nb)
  a.G.systeme.bureau.ouvrir("reseau"); b.G.systeme.bureau.ouvrir("reseau"); Sim.avancer(1)
  a:cliquer(nb); a:cliquer("Associer"); Sim.avancer(1); b:cliquer("! " .. na); b:cliquer("Accepter"); Sim.avancer(10)
end
local function objectif(p, o) for _, e in ipairs(p.G.systeme.plan.etat().liste) do if e.nom == o then return e end end end

test("flux : entrées, sorties secondaires, boost et veille", function()
  local u = Sim.usine()
  local r = Sim.recette("Recyclage", 6, { { "Vis", 10 } }, { { "Fil", 1 }, { "Résidu", 3 } })
  local m = Sim.machine({ nom = "Recycleur", recette = r, circuit = u.circuit, prod = 0.5, cadence = 2 }); d(m).currentProductionBoost = 2
  u.acteurs[#u.acteurs + 1] = m
  local p = demarrer("T2", { usine = u })
  local f = p.G.systeme.usine.vue("tous").flux()
  pres(f["Résidu"].produit, 3 * 10 * 2 * 2 * 0.5, "sortie secondaire"); pres(f["Résidu"].prevu, 120)
  pres(f.Vis.produit, 40 * 0.98); pres(f.Vis.consomme, 25 * 4 * 0.91 + 10 * 10 * 2 * 0.5, "le boost ne change pas l'entrée")
  pres(f["Tige de fer"].produit, 15 * 0.94); pres(f["Tige de fer"].veille, 15); pres(f["Tige de fer"].prevu, 15)
  local vu; for _, x in ipairs(p.G.systeme.usine.vue().production()) do if x.nom == "Résidu" then vu = x.parmin end end
  pres(vu, 60); sain(p)
end)

for _, g in ipairs({ "T2", "T1" }) do
  test("planification : ajouter, lire l'écart, modifier, retirer, " .. g, function()
    local p = demarrer(g)
    p.G.systeme.bureau.ouvrir("planification"); Sim.avancer(0.3); voit(p, "Aucun objectif")
    p:cliquer("Ajouter un objectif"); p:taper("plaque"); p:touche("entree"); voit(p, "Objectif pour Plaque de fer")
    p:taper("abc"); p:touche("entree"); voit(p, "plus grand que zéro"); egal(objectif(p, "Plaque de fer"), nil)
    p:cliquer("Ajouter un objectif"); p:taper("plaque"); p:touche("entree"); p:taper("40"); p:touche("entree"); Sim.avancer(0.5)
    -- 2 machines de 20 par min, à 100 % et 42 %.
    voit(p, "28,4 / 40"); voit(p, "-11,6"); voit(p, "Assez de machines"); voit(p, "71 %"); voit(p, "Plaques 2"); voit(p, "Sortie pleine")
    p:cliquer("Modifier"); for _ = 1, 3 do p:touche("effacer") end p:taper("100"); p:touche("entree"); Sim.avancer(0.5)
    voit(p, "environ 3 à 100"); image(p, "planification-" .. g)
    p:cliquer("Modifier"); for _ = 1, 3 do p:touche("effacer") end p:taper("28,4"); p:touche("entree"); Sim.avancer(0.5)
    voit(p, "Production suffisante"); voit(p, "Objectifs tenus : 1 sur 1"); sain(p)
    p:allumer(); Sim.avancer(3); p.G.systeme.bureau.ouvrir("planification"); Sim.avancer(0.3); voit(p, "28,4 / 28,4")
    p:cliquer("Retirer"); p:cliquer("Retirer", true); Sim.avancer(0.5); voit(p, "Aucun objectif"); sain(p)
  end)
end

test("planification : veille, objet absent, consommation interne", function()
  local p = demarrer("T2")
  local P = p.G.systeme.plan
  assert(P.fixer("Plastique", 10)); egal(objectif(p, "Plastique").etat, "absent")
  assert(P.fixer("Rotor", 3)); egal(objectif(p, "Rotor").etat, "tenu")
  d(p.u.vis2).recette = p.u.recettes.tige; d(p.u.vis2).standby = true; Sim.avancer(4)
  local e = objectif(p, "Vis") egal(e, nil)
  assert(P.fixer("Vis", 1)); e = objectif(p, "Vis"); pres(e.net, 40 * 0.98 - 100 * 0.91); egal(e.etat, "capacite"); egal(e.ajouter, 2)
  assert(P.fixer("Plaque de fer", 38)); d(p.u.plein).standby = true; Sim.avancer(4); egal(objectif(p, "Plaque de fer").etat, "veille")
  egal(P.fixer("Vis", -1), nil); egal(P.fixer("Vis", 1e9), nil); egal(P.fixer("", 3), nil); sain(p)
end)

test("planification : alerte après un délai seulement, puis ouverture", function()
  local p = demarrer("T2")
  local function alerte() for _, a in ipairs(p.G.systeme.alertes.liste) do if a.plan then return a end end end
  p.G.systeme.plan.fixer("Plaque de fer", 30); Sim.avancer(40); egal(alerte(), nil)
  d(p.u.plein).productivity = 1; Sim.avancer(10); d(p.u.plein).productivity = 0.42; Sim.avancer(40); egal(alerte(), nil, "écart bref")
  Sim.avancer(30); assert(alerte(), "alerte attendue")
  p.G.systeme.bureau.ouvrir("alertes"); Sim.avancer(0.3); p:cliquer("Voir"); Sim.avancer(0.3); voit(p, "28,4 / min"); voit(p, "-1,6")
  d(p.u.plein).productivity = 1; Sim.avancer(5); egal(alerte(), nil); sain(p)
end)

test("planification : widget", function()
  for _, g in ipairs({ "T2", "T1" }) do
    local p = demarrer(g, { fichiers = {
      ["/etc/plan.conf"] = '{ ["Plaque de fer"] = { n = 40, v = 5 }, Rotor = { n = 3, v = 5 }, Vis = "abîmé" }',
      ["/etc/dispositions/accueil.conf"] = '{ widgets = { { widget="planification", x=0, y=0, taille="moyen" }, { widget="planification", x=3, y=0, taille="large" }, { widget="planification", x=9, y=0, taille="petit" } } }' } })
    voit(p, "28,4 / 40"); voit(p, "Objectifs tenus : 1 sur 2"); voit(p, "! Planification"); image(p, "plan-widget-" .. g); sain(p)
  end
end)

test("planification : partage entre ordinateurs", function()
  local a = demarrer("T2", { reseau = true, fichiers = nomme("Accueil") })
  local b = demarrer("T1", { reseau = true, fichiers = nomme("Fonderie") })
  local c = demarrer("T2", { reseau = true, fichiers = nomme("Nord") })
  Sim.avancer(10); lier(a, b, "Accueil", "Fonderie"); lier(b, c, "Fonderie", "Nord")
  local function n(p, o) local e = p.G.systeme.plan.objets[o] return e and e.n end
  a.G.systeme.plan.fixer("Plaque de fer", 50); Sim.avancer(10)
  egal(n(b, "Plaque de fer"), 50); egal(n(c, "Plaque de fer"), 50, "de proche en proche")
  pres(objectif(a, "Plaque de fer").produit, 28.4 * 2); egal(objectif(a, "Plaque de fer").etat, "tenu")
  -- La dernière modification l'emporte, même si l'autre était éteint.
  b:eteindre(); Sim.avancer(25)
  a.G.systeme.bureau.ouvrir("planification"); Sim.avancer(3); voit(a, "Total incomplet, sans Fonderie"); image(a, "planification-incomplet")
  a.G.systeme.plan.fixer("Plaque de fer", 80); Sim.avancer(70)
  for _, x in ipairs(a.G.systeme.alertes.liste) do egal(x.plan, nil, "pas de conclusion sans toutes les données") end
  b:allumer(); Sim.avancer(15); egal(n(b, "Plaque de fer"), 80); voit_pas(a, "Total incomplet")
  -- Une seule alerte par ordinateur, sans doublon reçu du réseau.
  Sim.avancer(75)
  local k = 0; for _, x in ipairs(a.G.systeme.alertes.liste) do if x.texte:find("Objectif non tenu", 1, true) then k = k + 1 end end egal(k, 1)
  -- Un retrait ne revient pas.
  c.G.systeme.plan.fixer("Plaque de fer", 0); Sim.avancer(20); egal(n(a, "Plaque de fer"), 0); egal(#a.G.systeme.plan.etat().liste, 0)
  for _, p in ipairs({ a, b, c }) do sain(p) end
end)

test("planification : objectifs et recettes tordus reçus du réseau", function()
  local a = demarrer("T2", { reseau = true, fichiers = nomme("Accueil") })
  local b = demarrer("T1", { reseau = true, fichiers = nomme("Fonderie") })
  Sim.avancer(10); lier(a, b, "Accueil", "Fonderie"); a.G.systeme.plan.fixer("Rotor", 3)
  local id = d(b.carte).id; b:eteindre()
  for i, s in ipairs({ "{plan=3}", "{plan={Rotor=4,Vis={n='a',v=1},[3]={n=1,v=1},X={n=-1,v=9},Y={n=1,v=1.5},Z={n=1e999,v=2},Rotor={n=9,v=1}}}",
    "{machines={{nom='x',id='q',recette='R',prod=1,cadence='z'}},recettes={R={duree=6,sorties={{nom='Vis',n='b'},4},entrees=7},S=3,T={duree='a'}}}" }) do
    a:signal("NetworkMessage", a.carte, id, 4700, "FOS1", "releve", 900 + i, 1, 1, s); Sim.avancer(1)
  end
  local t = {}; for o in pairs(a.G.systeme.plan.objets) do t[#t + 1] = o end egal(#t, 1); egal(a.G.systeme.plan.objets.Rotor.n, 3)
  a.G.systeme.bureau.ouvrir("planification"); Sim.avancer(1); voit(a, "Rotor"); sain(a)
end)
