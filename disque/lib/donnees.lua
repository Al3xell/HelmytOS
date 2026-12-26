-- Écriture et lecture de tables en texte. Le lecteur n'exécute jamais de code :
-- il sert aussi pour ce qui arrive du réseau.
local M = {}

local function cle(k)
  if type(k) == "string" and k:match("^[%a_][%w_]*$") then return k end
  return "[" .. (type(k) == "string" and ("%q"):format(k) or tostring(k)) .. "]"
end

local function ecrire(v, r, marge, serre)
  local t = type(v)
  if t == "string" then
    r[#r + 1] = '"' .. v:gsub('[\\"\n\r]', { ["\\"] = "\\\\", ['"'] = '\\"', ["\n"] = "\\n", ["\r"] = "\\r" }) .. '"'
  elseif t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then v = 0 end
    r[#r + 1] = math.type(v) == "integer" and tostring(v) or ("%.6g"):format(v)
  elseif t == "boolean" then r[#r + 1] = tostring(v)
  elseif t == "table" then
    local n = #v
    local autres = {}
    for k in pairs(v) do
      if not (math.type(k) == "integer" and k >= 1 and k <= n) then autres[#autres + 1] = k end
    end
    table.sort(autres, function(a, b) return tostring(a) < tostring(b) end)
    local suiv = serre and "" or "\n" .. (" "):rep(marge + 2)
    r[#r + 1] = "{"
    for i = 1, n do r[#r + 1] = suiv; ecrire(v[i], r, marge + 2, serre); r[#r + 1] = "," end
    for _, k in ipairs(autres) do
      local tv = type(v[k])
      if tv ~= "function" and tv ~= "userdata" and tv ~= "thread" then
        r[#r + 1] = suiv .. cle(k) .. (serre and "=" or " = ")
        ecrire(v[k], r, marge + 2, serre)
        r[#r + 1] = ","
      end
    end
    if not serre and (n > 0 or #autres > 0) then r[#r + 1] = "\n" .. (" "):rep(marge) end
    r[#r + 1] = "}"
  else r[#r + 1] = "false" end
end

function M.texte(v, serre)
  local r = {}
  ecrire(v, r, 0, serre)
  return table.concat(r)
end

local ECHAP = { n = "\n", r = "\r", t = "\t", ["\n"] = "\n" }

function M.lire(s)
  local p = 1
  local function vide()
    while true do
      p = s:find("%S", p) or #s + 1
      if s:sub(p, p + 1) == "--" then p = (s:find("\n", p, true) or #s) + 1 else return end
    end
  end
  local function faux(m) error({ msg = m .. " (position " .. p .. ")" }, 0) end
  local valeur
  local function chaine(q)
    local r = {}
    p = p + 1
    while true do
      local e = s:find("[\\" .. q .. "]", p)
      if not e then faux("texte non terminé") end
      r[#r + 1] = s:sub(p, e - 1)
      if s:sub(e, e) == q then p = e + 1; return table.concat(r) end
      local c = s:sub(e + 1, e + 1)
      r[#r + 1] = ECHAP[c] or c
      p = e + 2
    end
  end
  function valeur(prof)
    if prof > 20 then faux("trop de niveaux") end
    vide()
    local c = s:sub(p, p)
    if c == '"' or c == "'" then return chaine(c) end
    if c == "{" then
      p = p + 1
      local t, n = {}, 0
      while true do
        vide()
        if s:sub(p, p) == "}" then p = p + 1; return t end
        local k
        local id, e = s:match("^([%a_][%w_]*)%s*=()", p)
        if id then k = id; p = e
        elseif s:sub(p, p) == "[" then
          p = p + 1
          k = valeur(prof + 1)
          vide()
          if s:sub(p, p) ~= "]" then faux("']' attendu") end
          p = p + 1; vide()
          if s:sub(p, p) ~= "=" then faux("'=' attendu") end
          p = p + 1
        end
        local v = valeur(prof + 1)
        if k == nil then n = n + 1; k = n end
        t[k] = v
        vide()
        c = s:sub(p, p)
        if c == "," or c == ";" then p = p + 1
        elseif c ~= "}" then faux("',' ou '}' attendu") end
      end
    end
    local num = s:match("^[-+%w.]+", p)
    if num == "true" or num == "false" then p = p + #num; return num == "true" end
    local v = num and tonumber(num)
    if not v then faux("valeur inconnue") end
    p = p + #num
    return v
  end
  local ok, v = pcall(function()
    vide()
    if s:match("^return%f[%W]", p) then p = p + 6 end
    local r = valeur(0)
    vide()
    if p <= #s then faux("texte en trop") end
    return r
  end)
  if ok then return v end
  return nil, type(v) == "table" and v.msg or tostring(v)
end

return M
