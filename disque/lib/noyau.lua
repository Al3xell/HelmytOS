-- Noyau : processus, minuteries, signaux. Une erreur ferme le processus fautif, pas l'OS.
-- Un processus est soit une coroutine (service, script), soit une application (fonctions appelées
-- par le bureau). Limite connue : une boucle sans fin sans pause bloque tout l'ordinateur.
local J = require("journal")
local M = { liste = {}, suivant = 1, ecoute = {} }

function M.ms() return computer.millis() end

local function trace(e)
  if type(e) == "table" and e.fin then return e end
  local t = tostring(e)
  return t
end

function M.creer(nom, fonction, o)
  local p = { pid = M.suivant, nom = nom, etat = "actif", debut = M.ms(), reveil = 0 }
  for k, v in pairs(o or {}) do p[k] = v end
  M.suivant = M.suivant + 1
  M.liste[p.pid] = p
  if fonction then
    p.co = coroutine.create(function() return fonction(p) end)
  end
  return p
end

function M.finir(p, erreur)
  if not M.liste[p.pid] then return end
  M.liste[p.pid] = nil
  p.etat = erreur and "erreur" or "fini"
  p.erreur = erreur
  if erreur then J.noter("erreur", p.nom .. " (" .. p.pid .. ") : " .. erreur) end
  if p.a_la_fin then
    local ok, e = pcall(p.a_la_fin, p, erreur)
    if not ok then J.noter("erreur", "fin de " .. p.nom .. " : " .. tostring(e)) end
  end
end

function M.tuer(pid)
  local p = M.liste[pid]
  if not p then return nil, "processus inconnu : " .. tostring(pid) end
  if p.protege then return nil, p.nom .. " est nécessaire au système" end
  p.tue = true
  M.finir(p)
  return true
end

-- Appelle une fonction au nom d'un processus. En cas d'erreur, le processus se termine.
function M.proteger(p, f, ...)
  if p and not M.liste[p.pid] then return nil end
  local avant = M.courant
  M.courant = p
  local r = table.pack(xpcall(f, trace, ...))
  M.courant = avant
  if r[1] then return table.unpack(r, 2, r.n) end
  M.finir(p, tostring(r[2]))
end

-- À appeler dans une coroutine.
function M.dormir(s) return coroutine.yield("dormir", s or 0) end
function M.attendre(condition, delai)
  local fin = M.ms() + (delai or 10) * 1000
  while not condition() do
    if M.ms() >= fin then return false end
    M.dormir(0.05)
  end
  return true
end

function M.abonner(nom, f)
  M.ecoute[nom] = M.ecoute[nom] or {}
  table.insert(M.ecoute[nom], f)
end
function M.emettre(nom, ...)
  for _, f in ipairs(M.ecoute[nom] or {}) do
    local ok, e = pcall(f, ...)
    if not ok then J.noter("erreur", "signal " .. nom .. " : " .. tostring(e)) end
  end
end

-- Fait avancer les coroutines prêtes. Renvoie le délai avant la prochaine, en secondes.
function M.tour()
  local t = M.ms()
  local pids = {}
  for pid, p in pairs(M.liste) do if p.co and p.reveil <= t then pids[#pids + 1] = pid end end
  table.sort(pids)
  for _, pid in ipairs(pids) do
    local p = M.liste[pid]
    if p then
      M.courant = p
      local ok, quoi, s = coroutine.resume(p.co)
      M.courant = nil
      if not ok then M.finir(p, tostring(quoi))
      elseif coroutine.status(p.co) == "dead" then M.finir(p)
      elseif quoi == "dormir" then p.reveil = M.ms() + math.max(0, tonumber(s) or 0) * 1000
      else p.reveil = M.ms() + 50 end
    end
  end
  local prochain = 1
  t = M.ms()
  for _, p in pairs(M.liste) do
    if p.co then prochain = math.min(prochain, (p.reveil - t) / 1000) end
  end
  return math.max(0, prochain)
end

return M
