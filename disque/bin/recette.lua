local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local l = C.machine(s, C.exiger(a[1], "recette nom [recette]"))
  if #l > 1 then error(L("%d machines correspondent, précisez", #l), 0) end
  if not a[2] then
    for _, r in ipairs(systeme.usine.recettes(l[1].id)) do s.ecrire((r.nom == l[1].recette and "* " or "  ") .. r.nom) end
    return
  end
  local ok, t = systeme.usine.commander(l[1].id, "recette", table.concat(a, " ", 2))
  s.ecrire((ok and "" or "! ") .. l[1].nom .. " : " .. t, not ok and "alerte" or nil)
end
