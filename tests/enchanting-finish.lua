local wow = FPT_TEST
local function equal(actual, expected, description)
  wow.equal(actual, expected, description or "Enchanting route")
end
local skill = {name = "Enchanting", rank = 270, maximum = 300, skillLine = 333}
wow.professions, wow.defaultPrice = {skill}, 100
ForeverProfessionPlannerSettings = { pickCheapest = false }
local addon = wow.loadAddon()
local index
for i, route in ipairs(addon.routes) do if route.name == skill.name then index = i end end
local shield, oil, rod = "Enchant Shield - Greater Stamina", "Wizard Oil", "Runed Arcanite Rod"
local finish, last = "enchant-finish", "enchant-299"
local function plan(from, to, prefs)
  local result = addon.GetPlan(index, to, true, from, nil, false, 300, prefs)
  addon.GetGuideSteps(index, result)
  return result
end
local function menu(route, id)
  for _, step in ipairs(route.selectors or {}) do if step.choice.id == id then return step.choice end end
end
local function sequence(route)
  local result = {}
  for _, step in ipairs(route.steps) do
    result[#result + 1] = step.from .. "-" .. step.to .. " " .. step.recipe
  end
  return table.concat(result, "; ")
end
local mixed = "270-275 " .. shield .. "; 275-295 " .. oil .. "; 295-299 " .. shield
local shields = "270-299 " .. shield
local oils = "270-275 " .. shield .. "; 275-299 " .. oil
local reverse = "270-295 " .. shield .. "; 295-299 " .. oil
local strategies = {["oil-then-shields"] = mixed, oil = oils, shields = shields}
for id, expected in pairs(strategies) do
  local route = plan(270, 299, {[finish] = id})
  local choice = assert(menu(route, finish))
  equal(#choice.options, 3, "Three published strategies, one selector")
  equal(choice.selected, id)
  equal(sequence(route), expected, "Contiguous crafts merge")
  equal(choice.details[id].comparisonFrom, 270)
  equal(choice.details[id].comparisonTo, 299)
  equal(choice.details[id].toBuy, route.cost.toBuy, "Whole strategy includes its formulas and reagents")
  assert(not menu(route, last), "The rod belongs only to the final point")
end

for _, test in ipairs({{"oil","shields",mixed}, {"oil","oil",oils}, {"shields","shields",shields},
    {"shields","oil",reverse}}) do
  local route = plan(270,299,{["enchant-275"] = test[1], ["enchant-295"] = test[2]})
  equal(sequence(route), test[3], "Honor the old pair of choices")
end
equal(sequence(plan(270,299,{[finish]="oil", ["enchant-275"]="shields", ["enchant-295"]="shields"})), oils,
  "A new click overrides the old settings")
assert(not menu(plan(270,275),finish), "Common prefix alone has no picker")
for _, bounds in ipairs({{270,295}, {295,299}, {297,300}}) do
  local choice = assert(menu(plan(bounds[1],bounds[2]), finish))
  equal(#choice.options,2,"Equivalent remaining paths collapse")
  local seen = {}
  for _, id in ipairs(choice.options) do
    local detail = choice.details[id]
    assert((detail.name == shield or detail.name == oil) and not seen[detail.name])
    equal(detail.iconRecipe, detail.name, "Icon identifies the recipe actually being compared")
    seen[detail.name] = true
  end
end

local rodPlan = plan(299,300,{[last]="runed-arcanite-rod"})
local defer = plan(299,300,{[last]="enchant-shield-greater-stamina"})
assert(not menu(rodPlan,finish))
equal(rodPlan.steps[1].recipe,rod)
equal(rodPlan.steps[1].keep,1,"Endgame rod stays in the bags")
equal(defer.steps[1].recipe,shield)
local expected = {["Arcanite Rod"]=1,["Golden Pearl"]=1,["Illusion Dust"]=10,["Greater Eternal Essence"]=4,
  ["Small Brilliant Shard"]=4,["Large Brilliant Shard"]=2,["Formula: Runed Arcanite Rod"]=1}
for _, list in ipairs({rodPlan.shoppingAuction,rodPlan.shoppingVendor}) do
  for _, item in ipairs(list) do
    equal(item.quantity,expected[item.name],"Rod purchase "..item.name)
    expected[item.name]=nil
  end
end
assert(not next(expected),"Every ingredient and the unlearned formula are priced")
for _, route in ipairs({rodPlan,defer}) do
  local choice = menu(route,last)
  equal(choice.details[choice.selected].toBuy,route.cost.toBuy,"Last-point button covers the entire purchase")
end

local captured
local getPlan = addon.GetPlan
function addon.GetPlan(...) captured = getPlan(...); return captured end
SlashCmdList.FOREVERPROFESSIONTRAINER("enchanting")
local frame = ForeverProfessionPlannerFrame
wow.slider:SetValue(299)
wow.cast = {name = shield, id = "common-shield", startTime = wow.now * 1000}
wow.event(frame, "UNIT_SPELLCAST_START", "player")
wow.event(frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "common-shield")
assert(not captured.startedPaths[finish], "The mandatory 270–275 shield does not commit a finish")
local function pick(id)
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.groupID == finish then
      for _, button in ipairs(row.choicePanels) do
        if button:IsShown() and button.optionID == id then button:RunScript("OnClick","LeftButton"); return end
      end
    end
  end
  error("Missing strategy "..id)
end
for _, id in ipairs({"oil","shields","oil-then-shields"}) do
  pick(id)
  equal(sequence(captured), strategies[id])
  local learns, crafts = {}, {}
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.learning then
      assert(not learns[row.searchName], "Only learn "..row.searchName.." once")
      learns[row.searchName]=true
    elseif row:IsShown() and row.details and not row.pathSelector then
      assert(row.recipe:GetText():match(" x%d+$") and row.cost:IsShown(), "Selected craft includes its estimate")
      crafts[#crafts+1]=row.searchName
    end
  end
  equal(#crafts,#captured.steps)
  for i,name in ipairs(crafts) do
    assert(learns[name], "Learning guidance for "..name)
    equal(captured.steps[i].recipe,name,"Inline estimate follows selected craft")
  end
end
print("PASS Enchanting strategy selection, merged crafts, legacy pairs, partial targets, one-time learning and complete rod cost")
