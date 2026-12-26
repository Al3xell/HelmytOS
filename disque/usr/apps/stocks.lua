local E, U = require("elements"), require("util")
local L, B, Us = systeme.L, systeme.bureau, systeme.usine
return function(f)
  local a = { signaux = { usine = true } }
  local function seuil(e)
    B.demander(L("Alerte pour %s", e.nom), tostring(Us.seuils[e.nom] or ""), function(t)
      local n = tonumber((t:gsub("%s", "")))
      if t ~= "" and not n then B.prevenir(L("Un nombre est attendu"), true) return end
      Us.seuil(e.nom, n)
      f.salir()
    end, L("Prévenir sous cette quantité, vide pour ne pas prévenir"))
  end
  local liste = E.liste({ ligne = function(e)
    local bas = e.seuil and e.n < e.seuil
    return (bas and "! " or "") .. e.nom, bas and "alerte" or nil, U.nombre(e.n) .. (e.seuil and "  < " .. U.nombre(e.seuil) or "")
  end, ouvrir = seuil })
  function a:dessiner(s)
    local v = Us.vue("local")
    local st, l = v.stocks(), {}
    for o in pairs(Us.seuils) do st[o] = st[o] or 0 end
    for _, o in ipairs(U.trie(st)) do l[#l + 1] = { nom = o, n = st[o], seuil = Us.seuils[o] } end
    s:texte(0, 0, L("Conteneurs : %d", #v.conteneurs()), "doux")
    liste:dessiner(s, l, 1, s.h - 4, L("Aucun conteneur sur ce réseau."))
    if #l > 0 then s:boutons(0, s.h - 2, { { L("Régler l'alerte"), function() seuil(liste:choisi()) end, "plein" } }) end
  end
  function a:touche(k) return liste:touche(k) end
  function a:molette(d) liste:molette(d) end
  return a
end
