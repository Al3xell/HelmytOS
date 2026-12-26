-- Couleurs de DESIGN.md.
local HEX = {
  fond = "06141C", tuile = "0B2633", trait = "28596B", piste = "123746",
  texte = "D6F3F8", doux = "8FBAC6", actif = "5FE0F5", actif2 = "A9EEF9", actif3 = "3BA9C4",
  alerte = "FFB347", encre = "06141C",
}
local M = {}
for k, h in pairs(HEX) do
  local function c(i) return tonumber(h:sub(i, i + 1), 16) / 255 end
  M[k] = { r = c(1), g = c(3), b = c(5), a = 1 }
end
return M
