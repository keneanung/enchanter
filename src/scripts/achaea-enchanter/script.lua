local opened = false
local dragonskin = nil

--- @type Queue
local queue = keneanung.enchanter.Queue.new()

keneanung.enchanter.runQueue = function(commandRun)
  queue:runQueue(commandRun)
end

local actions = {
  "ring bell",
  function(phrase)
    send("queue add full chant " .. phrase)
  end,
  "bang drum",
  "spin around thrice",
  "light candle",
  "clap hands",
  "burn the polygon",
  "point sword",
  "burn incense",
  "play horn",
  "strum lute",
  function()
    if not keneanung.enchanter.containsItem("some gold sovereigns", "inv") then
      if dragonskin and not opened then
        send("queue add full open " .. dragonskin)
        opened = true
      end
      send("queue add full get 1 sovereign from pack")
    end
    send("queue add full flipcoin")
    queue:pauseUntil("flipcoin")
  end,
  "roll dice",
  "wave arms",
  function()
    if not keneanung.enchanter.containsItem("a kola nut", "inv") and not keneanung.enchanter.containsItem("a group of %d kola nuts", "inv") then
      send("outr kola")
    end
    send("queue add full crush kola")
  end,
  "wave feather",
  "square the circle",
}

--- @class (exact) Step
--- @field action number
--- @field argument string|nil

--- @class (exact) Enchantment
--- @field name string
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

---@param enchantment string
---@param numberOfEnchantments string
---@param itemToEnchant string
keneanung.enchanter.doEnchantment = function(enchantment, numberOfEnchantments, itemToEnchant)
  local firstQueue = queue:queueLength() == 0
  local numEnchantments = tonumber(numberOfEnchantments) or 1
  local enchantmentData = enchantments[enchantment]
  if not enchantmentData then
    cecho("<red>Enchantment not found: " .. enchantment .. "<reset>")
    return
  end
  if numEnchantments < 1 or numEnchantments > 5 then
    cecho("<red>Number of enchantments must be between 1 and 5.<reset>")
    return
  end
  if numEnchantments > 1 and enchantmentData.type == "enchantment" then
    cecho("<red>Multiple enchantments of the same item is not currently supported. Only enchanting one item at a time.<reset>")
    return
  end
  local ouroboros = keneanung.enchanter.getFirstItemID("ouroboros", "room")
  local secondOuroboros = keneanung.enchanter.getSecondItemID("ouroboros", "room")
  if not ouroboros then
    cecho("<red>Ouroboros not found in the room.<reset>")
    return
  end
  local realItemToEnchant
  if enchantmentData.type == "enchantment" then
    if not itemToEnchant then
      cecho("<red>Item to enchant not specified.<reset>")
      return
    end
    local singleClassOnly = itemToEnchant:find("^[A-Za-z]+$") or itemToEnchant:find("^%d+$")
    if not singleClassOnly then
      itemToEnchant = itemToEnchant:match("(%d+)$")
    end
    realItemToEnchant = keneanung.enchanter.getFirstItemID(itemToEnchant, "inv")
    if not realItemToEnchant then
      cecho("<red>Item to enchant not found in inventory: " .. itemToEnchant .. "<reset>")
      return
    end
    queue:addQueue("queue add full put " .. realItemToEnchant .. " in " .. secondOuroboros)
  end
  for commodity, amount in pairs(enchantmentData.commodities) do
    amount = amount * numEnchantments
    queue:addQueue("queue add full outr " .. amount .. " " .. commodity)
    queue:addQueue("queue add full split " .. commodity .. " into groups of " .. amount)
    queue:addQueue("queue add full put " .. (amount > 1 and "group " or "") .. commodity .. " in " .. ouroboros)
    queue:addQueue("queue add full combine all " .. commodity)
  end
  local command
  if enchantmentData.type == "enchantment" then
    command = "begin enchantment of " .. realItemToEnchant .. " with " .. enchantmentData.name
  else
    command = "begin creation of " .. (numEnchantments > 1 and (numEnchantments .. " ") or "") .. enchantmentData.name
  end
  queue:addQueue("queue add full " .. command)
  for _, step in ipairs(enchantmentData.steps) do
    local action = actions[step.action]
    if type(action) == "function" then
      queue:addQueue(function()
        action(step.argument)
      end)
    else
      queue:addQueue("queue add full " .. action)
    end
  end
  queue:addQueue("queue add full end ritual")
  local getResultCommand
  if enchantmentData.type == "enchantment" then
    getResultCommand = "get ".. realItemToEnchant .. " from " .. secondOuroboros
  else
    getResultCommand = "get " .. numEnchantments .. " " .. enchantmentData.name .. " from " .. secondOuroboros
  end
  queue:addQueue("queue add full " .. getResultCommand)
  if enchantmentData.postActions then
    for _, postAction in ipairs(enchantmentData.postActions) do
      queue:addQueue(postAction)
    end
  end
  queue:addQueue(function()
    cecho("\n<green>Enchantment complete: " .. enchantmentData.name .. " x" .. numEnchantments .. "<reset>\n")
    keneanung.enchanter.runQueue()
  end)
  cecho("\n<green>Enchantment queued: " .. enchantmentData.name .. " x" .. numEnchantments .. "<reset>\n")
  if firstQueue then
    keneanung.enchanter.runQueue()
  end
end