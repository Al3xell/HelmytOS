-- Moteur GPU T1 : les mêmes ordres, en caractères.
local T = require("theme")
local U = require("util")
local M = {}
M.__index = M

-- Le T1 attend des couleurs linéaires, le T2 des couleurs sRVB (à confirmer en jeu).
local LIN = {}
for k, c in pairs(T) do LIN[k] = { c.r ^ 2.2, c.g ^ 2.2, c.b ^ 2.2 } end

function M.neuf(gpu)
  local e = setmetatable({ gpu = gpu, riche = false, appels = 0 }, M)
  gpu:setSize(120, 30)
  e.w, e.h = 120, 30
  return e
end

function M:mesurer()
  local w, h = self.gpu:getSize()
  local change = w ~= self.w or h ~= self.h
  self.w, self.h = w, h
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
  for i = 1, h - 2 do
    e:ecrire(x, y + i, "│", c, "tuile")
    e:ecrire(x + w - 1, y + i, "│", c, "tuile")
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

function M:afficher(couches)
  self.appels = 0
  self.c, self.f = nil, nil
  self:couleurs("texte", "fond")
  self.gpu:fill(0, 0, self.w, self.h, " ")
  for _, ordres in ipairs(couches) do
    for _, o in ipairs(ordres) do O[o[1]](self, o) end
  end
  self.gpu:flush()
end

return M
