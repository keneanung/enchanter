local makeFunction = function(command)
  if type(command) == "string" then
    return function()
      send(command)
    end
  elseif type(command) == "function" then
    return command
  else
    error("Invalid command type: " .. type(command))
  end
end

---@class Queue
---@field addQueue fun(self: Queue, command: string|fun():nil): nil adds a command to the end of the queue. The command can be a string, which will be sent as-is, or a function, which will be called when the command is executed.
---@field prependQueue fun(self: Queue, command: string|fun():nil): nil adds a command to the beginning of the queue. The command can be a string, which will be sent as-is, or a function, which will be called when the command is executed.
---@field runQueue fun(self: Queue, commandRun: string|nil): nil executes the next command in the queue. If the command is a string, it will be sent as-is. If the command is a function, it will be called. If the queue is empty, this function does nothing.
---@field paused string|nil if not nil, the queue will be paused until a command containing this string is sent.
---@field pauseUntil fun(self: Queue, command: string): nil pauses the queue until a command containing the specified string is sent. While the queue is paused, calls to runQueue will do nothing. Once a command containing the specified string is sent, the queue will be unpaused and can continue executing commands.
---@field queueLength fun(self: Queue): number returns the number of commands currently in the queue.

local Queue = {
  pauseUntil = function(self, command)
    self.paused = command
  end
}

---@return Queue
Queue.new = function()
  local queue = {}
  local addQueue = function(self, command)
    queue[#queue + 1] = {
      command = makeFunction(command)
    }
  end
  local prependQueue = function(self, command)
    table.insert(queue, 1, {
      command = makeFunction(command)
    })
  end
  local runQueue = function(self, commandRun)
    if self.paused and commandRun and commandRun:lower() == self.paused:lower() then
      self.paused = nil
    end
    if self.paused then return end
    if #queue == 0 then return end
    local action = table.remove(queue, 1)
    action.command()
  end
  local queueLength = function(self)
    return #queue
  end
  return setmetatable({ addQueue = addQueue, prependQueue = prependQueue, runQueue = runQueue, queueLength = queueLength }, { __index = Queue })
end

keneanung.enchanter.Queue = Queue