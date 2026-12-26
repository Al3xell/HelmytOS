local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  C.exiger(a[2], "mv de vers")
  local de, vers = C.chemin(s, a[1]), C.chemin(s, a[2])
  if not F.existe(de) then error(L("introuvable : %s", de), 0) end
  if F.dossier(vers) then vers = F.joindre(vers, F.nom(de)) end
  if F.existe(vers) then error(L("existe déjà : %s", vers), 0) end
  C.ok(F.deplacer(de, vers))
end
