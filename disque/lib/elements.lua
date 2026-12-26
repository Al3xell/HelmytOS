-- Éléments d'interface réutilisés : champ de saisie et liste.
local U = require("util")
local M = {}

local C = {}
C.__index = C
function M.champ(texte) texte = texte or ""; return setmetatable({ t = texte, p = U.len(texte) }, C) end
function C:mettre(t) self.t = t; self.p = U.len(t) end
function C:texte(c) self.t = U.sub(self.t, 1, self.p) .. c .. U.sub(self.t, self.p + 1); self.p = self.p + U.len(c) end
function C:touche(k)
  local n = U.len(self.t)
  if k.nom == "effacer" then
    if self.p > 0 then self.t = U.sub(self.t, 1, self.p - 1) .. U.sub(self.t, self.p + 1); self.p = self.p - 1 end
  elseif k.nom == "suppr" then self.t = U.sub(self.t, 1, self.p) .. U.sub(self.t, self.p + 2)
  elseif k.nom == "gauche" then self.p = math.max(0, self.p - 1)
  elseif k.nom == "droite" then self.p = math.min(n, self.p + 1)
  elseif k.nom == "debut" then self.p = 0
  elseif k.nom == "fin" then self.p = n
  else return false end
  return true
end
function C:dessiner(s, x, y, w, actif)
  s:fond(x, y, w, 1, "fond")
  local d = math.max(0, self.p - w + 2)
  s:texte(x, y, U.remplir(U.sub(self.t, d + 1, d + w), w), "texte", "fond")
  if actif ~= false then
    local c = U.sub(self.t, self.p + 1, self.p + 1)
    s:texte(x + self.p - d, y, c == "" and " " or c, "encre", "actif")
  end
end

local Li = {}
Li.__index = Li
-- o.ligne(e, w) -> texte, couleur, texte de droite ; o.ouvrir(e, i)
function M.liste(o) o.i = o.i or 1; o.d = 0; return setmetatable(o, Li) end
function Li:choisi() return self.l and self.l[self.i] end
function Li:touche(k)
  local n = #(self.l or {})
  if k.nom == "haut" then self.i = math.max(1, self.i - 1)
  elseif k.nom == "bas" then self.i = math.min(math.max(1, n), self.i + 1)
  elseif k.nom == "pagehaut" then self.i = math.max(1, self.i - 10)
  elseif k.nom == "pagebas" then self.i = math.min(math.max(1, n), self.i + 10)
  elseif k.nom == "entree" and self.ouvrir and n > 0 then self.ouvrir(self.l[self.i], self.i)
  else return false end
  return true
end
function Li:molette(d) self:touche({ nom = d > 0 and "haut" or "bas" }) end
function Li:dessiner(s, l, y, h, vide)
  self.l = l
  y = y or 0
  h = h or s.h - y
  if #l == 0 then
    for i, t in ipairs(U.lignes(vide or "", s.w)) do s:texte(0, y + i - 1, t, "doux") end
    return
  end
  self.i = U.borner(self.i, 1, #l)
  if self.i <= self.d then self.d = self.i - 1 end
  if self.i > self.d + h then self.d = self.i - h end
  self.d = U.borner(self.d, 0, math.max(0, #l - h))
  for k = 1, math.min(h, #l - self.d) do
    local i = self.d + k
    local t, c, dr = self.ligne(l[i], s.w)
    local f = i == self.i and "actif" or nil
    local yy = y + k - 1
    if f then s:fond(0, yy, s.w, 1, f) end
    local wd = dr and U.len(dr) + 1 or 0
    s:texte(1, yy, U.couper(t, s.w - 2 - wd), f and "encre" or c, f)
    if dr then s:droite(s.w - 1, yy, dr, f and "encre" or c, f) end
    s:zone(0, yy, s.w, 1, function()
      if self.i == i and self.ouvrir then self.ouvrir(l[i], i) else self.i = i; if self.change then self.change(l[i], i) end end
    end, { souris = true })
  end
  if #l > h then s:droite(s.w, y + h - 1, self.i .. "/" .. #l, "doux") end
end

return M
