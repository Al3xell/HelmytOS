-- Zone de dessin en cellules. Elle ne dessine pas : elle enregistre des ordres,
-- que le moteur T1 ou T2 exécute. Même code d'application pour les deux écrans.
local U = require("util")
local S = {}
S.__index = S

-- o : { riche = bool (T2), focus = n° de l'élément choisi au clavier }
function S.neuve(w, h, o)
  o = o or {}
  local s = setmetatable({ w = w, h = h, ox = 0, oy = 0, x0 = 0, y0 = 0, x1 = w, y1 = h, riche = o.riche }, S)
  s.r = { ordres = {}, zones = {}, focus = o.focus, n = 0 }
  return s
end

function S:partie(x, y, w, h)
  local X, Y = self.ox + x, self.oy + y
  return setmetatable({
    w = w, h = h, ox = X, oy = Y, r = self.r, riche = self.riche,
    x0 = math.max(self.x0, X), y0 = math.max(self.y0, Y),
    x1 = math.min(self.x1, X + w), y1 = math.min(self.y1, Y + h),
  }, S)
end

function S:ordre(t) local o = self.r.ordres; o[#o + 1] = t; return t end

function S:fond(x, y, w, h, c)
  local X, Y = math.max(self.ox + x, self.x0), math.max(self.oy + y, self.y0)
  local X2, Y2 = math.min(self.ox + x + w, self.x1), math.min(self.oy + y + h, self.y1)
  if X2 > X and Y2 > Y then self:ordre({ "fond", X, Y, X2 - X, Y2 - Y, c or "tuile" }) end
end

function S:texte(x, y, s, c, f)
  s = tostring(s):gsub("[%c]", " ")
  local X, Y = self.ox + x, self.oy + y
  if Y < self.y0 or Y >= self.y1 or X >= self.x1 then return end
  local n = U.len(s)
  if X < self.x0 then s = U.sub(s, self.x0 - X + 1); n = n - (self.x0 - X); X = self.x0 end
  if n <= 0 then return end
  if X + n > self.x1 then s = U.couper(s, self.x1 - X) end
  if s ~= "" then self:ordre({ "texte", X, Y, s, c or "texte", f }) end
end

function S:droite(x, y, s, c, f) s = tostring(s); self:texte(x - U.len(s), y, s, c, f) end
function S:centre(y, s, c) s = tostring(s); self:texte((self.w - U.len(s)) // 2, y, s, c) end

-- Gros texte : 2 lignes de haut et 2 fois plus large sur T2, texte normal sur T1.
-- Renvoie la hauteur prise.
function S:gros(x, y, s, c)
  s = tostring(s)
  if not self.riche then self:texte(x, y, s, c); return 1 end
  local X, Y = self.ox + x, self.oy + y
  if Y + 2 > self.y1 or X + U.len(s) * 2 > self.x1 then self:texte(x, y, s, c); return 2 end
  if Y >= self.y0 and X >= self.x0 then self:ordre({ "gros", X, Y, s, c or "texte" }) end
  return 2
end

-- style : "normal", "actif" ou "alerte". fermer : fonction du [x] en haut à droite (facultatif).
-- Renvoie la partie intérieure et l'ordre (modifiable).
function S:cadre(x, y, w, h, titre, style, fermer)
  local o = self:ordre({ "cadre", self.ox + x, self.oy + y, w, h, U.couper(titre or "", w - (fermer and 11 or 6)), style or "normal", fermer ~= nil })
  local haut = self.riche and 2 or 1
  if fermer then self:zone(x + w - 6, y, 5, haut, fermer, { souris = true }) end
  return self:partie(x + 2, y + haut, w - 4, h - haut - 1), o
end

function S:barre(x, y, w, v, c)
  local Y = self.oy + y
  if Y < self.y0 or Y >= self.y1 then return end
  w = math.min(w, self.x1 - self.ox - x)
  if w > 0 then self:ordre({ "barre", self.ox + x, Y, w, U.borner(v or 0, 0, 1), c or "actif" }) end
end

function S:trait(x, y, w)
  local Y = self.oy + y
  if Y < self.y0 or Y >= self.y1 then return end
  w = math.min(w, self.x1 - self.ox - x)
  if w > 0 then self:ordre({ "trait", self.ox + x, Y, w }) end
end

-- liste : { { v = 0..1, c = couleur, nom = texte }, ... } de l'extérieur vers l'intérieur.
-- Sur T1, une barre par mesure.
function S:anneau(x, y, w, h, liste, centre, sous)
  if self.riche then
    if self.oy + y + h <= self.y1 then
      self:ordre({ "anneau", self.ox + x, self.oy + y, w, h, liste, centre, sous })
    end
    return
  end
  local l = 0
  if centre and sous then self:texte(x, y, centre .. "  " .. sous, "actif"); l = 2 end
  for _, m in ipairs(liste) do
    if l >= h then return end
    local nom = U.remplir(m.nom or "", math.min(13, w // 3))
    self:texte(x, y + l, nom, "doux")
    local dx = U.len(nom) + 1
    self:barre(x + dx, y + l, math.max(1, w - dx - 6), m.v, m.c)
    self:droite(x + w, y + l, U.pct(m.v))
    l = l + 1
  end
end

function S:icone(x, y, nom)
  if self.riche then self:ordre({ "icone", self.ox + x, self.oy + y, nom }) end
end

-- Zone cliquable, aussi accessible par Tab puis Entrée. Renvoie true si elle a le focus.
function S:zone(x, y, w, h, f, o)
  local r = self.r
  local z = { self.ox + x, self.oy + y, self.ox + x + w, self.oy + y + h, f }
  if not (o and o.souris) then
    r.n = r.n + 1
    z.n = r.n
  end
  if z[1] < self.x1 and z[2] < self.y1 and z[4] > self.y0 then r.zones[#r.zones + 1] = z end
  return z.n ~= nil and z.n == r.focus
end

-- style : "plein" (action principale) ou nil. Renvoie la largeur. Un nom trop long est coupé.
function S:bouton(x, y, nom, f, style)
  nom = U.couper(nom, self.x1 - self.ox - x - 4)
  local w = U.len(nom) + 4
  if self.oy + y >= self.y1 or self.oy + y < self.y0 then
    self:zone(x, y, w, 1, f)
    return w
  end
  local choisi = self:zone(x, y, w, 1, f)
  self:ordre({ "bouton", self.ox + x, self.oy + y, w, nom, style, choisi })
  return w
end

-- Suite de boutons, avec retour à la ligne. l : { { nom, fonction, style }, ... }
function S:boutons(x, y, l)
  local cx, pas = x, self.riche and 2 or 1
  for _, b in ipairs(l) do
    local w = U.len(b[1]) + 4
    if cx > x and cx + w > self.w then cx = x; y = y + pas end
    self:bouton(cx, y, b[1], b[2], b[3])
    cx = cx + w + 1
  end
  return y + pas
end

return S
