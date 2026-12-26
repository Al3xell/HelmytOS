local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a) C.ok(systeme.noyau.tuer(C.exiger(math.tointeger(tonumber(a[1])), "kill pid"))) end
