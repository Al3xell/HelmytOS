local test, egal, demarrer, voit, voit_pas, sain, image = T.test, T.egal, T.demarrer, T.voit, T.voit_pas, T.sain, T.image
local function nomme(n, z) return { ["/etc/helmytos.conf"] = ('{ nom = "%s", zone = "%s" }'):format(n, z) } end
local function trois(pertes)
  local a = demarrer("T2", { reseau = true, fichiers = nomme("Accueil", "base") })
  local b = demarrer("T1", { reseau = true, fichiers = nomme("Fonderie", "nord") })
  local c = demarrer("T2", { reseau = true, fichiers = nomme("Pétrole", "sud") })
  Sim.avancer(10)
  return a, b, c
end
local function lier(a, b, nom_a, nom_b)
  a.G.systeme.bureau.ouvrir("reseau"); b.G.systeme.bureau.ouvrir("reseau"); Sim.avancer(1)
  a:cliquer(nom_b); a:cliquer("Associer"); Sim.avancer(1)
  voit(a, "en attente"); b:cliquer("! " .. nom_a); b:cliquer("Accepter"); Sim.avancer(10)
end
test("réseau : association, vue globale, ordinateur muet", function()
  local a, b, c = trois()
  lier(a, b, "Accueil", "Fonderie"); lier(a, c, "Accueil", "Pétrole")
  voit(a, "associé"); voit(a, "/ 21"); image(a, "reseau-T2"); image(b, "reseau-T1")
  local v = a.G.systeme.usine.vue("tous"); egal(#v.machines(), 21); egal(v.stock("Rotor"), 126)
  b:eteindre(); Sim.avancer(30)
  voit(a, "! Sans Fonderie"); voit(a, "muet"); egal(#a.G.systeme.usine.vue("tous").machines(), 14)
  a.G.systeme.bureau.aller(1); Sim.avancer(1); voit(a, "ne répond plus"); image(a, "muet")
  b:allumer(); Sim.avancer(15); egal(#a.G.systeme.usine.vue("tous").machines(), 21)
  for _, p in ipairs({ a, b, c }) do sain(p) end
  egal(Sim.refuses, nil, "messages refusés")
end)
test("réseau : aucune donnée sans accord", function()
  local a, b = trois()
  local G = a.G
  a:signal("NetworkMessage", a.carte, "PIRATE", 4700, "FOS1", "releve", 1, 1, 1, "{machines={{nom='x',id='y'}}}")
  a:signal("NetworkMessage", a.carte, "PIRATE", 4700, "FOS1", "accepter", "Pirate", "x")
  a:signal("NetworkMessage", a.carte, "PIRATE", 4700, "FOS1", "bonjour", 42, {})
  a:signal("NetworkMessage", a.carte, "PIRATE", 4700, nil, nil)
  Sim.avancer(1); egal(#G.systeme.usine.vue("tous").machines(), 7); egal(next(G.systeme.reseau.amis), nil); sain(a)
end)
test("réseau : messages tordus d'un ordinateur associé", function()
  local a, b = trois(); lier(a, b, "Accueil", "Fonderie")
  local id = Sim.brut[b.carte].id
  b:eteindre()
  for _, s in ipairs({ "{", "3", "{machines=3}", "{machines={{nom=3,id='z'},{nom='x',id='q',prod='haut',etat=4}},conteneurs={{id='c',objets={a='b',[2]=3}}},alertes={4}}" }) do
    a:signal("NetworkMessage", a.carte, id, 4700, "FOS1", "releve", math.floor(Sim.t * 1000), 1, 1, s); Sim.avancer(1)
  end
  a:signal("NetworkMessage", a.carte, id, 4700, "FOS1", "releve", 5, 1, 1000000000, "x"); a:signal("NetworkMessage", a.carte, id, 4700, "FOS1", "releve", "a", {}, 1.5, 4)
  Sim.avancer(1); egal(a.erreur, nil); egal(a.f["/var/log/arret.log"], nil); voit_pas(a, "s'est arrêtée")
end)
test("réseau : tient avec 5 % de messages perdus", function()
  local a, b = trois(); lier(a, b, "Accueil", "Fonderie"); Sim.pertes = 0.05
  local muet = 0
  for _ = 1, 30 do Sim.avancer(4); if a.G.systeme.reseau.releves()[1].muet then muet = muet + 1 end end
  Sim.pertes = nil; assert(muet <= 6, "muet " .. muet .. " fois sur 30")
end)

