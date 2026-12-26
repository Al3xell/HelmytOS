-- Moteur de widgets : grille de 12 x 8, chargement des fichiers, dispositions.
local F = require("fichiers")
local U = require("util")
local L = require("langue")
local D = require("donnees")
local N = require("noyau")
local J = require("journal")
local M = { defs = {}, COLS = 12, LIGNES = 8 }

M.TAILLES = { petit = { 3, 2 }, moyen = { 3, 4 }, large = { 6, 4 }, noyau = { 6, 6 }, raccourcis = { 6, 2 } }
M.NOMS_TAILLES = { petit = "Petit", moyen = "Moyen", large = "Large", noyau = "Noyau", raccourcis = "Raccourcis" }
local DOSSIERS = { "/usr/widgets", "/home/widgets" }

local function verifier(d)
  if type(d) ~= "table" then return "le fichier doit renvoyer une table" end
  if type(d.nom) ~= "string" then return "champ 'nom' manquant" end
  if type(d.dessiner) ~= "function" then return "fonction 'dessiner' manquante" end
  if type(d.tailles) ~= "table" or #d.tailles == 0 then return "champ 'tailles' manquant" end
  for _, t in ipairs(d.tailles) do if not M.TAILLES[t] then return "taille inconnue : " .. tostring(t) end end
  for _, r in ipairs(d.reglages or {}) do if not r.id or not r.type then return "réglage sans 'id' ou 'type'" end end
end

-- Relit les dossiers : un fichier déposé apparaît sans autre installation.
function M.charger()
  M.defs = {}
  for i, dos in ipairs(DOSSIERS) do
    for _, f in ipairs(F.liste(dos) or {}) do
      local id = f.nom:match("^([%w_%-]+)%.lua$")
      if id and not f.dossier then
        local ok, d = pcall(charger, dos .. "/" .. f.nom, i == 2)
        local e = not ok and tostring(d) or verifier(d)
        if e then
          J.noter("erreur", "widget " .. f.nom .. " : " .. e)
          d = { nom = id, tailles = { "petit" }, erreur = e }
        end
        d.id, d.fichier, d.perso = id, dos .. "/" .. f.nom, i == 2
        M.defs[id] = d
      end
    end
  end
  return M.defs
end

function M.reglages(w)
  local r = {}
  local d = M.defs[w.widget]
  for _, x in ipairs(d and d.reglages or {}) do
    r[x.id] = w.reglages and w.reglages[x.id]
    if r[x.id] == nil then r[x.id] = x.defaut end
  end
  return r
end

function M.taille(w) local t = M.TAILLES[w.taille] or M.TAILLES.petit; return t[1], t[2] end

function M.libre(dispo, x, y, tw, th, sauf)
  if x < 0 or y < 0 or x + tw > M.COLS or y + th > M.LIGNES then return false end
  for _, w in ipairs(dispo.widgets) do
    if w ~= sauf then
      local a, b = M.taille(w)
      if x < w.x + a and w.x < x + tw and y < w.y + b and w.y < y + th then return false end
    end
  end
  return true
end

function M.place(dispo, taille)
  local t = M.TAILLES[taille]
  for y = 0, M.LIGNES - t[2] do
    for x = 0, M.COLS - t[1] do if M.libre(dispo, x, y, t[1], t[2]) then return x, y end end
  end
end

-- Dispositions fournies. Elles deviennent des fichiers dès qu'on les modifie.
local function w(widget, x, y, taille, reglages) return { widget = widget, x = x, y = y, taille = taille, reglages = reglages } end
M.FOURNIES = {
  accueil = { widgets = {
    w("alertes", 0, 0, "moyen"), w("energie", 0, 4, "petit"), w("memoire", 0, 6, "petit"),
    w("noyau", 3, 0, "noyau"), w("raccourcis", 3, 6, "raccourcis"),
    w("production", 9, 0, "moyen"), w("reseau", 9, 4, "moyen") } },
  travail = { widgets = {
    w("production", 0, 0, "moyen"), w("alertes", 3, 0, "moyen"), w("reseau", 6, 0, "moyen"), w("horloge", 9, 0, "petit"),
    w("memoire", 9, 2, "petit"), w("energie", 0, 4, "petit"), w("raccourcis", 3, 4, "raccourcis"), w("stock", 0, 6, "petit"),
    w("machine", 3, 6, "petit"), w("interrupteur", 6, 6, "petit") } },
  mural = { mural = true, widgets = {
    w("alertes", 0, 0, "large"), w("noyau", 6, 0, "noyau"), w("production", 0, 4, "large"), w("energie", 6, 6, "petit"), w("horloge", 9, 6, "petit") } },
}

function M.dispositions()
  local v = {}
  for n in pairs(M.FOURNIES) do v[n] = true end
  for _, f in ipairs(F.liste("/etc/dispositions") or {}) do local n = f.nom:match("^(.+)%.conf$"); if n then v[n] = true end end
  local r = { "accueil", "travail", "mural" }
  for _, n in ipairs(U.trie(v)) do if not M.FOURNIES[n] then r[#r + 1] = n end end
  return r
end

-- Ignore ce qui est abîmé ou se chevauche, plutôt que d'échouer.
function M.lire_disposition(nom)
  local d = F.lire_table("/etc/dispositions/" .. nom .. ".conf")
  if type(d) ~= "table" or type(d.widgets) ~= "table" then return U.copie(M.FOURNIES[nom] or { widgets = {} }) end
  local r = { mural = d.mural == true, widgets = {} }
  for _, x in ipairs(d.widgets) do
    if type(x) == "table" and type(x.widget) == "string" and M.TAILLES[x.taille] and math.type(x.x) == "integer" and math.type(x.y) == "integer" then
      if type(x.reglages) ~= "table" then x.reglages = nil end
      local a, b = M.taille(x)
      if M.libre(r, x.x, x.y, a, b) then r.widgets[#r.widgets + 1] = x end
    end
  end
  return r
end
function M.ecrire_disposition(nom, d)
  local r = { mural = d.mural or nil, widgets = {} }
  for i, x in ipairs(d.widgets) do r.widgets[i] = { widget = x.widget, x = x.x, y = x.y, taille = x.taille, reglages = x.reglages } end
  return F.ecrire_table("/etc/dispositions/" .. nom .. ".conf", r)
end

-- Lecture des données d'un widget. Renvoie true si l'affichage doit changer.
function M.actualiser(e, usine)
  local d = M.defs[e.w.widget]
  if not d or d.erreur then return false end
  local v, err
  if d.lire then
    local ok, r = pcall(d.lire, usine, M.reglages(e.w))
    if ok then v = r else err = tostring(r) end
  end
  local sig = err or D.texte(v == nil and false or v, true)
  if sig == e.sig then return false end
  e.sig, e.donnees, e.err = sig, v, err
  return true
end

-- Interface donnée à dessiner() : les éléments se posent les uns sous les autres.
local function interface(s, cadre, e)
  local ui = { largeur = s.w, hauteur = s.h, y = 0, riche = s.riche }
  function ui.reste() return s.h - ui.y end
  function ui.valeur(v, unite, couleur)
    if type(v) == "number" then v = U.nombre(v) end
    ui.y = ui.y + s:gros(0, ui.y, tostring(v) .. (unite and " " .. unite or ""), couleur)
  end
  function ui.texte(t, couleur)
    for _, l in ipairs(U.lignes(tostring(t), s.w)) do s:texte(0, ui.y, l, couleur); ui.y = ui.y + 1 end
  end
  function ui.ligne(g, d, alerte)
    d = tostring(d or "")
    s:texte(0, ui.y, U.couper((alerte and "! " or "") .. g, s.w - U.len(d) - 1), alerte and "alerte" or "texte")
    s:droite(s.w, ui.y, d, alerte and "alerte" or "texte")
    ui.y = ui.y + 1
  end
  function ui.barre(v, couleur) s:barre(0, ui.y, s.w, v, couleur); ui.y = ui.y + 1 end
  function ui.anneau(liste, centre, sous, hauteur)
    hauteur = hauteur or ui.reste()
    s:anneau(0, ui.y, s.w, hauteur, liste, centre, sous)
    ui.y = ui.y + hauteur
  end
  function ui.alerte(t)
    cadre[7] = "alerte"
    if cadre[6]:sub(1, 2) ~= "! " then cadre[6] = "! " .. cadre[6] end
    if t then ui.texte("! " .. t, "alerte") end
  end
  function ui.titre(t) cadre[6] = (cadre[7] == "alerte" and "! " or "") .. U.couper(t, s.w - 2) end
  function ui.trait() s:trait(0, ui.y, s.w); ui.y = ui.y + 1 end
  function ui.espace(n) ui.y = ui.y + (n or 1) end
  function ui.bouton(nom, f, principal) ui.y = s:boutons(0, ui.y, { { nom, f, principal and "plein" or nil } }) end
  ui.surface = s
  return ui
end

function M.cases(w, h, gx, gy, tw, th)
  local x, y = w * gx // M.COLS, h * gy // M.LIGNES
  return x, y, w * (gx + tw) // M.COLS - x, h * (gy + th) // M.LIGNES - y
end

function M.dessiner(s, e, style)
  local x = e.w
  local d = M.defs[x.widget]
  local tw, th = M.taille(x)
  local cx, cy, cw, ch = M.cases(s.w, s.h, x.x, x.y, tw, th)
  local z, cadre = s:cadre(cx, cy, cw, ch, d and L(d.nom) or x.widget, style)
  local function erreur(t)
    cadre[7] = "alerte"
    local y = 0
    for _, l in ipairs(U.lignes("! " .. t, z.w)) do z:texte(0, y, l, "alerte"); y = y + 1 end
  end
  if not d then return erreur(L("Widget absent : %s", x.widget)) end
  if d.erreur or e.err then return erreur(d.erreur or e.err) end
  local debut = #z.r.ordres
  local ui = interface(z, cadre, e)
  local ok, m = pcall(d.dessiner, ui, e.donnees, M.reglages(x))
  if not ok then
    for i = #z.r.ordres, debut + 1, -1 do z.r.ordres[i] = nil end
    if e.note ~= m then e.note = m; J.noter("erreur", "widget " .. x.widget .. " : " .. tostring(m)) end
    erreur(tostring(m))
  end
  if style == "actif" then cadre[7] = "actif" end
end

return M
