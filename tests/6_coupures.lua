local test, egal, demarrer, voit, voit_pas, sain, image = T.test, T.egal, T.demarrer, T.voit, T.voit_pas, T.sain, T.image
local function depot(version, change)
  local f, l = {}, {}
  local U = assert(load(DISQUE["/lib/util.lua"]))()
  for p, s in pairs(DISQUE) do
    if p ~= "/manifeste.txt" then
      if p == "/lib/systeme.lua" then s = s:gsub('version = "[^"]+"', 'version = "' .. version .. '"', 1) end
      f[p] = s
    end
  end
  for p, s in pairs(change or {}) do f[p] = s end
  for p, s in pairs(f) do l[#l + 1] = ("fichier %d %d %s"):format(#s, U.adler(s), p:sub(2)) end
  table.sort(l)
  f["/manifeste.txt"] = "version " .. version .. "\n" .. table.concat(l, "\n") .. "\n"
  Sim.web = function(u) local p = u:match("^https://depot/disque(/.*)$"); return p and f[p] end
  return f
end
local CONF = { ["/etc/helmytos.conf"] = '{ adresse_maj = "https://depot", nom = "Base" }' }
local function maj(p, c) p:touche("t", 16); p:taper(c or "maj"); p:touche("entree") end
test("mise à jour coupée à n'importe quel moment", function()
  depot("9.9.9")
  local vues = {}
  local n = 1
  while true do
    Sim.ordis, Sim.t = {}, 0
    local p = demarrer("T1", { internet = true, fichiers = CONF })
    maj(p); p.panne = n; Sim.avancer(40)
    local coupe = p.mort
    p.panne = nil
    if not coupe then assert(n > 200, "jamais coupé"); break end
    p:allumer(); Sim.avancer(30)
    if not p.actif or not p.G.systeme or not p.G.systeme.ecran then error("ne démarre plus après une coupure à l'écriture " .. n .. "\n" .. table.concat(p.journal, "\n")) end
    vues[p.G.systeme.version] = (vues[p.G.systeme.version] or 0) + 1
    n = n + 9
  end
  print(("        coupures testées : %d, version gardée : %d, nouvelle : %d"):format((n - 1) // 9, vues["0.1.0"] or 0, vues["9.9.9"] or 0))
end)
