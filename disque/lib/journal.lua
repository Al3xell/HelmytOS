-- Journal système : en mémoire, puis sur le disque par paquets.
local F = require("fichiers")
local M = { lignes = {}, chemin = "/var/log/systeme.log", attente = {} }
local MAX = 32768

function M.noter(niveau, texte)
  local l = ("%s %-6s %s"):format(M.heure and M.heure() or "--:--", niveau, tostring(texte))
  M.lignes[#M.lignes + 1] = l
  if #M.lignes > 200 then table.remove(M.lignes, 1) end
  if #M.attente < 200 then M.attente[#M.attente + 1] = l end
  pcall(computer.log, niveau == "erreur" and 3 or niveau == "alerte" and 2 or 1, "[HelmytOS] " .. tostring(texte))
end

function M.vider()
  if #M.attente == 0 then return end
  local s = table.concat(M.attente, "\n") .. "\n"
  M.attente = {}
  M.octets = (M.octets or #(F.lire(M.chemin) or "")) + #s
  if M.octets > MAX then
    F.supprimer(M.chemin .. ".1")
    F.deplacer(M.chemin, M.chemin .. ".1")
    M.octets = #s
  end
  F.ajouter(M.chemin, s)
end

return M
