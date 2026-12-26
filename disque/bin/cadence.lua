local C, F, U, L = require("coquille"), require("fichiers"), require("util"), systeme.L
return function(s, a)
  local v = C.exiger(tonumber((a[2] or ""):match("^(%d+)%%?$")), "cadence nom valeur")
  for _, m in ipairs(C.machine(s, a[1])) do
    local ok, t = systeme.usine.commander(m.id, "cadence", v / 100)
    s.ecrire((ok and "" or "! ") .. m.nom .. " : " .. t, not ok and "alerte" or nil)
  end
end
