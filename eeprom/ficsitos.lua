-- FicsitOS : script de démarrage à coller dans l'EEPROM.
-- Trouve le disque, termine ou annule une mise à jour coupée, puis lance l'OS.
-- Installation par Internet Card : adresse du dossier du projet (se termine par /).
local ADRESSE = ""

local fs = filesystem
local DOSSIERS = { "/boot", "/bin", "/lib", "/usr" }

local function lire(p)
  if not fs.exists(p) then return nil end
  local f, r = fs.open(p, "r"), {}
  while true do
    local b = f:read(4096)
    if not b or b == "" then break end
    r[#r + 1] = b
  end
  f:close()
  return table.concat(r)
end
local function ecrire(p, s)
  local d = p:match("^(.+)/[^/]*$")
  if d and not fs.exists(d) then fs.createDir(d, true) end
  local f = fs.open(p, "w")
  for i = 1, #s, 4096 do f:write(s:sub(i, i + 4095)) end
  f:close()
end
local function copier(a, b)
  if fs.isDir(a) then
    if not fs.exists(b) then fs.createDir(b, true) end
    for _, n in ipairs(fs.children(a)) do copier(a .. "/" .. n, b .. "/" .. n) end
  else ecrire(b, lire(a)) end
end

local gpu, t2, ecran
pcall(function()
  gpu = computer.getPCIDevices(classes.FINComputerGPUT2)[1]
  t2 = gpu ~= nil
  gpu = gpu or computer.getPCIDevices(classes.GPUT1)[1]
  ecran = computer.getPCIDevices(classes.FINComputerScreen)[1]
  if not ecran then
    local id = component.findComponent(classes.Screen)[1]
    ecran = id and component.proxy(id)
  end
  if gpu and ecran then gpu:bindScreen(ecran) end
end)
local function dire(...)
  local l = { ... }
  computer.log(1, "[FicsitOS] " .. table.concat(l, " "))
  if not gpu or not ecran then return end
  pcall(function()
    if t2 then
      local t = gpu:getScreenSize()
      gpu:drawRect({ x = 0, y = 0 }, t, { r = 0.02, g = 0.08, b = 0.11, a = 1 }, "", 0)
      for i, s in ipairs(l) do gpu:drawText({ x = 40, y = 10 + i * 30 }, s, 14, { r = 0.84, g = 0.95, b = 0.97, a = 1 }, true) end
    else
      gpu:setSize(120, 30)
      gpu:setBackground(0, 0, 0, 1)
      gpu:setForeground(1, 1, 1, 1)
      gpu:fill(0, 0, 120, 30, " ")
      for i, s in ipairs(l) do gpu:setText(2, i, s) end
    end
    gpu:flush()
  end)
end

-- Disque : celui qui contient l'OS, sinon le premier trouvé.
fs.initFileSystem("/dev")
local disques, choisi = {}, nil
for _, n in ipairs(fs.children("/dev")) do if n ~= "serial" then disques[#disques + 1] = n end end
table.sort(disques)
for _, n in ipairs(disques) do
  if pcall(fs.mount, "/dev/" .. n, "/") then
    if fs.exists("/boot/init.lua") or fs.exists("/maj/etat") then choisi = n break end
    fs.unmount("/")
  end
end

-- L'arrêt demandé par reset() n'est pas immédiat : on attend sans rien faire.
local function relancer() computer.reset() while true do event.pull(1) end end

local function restaurer(raison)
  dire("Mise à jour annulée : " .. raison, "Retour à la version précédente...")
  for _, d in ipairs(DOSSIERS) do
    if fs.exists("/ancien" .. d) then
      if fs.exists(d) then fs.remove(d, true) end
      copier("/ancien" .. d, d)
    end
  end
  ecrire("/maj/etat", "annulee")
end

local function installer()
  if not disques[1] then dire("Aucun disque.", "Placez un disque dur dans cet ordinateur, puis redémarrez-le.") return end
  local carte = computer.getPCIDevices(classes.FINInternetCard)[1]
  if ADRESSE == "" or not carte then
    dire("FicsitOS n'est pas sur ce disque.",
      ADRESSE == "" and "Copiez le contenu du dossier « disque » sur ce disque, puis redémarrez."
      or "Ajoutez une Internet Card, ou copiez les fichiers à la main, puis redémarrez.")
    return
  end
  dire("FicsitOS n'est pas sur ce disque.", "Cliquez ou appuyez sur une touche pour l'installer.", "Disque : " .. disques[1])
  if gpu then event.listen(gpu) end
  repeat local s = event.pull(1) until s == "OnMouseDown" or s == "OnKeyDown"
  fs.mount("/dev/" .. disques[1], "/")
  local function prendre(p)
    for _ = 1, 3 do
      local code, d = carte:request(ADRESSE .. p, "GET", ""):await()
      if code == 200 then return d end
    end
    error("téléchargement impossible : " .. p, 0)
  end
  local liste = {}
  for t, p in prendre("disque/manifeste.txt"):gmatch("fichier (%d+) %d+ (%S+)") do liste[#liste + 1] = { tonumber(t), p } end
  -- init.lua en dernier : une installation coupée recommence depuis le début.
  table.sort(liste, function(a, b) return (a[2] == "boot/init.lua" and 1 or 0) < (b[2] == "boot/init.lua" and 1 or 0) end)
  for i, f in ipairs(liste) do
    dire("Installation de FicsitOS", i .. " / " .. #liste, f[2])
    if f[2]:find("..", 1, true) then error("chemin refusé : " .. f[2], 0) end
    local d = prendre("disque/" .. f[2])
    if #d ~= f[1] then error("fichier incomplet : " .. f[2], 0) end
    ecrire("/" .. f[2], d)
  end
  relancer()
end

if not choisi then
  local ok, e = pcall(installer)
  if not ok then dire("Installation interrompue.", tostring(e), "Redémarrez l'ordinateur pour recommencer.") end
  while true do event.pull(60) end
end

-- Une mise à jour passe par : bascule, essai, essai2, ok.
local etat = lire("/maj/etat")
if etat == "bascule" or etat == "essai2" or etat == "" then
  if fs.exists("/ancien/complet") then restaurer(etat == "essai2" and "la nouvelle version n'a pas démarré" or "elle a été coupée") end
elseif etat == "essai" then ecrire("/maj/etat", "essai2") end

local ok, e = xpcall(function()
  local f, m = load(lire("/boot/init.lua") or "error('fichier /boot/init.lua absent', 0)", "=init.lua", "t")
  if not f then error(m, 0) end
  f()
end, function(m) return tostring(m) .. "\n" .. debug.traceback() end)
if not ok then
  if etat == "essai" and fs.exists("/ancien/complet") then
    restaurer("la nouvelle version n'a pas démarré")
    relancer()
  end
  pcall(ecrire, "/var/log/arret.log", tostring(e))
  local l = { "FicsitOS s'est arrêté.", "Redémarrez l'ordinateur. Détail dans /var/log/arret.log :" }
  for x in tostring(e):gmatch("[^\n]+") do if #l < 14 then l[#l + 1] = x end end
  dire(table.unpack(l))
end
while true do event.pull(60) end
