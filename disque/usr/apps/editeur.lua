local U, F = require("util"), require("fichiers")
local L, B, N = systeme.L, systeme.bureau, systeme.noyau
local MOTS = {}
for m in ("and break do else elseif end false for function goto if in local nil not or repeat return then true until while"):gmatch("%a+") do MOTS[m] = true end
return function(f, args)
  local a = { garde_tab = true }
  local chemin = args.chemin
  local l, cx, cy, dx, dy = { "" }, 0, 1, 0, 0
  local modifie, message, alerte, ligne_err = false, "", false, nil
  local sortie, tache = {}, nil
  local function titre() f.titre = L("Éditeur") .. " : " .. (chemin and F.nom(chemin) or L("sans nom")) .. (modifie and " *" or "") end
  local function dire(m, al) message, alerte = m, al; f.salir() end
  local function charge(p)
    local s, e = F.lire(p)
    chemin = p
    if not s then dire(e, true) s = "" end
    l = {}
    for x in (s:gsub("\r", ""):gsub("\t", "  ") .. "\n"):gmatch("(.-)\n") do l[#l + 1] = x end
    if #l > 1 and l[#l] == "" then l[#l] = nil end
    cx, cy, dx, dy, modifie = 0, 1, 0, 0, false
    titre()
  end
  local function lua() return chemin and chemin:match("%.lua$") end
  -- Renvoie vrai si le fichier se lit ; sinon place le curseur sur la ligne fautive.
  local function verifier()
    ligne_err = nil
    if not lua() then return true end
    local ok, e = load(table.concat(l, "\n"), "=" .. F.nom(chemin), "t", {})
    if ok then return true end
    local n, m = tostring(e):match(":(%d+): (.*)")
    if n then ligne_err = tonumber(n); cy = U.borner(ligne_err, 1, #l); cx = 0 end
    dire(L("Ligne %s : %s", n or "?", m or tostring(e)), true)
    return false
  end
  local function ecrire(p, suite)
    local ok, e = F.ecrire(p, table.concat(l, "\n") .. "\n")
    if not ok then dire(tostring(e), true) return end
    chemin, modifie = p, false
    titre()
    dire(L("Enregistré : %s", p))
    if verifier() and suite then suite() end
  end
  local function enregistrer(suite)
    if chemin then ecrire(chemin, suite)
    else B.demander(L("Enregistrer sous"), "/home/script.lua", function(p) if p ~= "" then ecrire(F.joindre("/home", p), suite) end end) end
  end
  local function lancer()
    enregistrer(function()
      if chemin:match("^/home/widgets/[^/]+%.lua$") then
        local W = require("widgets")
        W.charger()
        N.emettre("widgets")
        local d = W.defs[F.nom(chemin):match("^(.+)%.lua$")]
        if d and d.erreur then dire(d.erreur, true) else dire(L("Widget prêt : ajoutez-le depuis Personnaliser")) end
        return
      end
      if tache then N.tuer(tache.pid) end
      sortie = {}
      local ses = require("coquille").session()
      ses.ecrire = function(t) for x in (tostring(t) .. "\n"):gmatch("(.-)\n") do sortie[#sortie + 1] = x end while #sortie > 100 do table.remove(sortie, 1) end f.salir() end
      dire(L("%s en cours", F.nom(chemin)))
      tache = require("coquille").script(ses, chemin, {}, function(p, e)
        tache = nil
        if e then
          local n = e:match(F.nom(chemin):gsub("%p", "%%%0") .. ":(%d+):")
          if n then ligne_err = tonumber(n); cy = U.borner(ligne_err, 1, #l); cx = 0 end
          dire(e, true)
        elseif p.tue then dire(L("Arrêté")) else dire(L("Terminé")) end
      end)
    end)
  end
  local function change() modifie = true; ligne_err = nil; titre() end

  local function colorer(s, x, y, t, d)
    local i, n = 1, #t
    local function mettre(j, c)
      local m = t:sub(i, j)
      s:texte(x + U.len(t:sub(1, i - 1)) - d, y, m, c)
      i = j + 1
    end
    while i <= n do
      local _, e = t:find("^%s+", i)
      if e then i = e + 1
      elseif t:find("^%-%-", i) then mettre(n, "doux")
      elseif t:find("^[\"']", i) then
        local q, j = t:sub(i, i), i + 1
        while j <= n and t:sub(j, j) ~= q do if t:sub(j, j) == "\\" then j = j + 1 end j = j + 1 end
        mettre(math.min(j, n), "actif2")
      else
        local _, m = t:find("^[%a_][%w_]*", i)
        if m then mettre(m, MOTS[t:sub(i, m)] and "actif" or "texte")
        else local _, o = t:find("^[^%a_%s\"'%-]+", i); mettre(o or i, "texte") end
      end
    end
  end
  function a:dessiner(s)
    local g = #tostring(#l) + 2
    local bas = 3 + (#sortie > 0 and math.min(6, #sortie + 1) or 0)
    local h, w = s.h - bas, s.w - g
    if cy <= dy then dy = cy - 1 elseif cy > dy + h then dy = cy - h end
    if cx < dx then dx = cx elseif cx >= dx + w then dx = cx - w + 1 end
    a.vue = { g = g, h = h }
    for i = 1, math.min(h, #l - dy) do
      local n = dy + i
      s:droite(g - 1, i - 1, n, n == ligne_err and "alerte" or n == cy and "texte" or "doux")
      local z = s:partie(g, i - 1, w, 1)
      if lua() then colorer(z, 0, 0, l[n], dx) else z:texte(-dx, 0, l[n]) end
      if n == cy then local c = U.sub(l[n], cx + 1, cx + 1); z:texte(cx - dx, 0, c == "" and " " or c, "encre", "actif") end
    end
    local y = h
    if #sortie > 0 then
      s:trait(0, y, s.w)
      local k = bas - 4
      for i = 1, k do s:texte(0, y + i, sortie[#sortie - k + i] or "", "actif2") end
      y = y + k + 1
    end
    s:texte(0, y, (alerte and "! " or "") .. message, alerte and "alerte" or "doux")
    s:droite(s.w, y, cy .. ":" .. cx + 1, "doux", "tuile")
    s:boutons(0, s.h - 1, { { L("Enregistrer"), function() enregistrer() end, "plein" }, { tache and L("Arrêter") or L("Lancer"), function() if tache then N.tuer(tache.pid) else lancer() end end },
      { L("Ouvrir"), function() B.demander(L("Ouvrir"), chemin or "/home/", function(p) charge(F.joindre("/home", p)) f.salir() end) end } })
  end
  function a:texte(c)
    l[cy] = U.sub(l[cy], 1, cx) .. c .. U.sub(l[cy], cx + 1)
    cx = cx + U.len(c)
    change()
  end
  function a:touche(k)
    local n = U.len(l[cy])
    if k.ctrl and k.nom == "s" then enregistrer() elseif k.nom == "f5" then lancer()
    elseif k.ctrl then return false
    elseif k.nom == "entree" then
      local m = l[cy]:match("^ *")
      local g, d = U.sub(l[cy], 1, cx), U.sub(l[cy], cx + 1)
      m = m:sub(1, cx)
      l[cy] = g
      table.insert(l, cy + 1, m .. d)
      cy, cx = cy + 1, #m
      change()
    elseif k.nom == "effacer" then
      if cx > 0 then l[cy] = U.sub(l[cy], 1, cx - 1) .. U.sub(l[cy], cx + 1); cx = cx - 1
      elseif cy > 1 then cx = U.len(l[cy - 1]); l[cy - 1] = l[cy - 1] .. l[cy]; table.remove(l, cy); cy = cy - 1 end
      change()
    elseif k.nom == "suppr" then
      if cx < n then l[cy] = U.sub(l[cy], 1, cx) .. U.sub(l[cy], cx + 2)
      elseif cy < #l then l[cy] = l[cy] .. l[cy + 1]; table.remove(l, cy + 1) end
      change()
    elseif k.nom == "tab" then a:texte("  ")
    elseif k.nom == "gauche" then if cx > 0 then cx = cx - 1 elseif cy > 1 then cy = cy - 1; cx = U.len(l[cy]) end
    elseif k.nom == "droite" then if cx < n then cx = cx + 1 elseif cy < #l then cy = cy + 1; cx = 0 end
    elseif k.nom == "debut" then cx = 0 elseif k.nom == "fin" then cx = n
    else
      local p = ({ haut = -1, bas = 1, pagehaut = -15, pagebas = 15 })[k.nom]
      if not p then return false end
      cy = U.borner(cy + p, 1, #l)
      cx = math.min(cx, U.len(l[cy]))
    end
    return true
  end
  function a:molette(d) cy = U.borner(cy + (d > 0 and -3 or 3), 1, #l); cx = math.min(cx, U.len(l[cy])) end
  function a:souris(genre, x, y)
    if genre ~= "bas" or not a.vue then return end
    local r = y - (systeme.ecran.riche and 2 or 1) + 1 + dy
    if r >= 1 and r <= #l and r - dy <= a.vue.h then cy = r; cx = U.borner(x - 2 - a.vue.g + dx, 0, U.len(l[cy])) end
  end
  function a:avant_fermer()
    if not modifie then return true end
    B.confirmer(L("Éditeur"), L("Fermer sans enregistrer ? Les changements seront perdus."), L("Fermer"), function() f.force = true; f.fermer() end)
    return false
  end
  function a:fin() if tache then N.tuer(tache.pid) end end
  if chemin then charge(chemin) end
  titre()
  return a
end
