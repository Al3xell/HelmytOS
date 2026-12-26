-- Lecture d'un ou plusieurs relevés d'usine. Même interface pour cet ordinateur,
-- un autre, ou tous : c'est ce que reçoivent les widgets et les applications.
local M = {}

-- releves : liste de { nom, id, machines, recettes, circuits, conteneurs, interrupteurs, age }
function M.neuve(releves)
  local v = {}
  local function reunir(champ)
    local cache
    return function()
      if cache then return cache end
      local vus
      cache, vus = {}, {}
      for _, r in ipairs(releves) do
        for _, e in ipairs(r[champ] or {}) do
          if not vus[e.id] then vus[e.id] = true; cache[#cache + 1] = e end
        end
      end
      return cache
    end
  end
  v.machines = reunir("machines")
  v.circuits = reunir("circuits")
  v.conteneurs = reunir("conteneurs")
  v.interrupteurs = reunir("interrupteurs")
  v.releves = function() return releves end

  function v.machine(id)
    for _, m in ipairs(v.machines()) do if m.id == id or m.nom == id then return m end end
  end
  -- Débits par objet, en unités par minute, sur toutes les entrées et sorties des recettes :
  -- objet -> { produit, consomme, prevu, besoin, veille, producteurs = { { m, parmin, zone } } }
  -- prevu et besoin : à pleine cadence, sans les machines en veille ; veille : ce qu'elles produiraient.
  function v.flux()
    local t, rec, zones = {}, {}, {}
    for _, r in ipairs(releves) do
      for n, x in pairs(r.recettes or {}) do rec[n] = rec[n] or x end
      for _, m in ipairs(r.machines or {}) do if zones[m.id] == nil then zones[m.id] = r.nom or false end end
    end
    local function de(o)
      t[o] = t[o] or { produit = 0, consomme = 0, prevu = 0, besoin = 0, veille = 0, producteurs = {} }
      return t[o]
    end
    local function sortie(m, o, parmin, actif)
      local f = de(o)
      f.producteurs[#f.producteurs + 1] = { m = m, parmin = parmin, zone = zones[m.id] or nil }
      if actif then f.prevu = f.prevu + parmin; f.produit = f.produit + parmin * (m.prod or 0) else f.veille = f.veille + parmin end
    end
    for _, m in ipairs(v.machines()) do
      local r, actif = rec[m.recette or ""], m.etat ~= "veille"
      if r and r.duree > 0 then
        local k = 60 / r.duree * (m.cadence or 1)
        for _, s in ipairs(r.sorties) do sortie(m, s.nom, s.n * k * (m.boost or 1), actif) end
        for _, e in ipairs(r.entrees) do
          local f = de(e.nom)
          if actif then f.besoin = f.besoin + e.n * k; f.consomme = f.consomme + e.n * k * (m.prod or 0) end
        end
      elseif m.objet then sortie(m, m.objet, m.prevu or 0, actif) end
    end
    return t
  end
  -- Objets produits par minute, triés par nom : { { nom, parmin, prevu, alerte } }
  function v.production()
    local r = {}
    for o, f in pairs(v.flux()) do
      if #f.producteurs > 0 then
        local p = { nom = o, parmin = f.produit, prevu = f.prevu + f.veille }
        for _, x in ipairs(f.producteurs) do if x.m.etat == "ralentie" or x.m.etat == "arretee" then p.alerte = true end end
        r[#r + 1] = p
      end
    end
    table.sort(r, function(a, b) return a.nom < b.nom end)
    return r
  end
  function v.stocks()
    local t = {}
    for _, c in ipairs(v.conteneurs()) do
      for o, n in pairs(c.objets or {}) do t[o] = (t[o] or 0) + n end
    end
    return t
  end
  function v.stock(objet) return v.stocks()[objet] or 0 end
  function v.energie()
    local e = { production = 0, conso = 0, capacite = 0, batterie = 0, batterie_max = 0, fusible = false, circuits = 0 }
    for _, c in ipairs(v.circuits()) do
      for _, k in ipairs({ "production", "conso", "capacite", "batterie", "batterie_max" }) do e[k] = e[k] + (c[k] or 0) end
      if c.fusible then e.fusible = true end
      e.circuits = e.circuits + 1
    end
    e.part = e.capacite > 0 and e.conso / e.capacite or 0
    return e
  end
  -- Productivité moyenne des machines qui ne sont pas en veille.
  function v.productivite()
    local s, n = 0, 0
    for _, m in ipairs(v.machines()) do
      if m.etat ~= "veille" then s = s + (m.prod or 0); n = n + 1 end
    end
    return n > 0 and s / n or 0, n
  end
  function v.en_marche()
    local n = 0
    for _, m in ipairs(v.machines()) do if m.etat == "marche" or m.etat == "ralentie" then n = n + 1 end end
    return n, #v.machines()
  end
  return v
end

return M
