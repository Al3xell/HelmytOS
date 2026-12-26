local test, egal = T.test, T.egal
-- Charge un module du disque hors de l'OS.
local function module(n, G)
  G = G or { utf8 = utf8, string = string, table = table, math = math, type = type, tostring = tostring, tonumber = tonumber, pairs = pairs, ipairs = ipairs, error = error, pcall = pcall, setmetatable = setmetatable, select = select }
  return assert(load(DISQUE["/lib/" .. n .. ".lua"], "=" .. n, "t", G))()
end
test("util : texte et nombres", function()
  local U = module("util")
  egal(U.couper("éèà", 2), "é…"); egal(U.sub("éèàç", 2, 3), "èà"); egal(U.remplir("ab", 4, true), "  ab")
  egal(U.nombre(1240), "1 240"); egal(U.nombre(12.5), "12,5"); egal(U.nombre(-3), "-3"); egal(U.nombre(1234567), "1 234 567"); egal(U.nombre(99.96), "100")
  egal(U.nombre(0 / 0), "-"); egal(U.pct(0.685), "69 %"); egal(U.adler("Wikipedia"), 0x11E60398)
  egal(table.concat(U.lignes("un deux trois", 8), "|"), "un deux|trois")
  egal(table.concat(U.lignes("abcdefghij", 4), "|"), "abcd|efgh|ij")
end)
test("donnees : aller-retour, sans exécuter de code", function()
  local D = module("donnees")
  local t = { a = 1, b = { "x", 'gu"il\\lemet', "li\ngne" }, c = true, ["clé é"] = 2.5, [10] = -4 }
  for _, serre in ipairs({ true, false }) do
    local r = assert(D.lire(D.texte(t, serre)))
    egal(D.texte(r, true), D.texte(t, true))
  end
  egal(D.lire("-- note\nreturn { x = 3 }").x, 3)
  for _, s in ipairs({ "{", "os.exit()", "{ a = f() }", "{ [1 = 2 }", '"abc', "{1} 2", "" }) do
    local v, e = D.lire(s)
    egal(v, nil, s); egal(type(e), "string", s)
  end
end)
test("tous les fichiers Lua se compilent", function()
  for p, s in pairs(DISQUE) do if p:match("%.lua$") then assert(load(s, "=" .. p)) end end
end)
