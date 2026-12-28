-- Moteur GPU T1 : les mêmes ordres, en caractères.
local T = require("theme")
local U = require("util")
local M = {}
M.__index = M

-- Le T1 attend des couleurs linéaires, le T2 des couleurs sRVB (à confirmer en jeu).
local LIN = {}
for k, c in pairs(T) do LIN[k] = { c.r ^ 2.2, c.g ^ 2.2, c.b ^ 2.2 } end

function M.neuf(gpu)
  local e = setmetatable({ gpu = gpu, riche = false, appels = 0, pause = 35 }, M)
  gpu:setSize(120, 30)
  e.w, e.h = 120, 30
  return e
end

function M:mesurer()
  local w, h = self.gpu:getSize()
  local change = w ~= self.w or h ~= self.h
  self.w, self.h = w, h
  if change then self.blocs = nil end
  return change
end

function M:cellule(p) return p.x, p.y end

function M:couleurs(c, f)
  if self.c ~= c then local v = LIN[c]; self.gpu:setForeground(v[1], v[2], v[3], 1); self.c = c end
  if self.f ~= f then local v = LIN[f]; self.gpu:setBackground(v[1], v[2], v[3], 1); self.f = f end
end
function M:ecrire(x, y, s, c, f)
  self.appels = self.appels + 1
  self:couleurs(c, f)
  self.gpu:setText(x // 1, y // 1, s)
end

local O = {}
function O.fond(e, o)
  e:couleurs("texte", o[6]); e.appels = e.appels + 1
  e.gpu:fill(o[2], o[3], o[4], o[5], " ")
end
function O.texte(e, o) e:ecrire(o[2], o[3], o[4], o[5], o[6] or "tuile") end
function O.gros(e, o) e:ecrire(o[2], o[3], o[4], o[5], "tuile") end
function O.trait(e, o) e:ecrire(o[2], o[3], ("─"):rep(o[4]), "trait", "tuile") end
function O.barre(e, o)
  local n = U.arrondir(o[4] * o[5])
  if n > 0 then e:ecrire(o[2], o[3], ("█"):rep(n), o[6], "tuile") end
  if n < o[4] then e:ecrire(o[2] + n, o[3], ("░"):rep(o[4] - n), "trait", "tuile") end
end
function O.bouton(e, o)
  local plein = o[6] == "plein"
  local s = o[7] and "> " .. o[5] .. " <" or "[ " .. o[5] .. " ]"
  if o[7] then e:ecrire(o[2], o[3], s, "encre", "texte")
  else e:ecrire(o[2], o[3], s, plein and "encre" or "actif", plein and "actif" or "tuile") end
end
function O.cadre(e, o)
  local x, y, w, h = o[2], o[3], o[4], o[5]
  local c = o[7] == "alerte" and "alerte" or o[7] == "actif" and "actif" or "trait"
  e:couleurs("texte", "tuile"); e.appels = e.appels + 1
  e.gpu:fill(x, y, w, h, " ")
  e:ecrire(x, y, "┌" .. ("─"):rep(w - 2) .. "┐", c, "tuile")
  if h > 2 then
    e:couleurs(c, "tuile"); e.appels = e.appels + 2
    e.gpu:fill(x, y + 1, 1, h - 2, "│")
    e.gpu:fill(x + w - 1, y + 1, 1, h - 2, "│")
  end
  e:ecrire(x, y + h - 1, "└" .. ("─"):rep(w - 2) .. "┘", c, "tuile")
  if o[6] ~= "" then
    if o[7] == "normal" then e:ecrire(x + 2, y, " " .. o[6] .. " ", "actif", "tuile")
    else e:ecrire(x + 2, y, " " .. o[6] .. " ", "encre", c) end
  end
  if o[8] then
    if o[7] == "normal" then e:ecrire(x + w - 6, y, " [x] ", "actif", "tuile")
    else e:ecrire(x + w - 6, y, " [x] ", "encre", c) end
  end
end
function O.anneau() end
function O.icone() end

-- Deux listes d'ordres donnent-elles la même image ? Les blocs sont comparés à part.
local function pareil(a, b)
  if a == b then return true end
  if #a ~= #b then return false end
  for i = 1, #a do
    local x, y = a[i], b[i]
    if x ~= y then
      if x[1] ~= y[1] then return false end
      if x[1] ~= "bloc" then for j = 2, 8 do if x[j] ~= y[j] then return false end end end
    end
  end
  return true
end

-- Le T1 garde l'image précédente : seuls les blocs qui ont changé, et ceux posés dessus, sont redessinés.
-- Le jeu exécute peu d'instructions Lua par image : c'est ce calcul qui coûte, pas les appels au GPU.
function M:afficher(couches)
  self.appels = 0
  self.c, self.f = nil, nil
  local blocs, avant = {}, self.blocs
  for _, ordres in ipairs(couches) do
    local z = ordres.place or { 0, 0, self.w, self.h }
    blocs[#blocs + 1] = { "bloc", z[1], z[2], z[3], z[4], ordres }
    for _, o in ipairs(ordres) do if o[1] == "bloc" then blocs[#blocs + 1] = o end end
  end
  local tout = not avant or #avant ~= #blocs
  for i = 1, tout and 0 or #blocs do
    local a, b = avant[i], blocs[i]
    if a ~= b and (a[2] ~= b[2] or a[3] ~= b[3] or a[4] ~= b[4] or a[5] ~= b[5]) then tout = true break end
  end
  self.blocs = nil -- une erreur en cours de dessin force une image complète ensuite
  if tout then self:couleurs("texte", "fond"); self.appels = 1; self.gpu:fill(0, 0, self.w, self.h, " ") end
  local refaits = {}
  for i, b in ipairs(blocs) do
    local x, y, X, Y = b[2], b[3], b[2] + b[4], b[3] + b[5]
    local refaire = tout or avant[i] ~= b and not pareil(avant[i][6], b[6])
    if not refaire then
      for _, r in ipairs(refaits) do
        if x < r[2] + r[4] and r[2] < X and y < r[3] + r[5] and r[3] < Y then refaire = true break end
      end
    end
    if refaire then
      if not tout then
        refaits[#refaits + 1] = b
        self:couleurs("texte", "fond"); self.appels = self.appels + 1
        self.gpu:fill(x, y, b[4], b[5], " ")
      end
      for _, o in ipairs(b[6]) do if o[1] ~= "bloc" then O[o[1]](self, o) end end
    end
  end
  self.blocs = blocs
  if tout or refaits[1] then self.gpu:flush() end
end

return M
