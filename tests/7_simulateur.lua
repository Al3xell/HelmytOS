local test, egal, Disque = T.test, T.egal, T.Disque
EEPROM, EXEMPLE = T.EEPROM, SOURCES["docs/exemples/rotors.lua"]
local function lancer(sauves)
  local P = assert(load(SOURCES["simulateur/pont.lua"], "=pont.lua"))()
  P.demarrer(sauves or {}, 1, 1798300800)
  local function passer(s) for _ = 1, s * 5 do P.avancer(0.2) end end
  passer(12)
  for i = 1, 3 do P.ordis[i].f = P.ordis[i].disques[next(P.ordis[i].disques)].f; assert(P.ordis[i].actif and P.ordis[i].G.systeme.ecran, P.ordis[i].erreur) end
  return P, passer
end
test("page : l'usine vit, pannes et réparations", function()
  local P, passer = lancer()
  local o = P.ordis[1]; local v = function() return o.G.systeme.usine.vue() end
  passer(40); for _, m in ipairs(v().machines()) do print(("        %-15s %-9s %3d %% %s %s"):format(m.nom, m.etat, m.prod * 100 // 1, m.cause or "", m.manque or "")) end
  egal(v().machine("Plaques 2").cause, "Sortie pleine"); egal(v().machine("Vis 1").etat, "marche")
  P.agir(1, "entree", 3); passer(60); egal(v().machine("Vis 1").manque, "Tige de fer")
  P.agir(1, "capacite", 10); passer(5); assert(v().energie().fusible); T.voit(o, "Fusible sauté")
  P.agir(1, "capacite", 60); o.G.systeme.usine.ordre(v().circuits()[1].id, "fusible"); passer(10); egal(v().energie().fusible, false)
  P.agir(1, "demolir", 1); passer(5); egal(v().machine("Tiges 1"), nil)
  P.agir(1, "neuve"); passer(5); assert(v().machine("Tiges 1")); T.sain(o)
end)
test("page : images, entrées, GPU, mémoire, sauvegarde", function()
  local P, passer = lancer()
  for i = 1, 3 do assert(#P.image(i) > 500); egal(P.image(i), nil); assert(P.etat(i):find('"cap"')) end
  P.touche(1, 84, 16); passer(1); for _, c in ipairs({ "p", "w", "d" }) do P.texte(1, c, 0) end P.touche(1, 13, 0); passer(1); T.voit(P.ordis[1], "/home$ pwd")
  P.agir(1, "gpu", "T1"); passer(3); assert(P.image(1):find('"t1":true')); P.agir(1, "memoire", 0.95); passer(3); T.voit(P.ordis[1], "Mémoire utilisée")
  P.ordis[1].G.systeme.reglage("nom", "Base Alpha"); local s = P.fichiers(1)
  Sim.ordis = {}; P, passer = lancer({ s }); egal(P.ordis[1].G.systeme.reglages.nom, "Base Alpha")
  egal(#P.ordis[1].G.systeme.usine.vue("tous").machines(), 7 + 1 + 5 + 1)
end)
test("page : mise à jour bonne, puis cassée", function()
  local P, passer = lancer()
  P.agir(1, "publier", 1); P.ordis[1].G.systeme.bureau.ouvrir("terminal", { commande = "maj" }); passer(30); egal(P.ordis[1].G.systeme.version, "0.1.0")
  P.agir(1, "publier", 0); P.ordis[1].G.systeme.bureau.ouvrir("terminal", { commande = "maj" }); passer(30); egal(P.ordis[1].G.systeme.version, "0.2.0")
end)
test("boucle sans fin : l'ordinateur se fige, les autres continuent", function()
  local P, passer = lancer(); Sim.limite = 0.5
  local f = P.ordis[1].disques[next(P.ordis[1].disques)].f; f["/home/fou.lua"] = "while true do end"
  P.ordis[1].G.systeme.bureau.ouvrir("terminal", { commande = "fou.lua" }); passer(2); Sim.limite = 3
  egal(P.ordis[1].fige, true); egal(P.ordis[2].actif, true); P.agir(1, "allumer"); passer(3); egal(P.ordis[1].actif, true)
end)
