-- Interpréteur de commandes. Chaque commande est un fichier de /bin qui renvoie function(s, args).
local F, N, U = require("fichiers"), require("noyau"), require("util")
local L = require("langue")
local M = {}

function M.session() return { dossier = "/home", ecrire = print } end

function M.mots(t)
  local r, i = {}, 1
  while true do
    i = t:find("%S", i)
    if not i then return r end
    local q = t:sub(i, i)
    if q == '"' or q == "'" then
      local e = t:find(q, i + 1, true)
      if not e then return nil, L("guillemet non fermé") end
      r[#r + 1] = t:sub(i + 1, e - 1)
      i = e + 1
    else
      local e = t:find("%s", i) or #t + 1
      r[#r + 1] = t:sub(i, e - 1)
      i = e
    end
  end
end

local function executer(s, nom, g, fin)
  return N.creer(nom, g, { a_la_fin = function(p, e)
    if e then s.ecrire("! " .. nom .. " : " .. e, "alerte") end
    if fin then fin(p, e) end
  end })
end

-- Script de l'utilisateur : accès à toute l'API du mod, print écrit dans la session.
function M.script(s, chemin, args, fin)
  local env = setmetatable({
    print = function(...)
      local t = table.pack(...)
      for i = 1, t.n do t[i] = tostring(t[i]) end
      s.ecrire(table.concat(t, "  "))
    end,
    sleep = N.dormir, arg = args,
  }, { __index = _G })
  return executer(s, F.nom(chemin), function()
    local code, e = F.lire(chemin)
    if not code then error(e, 0) end
    local g, e2 = load(code, "=" .. F.nom(chemin), "t", env)
    if not g then error(e2, 0) end
    g(table.unpack(args))
  end, fin)
end

function M.lancer(s, ligne, fin)
  local m, e = M.mots(ligne)
  if not m then s.ecrire("! " .. e, "alerte") if fin then fin() end return end
  local nom = table.remove(m, 1)
  if nom:match("%.lua$") then
    local p = F.joindre(s.dossier, nom)
    if F.existe(p) then return M.script(s, p, m, fin) end
  end
  local p = nom:match("^[%w_]+$") and "/bin/" .. nom .. ".lua"
  if not p or not F.existe(p) then
    s.ecrire("! " .. L("commande inconnue : %s", nom), "alerte")
    if fin then fin() end
    return
  end
  return executer(s, nom, function() charger(p)(s, m) end, fin)
end

function M.completer(s, t)
  local debut, mot = t:match("^(.-)(%S*)$")
  local l = {}
  if debut == "" then
    for _, f in ipairs(F.liste("/bin") or {}) do l[#l + 1] = f.nom:gsub("%.lua$", "") .. "" end
  end
  local dos, base = mot:match("^(.*/)([^/]*)$")
  base = base or mot
  for _, f in ipairs(F.liste(F.joindre(s.dossier, dos or ".")) or {}) do l[#l + 1] = f.nom .. (f.dossier and "/" or "") end
  local r = {}
  for _, x in ipairs(l) do if x:sub(1, #base) == base then r[#r + 1] = x end end
  if #r == 0 then return t, r end
  local commun = r[1]
  for _, x in ipairs(r) do while x:sub(1, #commun) ~= commun do commun = commun:sub(1, -2) end end
  local fin = #r == 1 and commun:sub(-1) ~= "/" and " " or ""
  return debut .. (dos or "") .. commun .. fin, r
end

-- Aides pour les commandes.
function M.chemin(s, p) return F.joindre(s.dossier, p or ".") end
function M.exiger(v, usage) if not v then error(L("usage : %s", usage), 0) end return v end
function M.ok(r, e) if not r then error(tostring(e), 0) end return r end
function M.machine(s, q)
  local v = systeme.usine.vue("local")
  local t = {}
  for _, m in ipairs(v.machines()) do
    if m.id == q or m.nom:lower() == q:lower() then return { m } end
    if m.nom:lower():find(q:lower(), 1, true) or (m.groupe or ""):lower() == q:lower() then t[#t + 1] = m end
  end
  if #t == 0 then error(L("machine introuvable : %s", q), 0) end
  return t
end

return M
