-- Traduit les signaux du mod en touches et en texte.
local M = {}
local NOMS = { [8] = "effacer", [9] = "tab", [13] = "entree", [27] = "echap", [33] = "pagehaut", [34] = "pagebas", [35] = "fin", [36] = "debut",
  [37] = "gauche", [38] = "haut", [39] = "droite", [40] = "bas", [46] = "suppr", [32] = "espace" }
for i = 1, 12 do NOMS[111 + i] = "f" .. i end
for i = 0, 9 do NOMS[48 + i] = tostring(i); NOMS[96 + i] = tostring(i) end
for i = 65, 90 do NOMS[i] = string.char(i):lower() end

function M.touche(c, code, mod)
  mod = mod or 0
  return { nom = NOMS[code] or NOMS[c] or "", ctrl = mod & 4 ~= 0, maj = mod & 8 ~= 0, alt = mod & 16 ~= 0 }
end

-- AltGr arrive comme Ctrl + Alt : le caractère est alors voulu.
function M.caractere(c, mod)
  mod = mod or 0
  if (mod & 4 ~= 0) ~= (mod & 16 ~= 0) then return nil end
  if type(c) ~= "string" or c == "" or c:find("%c") then return nil end
  return c
end

return M
