local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local r = a[1] == "-r"
  local p = C.chemin(s, C.exiger(r and a[2] or not r and a[1] or nil, "rm [-r] chemin"))
  if not F.existe(p) then error(L("introuvable : %s", p), 0) end
  if F.dossier(p) and not r then error(L("%s est un dossier, utilisez rm -r", p), 0) end
  C.ok(F.supprimer(p))
end
