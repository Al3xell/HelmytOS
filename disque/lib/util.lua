-- Fonctions communes, sans dépendance au mod.
local M = {}

function M.len(s) return utf8.len(s) or #s end

-- Sous-chaîne par caractères (et non par octets).
function M.sub(s, i, j)
  local n = utf8.len(s)
  if not n then return s:sub(i, j) end
  j = j or n
  if i < 1 then i = 1 end
  if j > n then j = n end
  if i > j then return "" end
  return s:sub(utf8.offset(s, i), utf8.offset(s, j + 1) - 1)
end

function M.couper(s, w)
  if w <= 0 then return "" end
  if M.len(s) <= w then return s end
  if w == 1 then return M.sub(s, 1, 1) end
  return M.sub(s, 1, w - 1) .. "…"
end

function M.remplir(s, w, droite)
  s = M.couper(s, w)
  local vide = (" "):rep(w - M.len(s))
  return droite and vide .. s or s .. vide
end

-- Découpe un texte en lignes de w caractères, aux espaces si possible.
function M.lignes(s, w)
  local r = {}
  if w < 1 then return r end
  for para in (s .. "\n"):gmatch("(.-)\n") do
    local l = ""
    for mot in para:gmatch("%S+") do
      while M.len(mot) > w do
        if l ~= "" then r[#r + 1] = l; l = "" end
        r[#r + 1] = M.sub(mot, 1, w)
        mot = M.sub(mot, w + 1)
      end
      if l == "" then l = mot
      elseif M.len(l) + 1 + M.len(mot) <= w then l = l .. " " .. mot
      else r[#r + 1] = l; l = mot end
    end
    r[#r + 1] = l
  end
  return r
end

function M.borner(v, a, b) return v < a and a or v > b and b or v end

function M.arrondir(v) return math.floor(v + 0.5) end

-- 1240 -> "1 240" ; 12.5 -> "12,5"
function M.nombre(v)
  if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return "-" end
  local neg = v < 0
  v = math.abs(v)
  local dixiemes = v < 100 and M.arrondir(v * 10) or M.arrondir(v) * 10
  local ent, dec = dixiemes // 10, dixiemes % 10
  local s = tostring(math.tointeger(ent) or ent)
  s = s:reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")
  if dec ~= 0 then s = s .. "," .. (math.tointeger(dec) or dec) end
  return (neg and "-" or "") .. s
end

function M.pct(r) return r and M.arrondir(r * 100) .. " %" or "-" end

function M.trie(t, f)
  local r = {}
  for k in pairs(t) do r[#r + 1] = k end
  table.sort(r, f or function(a, b) return tostring(a) < tostring(b) end)
  return r
end

function M.copie(t)
  if type(t) ~= "table" then return t end
  local r = {}
  for k, v in pairs(t) do r[k] = M.copie(v) end
  return r
end

function M.duree(s)
  s = math.floor(s)
  local h, m = s // 3600, s % 3600 // 60
  if h > 0 then return ("%d h %02d"):format(h, m) end
  if m > 0 then return m .. " min" end
  return s .. " s"
end

-- Somme de contrôle Adler-32, pour vérifier les fichiers téléchargés.
function M.adler(s)
  local a, b = 1, 0
  for i = 1, #s, 64 do
    for _, o in ipairs({ s:byte(i, i + 63) }) do a = a + o; b = b + a end
    a, b = a % 65521, b % 65521
  end
  return b * 65536 + a
end

return M
