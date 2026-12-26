local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s)
  local u, c = computer.getMemory()
  s.ecrire(("%s / %s Ko, %s"):format(U.nombre(u // 1024), U.nombre(c // 1024), U.pct(u / c)))
end
