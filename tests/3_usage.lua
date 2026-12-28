local test, egal, demarrer, voit, voit_pas, sain, image = T.test, T.egal, T.demarrer, T.voit, T.voit_pas, T.sain, T.image
local ALT, CTRL, MAJ = T.ALT, T.CTRL, T.MAJ
local function d(o) return Sim.brut[o] end

for _, g in ipairs({ "T2", "T1" }) do
  test("personnaliser à la souris puis redémarrer, " .. g, function()
    local p = demarrer(g)
    p:cliquer("Menu"); p:taper("perso"); voit(p, "Personnaliser"); p:touche("entree")
    voit(p, "ajouter un widget"); image(p, "personnaliser-" .. g)
    -- Place : on retire Réseau, on ajoute Stock.
    local a = p.G.systeme.bureau.accueil
    local x, y = p:trouver("Pas de Netw")
    p:clic(x + 1, y); voit(p, "Retirer"); p:cliquer("Retirer")
    p:cliquer("Stock  "); p:cliquer("Ajouter")
    voit(p, "Alerte sous"); p:cliquer("à choisir"); voit(p, "Rotor"); p:taper("rot"); p:touche("entree")
    p:cliquer("500"); for _ = 1, 3 do p:touche("effacer") end p:taper("30"); p:touche("entree")
    voit(p, "alerte sous 30")
    -- Déplacer d'une case vers le bas au clavier, puis glisser.
    p:touche("bas")
    p:cliquer("Enregistrer")
    voit_pas(p, "Défaire")
    local f = p.f["/etc/dispositions/accueil.conf"]
    assert(f and f:find("Rotor"), "disposition non écrite")
    sain(p)
    p:allumer(); Sim.avancer(3)
    voit(p, "Rotor"); voit(p, "alerte sous 30"); sain(p)
  end)
  test("terminal, " .. g, function()
    local p = demarrer(g)
    p:touche("t", ALT)
    local function cmd(c) p:taper(c); p:touche("entree"); Sim.avancer(1) end
    cmd("mkdir essai"); cmd("cd essai"); voit(p, "/home/essai$"); cmd("echo bonjour à tous"); voit(p, "bonjour à tous")
    cmd("cd .."); cmd("cp widgets copie"); cmd("rm copie"); voit(p, "rm -r"); cmd("rm -r copie"); egal(p.f["/home/copie"], nil)
    cmd("clear"); cmd("machines vis"); voit(p, "Arrêtée"); image(p, "terminal-" .. g)
    cmd("marche \"Tiges 2\""); cmd("clear"); cmd("machine \"Tiges 2\""); voit_pas(p, "En veille")
    cmd("cadence \"Vis 1\" 150%"); egal(d(p.u.vis1).potential, 1.5)
    cmd("cadence \"Vis 1\" 900%"); voit(p, "la cadence va de 1 % à 250 %")
    cmd("inconnue"); voit(p, "commande inconnue"); cmd("ps"); voit(p, "terminal"); cmd("kill 1"); voit(p, "nécessaire au système")
    cmd("ls /b"); p:taper("mac"); p:touche("tab"); voit(p, "$ machine"); for _ = 1, 12 do p:touche("effacer") end
    p:touche("haut"); voit(p, "$ ls /b"); 
    for _, c in ipairs({ "aide", "energie", "stocks", "alertes", "noeuds", "journal 5", "memoire", "pwd", "recette \"Vis 1\"", "maj" }) do for _ = 1, 12 do p:touche("effacer") end cmd(c); voit_pas(p, "attempt to") end
    voit(p, "Aucune adresse de mise à jour")
    for _, l in ipairs(p.journal) do assert(not l:find("attempt to"), l) end
  end)
  test("commande refusée affichée, " .. g, function()
    local p = demarrer(g)
    p.G.systeme.bureau.ouvrir("usine", { machine = d(p.u.vis1).id }); Sim.avancer(0.3)
    voit(p, "Mettre en veille"); image(p, "usine-" .. g)
    p:cliquer("Mettre en veille"); Sim.avancer(1.5)
    egal(d(p.u.vis1).standby, true); voit(p, "Remettre en marche")
    d(p.u.vis1).bloque = true
    p:cliquer("Remettre en marche"); Sim.avancer(1.5)
    egal(d(p.u.vis1).standby, true); voit(p, "sans effet")
    d(p.u.vis1).bloque = false
    p:cliquer("Recette"); p:taper("plaque"); p:touche("entree"); voit(p, "Changer"); p:cliquer("Changer", true); Sim.avancer(1.5)
    egal(d(p.u.vis1).recette, p.u.recettes.plaque)
    sain(p)
  end)
  test("éditeur : écrire, corriger et ajouter un widget, " .. g, function()
    local p = demarrer(g)
    p.G.systeme.bureau.ouvrir("editeur", { chemin = "/home/widgets/bonjour.lua" }); Sim.avancer(0.2)
    p:taper("return {"); p:touche("entree")
    p:taper("nom = \"Bonjour\", tailles = { \"petit\" }"); p:touche("entree")
    p:taper("dessiner = function(ui) ui.valeur(\"Salut\") end }"); p:touche("f5")
    voit(p, "Ligne 3"); image(p, "editeur-" .. g)
    p:touche("haut"); p:touche("fin"); p:taper(","); p:touche("s", CTRL); p:touche("f5"); voit(p, "Widget prêt")
    p:cliquer("1 accueil"); p.G.systeme.bureau.ouvrir("personnaliser"); Sim.avancer(0.2)
    local x, y = p:trouver("Pas de Netw"); p:clic(x + 1, y); p:cliquer("Retirer")
    voit(p, "Bonjour"); p:cliquer("Bonjour"); p:cliquer("Ajouter"); voit(p, "Salut")
    sain(p)
  end)
end

test("un widget en erreur reste dans sa case", function()
  local p = demarrer("T2", { fichiers = {
    ["/home/widgets/casse.lua"] = "return { nom='Cassé', tailles={'petit'},\n dessiner=function(ui)\n local x = nil + 1 end }",
    ["/home/widgets/syntaxe.lua"] = "return {",
    ["/etc/dispositions/accueil.conf"] = [[{ widgets = { { widget="casse", x=0, y=0, taille="petit" }, { widget="syntaxe", x=3, y=0, taille="petit" }, { widget="absent", x=6, y=0, taille="petit" }, { widget="horloge", x=9, y=0, taille="petit" }, { widget="memoire", x=9, y=1, taille="petit" }, "n'importe quoi" } }]] } })
  voit(p, "casse.lua:3"); voit(p, "syntaxe.lua:1"); voit(p, "Widget absent"); voit(p, "allumé depuis"); image(p, "erreurs")
end)
test("une application qui échoue laisse les autres en marche", function()
  local p = demarrer("T2", { fichiers = { ["/usr/apps/stocks.lua"] = "return function(f) local n = 0 return { dessiner = function(s, z) n = n + 1 if n > 1 then error('panne voulue') end end, touche = function() return true end } end" } })
  p.G.systeme.bureau.ouvrir("usine"); p.G.systeme.bureau.ouvrir("stocks"); Sim.avancer(0.3)
  p:touche("bas"); voit(p, "panne voulue"); voit(p, "Relancer"); voit(p, "Vis 1")
  p:cliquer("Fermer"); voit_pas(p, "panne voulue"); voit(p, "Vis 1"); egal(p.erreur, nil)
end)
test("réglages abîmés : l'OS démarre quand même", function()
  local p = demarrer("T1", { fichiers = { ["/etc/helmytos.conf"] = "{ langue = 3, nom = ", ["/etc/dispositions/accueil.conf"] = "????", ["/etc/noeuds.conf"] = "{" } })
  voit(p, "Production")
end)
test("mémoire : alerte puis refus d'ouvrir", function()
  local p = demarrer("T2")
  p.memoire[1] = 880000; Sim.avancer(2); voit(p, "Mémoire utilisée à 88 %")
  p.memoire[1] = 950000; Sim.avancer(2); p:touche("t", ALT); voit(p, "Mémoire presque pleine"); egal(#p.G.systeme.bureau.espaces[3].f, 0)
end)
test("machine démolie, fusible sauté et réarmé", function()
  local p = demarrer("T2")
  d(p.u.vis2).detruit = true; d(p.u.circuit).isFuesed = true; Sim.avancer(4)
  voit(p, "Fusible sauté"); voit_pas(p, "Vis 2")
  p.G.systeme.bureau.ouvrir("energie"); Sim.avancer(0.3); image(p, "energie-T2")
  p:cliquer("Réarmer le fusible"); p:cliquer("Réarmer", true); Sim.avancer(3)
  egal(d(p.u.circuit).isFuesed, false); sain(p)
end)
test("interrupteur : couper demande confirmation", function()
  local p = demarrer("T2")
  p.G.systeme.bureau.ouvrir("energie"); Sim.avancer(0.3)
  p:cliquer("Couper"); egal(d(p.u.inter).isSwitchOn, true); voit(p, "peut-être aussi cet ordinateur")
  p:cliquer("Couper", true); Sim.avancer(1); egal(d(p.u.inter).isSwitchOn, false); sain(p)
end)
test("bureau : mosaïque, déplacements, fermeture", function()
  local p = demarrer("T2")
  local B = p.G.systeme.bureau
  B.ouvrir("usine"); B.ouvrir("energie"); B.ouvrir("stocks"); Sim.avancer(0.3)
  egal(#B.espace().f, 3); image(p, "bureau-T2")
  p:touche("gauche", ALT); egal(B.active().appli, "energie")
  p:touche("gauche", ALT + MAJ); egal(B.espace().f[1].appli, "energie")
  p:touche("f", ALT); voit_pas(p, "Conteneurs"); p:touche("f", ALT)
  p:touche("4", ALT + MAJ); egal(B.courant, 4); egal(B.active().appli, "energie")
  p:touche("q", ALT); egal(#B.espaces[4].f, 0); p:touche("2", ALT); egal(#B.espace().f, 2)
  p:touche("d", ALT); image(p, "lanceur-T2"); p:touche("q", ALT); sain(p)
end)
test("éditeur : fermer sans enregistrer demande", function()
  local p = demarrer("T2")
  p.G.systeme.bureau.ouvrir("editeur"); p:taper("x"); p:touche("q", ALT); voit(p, "Fermer sans enregistrer")
  p:cliquer("Annuler"); egal(#p.G.systeme.bureau.espaces[3].f, 1)
  p:touche("q", ALT); p:cliquer("Fermer", true); egal(#p.G.systeme.bureau.espaces[3].f, 0); sain(p)
end)
test("T1 : l'image partielle est identique à l'image complète", function()
  local p = demarrer("T1")
  local B, E, ms = p.G.systeme.bureau, p.G.systeme.ecran, 0
  local function image_exacte()
    local r = {}
    for _, l in ipairs(Sim.brut[p.g].image) do for _, c in ipairs(l) do r[#r + 1] = c[1] .. table.concat(c[2], ",") .. "/" .. table.concat(c[3], ",") end end
    return table.concat(r, " ")
  end
  local function controler(quoi)
    Sim.avancer(0.3)
    B.sale = true; B.dessiner()
    local partielle = image_exacte()
    E.blocs = nil; B.sale = true; B.dessiner()
    if partielle ~= image_exacte() then error("image partielle différente : " .. quoi) end
  end
  controler("accueil"); local complet = E.appels
  d(p.u.vis1).productivity = 0.31; Sim.avancer(4); controler("donnée changée")
  B.prevenir("un avis"); Sim.avancer(0.3); assert(E.appels < complet / 3, "avis : " .. E.appels .. " appels sur " .. complet); controler("avis")
  Sim.avancer(6); controler("avis parti")
  for i = 1, 6 do p:touche("tab"); controler("focus " .. i) end
  B.ouvrir("usine"); controler("usine"); p:touche("bas"); controler("liste"); p:touche("d", ALT); controler("lanceur")
  p:touche("q", ALT); controler("lanceur fermé"); B.ouvrir("energie"); controler("deux fenêtres"); p:touche("f", ALT); controler("plein écran")
  p:touche("f", ALT); p:cliquer("[x]"); controler("fermée"); p:cliquer("[x]"); controler("espace vide")
  B.ouvrir("personnaliser"); controler("personnaliser"); p:cliquer("Production"); controler("widget choisi"); p:cliquer("Retirer"); controler("widget retiré")
  p:cliquer("Annuler tout"); controler("annulé"); p.G.systeme.reglage("langue", "en"); controler("langue"); sain(p)
end)
test("T1 : un bouton trop large ne déborde pas de son widget", function()
  local u = Sim.usine()
  local id = d(u.vis1).id
  d(u.vis1).standby = true
  local p = demarrer("T1", { usine = u, fichiers = { ["/etc/dispositions/accueil.conf"] = "{ widgets = { { widget='machine', x=0, y=0, taille='petit', reglages={ machine='" .. id .. "' } }, { widget='horloge', x=3, y=0, taille='petit' } } }" } })
  local B = p.G.systeme.bureau
  B.ouvrir("personnaliser"); Sim.avancer(0.3); voit(p, "[ Remettre")
  for y, l in ipairs(p:lignes()) do
    if l:find("[ Remettre", 1, true) then
      local x = B.accueil.app.gw * 3 // 12
      assert(p.G.require("util").sub(l, x, x) == "│" and p.G.require("util").sub(l, x + 1, x + 1) == "│", "bouton hors du widget, ligne " .. y .. " : " .. l)
    end
  end
  sain(p)
end)
test("fenêtres : le [x] ferme à la souris, sur T1 et T2", function()
  for _, g in ipairs({ "T1", "T2" }) do
    local p = demarrer(g)
    local B = p.G.systeme.bureau
    voit_pas(p, "[x]")
    B.ouvrir("usine"); B.ouvrir("energie"); Sim.avancer(0.3); voit(p, "[x]"); image(p, "fermer-" .. g)
    p:cliquer("[x]"); Sim.avancer(0.3); egal(#B.espace().f, 1); egal(B.active().appli, "energie")
    p:cliquer("[x]"); Sim.avancer(0.3); egal(#B.espace().f, 0)
    B.ouvrir("editeur"); p:taper("x"); p:cliquer("[x]"); voit(p, "Fermer sans enregistrer")
    p:cliquer("[x]", true); egal(#B.calques, 0); egal(#B.espace().f, 1); sain(p)
  end
end)
test("script du joueur : erreur avec numéro de ligne, puis arrêt", function()
  local p = demarrer("T2", { fichiers = { ["/home/a.lua"] = "print('un')\nsleep(0.1)\nerror('boum')", ["/home/b.lua"] = "while true do sleep(1) end" } })
  p:touche("t", ALT); p:taper("a.lua"); p:touche("entree"); Sim.avancer(1); voit(p, "a.lua:3: boum")
  p:taper("b.lua"); p:touche("entree"); Sim.avancer(1); voit(p, "Ctrl+C"); p:touche("c", CTRL); Sim.avancer(0.2); voit_pas(p, "Ctrl+C")
end)
test("caractères : AltGr et raccourcis", function()
  local p = demarrer("T2")
  p:touche("t", ALT)
  p:signal("OnKeyChar", p.g, "@", CTRL + ALT); p:signal("OnKeyChar", p.g, "x", ALT); p:signal("OnKeyChar", p.g, "\r", 0); Sim.avancer(0.2)
  voit(p, "$ @"); voit_pas(p, "@x")
end)
test("repos : pas d'image inutile", function()
  local p = demarrer("T2")
  Sim.avancer(5); local n = d(p.g).images; Sim.avancer(30); assert(d(p.g).images - n <= 3, (d(p.g).images - n) .. " images en 30 s")
  local m = p.G.systeme.mesures.appels; assert(m < 250, m .. " dessins"); print("        accueil : " .. m .. " dessins par image")
end)
test("petit écran, écran mural et changement de taille", function()
  local p = demarrer("T2", { W = 700, H = 450 }); sain(p); image(p, "petit")
  d(p.g).W, d(p.g).H = 1920, 1080; Sim.avancer(3); egal(p.G.systeme.ecran.W, 1920)
  p.G.systeme.bureau.accueil.app.ouvrir_disposition("mural"); Sim.avancer(1); image(p, "mural"); sain(p)
end)
test("aucun écran ou aucune carte : message, pas de boucle", function()
  local p = demarrer(nil, { casse = true }); assert(p.f["/var/log/arret.log"]:find("carte graphique"))
end)
test("grande usine : 400 machines", function()
  local u = Sim.usine()
  for i = 1, 400 do u.acteurs[#u.acteurs + 1] = Sim.machine({ nom = "Fonderie " .. i, recette = u.recettes.plaque, circuit = u.circuit }) end
  local p = demarrer("T2", { usine = u }); Sim.avancer(10); p.G.systeme.bureau.ouvrir("usine"); Sim.avancer(1); voit(p, "/407"); sain(p); egal(p.perdus, nil)
end)
test("interface en anglais", function()
  for _, g in ipairs({ "T2", "T1" }) do
    local p = demarrer(g, { fichiers = { ["/etc/helmytos.conf"] = '{ langue = "en", nom = "Base" }' } })
    voit(p, "Alerts"); voit(p, "missing Tige de fer"); p.G.systeme.bureau.ouvrir("usine"); Sim.avancer(0.3); voit(p, "Put on standby"); image(p, "anglais-" .. g); sain(p)
  end
end)
test("foreuse suivie, pompe et gare ignorées", function()
  local u = Sim.usine()
  u.acteurs[#u.acteurs + 1] = Sim.batiment("Foreuse", 1, 0, u.circuit); u.acteurs[#u.acteurs + 1] = Sim.batiment("Pompe", 0, 0, u.circuit)
  local p = demarrer("T2", { usine = u }); p.G.systeme.bureau.ouvrir("usine"); Sim.avancer(0.3); voit(p, "! Foreuse"); voit_pas(p, "Pompe"); sain(p)
end)
test("mv : même dossier, autre dossier, cible existante", function()
  local p = demarrer("T2", { fichiers = { ["/home/a.txt"] = "A", ["/home/b.txt"] = "B", ["/home/d/x.txt"] = "X", ["/home/e/y.txt"] = "Y" } })
  p:touche("t", ALT)
  for _, c in ipairs({ "mv a.txt c.txt", "mv c.txt b.txt", "mv c.txt d/c.txt", "mv d e/d" }) do p:taper(c); p:touche("entree"); Sim.avancer(0.5) end
  T.egal(p.f["/home/a.txt"], nil); T.egal(p.f["/home/b.txt"], "B"); T.egal(p.f["/home/c.txt"], nil)
  T.egal(p.f["/home/d"], nil); T.egal(p.f["/home/e/d/c.txt"], "A"); T.egal(p.f["/home/e/d/x.txt"], "X"); sain(p)
end)
test("les exemples de la documentation fonctionnent", function()
  local doc = SOURCES["docs/WIDGETS.md"]
  local blocs = {}
  for b in doc:gmatch("```lua\n(.-)```") do blocs[#blocs + 1] = b end
  local p = demarrer("T2", { fichiers = { ["/home/widgets/rotors.lua"] = SOURCES["docs/exemples/rotors.lua"], ["/home/s.lua"] = blocs[1], ["/usr/apps/stocks.lua"] = blocs[2],
    ["/etc/dispositions/accueil.conf"] = "{ widgets = { { widget='rotors', x=0, y=0, taille='petit' } } }" } })
  voit(p, "Rotors"); voit(p, "sur 100")
  p:touche("t", ALT); p:taper("s.lua"); p:touche("entree"); Sim.avancer(4); voit(p, "Vis en stock : 640")
  p.G.systeme.bureau.ouvrir("stocks"); Sim.avancer(0.3); p:cliquer("Ajouter"); voit(p, "Compteur : 1"); sain(p)
end)
