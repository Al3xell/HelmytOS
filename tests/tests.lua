local echecs, total = 0, 0
local function test(nom, f)
  if FILTRE ~= "" and not nom:find(FILTRE, 1, true) then return end
  total = total + 1
  Sim.ordis, Sim.t, Sim.pertes, Sim.web = {}, 0, nil, nil
  local ok, e = xpcall(f, debug.traceback)
  print((ok and "ok      " or "ÉCHEC   ") .. nom)
  if not ok then echecs = echecs + 1; print("        " .. tostring(e):gsub("\n", "\n        ")) end
end
local function egal(a, b, m) if a ~= b then error((m or "") .. " attendu : " .. tostring(b) .. ", reçu : " .. tostring(a), 2) end end

function Disque(ajouts)
  local f = { ["/"] = true }
  local function mettre(p, s)
    local d = p:match("^(.*)/[^/]*$")
    while d ~= "" do f[d] = true; d = d:match("^(.*)/[^/]*$") end
    f[p] = s
  end
  for p, s in pairs(DISQUE) do mettre(p, s) end
  for p, s in pairs(ajouts or {}) do mettre(p, s) end
  return f
end
local EEPROM = SOURCES["eeprom/helmytos.lua"]
local function demarrer(gpu, o)
  o = o or {}
  local u = o.usine or Sim.usine()
  local d = { gpu = gpu, W = o.W, H = o.H, eeprom = EEPROM, acteurs = o.acteurs or u.acteurs, disque = Disque(o.fichiers), reseau = o.reseau, internet = o.internet }
  local p = Sim.ordi(d)
  p.u = u
  p:allumer()
  Sim.avancer(3)
  p.f = p.disques[next(p.disques)].f
  if not o.casse then
    if p.erreur or not p.actif then error("arrêt : " .. tostring(p.erreur), 2) end
    if not p.G.systeme or not p.G.systeme.ecran then error("pas démarré : " .. table.concat(p.journal, "\n") .. "\n" .. tostring(p.f["/var/log/arret.log"]), 2) end
  end
  return p
end
local function voit(p, s) if not p:trouver(s) then error("« " .. s .. " » absent de l'écran :\n" .. p:texte(), 2) end end
local function voit_pas(p, s) if p:trouver(s) then error("« " .. s .. " » ne devrait pas être affiché :\n" .. p:texte(), 2) end end
local function sain(p)
  if p.erreur then error("OS arrêté : " .. p.erreur, 2) end
  if p.f["/var/log/arret.log"] then error(p.f["/var/log/arret.log"], 2) end
  for _, l in ipairs(p.journal) do if l:find("erreur", 1, true) or l:find("attempt to", 1, true) or l:find("%.lua:%d+") then error("journal : " .. l, 2) end end
end
local function image(p, nom) ECRIRE(nom .. ".svg", p:svg()) end
local ALT, CTRL, MAJ = 16, 4, 8

T = { test = test, egal = egal, demarrer = demarrer, voit = voit, voit_pas = voit_pas, sain = sain, image = image, Disque = Disque, EEPROM = EEPROM, ALT = ALT, CTRL = CTRL, MAJ = MAJ }
local noms = {}
for n in pairs(SOURCES) do if n == "tests/" .. FICHIER then noms[#noms + 1] = n end end
table.sort(noms)
for _, n in ipairs(noms) do assert(load(SOURCES[n], "=" .. n))() end
print(("%d tests, %d échecs"):format(total, echecs))
return echecs > 0
