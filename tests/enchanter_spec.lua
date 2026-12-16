local base = "src/scripts/achaea-enchanter/"
local original = dofile("tests/original_recipes.lua")
local function load(name) dofile(base .. name .. ".lua") end
local sent, events, messages
local function setup()
  sent, events, messages = {}, {}, {}
  _G.keneanung = nil
  _G.send = function(command) sent[#sent + 1] = command end
  _G.cecho = function(message) messages[#messages + 1] = message end
  _G.registerAnonymousEventHandler = function(name, callback) events[name] = callback; return name end
  _G.killAnonymousEventHandler = function() end
  load("recipes"); load("queue"); load("itemtracker"); load("script")
  _G.gmcp = { Char = { Items = { List = { location = "room", items = {{id="11",name="an ouroboros"},{id="22",name="an ouroboros"}} } } } }
  events["gmcp.Char.Items.List"]()
  gmcp.Char.Items.List = {location="inv",items={{id="33",name="a ring"},{id="44",name="some gold sovereigns"},{id="55",name="a kola nut"}}}
  events["gmcp.Char.Items.List"]()
end
local function drain()
  for _=1,200 do keneanung.enchanter.runQueue("flipcoin") end
end
local actions = {"ring bell",false,"bang drum","spin around thrice","light candle","clap hands","burn the polygon","point sword","burn incense","play horn","strum lute",false,"roll dice","wave arms",false,"wave feather","square the circle"}
describe("standalone ritual provider", function()
  before_each(setup)
  it("returns defensive recipe and capability snapshots",function()
    local e = keneanung.enchanter
    local recipe = e.getRecipe("eye"); recipe.commodities.obsidian=999; recipe.steps[1].action=1
    assert.equal(1,e.getRecipe("eye").commodities.obsidian)
    assert.equal(17,e.getRecipe("eye").steps[1].action)
    assert.equal("unit",e.getRecipe("eye").inputs[1].unit)
    assert.same({"cold","electric","eye","fire","fist","magic","meteor","waterwalking"},e.listRecipes())
    local cap=e.capabilities();cap.recipes[1]="broken"
    assert.equal("cold",e.capabilities().recipes[1]);assert.is_false(cap.confirms_success)
  end)
  it("preserves every original recipe and ritual action sequence",function()
    for id, old in pairs(original) do
      setup()
      local e=keneanung.enchanter
      local recipe=e.getRecipe(id)
      assert.same(old.steps,recipe.steps); assert.same(old.commodities,recipe.commodities)
      assert.equal(old.name,recipe.name); assert.equal(old.type,recipe.type)
      e.doEnchantment(id,"1",old.type=="enchantment" and "ring" or nil);drain()
      local beginIndex
      for i,command in ipairs(sent) do if command:match("^queue add full begin ") then beginIndex=i end end
      assert.is_number(beginIndex)
      local position=beginIndex+1
      for _,step in ipairs(old.steps) do
        local action=actions[step.action]
        if step.action==2 then action="chant "..step.argument
        elseif step.action==12 then action="flipcoin"
        elseif step.action==15 then action="crush kola" end
        assert.equal("queue add full "..action,sent[position]);position=position+1
      end
      assert.equal("queue add full end ritual",sent[position])
      if old.type=="enchantment" then assert.equal("queue add full get 33 from 22",sent[position+1])
      else assert.equal("queue add full get 1 "..old.name.." from 22",sent[position+1]) end
    end
  end)
  it("runs the fist sigil ritual and retrieves it by its item keyword",function()
    local e = keneanung.enchanter
    assert.same({
      { material_id = "silverbar", quantity = 1, unit = "unit" },
      { material_id = "stagshorn", quantity = 2, unit = "unit" },
    }, e.getRecipe("fist").inputs)
    local timers = {}
    local oldTimer = _G.tempTimer
    _G.tempTimer = function(seconds, callback)
      assert.equal(2, seconds)
      timers[#timers + 1] = callback
    end
    assert.is_string(e.doEnchantment("fist"))
    local chant = "chant fartak ishla spooz tran"
    drain()
    for i = 1, 2 do
      assert.equal(i, #timers)
      local length = #sent
      e.runQueue("unrelated")
      assert.equal(length, #sent)
      timers[i]()
      assert.equal("queue add full " .. chant, sent[length + 1])
      e.runQueue(chant)
    end
    drain()
    _G.tempTimer = oldTimer
    assert.same({
      "queue add full begin creation of fist sigil",
      "queue add full chant fartak ishla spooz tran",
      "queue add full chant fartak ishla spooz tran",
      "queue add full chant fartak ishla spooz tran",
      "queue add full ring bell",
      "queue add full end ritual",
      "queue add full get 1 fist from 22",
    }, { unpack(sent, #sent - 6) })
  end)
  it("isolates observers and emits only dispatch lifecycle",function()
    local e=keneanung.enchanter;local got={}
    e.observe(function(_,payload) payload.recipe_id="bad";error("bad observer") end)
    e.observe(function(event,payload) got[#got+1]={event,payload.recipe_id} end)
    assert.is_string(e.doEnchantment("eye","2"));drain()
    assert.same({{"requested","eye"},{"ritual_started","eye"},{"commands_drained","eye"}},got)
    assert.truthy(table.concat(messages):find("result unconfirmed",1,true))
    assert.truthy(table.concat(messages):find("observer error",1,true))
    assert.is_nil(table.concat(messages):find("Enchantment complete",1,true))
  end)
  it("keeps repeated queued rituals separate",function()
    local e=keneanung.enchanter;local got={}
    e.observe(function(event,payload) if event=="commands_drained" then got[#got+1]=payload.request_id end end)
    local first=e.doEnchantment("eye","2");local second=e.doEnchantment("meteor","3");drain()
    assert.same({first,second},got);assert.is_not.equal(first,second)
    assert.truthy(table.concat(sent,"\n"):find("begin creation of 2 eye",1,true))
    assert.truthy(table.concat(sent,"\n"):find("begin creation of 3 meteor",1,true))
  end)
  it("rejects invalid counts and unresolved targets before dispatch",function()
    local e=keneanung.enchanter
    for _,n in ipairs({"0","6","1.5"}) do assert.is_nil(e.doEnchantment("eye",n)) end
    assert.is_nil(e.doEnchantment("cold","2","ring"))
    assert.is_nil(e.doEnchantment("cold","1","bad target"));assert.equal(0,#sent)
    assert.is_string(e.doEnchantment("cold","1","ring33"));drain()
    assert.equal("queue add full put 33 in 22",sent[1])
  end)
  it("retains conditional auxiliary retrieval and flipcoin pacing",function()
    local e=keneanung.enchanter
    gmcp.Char.Items.List={location="inv",items={}}
    events["gmcp.Char.Items.List"]()
    e.doEnchantment("cold","1","33") -- missing target must not dispatch
    assert.equal(0,#sent)
    gmcp.Char.Items.List={location="inv",items={{id="33",name="a ring"}}}
    events["gmcp.Char.Items.List"]()
    e.doEnchantment("cold","1","33")
    for _=1,100 do e.runQueue() end
    assert.equal("queue add full flipcoin",sent[#sent])
    assert.equal("queue add full get 1 sovereign from pack",sent[#sent-1])
    local length=#sent;e.runQueue("unrelated");assert.equal(length,#sent)
    e.runQueue("flipcoin");assert.is_true(#sent>length)
    drain()
    setup();e=keneanung.enchanter
    gmcp.Char.Items.List={location="inv",items={{id="33",name="a ring"}}};events["gmcp.Char.Items.List"]()
    e.doEnchantment("waterwalking","1","33");drain()
    assert.truthy(table.concat(sent,"\n"):find("outr kola\nqueue add full crush kola",1,true))
    assert.equal("crush kola",e.getRecipe("waterwalking").auxiliary_actions[1].action)
  end)
  it("separates runtime incarnations and preserves reload counters",function()
    local e=keneanung.enchanter
    local first=e.doEnchantment("eye","1");drain()
    load("script")
    local second=e.doEnchantment("eye","1");drain()
    assert.is_not.equal(first,second)
    local token=e.instanceId
    local oldTime,oldClock=os.time,os.clock
    os.time=function() return 123 end;os.clock=function() return 0 end
    setup();local a=keneanung.enchanter
    setup();local b=keneanung.enchanter
    os.time,os.clock=oldTime,oldClock
    assert.is_not.equal(a.instanceId,b.instanceId)
    assert.is_not.equal(token,b.instanceId)
  end)
  it("owns GMCP handlers without profile helper dependencies",function()
    _G.getNewIDManager=nil
    assert.equal("33",keneanung.enchanter.getFirstItemID("ring","inv"))
    gmcp.Char.Items.Remove={location="inv",item={id=33}};events["gmcp.Char.Items.Remove"]()
    assert.is_nil(keneanung.enchanter.getFirstItemID("ring","inv"))
    load("itemtracker")
    assert.is_nil(keneanung.enchanter.getFirstItemID("ring","inv"))
  end)
end)
