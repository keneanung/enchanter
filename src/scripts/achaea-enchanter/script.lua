-- Runtime incarnation is independent of accounting and survives script reloads.
keneanung.enchanter.instanceToken = keneanung.enchanter.instanceToken or {}
keneanung.enchanter.instanceId = keneanung.enchanter.instanceId or
  (tostring(os.time()) .. ":" .. tostring(os.clock()) .. ":" .. tostring(keneanung.enchanter.instanceToken))
keneanung.enchanter.nextRequest = keneanung.enchanter.nextRequest or 0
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


---@param enchantment string
---@param numberOfEnchantments string
---@param itemToEnchant string
keneanung.enchanter.doEnchantment = function(enchantment, numberOfEnchantments, itemToEnchant)
  local firstQueue = queue:queueLength() == 0
  local numEnchantments = tonumber(numberOfEnchantments) or 1
  local enchantmentData = keneanung.enchanter.getRecipe(enchantment)
  if not enchantmentData then
    cecho("<red>Enchantment not found: " .. enchantment .. "<reset>")
    return
  end
  if numEnchantments % 1 ~= 0 or numEnchantments < 1 or numEnchantments > 5 then
    cecho("<red>Number of enchantments must be between 1 and 5.<reset>")
    return
  end
  if numEnchantments > 1 and enchantmentData.type == "enchantment" then
    cecho("<red>Multiple enchantments of the same item is not currently supported. Only enchanting one item at a time.<reset>")
    return
  end
  local ouroboros = keneanung.enchanter.getFirstItemID("ouroboros", "room")
  local secondOuroboros = keneanung.enchanter.getSecondItemID("ouroboros", "room")
  if not ouroboros or not secondOuroboros then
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
    realItemToEnchant = itemToEnchant and keneanung.enchanter.getFirstItemID(itemToEnchant, "inv")
    if not realItemToEnchant then
      cecho("<red>Item to enchant not found in inventory: " .. tostring(itemToEnchant) .. "<reset>")
      return
    end
  end
  keneanung.enchanter.nextRequest = keneanung.enchanter.nextRequest + 1
  local request = { request_id = keneanung.enchanter.instanceId .. ":" .. tostring(keneanung.enchanter.nextRequest), provider_instance_id = keneanung.enchanter.instanceId, recipe_id = enchantmentData.id, recipe_revision = enchantmentData.revision, count = numEnchantments, target_id = realItemToEnchant }
  keneanung.enchanter.emitLifecycle("requested", request)
  queue:addQueue(function()
    keneanung.enchanter.emitLifecycle("ritual_started", request)
    keneanung.enchanter.runQueue()
  end)
  if realItemToEnchant then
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
  local previousAction
  for _, step in ipairs(enchantmentData.steps) do
    local action = actions[step.action]
    if step.action == 2 and previousAction == 2 then
      local chant = "chant " .. step.argument
      queue:addQueue(function()
        queue:pauseUntil(chant)
        tempTimer(2, function()
          action(step.argument)
        end)
      end)
    elseif type(action) == "function" then
      queue:addQueue(function()
        action(step.argument)
      end)
    else
      queue:addQueue("queue add full " .. action)
    end
    previousAction = step.action
  end
  queue:addQueue("queue add full end ritual")
  local getResultCommand
  if enchantmentData.type == "enchantment" then
    getResultCommand = "get ".. realItemToEnchant .. " from " .. secondOuroboros
  else
    getResultCommand = "get " .. numEnchantments .. " " .. (enchantmentData.resultKeyword or enchantmentData.name) .. " from " .. secondOuroboros
  end
  queue:addQueue("queue add full " .. getResultCommand)
  if enchantmentData.postActions then
    for _, postAction in ipairs(enchantmentData.postActions) do
      queue:addQueue(postAction)
    end
  end
  queue:addQueue(function()
    keneanung.enchanter.emitLifecycle("commands_drained", request)
    cecho("\n<green>Ritual commands drained (result unconfirmed): " .. enchantmentData.name .. " x" .. numEnchantments .. "<reset>\n")
    keneanung.enchanter.runQueue()
  end)
  cecho("\n<green>Enchantment queued: " .. enchantmentData.name .. " x" .. numEnchantments .. "<reset>\n")
  if firstQueue then
    keneanung.enchanter.runQueue()
  end
  return request.request_id
end