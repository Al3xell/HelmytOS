-- HelmytOS, lot 0 : essais à faire en jeu, avant ou sans l'OS.
-- Collez ce script dans l'EEPROM. Chaque ligne donne un résultat : OK, NON ou une mesure.
-- Rien n'est modifié dans l'usine. Un petit fichier est écrit puis effacé sur le disque.
local lignes, gpu, t2, clics, touches = {}, nil, false, "aucun", "aucune"
local function noter(nom, f)
  local ok, r = pcall(f)
  local s = (ok and "OK   " or "NON  ") .. nom .. " : " .. tostring(r)
  lignes[#lignes + 1] = s
  computer.log(ok and 1 or 3, "[essai] " .. s)
end

noter("carte graphique", function()
  gpu = computer.getPCIDevices(classes.FINComputerGPUT2)[1]
  t2 = gpu ~= nil
  gpu = gpu or computer.getPCIDevices(classes.GPUT1)[1]
  return t2 and "T2" or gpu and "T1" or error("aucune", 0)
end)
noter("écran", function()
  local e = computer.getPCIDevices(classes.FINComputerScreen)[1]
  local ou = "interne"
  if not e then
    ou = "grand écran"
    local id = component.findComponent(classes.Screen)[1]
    e = id and component.proxy(id)
  end
  if not e then error("aucun", 0) end
  gpu:bindScreen(e)
  return ou
end)
noter("erreur dans une coroutine", function()
  local ok = coroutine.resume(coroutine.create(function() error("voulue") end))
  if ok then error("non détectée", 0) end
  return "isolée"
end)
noter("pause dans une coroutine", function()
  local c = coroutine.create(function() return pcall(function() coroutine.yield(1) return 2 end) end)
  coroutine.resume(c)
  local _, _, v = coroutine.resume(c)
  if v ~= 2 then error("perdue", 0) end
  return "reprise"
end)
noter("disque et accents", function()
  filesystem.initFileSystem("/dev")
  for _, n in ipairs(filesystem.children("/dev")) do
    if n ~= "serial" then
      filesystem.mount("/dev/" .. n, "/")
      local s = "éàçœ … ─ █"
      local f = filesystem.open("/essai-helmytos.txt", "w")
      f:write(s) f:close()
      f = filesystem.open("/essai-helmytos.txt", "r")
      local l = f:read(100) f:close()
      filesystem.move("/essai-helmytos.txt", "/essai-helmytos-2.txt")
      local bouge = filesystem.exists("/essai-helmytos-2.txt") and not filesystem.exists("/essai-helmytos.txt")
      filesystem.remove("/essai-helmytos-2.txt", false)
      if l ~= s then error("texte différent", 0) end
      if not bouge then error("déplacement refusé", 0) end
      return n:sub(1, 8)
    end
  end
  error("aucun disque", 0)
end)
for _, c in ipairs({ "Factory", "Manufacturer", "FGBuildableStorage", "CircuitSwitch", "PowerStorage", "Screen" }) do
  noter("classe " .. c, function()
    local k = classes[c]
    if not k then error("inconnue", 0) end
    return #component.findComponent(k) .. " sur le réseau"
  end)
end
noter("lecture d'une machine", function()
  local id = component.findComponent(classes.Manufacturer)[1]
  if not id then error("aucune", 0) end
  local m = component.proxy(id)
  local r = m:getRecipe()
  return ("%s, productivité %.2f, recette %s"):format(m:getType().displayName, m.productivity, r and r.name or "-")
end)
noter("circuit électrique", function()
  local id = component.findComponent(classes.Factory)[1]
  local c = component.proxy(id):getPowerConnectors()[1]:getCircuit()
  return ("%.1f / %.1f MW, fusible %s"):format(c.consumption, c.capacity, tostring(c.isFuesed))
end)

local images, duree = 0, 0
local C = { fond = { r = 0.024, g = 0.078, b = 0.11, a = 1 }, texte = { r = 0.839, g = 0.953, b = 0.973, a = 1 }, actif = { r = 0.373, g = 0.878, b = 0.961, a = 1 }, piste = { r = 0.071, g = 0.216, b = 0.275, a = 1 } }
local function dessiner()
  local u, m = computer.getMemory()
  local bas = {
    ("mémoire %d / %d Ko, dernière image %d ms, images %d"):format(u // 1024, m // 1024, duree, images),
    "dernier clic : " .. clics, "dernière touche : " .. touches, "Cliquez sur l'écran, tapez des lettres accentuées, AltGr, Alt+1, Tab.",
  }
  local t = computer.millis()
  if t2 then
    local e = gpu:getScreenSize()
    gpu:drawRect({ x = 0, y = 0 }, e, C.fond, "", 0)
    local y = 10
    for _, l in ipairs({ ("écran %d x %d"):format(e.x // 1, e.y // 1), table.unpack(lignes) }) do gpu:drawText({ x = 10, y = y }, l, 12, C.texte, true) y = y + 24 end
    for _, l in ipairs(bas) do gpu:drawText({ x = 10, y = y + 10 }, l, 12, C.actif, true) y = y + 24 end
    local r, x, z = 90, e.x - 130, 130
    for _, a in ipairs({ { 1, C.piste }, { 0.7, C.actif } }) do
      local p = {}
      for i = 0, 60 do local w = 2 * math.pi * a[1] * i / 60 p[#p + 1] = { x = x + r * math.sin(w), y = z - r * math.cos(w) } end
      gpu:drawLines(p, 14, a[2])
    end
  else
    gpu:setSize(120, 30)
    gpu:setBackground(0.0003, 0.007, 0.012, 1)
    gpu:setForeground(0.67, 0.9, 0.95, 1)
    gpu:fill(0, 0, 120, 30, " ")
    local y = 1
    for _, l in ipairs(lignes) do gpu:setText(1, y, l) y = y + 1 end
    for _, l in ipairs(bas) do gpu:setText(1, y + 1, l) y = y + 1 end
  end
  gpu:flush()
  duree = computer.millis() - t
  images = images + 1
end

if gpu then event.listen(gpu) end
while true do
  if gpu then
    local ok, e = pcall(dessiner)
    if not ok then computer.log(3, "[essai] dessin : " .. tostring(e)) end
  end
  local n, _, a, b, c = event.pull(1)
  if n == "OnMouseDown" then clics = type(a) == "number" and ("colonne %d, ligne %d"):format(a, b) or ("%d, %d"):format(a.x // 1, a.y // 1)
  elseif n == "OnKeyDown" then touches = ("code %s, modificateurs %s"):format(tostring(b), tostring(c))
  elseif n == "OnKeyChar" then touches = touches .. ", caractère " .. tostring(a) end
end
