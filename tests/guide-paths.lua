local wow, equal = FPT_TEST, FPT_TEST.equal
wow.professions = {{ name="Blacksmithing", rank=270, maximum=300, skillLine=164 }}
wow.defaultPrice = 13
ForeverProfessionPlannerSettings = { routeSource="live", overtimeRank=5, windowWidth=1280, windowHeight=790 }
ForeverProfessionPlannerSettings.recipeChoices = { Blacksmithing = { ["smith-270"] = "thorium" } }
local addon = wow.loadAddon()
local selected
local getPlan = addon.GetPlan
addon.GetPlan = function(...)
  selected = getPlan(...)
  return selected
end
local known = {}
C_TradeSkillUI = { GetRecipeInfo = function(id) return {learned=known[id] or false} end }
SlashCmdList.FOREVERPROFESSIONTRAINER("blacksmithing")
local frame = ForeverProfessionPlannerFrame
wow.slider:SetValue(300)
local function setAutomatic(enabled)
  frame.pickCheapest:SetChecked(enabled)
  frame.pickCheapest:RunScript("OnClick")
end
local function visibleSelectors()
  local count = 0
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.pathSelector then count = count + 1 end
  end
  return count
end
assert(frame.pickCheapest:GetChecked(), "Automatic selection defaults on with existing saved choices")
equal(visibleSelectors(), 0, "Automatic selection hides every recipe picker")
equal(selected.source.selectedPaths["smith-270"], "radiant", "Cheapest path overrides saved Thorium")
setAutomatic(false)
assert(visibleSelectors() > 0, "Manual mode reveals the recipe pickers")
equal(selected.source.selectedPaths["smith-270"], "thorium", "Manual mode restores saved Thorium")
setAutomatic(true)
equal(visibleSelectors(), 0, "Turning automatic selection back on hides the pickers")
local function choose(group, option)
  local picked, selectors = nil, 0
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.optionCount and row.optionCount > 0 then
      for _, panel in ipairs(row.choicePanels) do
        if panel:IsShown() and panel.choiceId == group and panel.optionID == option then
          picked = panel
          selectors = selectors + 1
          equal(row.optionCount, group == "smith-240" and 3 or 2, group.." visible distinct options")
        end
      end
    end
  end
  assert(picked and selectors == 1, group.." appears once with "..option)
  if group == "smith-270" then
    local titles = {radiant = "Radiant Boots & Leggings", thorium = "Imperial Bracers → Thorium Leggings",
      imperial = "Imperial Plate Boots & Leggings"}
    equal(wow.visibleText(picked.name:GetText()), titles[option], "Finish title identifies the whole path")
    assert(picked.iconName and picked.price:GetText() ~= "" and not picked:GetScript("OnEnter"))
  end
  picked:RunScript("OnClick","LeftButton")
end
local function expectOrder(first, second)
  local names = {}
  for _, row in ipairs(selected.steps) do
    if not row.prep and names[#names] ~= row.recipe then names[#names+1] = row.recipe end
  end
  equal(table.concat(names," / "),first.." / "..second,"Selected finish sequence")
end

local function materials(expected)
  local expectedCost, totalItems = 0, 0
  for _, row in ipairs(selected.shoppingAuction) do
    equal(row.quantity, expected[row.name], "Shopping quantity of "..row.name)
    expectedCost = expectedCost + row.quantity * wow.defaultPrice
    totalItems = totalItems + 1
  end
  local count = 0
  for _ in pairs(expected) do count = count + 1 end
  equal(totalItems,count,"Shopping list covers exactly the active path")
  equal(selected.cost.gross,expectedCost,"Full route material cost incl acquisition")
end
local function reprice()
  addon.OnPricesChanged()
  wow.flushTimers()
end
equal(selected.source.selectedPaths["smith-270"], "radiant", "Cheapest of the three published finishes")

-- Quotes can change between the start and completion of a craft.
wow.cast = {name = "Radiant Boots", id = "finish-boots", startTime = wow.now * 1000}
wow.event(frame, "UNIT_SPELLCAST_START", "player")
local beforeRefresh = selected
wow.prices[11186] = wow.defaultPrice + 1
reprice()
assert(selected ~= beforeRefresh, "An alternate path's quote triggered a new comparison")
wow.now = wow.now + 5
wow.event(frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "finish-boots")
wow.bags[12359] = 1
wow.event(frame, "BAG_UPDATE_DELAYED")
wow.flushTimers()
local cast = assert(frame.craftingCast)
equal(cast.guide.plan, selected, "The in-flight craft remains attached to the refreshed guide")
equal(cast.guide.made[cast.step], 1, "A surviving craft retains progress through price and bag changes")
wow.prices[11186], wow.bags[12359] = nil, nil
wow.prices[7077] = 62
reprice()
equal(selected.source.selectedPaths["smith-270"], "thorium", "An automatic finish switches when another route becomes cheaper after crafting")
equal(selected.selectors[1].choice.selected, "thorium", "The selected tab follows the cheaper finish")
expectOrder("Imperial Plate Bracers","Thorium Leggings")
wow.prices[7077] = 5000
reprice()
equal(selected.source.selectedPaths["smith-270"], "thorium", "Dearer Heart of Fire favors Thorium Leggings")
wow.prices[11186] = 5000
reprice()
equal(selected.source.selectedPaths["smith-270"], "imperial", "Dearer Red Power Crystals favor Imperial Plate")
setAutomatic(false)
choose("smith-270", "imperial")
wow.prices[7077], wow.prices[11186] = nil, nil
reprice()
equal(selected.source.selectedPaths["smith-270"], "radiant", "Expensive pinned finish leaves the visible pair")
choose("smith-270","radiant")
expectOrder("Radiant Boots","Radiant Leggings")
materials({["Thorium Bar"]=494,["Heart of Fire"]=124,["Plans: Radiant Boots"]=1,["Plans: Radiant Leggings"]=1})
choose("smith-270","thorium")
expectOrder("Imperial Plate Bracers","Thorium Leggings")
materials({["Thorium Bar"]=856,["Star Ruby"]=8,["Red Power Crystal"]=104,["Plans: Thorium Leggings"]=1})
wow.prices[7077], wow.prices[11186] = 5000, 5000
reprice()
choose("smith-270","imperial")
expectOrder("Imperial Plate Boots","Imperial Plate Leggings")
materials({["Thorium Bar"]=1220,["Star Ruby"]=40,Aquamarine=20})

-- Use the normal button and verify the stable caller-owned exact-quantity search.
local shoppingTests, received = 0, {}
AuctionHouseFrame = CreateFrame("Frame")
AuctionHouseFrame:Show()
Auctionator.API.v1.MultiSearchAdvanced = function(caller,terms)
  equal(caller,"Forever Profession Trainer","Stable temporary list owner")
  shoppingTests = shoppingTests + 1
  received = {}
  for _,term in ipairs(terms) do
    assert(term.isExact and term.quantity > 0)
    assert(not received[term.searchString],"Each reagent searched once")
    received[term.searchString] = term.quantity
  end
end
local notices = {}
UIErrorsFrame = { AddMessage=function(_,message) notices[#notices+1]=message end }
known[16657],known[16730] = true,true
wow.bags[12359] = 100
frame.shopButton:RunScript("OnClick")
equal(received["Thorium Bar"],1020,"Freshly learned patterns and newly owned bars credited on click")
equal(received["Star Ruby"],40,"Both Imperial steps supply exact quantities")
wow.prices[11186] = nil
reprice()
choose("smith-270","thorium")
equal(shoppingTests,1,"Path selection never starts a search")
frame.shopButton:RunScript("OnClick")
equal(shoppingTests,2,"Temporary list refreshed on each click")
equal(received["Thorium Bar"],756,"Thorium path's shopping quantities replace Imperial's")
equal(received.Aquamarine,nil,"Old path's materials removed")
equal(received["Red Power Crystal"],104,"New path's reagents added")
for _, row in ipairs(selected.shoppingAuction) do wow.bags[row.id] = 9999 end
frame.shopButton:RunScript("OnClick")
assert(notices[#notices]:find("have all"))
AuctionHouseFrame:Hide()
frame.shopButton:RunScript("OnClick")
assert(notices[#notices]:find("Open the auction house"))
Auctionator.API.v1.MultiSearchAdvanced = nil
frame.shopButton:RunScript("OnClick")
assert(notices[#notices]:find("Enable Auctionator"))
equal(shoppingTests,2,"Empty, unavailable and closed states never search")
print("PASS three Blacksmithing finishes, exact craft and quest budgets, and Shop in Auctionator across path/stock changes")

-- Reopen an old nested selection using the same saved keys the previous UI wrote.
wow.professions[1].rank = 245
wow.bags, wow.prices = {}, {}
known = {}
local saved = ForeverProfessionPlannerSettings.recipeChoices.Blacksmithing
saved["smith-240"], saved["smith-world-drop"] = "world-drop", "hammer"
local dropRecipes = { rapier = "Dazzling Mithril Rapier", hammer = "Runed Mithril Hammer",
  ["thorium-bracers"] = "Thorium Bracers", ["thorium-belt"] = "Thorium Belt" }
local function patternID(id) return addon.GetAcquisition("Blacksmithing", dropRecipes[id]).patternID end
wow.prices[patternID("thorium-bracers")], wow.prices[patternID("thorium-belt")] = 200000, 200000
wow.prices[12359] = 9000 -- Imperial is dearer than both world drops and still belongs in the selector.
SlashCmdList.FOREVERPROFESSIONTRAINER("blacksmithing")
wow.slider:SetValue(270)

local function checkFlat(id, recipe)
  local group, panels, acquired, estimated, made = nil, {}, {}, {}, {}
  for _, row in ipairs(frame.steps) do
    if row:IsShown() then
      assert(row.groupID ~= "smith-world-drop", "World-drop category does not require a second decision")
      if row.groupID == "smith-240" then
        assert(not group, "Only one parent selector")
        group = row
        for _, panel in ipairs(row.choicePanels) do
          if panel:IsShown() then
            assert(panel.name:GetText() ~= "World drop plans", "Each button names a concrete route")
            panels[panel.optionID] = panel
            equal(panel.isSelected, id == panel.optionID, "Only the effective complete path is checked")
          end
        end
      elseif row.searchName then
        if row.learning then acquired[row.searchName] = true elseif row.details then made[row.searchName] = row.details end
      end
    end
  end
  equal(assert(group).optionCount, 3, "Show Imperial plus the two competitive world drops")
  assert(panels.imperial and panels["world-drop/rapier"] and panels["world-drop/hammer"])
  assert(made[recipe] and acquired[recipe], "Active route supplies the acquisition and craft for " .. recipe)
  assert(made["Imperial Plate Bracers"], "The handoff to Imperial Plate Bracers remains in every whole route")
  local detail
  for _, row in ipairs(selected.selectors) do
    if row.choice.id == "smith-240" then
      local prices = row.choice.details
      assert(prices.imperial.toBuy > prices["world-drop/rapier"].toBuy and
        prices.imperial.toBuy > prices["world-drop/hammer"].toBuy, "The dearer baseline is still selectable")
      detail = prices[id]
    end
  end
  equal(group.choicePanels[1], panels.imperial, "Imperial stays under the first authored heading")
  equal(panels.imperial.headingText, "Imperial Plate", "The baseline keeps its own heading")
  equal(detail.comparisonFrom, 245, "All buttons price the same remaining segment")
  equal(detail.comparisonTo, 270, "World drops include the handoff cost through 270")
  equal(detail.toBuy, selected.cost.toBuy, "Button quote equals the selected whole route's shopping spend")
  local expected = {}
  for _, row in ipairs(selected.steps) do expected[row.recipe] = true end
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.cost:IsShown() then
      estimated[row.searchName] = true
      assert(expected[row.searchName], "A stale path supplied an inline estimate")
    end
  end
  for name in pairs(expected) do assert(estimated[name], "Missing estimate for " .. name) end
  assert(frame.shoppingPage:IsShown(), "Shopping remains visible beside the estimates")
  for key, name in pairs(dropRecipes) do
    local item = "Plans: " .. name
    equal(wow.shoppingQuantity(selected, item), recipe == name and 1 or nil, "Shopping after direct selection: " .. item)
  end
  return panels
end
checkFlat("world-drop/hammer", dropRecipes.hammer)
for _, entry in ipairs({ {"imperial", "Imperial Plate Bracers"},
  {"world-drop/rapier", dropRecipes.rapier}, {"world-drop/hammer", dropRecipes.hammer} }) do
  choose("smith-240", entry[1])
  checkFlat(entry[1], entry[2])
end
equal(saved["smith-240"], "world-drop", "Save the original parent ID")
equal(saved["smith-world-drop"], "hammer", "Switching between world drops saves the child too")
-- Price another pair into view. The more expensive Imperial main path stays available.
wow.prices[12359] = nil
wow.prices[patternID("thorium-bracers")], wow.prices[patternID("thorium-belt")] = 1, 1
wow.prices[patternID("hammer")], wow.prices[patternID("rapier")] = 100000, 200000
reprice()
local menu
for _, selector in ipairs(selected.selectors) do if selector.choice.id == "smith-240" then menu = selector.choice end end
assert(menu.details.imperial and menu.details["world-drop/thorium-bracers"] and menu.details["world-drop/thorium-belt"])
assert(not menu.details["world-drop/hammer"] and not menu.details["world-drop/rapier"])
choose("smith-240", "world-drop/thorium-belt")
equal(selected.steps[1].recipe, "Thorium Belt", "An alternative that moved into the pair can be selected directly")
print("PASS saved nested choice opens as one checked card; direct swaps update full acquisition, handoff, Estimates and Shopping")
