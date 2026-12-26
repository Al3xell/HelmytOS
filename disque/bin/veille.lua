local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  for _, m in ipairs(C.machine(s, C.exiger(a[1], "veille nom"))) do
    local ok, t = systeme.usine.commander(m.id, "veille", true)
    s.ecrire((ok and "" or "! ") .. m.nom .. " : " .. t, not ok and "alerte" or nil)
  end
end
