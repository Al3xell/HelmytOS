local test, egal, demarrer, voit, voit_pas, sain, image = T.test, T.egal, T.demarrer, T.voit, T.voit_pas, T.sain, T.image
local ALT, CTRL, MAJ = T.ALT, T.CTRL, T.MAJ
for _, g in ipairs({ "T2", "T1" }) do
  test("accueil avec vraies valeurs, " .. g, function()
    local p = demarrer(g)
    Sim.avancer(3)
    image(p, "accueil-" .. g)
    voit(p, "412"); voit(p, "Vis 2"); voit(p, "Production"); voit(p, "Plaque de fer")
    sain(p)
  end)
  test("toutes les applications s'ouvrent, " .. g, function()
    local p = demarrer(g)
    for _, a in ipairs({ "usine", "energie", "stocks", "planification", "alertes", "reseau", "terminal", "fichiers", "editeur", "processus", "reglages" }) do
      p.G.systeme.bureau.ouvrir(a)
      Sim.avancer(0.5)
      voit_pas(p, "s'est arrêtée")
      sain(p)
    end
    p.G.systeme.bureau.aller(2)
    p:touche("f", ALT)
    for _ = 1, 3 do p:touche("gauche", ALT) end
    Sim.avancer(0.3)
    image(p, "usine-" .. g)
    sain(p)
  end)
end
