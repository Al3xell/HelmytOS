-- Alertes déduites des relevés. Chacune garde l'heure de son apparition.
local N = require("noyau")
local U = require("util")
local L = require("langue")
local M = { liste = {}, sources = {} }

local function machine(m)
  if m.cause == "Manque" then return L("%s : manque %s", m.nom, m.manque) end
  if m.cause then return m.nom .. " : " .. L(m.cause) end
  return m.etat == "ralentie" and L("%s : ralentie à %s", m.nom, U.pct(m.prod)) or L("%s : arrêtée", m.nom)
end

function M.du_releve(r, seuils)
  local t = {}
  local function mettre(cle, texte, o) o = o or {}; o.cle = cle; o.texte = texte; t[#t + 1] = o end
  for _, c in ipairs(r.circuits or {}) do
    if c.fusible then mettre("fusible " .. c.id, L("Fusible sauté"), { circuit = c.id, grave = true }) end
  end
  for _, m in ipairs(r.machines or {}) do
    if m.etat == "arretee" or m.etat == "ralentie" then mettre("machine " .. m.id, machine(m), { machine = m.id }) end
  end
  local stocks
  for _, o in ipairs(U.trie(seuils or {})) do
    stocks = stocks or require("vue").neuve({ r }).stocks()
    if (stocks[o] or 0) < seuils[o] then
      mettre("stock " .. o, L("Stock bas : %s, %s sur %s", o, U.nombre(stocks[o] or 0), U.nombre(seuils[o])), { stock = o })
    end
  end
  return t
end

-- M.sources : fonctions qui renvoient des listes d'alertes { cle, texte, zone }.
function M.calculer()
  local avant, r = {}, {}
  for _, a in ipairs(M.liste) do avant[a.cle] = a end
  local change = false
  for _, f in ipairs(M.sources) do
    for _, a in ipairs(f()) do
      a.cle = (a.zone or "") .. "/" .. a.cle
      local v = avant[a.cle]
      a.heure = v and v.heure or a.heure or M.heure()
      a.t = v and v.t or N.ms()
      if not v then change = true; N.emettre("nouvelle_alerte", a) elseif v.texte ~= a.texte then change = true end
      avant[a.cle] = nil
      r[#r + 1] = a
    end
  end
  if next(avant) then change = true end
  table.sort(r, function(a, b)
    if a.t ~= b.t then return a.t > b.t end
    return a.cle < b.cle
  end)
  M.liste = r
  if change then N.emettre("alertes") end
end

return M
