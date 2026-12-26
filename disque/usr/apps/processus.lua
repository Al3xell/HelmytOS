local E, U = require("elements"), require("util")
local L, B, N = systeme.L, systeme.bureau, systeme.noyau
return function(f)
  local a = {}
  local dernier = 0
  local liste = E.liste({ ligne = function(p) return ("%4d  %s"):format(p.pid, p.nom), p.protege and "doux" or nil, U.duree((N.ms() - p.debut) / 1000) end })
  function a:dessiner(s)
    local u, c = computer.getMemory()
    s:texte(0, 0, L("mémoire"), "doux")
    s:barre(12, 0, s.w - 32, u / c, u / c > 0.85 and "alerte" or "actif")
    s:droite(s.w, 0, ("%s / %s Ko"):format(U.nombre(u // 1024), U.nombre(c // 1024)))
    s:texte(0, 1, L("dernière image : %d dessins, %d ms", systeme.mesures.appels, systeme.mesures.ms), "doux")
    local l = {}
    for _, p in ipairs(U.trie(N.liste, function(x, y) return x < y end)) do l[#l + 1] = N.liste[p] end
    local h = math.max(3, math.min(#l + 1, (s.h - 5) // 2))
    liste:dessiner(s, l, 3, h)
    s:boutons(0, 3 + h, { { L("Arrêter"), function()
      local p = liste:choisi()
      if not p then return end
      B.confirmer(L("Arrêter"), L("Arrêter %s ?", p.nom), L("Arrêter"), function() local ok, e = N.tuer(p.pid); if not ok then B.prevenir(e, true) end end)
    end } })
    local y = 5 + h
    s:trait(0, y - 1 + (s.riche and 0 or 0), s.w)
    local j = systeme.journal.lignes
    local n = math.min(s.h - y, #j)
    for i = 1, n do
      local t = j[#j - n + i]
      s:texte(0, y + i - 1, t, t:find("erreur", 1, true) and "alerte" or "doux")
    end
  end
  function a:touche(k) return liste:touche(k) end
  function a:molette(d) liste:molette(d) end
  function a:tic() if N.ms() - dernier < 1000 then return false end dernier = N.ms() return true end
  return a
end
