
--- @alias ItemTable table<string, { [number]: string, [string]: string }>

--- @type ItemTable
local roomContents = {}
--- @type ItemTable
local inventoryContents = {}
--- @type table<string, ItemTable>
local containers = {}

-- Own event registrations; reloads replace handlers without profile helpers.
keneanung = keneanung or {}
keneanung.enchanter = keneanung.enchanter or {}
for _, handler in pairs(keneanung.enchanter.itemHandlers or {}) do
  killAnonymousEventHandler(handler)
end
local handlers = {}
keneanung.enchanter.itemHandlers = handlers
local idManager = { registerEvent = function(self, name, event, callback)
  handlers[name] = registerAnonymousEventHandler(event, callback)
end }

--- Resolves a location to the corresponding inventory table.
--- @param location string the location to get the inventory for. Can be "inv", "room", or "repX" where X is the container ID.
--- @return ItemTable|nil inventory the inventory table for the specified location, or nil if the location is invalid.
local getInventoryLocation = function(location)
  if location == "inv" then
    return inventoryContents
  elseif location == "room" then
    return roomContents
  elseif type(location) == "string" and location:sub(1, 3) == "rep" then
    if not containers[location] then
      containers[location] = {}
    end
    return containers[location]
  end
  return nil
end

local add = function(location, item)
  local inventory = getInventoryLocation(location)
  if not inventory or type(item) ~= "table" or not item.name or not item.id then return end
  item = {name = item.name, id = tostring(item.id)}
  if not inventory[item.name] then
    inventory[item.name] = {}
  end
  local itemList = inventory[item.name]
  local exists = false
  for _, id in ipairs(itemList) do if id == item.id then exists = true end end
  if not exists then table.insert(itemList, item.id) end
  inventory[item.id] = item.name
end

local addEvent = function()
  add(gmcp.Char.Items.Add.location, gmcp.Char.Items.Add.item)
end
idManager:registerEvent("add", "gmcp.Char.Items.Add", addEvent)

local remove = function(location, item)
  local inventory = getInventoryLocation(location)
  if not inventory then return end
  if type(item) ~= "table" or not item.id then return end
  item = {id = tostring(item.id)}
  local itemName = inventory[item.id]
  if not itemName then return end
  local itemList = inventory[itemName]
  if not itemList then return end
  for i, id in ipairs(itemList) do
    if id == item.id then
      table.remove(itemList, i)
      break
    end
  end
  inventory[item.id] = nil
end

local removeEvent = function()
  remove(gmcp.Char.Items.Remove.location, gmcp.Char.Items.Remove.item)
end
idManager:registerEvent("remove", "gmcp.Char.Items.Remove", removeEvent)

local update = function()
  remove(gmcp.Char.Items.Update.location, gmcp.Char.Items.Update.item)
  add(gmcp.Char.Items.Update.location, gmcp.Char.Items.Update.item)
end
idManager:registerEvent("update", "gmcp.Char.Items.Update", update)

local list = function()
  local inventory = getInventoryLocation(gmcp.Char.Items.List.location)
  if not inventory then return end
  for key in pairs(inventory) do inventory[key] = nil end
  for _, item in ipairs(gmcp.Char.Items.List.items) do
    add(gmcp.Char.Items.List.location, item)
  end
end
idManager:registerEvent("list", "gmcp.Char.Items.List", list)

keneanung = keneanung or {}
keneanung.enchanter = keneanung.enchanter or {}
--- @param itemName string the name of the item to check for. Can be a pattern.
--- @param location string the location to check in. Can be "inv", "room", or "repX" where X is the container ID.
keneanung.enchanter.containsItem = function(itemName, location)
  local inventory = getInventoryLocation(location)
  if not inventory then return false end
  for name, itemList in pairs(inventory) do
    if type(itemList) == "table" and tostring(name):match(itemName) then
      return #itemList > 0
    end
  end
  return false
end

local getNthItemID = function(itemName, location, n)
    local inventory = getInventoryLocation(location)
  if not inventory then return nil end
  for name, itemList in pairs(inventory) do
    if tostring(name):match(itemName) then
      if type(itemList) == "table" and #itemList >= n then
        return itemList[n]
      elseif type(itemList) == "string" then
        -- we got an id to search
        if n == 1 then
          return name -- this is actually the ID
        end
      end
    end
  end
  return nil
end

--- @param itemName string the name of the item to get the ID for. Can be a pattern.
--- @param location string the location to check in. Can be "inv", "room", or "repX" where X is the container ID.
--- @return string|nil the ID of the first matching item, or nil if not found.
keneanung.enchanter.getFirstItemID = function(itemName, location)
  return getNthItemID(itemName, location, 1)
end

---@param itemName string the name of the item to get the ID for. Can be a pattern.
---@param location string the location to check in. Can be "inv", "room", or "repX" where X is the container ID.
---@return string|nil the ID of the second matching item, or nil if not found.
keneanung.enchanter.getSecondItemID = function(itemName, location)
  return getNthItemID(itemName, location, 2)
end

