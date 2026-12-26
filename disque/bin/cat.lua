local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a) s.ecrire((C.ok(F.lire(C.chemin(s, C.exiger(a[1], "cat fichier")))):gsub("\n$", ""))) end
