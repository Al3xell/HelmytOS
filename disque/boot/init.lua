-- Fournit require() et charger(), absents du mod, puis lance le système.
local function lire(p)
  if not filesystem.exists(p) then error("fichier absent : " .. p, 0) end
  local f, r = filesystem.open(p, "r"), {}
  while true do
    local b = f:read(4096)
    if not b or b == "" then break end
    r[#r + 1] = b
  end
  f:close()
  return table.concat(r)
end

-- isole : les variables globales du fichier restent chez lui (widgets du joueur).
function charger(p, isole)
  local env = isole and setmetatable({}, { __index = _G }) or _G
  local f, e = load(lire(p), "=" .. p:match("([^/]*)$"), "t", env)
  if not f then error(e, 0) end
  return f()
end

local modules = {}
function require(nom)
  local m = modules[nom]
  if m == nil then
    m = charger("/lib/" .. nom .. ".lua")
    if m == nil then m = true end
    modules[nom] = m
  end
  return m
end

require("systeme").lancer()
