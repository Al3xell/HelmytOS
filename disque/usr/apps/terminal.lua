local E, U = require("elements"), require("util")
local Sh = require("coquille")
local L = systeme.L
return function(f, args)
  local a = { garde_tab = true }
  local lignes, champ, defile = {}, E.champ(""), 0
  local hist, ih, tache = {}, 0, nil
  local ses = Sh.session()
  local function ecrire(t, c)
    for l in (tostring(t) .. "\n"):gmatch("(.-)\n") do lignes[#lignes + 1] = { l, c } end
    while #lignes > 400 do table.remove(lignes, 1) end
    defile = 0
    f.salir()
  end
  ses.ecrire = ecrire
  function ses.effacer() lignes = {}; f.salir() end
  function ses.fermer() f.fermer() end
  local function lancer(cmd)
    ecrire(ses.dossier .. "$ " .. cmd, "doux")
    if cmd:match("^%s*$") then return end
    if hist[#hist] ~= cmd then hist[#hist + 1] = cmd end
    ih = #hist + 1
    tache = Sh.lancer(ses, cmd, function() tache = nil; f.salir() end)
  end
  function a:dessiner(s)
    local l = {}
    for _, x in ipairs(lignes) do
      if U.len(x[1]) <= s.w then l[#l + 1] = x
      else for i = 1, U.len(x[1]), s.w do l[#l + 1] = { U.sub(x[1], i, i + s.w - 1), x[2] } end end
    end
    local h = s.h - 1
    defile = U.borner(defile, 0, math.max(0, #l - h))
    local d = math.max(0, #l - h - defile)
    local n = math.min(h, #l - d)
    for i = 1, n do s:texte(0, i - 1, l[d + i][1], l[d + i][2]) end
    if tache then s:texte(0, n, L("%s en cours, Ctrl+C pour arrêter", tache.nom), "doux")
    else
      local p = ses.dossier .. "$ "
      s:texte(0, n, p, "actif")
      champ:dessiner(s, U.len(p), n, s.w - U.len(p))
    end
  end
  function a:texte(c) if not tache then defile = 0; champ:texte(c) end end
  function a:touche(k)
    if k.ctrl and k.nom == "c" then if tache then systeme.noyau.tuer(tache.pid); ecrire("^C", "alerte") else champ:mettre("") end return true end
    if k.ctrl and k.nom == "l" then ses.effacer() return true end
    if k.nom == "pagehaut" then defile = defile + 10 return true elseif k.nom == "pagebas" then defile = math.max(0, defile - 10) return true end
    if tache then return true end
    if k.nom == "entree" then local c = champ.t; champ:mettre(""); lancer(c) return true end
    if k.nom == "haut" and ih > 1 then ih = ih - 1; champ:mettre(hist[ih]) return true end
    if k.nom == "bas" then if ih < #hist + 1 then ih = ih + 1; champ:mettre(hist[ih] or "") end return true end
    if k.nom == "tab" then
      local t, choix = Sh.completer(ses, champ.t)
      champ:mettre(t)
      if #choix > 1 then ecrire(table.concat(choix, "  "), "doux") end
      return true
    end
    return champ:touche(k)
  end
  function a:molette(d) defile = math.max(0, defile + (d > 0 and 3 or -3)) end
  function a:fin() if tache then systeme.noyau.tuer(tache.pid) end end
  ecrire(L("HelmytOS %s. Tapez « aide » pour la liste des commandes.", systeme.version), "actif")
  if args.commande then lancer(args.commande) end
  return a
end
