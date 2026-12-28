-- Moteur GPU T2 : transforme les ordres d'une surface en dessins.
local T = require("theme")
local U = require("util")
local M = {}
M.__index = M

local ICONES = { -- lignes brisées dans un carré de 32
  usine = { { 4, 28, 4, 14, 12, 19, 12, 14, 20, 19, 20, 6, 28, 6, 28, 28, 4, 28 } },
  terminal = { { 5, 9, 12, 16, 5, 23 }, { 15, 24, 27, 24 } },
  fichiers = { { 4, 8, 13, 8, 16, 12, 28, 12, 28, 26, 4, 26, 4, 8 } },
  reseau = { { 16, 6, 16, 14 }, { 8, 24, 16, 14, 24, 24 }, { 13, 3, 19, 3, 19, 8, 13, 8, 13, 3 }, { 4, 23, 11, 23, 11, 29, 4, 29, 4, 23 }, { 21, 23, 28, 23, 28, 29, 21, 29, 21, 23 } },
  reglages = { { 4, 9, 28, 9 }, { 4, 16, 28, 16 }, { 4, 23, 28, 23 }, { 11, 6, 11, 12 }, { 21, 13, 21, 19 }, { 9, 20, 9, 26 } },
  energie = { { 18, 3, 7, 18, 15, 18, 13, 29, 25, 13, 17, 13, 18, 3 } },
  stocks = { { 4, 10, 16, 4, 28, 10, 28, 22, 16, 28, 4, 22, 4, 10, 16, 16, 28, 10 }, { 16, 16, 16, 28 } },
  editeur = { { 12, 8, 4, 16, 12, 24 }, { 20, 8, 28, 16, 20, 24 } },
  alertes = { { 16, 4, 29, 27, 3, 27, 16, 4 }, { 16, 12, 16, 20 }, { 16, 23, 16, 25 } },
  processus = { { 7, 8, 25, 8, 25, 24, 7, 24, 7, 8 }, { 11, 4, 11, 8 }, { 21, 4, 21, 8 }, { 11, 24, 11, 28 }, { 21, 24, 21, 28 } },
}

function M.neuf(gpu, taille)
  local e = setmetatable({ gpu = gpu, riche = true, demande = taille or 12, appels = 0, pause = 100 }, M)
  e:mesurer()
  return e
end

-- Calcule la grille. Renvoie true si elle a changé.
function M:mesurer()
  local ok, t = pcall(function() return self.gpu:getScreenSize() end)
  local W, H = 1440, 900
  if ok and t and (t.x or 0) >= 100 and (t.y or 0) >= 100 then W, H = t.x, t.y end
  local taille = self.demande
  local cw, ch, dy
  while true do
    cw = math.max(1, self.gpu:measureText("M", taille, true).x)
    local hf = self.gpu:getFontHeight(taille, true)
    ch = math.floor(hf * 1.2 + 0.5)
    dy = (ch - hf) // 2
    if (W // cw >= 78 and H // ch >= 24) or taille <= 6 then break end
    taille = taille - 1
  end
  local change = W ~= self.W or H ~= self.H or cw ~= self.cw
  self.W, self.H, self.cw, self.ch, self.dy, self.taille = W, H, cw, ch, dy, taille
  self.w, self.h = math.floor(W / cw), math.floor(H / ch)
  self.gl = self.gpu:measureText("M", taille * 2, true).x
  self.gdy = (ch * 2 - self.gpu:getFontHeight(taille * 2, true)) // 2
  return change
end

function M:cellule(p) return p.x // self.cw // 1, p.y // self.ch // 1 end

local function P(x, y) return { x = x, y = y } end

function M:rect(x, y, w, h, c)
  self.appels = self.appels + 1
  self.gpu:drawRect(P(x, y), P(w, h), T[c], "", 0)
end
function M:lignes(pts, e, c)
  self.appels = self.appels + 1
  self.gpu:drawLines(pts, e, T[c])
end
function M:ecrire(x, y, s, taille, c)
  self.appels = self.appels + 1
  self.gpu:drawText(P(x, y), s, taille, T[c], true)
end

local function arc(cx, cy, r, v, pas)
  local n = math.max(2, math.ceil(pas * v))
  local pts = {}
  for i = 0, n do
    local a = 2 * math.pi * v * i / n
    pts[i + 1] = P(cx + r * math.sin(a), cy - r * math.cos(a))
  end
  return pts
end

-- Graduations en une seule ligne brisée : 1 dessin au lieu de 60.
local function graduations(cx, cy, r, n)
  local pts = {}
  for i = 0, n do
    local a = 2 * math.pi * i / n
    local s, c = math.sin(a), math.cos(a)
    local l = i % 5 == 0 and 9 or 5
    pts[#pts + 1] = P(cx + r * s, cy - r * c)
    pts[#pts + 1] = P(cx + (r - l) * s, cy - (r - l) * c)
    pts[#pts + 1] = P(cx + r * s, cy - r * c)
  end
  return pts
end

local O = {}
function O.fond(e, o) e:rect(o[2] * e.cw, o[3] * e.ch, o[4] * e.cw, o[5] * e.ch, o[6]) end
function O.texte(e, o)
  local x, y = o[2] * e.cw, o[3] * e.ch
  if o[6] then e:rect(x, y, U.len(o[4]) * e.cw, e.ch, o[6]) end
  if o[4]:find("%S") then e:ecrire(x, y + e.dy, o[4], e.taille, o[5]) end
end
function O.gros(e, o) e:ecrire(o[2] * e.cw, o[3] * e.ch + e.gdy, o[4], e.taille * 2, o[5]) end
function O.trait(e, o)
  local y = (o[3] + 0.5) * e.ch
  e:lignes({ P(o[2] * e.cw, y), P((o[2] + o[4]) * e.cw, y) }, 1.5, "trait")
end
function O.barre(e, o)
  local x, y, h = o[2] * e.cw, (o[3] + 0.2) * e.ch, e.ch * 0.6
  e:rect(x, y, o[4] * e.cw, h, "piste")
  if o[5] > 0 then e:rect(x, y, o[4] * e.cw * o[5], h, o[6]) end
end
function O.bouton(e, o)
  local x, y, w, h = o[2] * e.cw, (o[3] + 0.1) * e.ch, o[4] * e.cw, e.ch * 1.3
  local plein = o[6] == "plein" or o[7]
  if plein then e:rect(x, y, w, h, o[7] and "texte" or "actif")
  else e:lignes({ P(x, y), P(x + w, y), P(x + w, y + h), P(x, y + h), P(x, y) }, 2, "actif") end
  e:ecrire(x + 2 * e.cw, (o[3] + 0.25) * e.ch + e.dy, o[5], e.taille, plein and "encre" or "actif")
end
function O.cadre(e, o)
  local g = 5
  local x, y = o[2] * e.cw + g, o[3] * e.ch + g
  local X, Y = (o[2] + o[4]) * e.cw - g, (o[3] + o[5]) * e.ch - g
  local fort = o[7] ~= "normal"
  local c = o[7] == "alerte" and "alerte" or o[7] == "actif" and "actif" or "trait"
  local k = 14
  local th = e.ch * 1.35
  e:rect(x, y, X - x, Y - y, "tuile")
  if fort then e:rect(x, y, X - x, th, c)
  else e:lignes({ P(x + 12, y + th), P(X - 12, y + th) }, 1, "trait") end
  -- Coins coupés : une ligne épaisse de la couleur du fond recouvre le triangle.
  -- Elle déborde de moins que l'écart entre deux cadres, pour ne pas mordre sur le voisin.
  local d, n = k / 4, k / 2
  e:lignes({ P(x + d - n, y + d + n), P(x + d + n, y + d - n) }, k * 0.7 + 1, "fond")
  e:lignes({ P(X - d - n, Y - d + n), P(X - d + n, Y - d - n) }, k * 0.7 + 1, "fond")
  e:lignes({ P(x + k, y), P(X, y), P(X, Y - k), P(X - k, Y), P(x, Y), P(x, y + k), P(x + k, y) }, fort and 3 or 1.5, c)
  e:ecrire(x + 2 * e.cw, y + (th - e.ch) / 2 + e.dy, o[6], e.taille, fort and "encre" or "actif")
  if o[8] then e:ecrire((o[2] + o[4] - 5) * e.cw, y + (th - e.ch) / 2 + e.dy, "[x]", e.taille, fort and "encre" or "actif") end
end
function O.anneau(e, o)
  local cx, cy = (o[2] + o[4] / 2) * e.cw, (o[3] + o[5] / 2) * e.ch
  local R = math.min(o[4] * e.cw, o[5] * e.ch) / 2 - 3
  local grand = R > 90
  e:lignes(arc(cx, cy, R, 1, grand and 72 or 40), 1.5, "trait")
  if grand then e:lignes(graduations(cx, cy, R - 5, 60), 1.5, "actif3"); R = R - 22 else R = R - 6 end
  for i, m in ipairs(o[6]) do
    local ep = R * (i == 1 and 0.13 or 0.1)
    local r = R - ep / 2
    e:lignes(arc(cx, cy, r, 1, 60), ep, "piste")
    local v = U.borner(m.v or 0, 0, 1)
    if v > 0.004 then e:lignes(arc(cx, cy, r, v, 60), ep, m.c or "actif") end
    R = R - ep - math.max(4, R * 0.05)
  end
  if o[7] then
    local s = o[7]
    local n = U.len(s)
    if n * e.gl < R * 1.8 then
      local sous = o[8] and U.len(o[8]) * e.cw < R * 1.9
      e:ecrire(cx - n * e.gl / 2, cy - e.ch * (sous and 1.35 or 1) + e.gdy, s, e.taille * 2, "texte")
      if sous then
        e:ecrire(cx - U.len(o[8]) * e.cw / 2, cy + e.ch * 0.6 + e.dy, o[8], e.taille, "doux")
      end
    else e:ecrire(cx - n * e.cw / 2, cy - e.ch / 2 + e.dy, s, e.taille, "texte") end
  end
end
function O.icone(e, o)
  local k = e.ch * 1.7 / 32
  for _, l in ipairs(ICONES[o[4]] or {}) do
    local pts = {}
    for i = 1, #l, 2 do pts[#pts + 1] = P(o[2] * e.cw + l[i] * k, o[3] * e.ch + l[i + 1] * k) end
    e:lignes(pts, 2.5, "actif")
  end
end

function O.bloc(e, o) for _, x in ipairs(o[6]) do O[x[1]](e, x) end end

-- couches : liste de listes d'ordres, du fond vers l'avant.
function M:afficher(couches)
  self.appels = 0
  self:rect(0, 0, self.W, self.H, "fond")
  for _, ordres in ipairs(couches) do
    for _, o in ipairs(ordres) do O[o[1]](self, o) end
  end
  self.gpu:flush()
end

return M
