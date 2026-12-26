local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local j = systeme.journal.lignes
  for i = math.max(1, #j - (math.tointeger(tonumber(a[1])) or 15) + 1), #j do s.ecrire(j[i]) end
end
