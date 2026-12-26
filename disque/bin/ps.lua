local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s)
  local N = systeme.noyau
  s.ecrire(" PID  " .. U.remplir(L("NOM"), 22) .. L("DEPUIS"), "doux")
  for _, i in ipairs(U.trie(N.liste, function(x, y) return x < y end)) do
    local p = N.liste[i]
    s.ecrire(("%4d  %s%s"):format(i, U.remplir(p.nom, 22), U.duree((N.ms() - p.debut) / 1000)))
  end
end
