-- Accès au disque. Toutes les fonctions renvoient nil, message en cas d'échec.
local D = require("donnees")
local M = {}
local fs = filesystem

local function essai(f, ...)
  local ok, r = pcall(f, ...)
  if ok then return r end
  return nil, tostring(r)
end

function M.existe(p) return essai(fs.exists, p) == true end
function M.dossier(p) return p == "/" or essai(fs.isDir, p) == true end

function M.lire(p)
  if not M.existe(p) or M.dossier(p) then return nil, "fichier introuvable : " .. p end
  return essai(function()
    local f = fs.open(p, "r")
    local r = {}
    while true do
      local b = f:read(4096)
      if not b or b == "" then break end
      r[#r + 1] = b
    end
    f:close()
    return table.concat(r)
  end)
end

function M.parent(p) return p:match("^(.*)/[^/]*$") ~= "" and p:match("^(.*)/[^/]*$") or "/" end
function M.nom(p) return p:match("([^/]*)$") end

function M.creer_dossier(p)
  if M.dossier(p) then return true end
  return essai(fs.createDir, p, true)
end

local function brut(p, s, mode)
  return essai(function()
    local f = fs.open(p, mode or "w")
    for i = 1, #s, 4096 do f:write(s:sub(i, i + 4095)) end
    f:close()
    return true
  end)
end

-- Dans le même dossier seulement. filesystem.move échoue toujours dans le mod, et rename renvoie
-- true même quand il refuse : seule la présence des fichiers fait foi.
local function renommer(a, b)
  local _, e = essai(fs.rename, a, M.nom(b))
  if M.existe(b) and not M.existe(a) then return true end
  return nil, e or "déplacement refusé"
end

-- Écrit d'abord à côté, puis remplace : une coupure laisse toujours une version lisible.
function M.ecrire(p, s)
  M.creer_dossier(M.parent(p))
  local ok, e = brut(p .. ".nouveau", s)
  if not ok then return nil, e end
  if M.existe(p) then essai(fs.remove, p, false) end
  return renommer(p .. ".nouveau", p)
end

function M.ajouter(p, s) M.creer_dossier(M.parent(p)); return brut(p, s, "a") end

function M.liste(p)
  local l, e = essai(fs.children, p)
  if not l then return nil, e end
  local r = {}
  for _, n in ipairs(l) do
    n = n:gsub("/$", "")
    if n ~= "" then r[#r + 1] = { nom = n, dossier = M.dossier(M.joindre(p, n)) } end
  end
  table.sort(r, function(a, b)
    if a.dossier ~= b.dossier then return a.dossier end
    return a.nom < b.nom
  end)
  return r
end

function M.joindre(base, p)
  if p:sub(1, 1) ~= "/" then p = base .. "/" .. p end
  local r = {}
  for n in p:gmatch("[^/]+") do
    if n == ".." then r[#r] = nil elseif n ~= "." then r[#r + 1] = n end
  end
  return "/" .. table.concat(r, "/")
end

function M.supprimer(p)
  if p == "/" then return nil, "refusé" end
  local ok, e = essai(fs.remove, p, true)
  if not ok then return nil, e or "suppression refusée" end
  return true
end

function M.deplacer(a, b)
  if M.existe(b) then return nil, "existe déjà : " .. b end
  if M.parent(a) == M.parent(b) then return renommer(a, b) end
  local ok, e = M.copier(a, b)
  if not ok then return nil, e end
  return M.supprimer(a)
end

function M.copier(a, b)
  if M.dossier(a) then
    if b == a or b:sub(1, #a + 1) == a .. "/" then return nil, "copie dans lui-même" end
    M.creer_dossier(b)
    for _, f in ipairs(M.liste(a) or {}) do
      local ok, e = M.copier(M.joindre(a, f.nom), M.joindre(b, f.nom))
      if not ok then return nil, e end
    end
    return true
  end
  local s, e = M.lire(a)
  if not s then return nil, e end
  return M.ecrire(b, s)
end

function M.lire_table(p)
  local s = M.lire(p) or M.lire(p .. ".nouveau")
  if not s then return nil, "absent" end
  return D.lire(s)
end

function M.ecrire_table(p, t) return M.ecrire(p, D.texte(t) .. "\n") end

return M
