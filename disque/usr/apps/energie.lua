local U = require("util")
local L, B, Us = systeme.L, systeme.bureau, systeme.usine
return function(f)
  local a = { signaux = { usine = true, reseau = true } }
  function a:dessiner(s)
    local v = Us.vue("local")
    local e = v.energie()
    if e.circuits == 0 then
      for i, t in ipairs(U.lignes(L("Aucun circuit électrique trouvé. Reliez une machine, un interrupteur ou une batterie au réseau de cet ordinateur."), s.w)) do s:texte(0, i - 1, t, "doux") end
      return
    end
    local y = 0
    for i, c in ipairs(v.circuits()) do
      if y + 4 > s.h - 2 then break end
      local p = c.capacite > 0 and c.conso / c.capacite or 0
      local mal = c.fusible or p > 0.95
      s:texte(0, y, (mal and "! " or "") .. L("Circuit %d", i) .. (c.fusible and " : " .. L("Fusible sauté") or ""), mal and "alerte" or "actif")
      s:droite(s.w, y, ("%s / %s MW"):format(U.nombre(c.conso), U.nombre(c.capacite)))
      s:barre(0, y + 1, s.w, p, mal and "alerte" or "actif")
      local t = L("production %s MW", U.nombre(c.production))
      if c.batterie_max > 0 then t = t .. ", " .. L("batteries %s", U.pct(c.batterie / c.batterie_max)) end
      s:texte(0, y + 2, t, "doux")
      y = y + 4
      if c.fusible then
        y = s:boutons(0, y - 1, { { L("Réarmer le fusible"), function()
          B.confirmer(L("Fusible"), L("Réarmer le circuit %d ? Il sautera à nouveau si la consommation dépasse la capacité.", i), L("Réarmer"), function() Us.ordre(c.id, "fusible") end)
        end, "plein" } }) + 1
      end
    end
    local l = v.interrupteurs()
    if #l > 0 and y < s.h - 1 then
      s:texte(0, y, L("Interrupteurs"), "actif")
      y = y + 1
      for _, i in ipairs(l) do
        if y >= s.h then break end
        s:texte(0, y, i.nom)
        local n = i.allume and L("Couper") or L("Allumer")
        s:droite(s.w - U.len(n) - 6, y, i.allume and L("Allumé") or L("Coupé"), i.allume and "actif" or "doux")
        s:bouton(s.w - U.len(n) - 4, y, n, function() systeme.basculer(i) end)
        y = y + (s.riche and 2 or 1)
      end
    end
  end
  return a
end
