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
test("mise à jour réussie, puis retour en arrière", function()
  depot("9.9.9"); local p = demarrer("T2", { internet = true, fichiers = CONF })
  maj(p); Sim.avancer(40); egal(p.G.systeme.version, "9.9.9"); egal(p.f["/maj/etat"], "ok"); sain(p); egal(p.demarrages, 2)
  maj(p, "maj retour"); Sim.avancer(20); egal(p.G.systeme.version, "0.1.0"); egal(p.G.systeme.reglages.nom, "Base"); sain(p)
end)
test("mise à jour qui ne démarre pas : retour automatique", function()
  depot("9.9.9", { ["/lib/noyau.lua"] = "erreur de syntaxe (" }); local p = demarrer("T2", { internet = true, fichiers = CONF })
  maj(p); Sim.avancer(40); egal(p.G.systeme.version, "0.1.0"); egal(p.actif, true)
end)
test("téléchargement abîmé : rien ne change", function()
  local f = depot("9.9.9"); f["/lib/util.lua"] = f["/lib/util.lua"]:sub(1, -2) .. " "
  Sim.web = (function(w) return w end)(Sim.web)
  local p = demarrer("T2", { internet = true, fichiers = { ["/etc/helmytos.conf"] = CONF["/etc/helmytos.conf"], ["/lib/util.lua"] = DISQUE["/lib/util.lua"] .. "\n-- local\n" } })
  maj(p); Sim.avancer(40); voit(p, "Fichier abîmé"); egal(p.G.systeme.version, "0.1.0"); egal(p.demarrages, 1)
end)
test("installation sur un disque vide par Internet Card", function()
  depot("0.1.0")
  local p = Sim.ordi({ gpu = "T1", eeprom = T.EEPROM:gsub('local ADRESSE = ""', 'local ADRESSE = "https://depot/"'), disque = { ["/"] = true }, internet = true, acteurs = Sim.usine().acteurs })
  p:allumer(); Sim.avancer(2); assert(p:texte():find("Cliquez ou appuyez")); p:signal("OnKeyDown", p.g, 0, 13, 0); Sim.avancer(30)
  assert(p.G.systeme and p.G.systeme.ecran, p:texte()); voit(p, "Production")
end)
test("disque vide sans Internet Card : consigne claire", function()
  local p = Sim.ordi({ gpu = "T2", eeprom = T.EEPROM, disque = { ["/"] = true } }); p:allumer(); Sim.avancer(2)
  assert(p:texte():find("Copiez le contenu")); egal(p.actif, true)
end)
test("les textes sont traduits en anglais", function()
  local en, manque = assert(load(DISQUE["/usr/langues/en.lua"]))(), {}
  for p, s in pairs(DISQUE) do
    if p:match("%.lua$") and not p:find("langues") then
      for t in s:gmatch('[^%w_]L%("(.-[^\\])"') do if not en[t] then manque[t] = true end end
      if p:find("/usr/widgets/") then
        for t in s:gmatch('nom = "([^"]+)"') do if not en[t] then manque[t] = true end end
        for t in s:gmatch('description = "([^"]+)"') do if not en[t] then manque[t] = true end end
      end
    end
  end
  for t in (DISQUE["/bin/aide.lua"]):gmatch('{ "[^"]+", "([^"]+)" }') do if not en[t] then manque[t] = true end end
  for a, b in (DISQUE["/lib/bureau.lua"]):gmatch('{ "[%w]+", "([^"]+)", %d, "([^"]+)" }') do for _, t in ipairs({ a, b }) do if not en[t] then manque[t] = true end end end
  local l = {} for t in pairs(manque) do l[#l + 1] = t end table.sort(l)
  ECRIRE("manquants.txt", table.concat(l, "\n"))
  for k, v in pairs(en) do local function f(s) local r = {} for x in s:gsub("%%%%", ""):gmatch("%%[%d.]*%a") do r[#r + 1] = x end return table.concat(r) end if k:find("%%[sd]") then egal(f(v), f(k), k) end end
  egal(#l, 0, "textes sans traduction (sortie/manquants.txt)")
end)
test("manifeste à jour (sinon : node manifeste.js)", function()
  local U, vus = assert(load(DISQUE["/lib/util.lua"]))(), 0
  for t, s, p in DISQUE["/manifeste.txt"]:gmatch("fichier (%d+) (%d+) (%S+)") do
    local d = DISQUE["/" .. p]; assert(d, p .. " absent"); egal(#d, tonumber(t), p); egal(U.adler(d), tonumber(s), p); vus = vus + 1
  end
  local n = 0; for p in pairs(DISQUE) do if p:match("%.lua$") then n = n + 1 end end
  egal(vus, n, "nombre de fichiers"); egal(DISQUE["/manifeste.txt"]:match("version (%S+)"), DISQUE["/lib/systeme.lua"]:match('version = "([^"]+)"'))
end)
test("script d'essai du lot 0", function()
  for _, g in ipairs({ "T2", "T1" }) do
    local p = Sim.ordi({ gpu = g, eeprom = SOURCES["eeprom/essai.lua"], disque = { ["/"] = true }, acteurs = Sim.usine().acteurs })
    p:allumer(); Sim.avancer(3); egal(p.actif, true, tostring(p.erreur)); image(p, "essai-" .. g)
    for _, l in ipairs(p.journal) do assert(not l:find("NON") and not l:find("dessin :"), l) end
    egal(#p.journal, 13)
  end
end)
