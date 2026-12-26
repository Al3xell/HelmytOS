local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a) systeme.bureau.ouvrir("editeur", a[1] and { chemin = C.chemin(s, a[1]) } or {}) end
