local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a) C.ok(F.creer_dossier(C.chemin(s, C.exiger(a[1], "mkdir dossier")))) end
