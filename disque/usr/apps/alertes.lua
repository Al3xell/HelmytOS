local E, U = require("elements"), require("util")
local L, B = systeme.L, systeme.bureau
return function(f)
  local a = { signaux = { alertes = true } }
  local liste = E.liste({
    ligne = function(e) return e.heure .. " ! " .. (e.zone and e.zone .. " : " or "") .. e.texte, e.grave and "alerte" or nil end,
    ouvrir = function(e)
      if e.noeud then B.ouvrir("reseau") elseif e.machine then B.ouvrir("usine", { machine = e.machine })
      elseif e.circuit then B.ouvrir("energie") elseif e.stock then B.ouvrir("stocks") elseif e.plan then B.ouvrir("planification", { objet = e.plan }) else B.ouvrir("processus") end
    end })
  function a:dessiner(s)
    liste:dessiner(s, systeme.alertes.liste, 0, s.h - 3, L("Aucune alerte. Tout fonctionne."))
    if #systeme.alertes.liste > 0 then s:boutons(0, s.h - 2, { { L("Voir"), function() liste.ouvrir(liste:choisi()) end, "plein" } }) end
  end
  function a:touche(k) return liste:touche(k) end
  function a:molette(d) liste:molette(d) end
  return a
end
