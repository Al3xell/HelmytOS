-- Textes : le français est la clé, les autres langues traduisent.
local M = { code = "fr", mots = {} }

function M.choisir(code)
  M.code = code
  M.mots = {}
  if code ~= "fr" then
    local ok, t = pcall(charger, "/usr/langues/" .. code .. ".lua")
    if ok and type(t) == "table" then M.mots = t end
  end
end

return setmetatable(M, { __call = function(_, s, ...)
  s = M.mots[s] or s
  if select("#", ...) > 0 then return s:format(...) end
  return s
end })
