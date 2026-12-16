keneanung = keneanung or {}
keneanung.enchanter = keneanung.enchanter or {}
--- @class (exact) Step
--- @field action number
--- @field argument string|nil

--- @class (exact) Enchantment
--- @field name string
--- @field resultKeyword string|nil inventory keyword when it differs from the ritual name
--- @field steps Step[]
--- @field commodities table<string, number> a table mapping commodity names to the amount required for the enchantment
--- @field type "creation"|"enchantment" the type of the enchantment, which determines the ritual used
--- @field postActions string[]|function[]|nil optional additional actions to perform after the main steps of the enchantment. These can be either strings, which will be sent as-is, or functions, which will be called. 

--- @type table<string, Enchantment>
local enchantments = {
  eye = {
    name = "eye",
    steps = {
      { action = 17},
      { action = 1 },
    },
    commodities = {
      ["obsidian"] = 1,
    },
    type = "creation",
  },
  fist = {
    name = "fist sigil",
    resultKeyword = "fist",
    steps = {
      { action = 2, argument = "fartak ishla spooz tran" },
      { action = 2, argument = "fartak ishla spooz tran" },
      { action = 2, argument = "fartak ishla spooz tran" },
      { action = 1 },
    },
    commodities = {
      silverbar = 1,
      stagshorn = 2,
    },
    type = "creation",
  },
  waterwalking = {
    name = "walk on water",
    steps = {
      { action = 17 },
      { action = 14 },
      { action = 14 },
      { action = 14 },
      { action = 8 },
      { action = 8 },
      { action = 11 },
      { action = 3 },
      { action = 3 },
      { action = 3 },
      { action = 3 },
      { action = 13 },
      { action = 15 },
    },
    commodities = {
      ["ice"] = 1,
      ["goldbar"] = 2,
      ["silverbar"] = 1,
    },
    type = "enchantment",
  },
  cold = {
    name =  "cold resistance",
    steps = {
      { action = 3 },
      { action = 3 },
      { action = 7 },
      { action = 7 },
      { action = 12 },
      { action = 12 },
      { action = 7 },
      { action = 7 },
      { action = 5 },
      { action = 5 },
      { action = 8 },
      { action = 8 },
      { action = 13 },
      { action = 13 },
      { action = 8 },
      { action = 8 },
      { action = 5 },
      { action = 5 },
      { action = 7 },
      { action = 7 },
    },
    commodities = {
      ["goldbar"] = 2,
      ["stagshorn"] = 2,
      ["diamonddust"] = 2,
    },
    type = "enchantment",
  },
  electric = {
    name = "electric",
    steps = {
      { action = 5 },
      { action = 5 },
      { action = 9 },
      { action = 9 },
      { action = 12 },
      { action = 12 },
      { action = 9 },
      { action = 9 },
      { action = 7 },
      { action = 7 },
      { action = 10 },
      { action = 10 },
      { action = 15 },
      { action = 15 },
      { action = 10 },
      { action = 10 },
      { action = 7 },
      { action = 7 },
      { action = 7 },
      { action = 7 },
    },
    commodities = {
      ["goldbar"] = 5,
    },
    type = "enchantment",
  },
  fire = {
    name = "fire resistance",
    steps = {
      { action = 1 },
      { action = 1 },
      { action = 5 },
      { action = 5 },
      { action = 10 },
      { action = 10 },
      { action = 5 },
      { action = 5 },
      { action = 3 },
      { action = 3 },
      { action = 6 },
      { action = 6 },
      { action = 11 },
      { action = 11 },
      { action = 6 },
      { action = 6 },
      { action = 3 },
      { action = 3 },
      { action = 5 },
      { action = 5 },
    },
    commodities = {
      ["ice"] = 1,
      ["silverbar"] = 2,
    },
    type = "enchantment",
  },
  magic = {
    name = "magic resistance",
    steps = {
      { action = 7 },
      { action = 7 },
      { action = 11 },
      { action = 11 },
      { action = 16 },
      { action = 16 },
      { action = 11 },
      { action = 11 },
      { action = 9 },
      { action = 9 },
      { action = 12 },
      { action = 12 },
      { action = 17 },
      { action = 17 },
      { action = 12 },
      { action = 12 },
      { action = 9 },
      { action = 9 },
      { action = 11 },
      { action = 11 },
    },
    commodities = {
      ["stagshorn"] = 5,
      ["goldbar"] = 1,
      ["silverbar"] = 2,
    },
    type = "enchantment",
  },
  meteor = {
    name = "meteor",
    steps = {
      { action = 14 },
      { action = 16 },
      { action = 2, argument = "minlo ecta tu ecta oloth rhedo" },
      { action = 3 },
    },
    commodities = {
      ["dust"] = 1,
      ["arrow"] = 1,
    },
    type = "creation",
    postActions = {
      "queue add full get group meteor from pack",
      "queue add full combine all meteor",
      "queue add full put group meteor in pack",
    }
  }
}


local function copy(value)
  if type(value) ~= "table" then return value end
  local result = {}
  for key, item in pairs(value) do result[key] = copy(item) end
  return result
end
for id, recipe in pairs(enchantments) do
  recipe.id, recipe.revision = id, 1
  recipe.auxiliary_actions = {}
  for _, step in ipairs(recipe.steps) do
    if step.action == 12 then recipe.auxiliary_actions[#recipe.auxiliary_actions + 1] = { action = "flipcoin", quantity_unknown = true, note = "Coin retrieved conditionally; actual consumption requires evidence." } end
    if step.action == 15 then recipe.auxiliary_actions[#recipe.auxiliary_actions + 1] = { action = "crush kola", quantity_unknown = true, note = "Kola retrieved conditionally; actual consumption requires evidence." } end
  end
  recipe.inputs = {}
  local keys = {}
  for material in pairs(recipe.commodities) do keys[#keys + 1] = material end
  table.sort(keys)
  for _, material in ipairs(keys) do
    recipe.inputs[#recipe.inputs + 1] = { material_id = material, quantity = recipe.commodities[material], unit = "unit" }
  end
end
keneanung.enchanter.getRecipe = function(id) return copy(enchantments[id]) end
keneanung.enchanter.listRecipes = function()
  local result = {}
  for id in pairs(enchantments) do result[#result + 1] = id end
  table.sort(result)
  return result
end
keneanung.enchanter.capabilities = function()
  return { provider_id = "achaea-enchanter", recipe_revision = 1, recipes = keneanung.enchanter.listRecipes(), lifecycle = { "requested", "ritual_started", "commands_drained" }, confirms_success = false }
end
local observers, nextObserver = {}, 0
keneanung.enchanter.observe = function(callback)
  assert(type(callback) == "function", "observer must be a function")
  nextObserver = nextObserver + 1
  observers[nextObserver] = callback
  return nextObserver
end
keneanung.enchanter.unobserve = function(token) observers[token] = nil end
keneanung.enchanter.emitLifecycle = function(event, payload)
  local callbacks = {}
  for token, callback in pairs(observers) do callbacks[#callbacks + 1] = { token, callback } end
  table.sort(callbacks, function(a,b) return a[1] < b[1] end)
  for _, entry in ipairs(callbacks) do
    local ok, err = pcall(entry[2], event, copy(payload))
    if not ok then pcall(cecho, "\n<red>Enchanter observer error: " .. tostring(err) .. "<reset>\n") end
  end
end
