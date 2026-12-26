-- Lecture d'un ou plusieurs relevés d'usine. Même interface pour cet ordinateur,
-- un autre, ou tous : c'est ce que reçoivent les widgets et les applications.
local M = {}

-- releves : liste de { nom, id, machines, circuits, conteneurs, interrupteurs, age }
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
  -- Objets produits par minute, triés par nom : { { nom, parmin, prevu, alerte } }
  function v.production()
    local t = {}
    for _, m in ipairs(v.machines()) do
      if m.objet then
        local p = t[m.objet] or { nom = m.objet, parmin = 0, prevu = 0 }
        t[m.objet] = p
        p.parmin = p.parmin + (m.parmin or 0)
        p.prevu = p.prevu + (m.prevu or 0)
        if m.etat == "ralentie" or m.etat == "arretee" then p.alerte = true end
      end
    end
    local r = {}
    for _, p in pairs(t) do r[#r + 1] = p end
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
