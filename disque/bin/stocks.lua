local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local t = systeme.usine.vue("local").stocks()
  for _, o in ipairs(U.trie(t)) do
    if not a[1] or o:lower():find(a[1]:lower(), 1, true) then s.ecrire(U.remplir(o, 28) .. U.remplir(U.nombre(t[o]), 10, true)) end
  end
end
