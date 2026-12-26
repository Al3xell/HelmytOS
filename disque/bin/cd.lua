local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local p = a[1] and C.chemin(s, a[1]) or "/home"
  if not F.dossier(p) then error(L("Dossier introuvable : %s", p), 0) end
  s.dossier = p
end
