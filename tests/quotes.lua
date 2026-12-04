local wow = FPT_TEST
local equal = wow.equal
local addon = wow.loadAddon()
local alchemy, tailoring = 1, 6
equal(addon.routes[alchemy].name, "Alchemy", "Alchemy fixture")
equal(addon.routes[tailoring].name, "Tailoring", "Tailoring fixture")

-- The last two authored plans can win the real four-way Blacksmithing comparison.
do
  wow.defaultPrice = 13
  local recipes = addon.acquisition.Blacksmithing
  local patternPrices = { ["Dazzling Mithril Rapier"] = 250000, ["Runed Mithril Hammer"] = 250000,
    ["Thorium Bracers"] = 50000, ["Thorium Belt"] = 1 }
  for recipe, price in pairs(patternPrices) do wow.prices[recipes[recipe].patternID] = price end
  local smith
  for index, route in ipairs(addon.routes) do if route.name == "Blacksmithing" then smith = index end end
  local plan = addon.GetPlan(smith, 255, true, 240, nil, false, 300, { ["smith-240"] = "world-drop" })
  local menu
  for _, row in ipairs(addon.GetGuideSteps(smith, plan)) do
    if row.pathSelector and row.choice.id == "smith-240" then menu = row.choice end
    assert(not row.choice or row.choice.id ~= "smith-world-drop", "World-drop recipes belong to the parent selector")
  end
  equal(#assert(menu).options, 3, "Imperial stays alongside the two cheapest world drops")
  assert(menu.details.imperial and menu.details["world-drop/thorium-belt"] and menu.details["world-drop/thorium-bracers"])
  equal(menu.selected, "world-drop/thorium-belt", "Old category preference maps to its cheapest qualifying leaf")
  for recipe in pairs(patternPrices) do wow.prices[recipes[recipe].patternID] = nil end
end

wow.defaultPrice = 100
local baseline = addon.GetPlan(7, 300, true, 225, nil, nil, 225)
local auctionItem, vendorItem = baseline.auction[1], baseline.vendor[1]
assert(auctionItem and vendorItem, "Owned-material fixture requires auction and vendor items")
wow.bags[auctionItem.id] = math.floor(auctionItem.quantity / 2)
wow.bags[vendorItem.id] = vendorItem.quantity
local withOwned = addon.GetPlan(7, 300, true, 225, baseline, nil, 225)
equal(withOwned.cost.owned, wow.bags[auctionItem.id] * 100 + vendorItem.quantity * vendorItem.price,
  "Owned materials include auction and vendor value")
equal(withOwned.cost.toBuy + withOwned.cost.owned, withOwned.cost.gross, "Material breakdown balances")
equal(withOwned.cost.gross, baseline.cost.gross, "Owned supplies retain their cost")
equal(withOwned.cost.net, withOwned.cost.gross - withOwned.revenue, "Net includes owned supplies")
wow.defaultPrice = nil
local unpriced = addon.GetPlan(7, 300, true, 225, baseline, nil, 225)
assert(unpriced.cost.gross == nil and unpriced.cost.owned == nil and unpriced.cost.toBuy == nil,
  "Missing prices leave the material breakdown unknown")
wow.bags[auctionItem.id], wow.bags[vendorItem.id] = nil, nil
print("PASS owned-material value and cost breakdown")

local linen = addon.GetPlan(tailoring, 30, true, 1)
equal(linen.steps[1].recipe, "Bolt of Linen Cloth", "Short Tailoring route")
equal(linen.revenue, 1200, "Sell all 30 bolts when stopping at skill 30")

local later = addon.GetPlan(alchemy, 165, false, 130)
equal(later.steps[1].recipe, "Fire Oil", "Alchemy intermediate")
equal(later.steps[1].keep, 30, "Reserve Fire Oil for later crafts")
equal(later.revenue, 10 * 12 + later.steps[2].crafts * 35, "Proceeds exclude the reserved oil")
print("PASS vendor proceeds for a short target and an intermediate reservation")

local planCount = 0
for _, pricesAvailable in ipairs({ false, true }) do
  wow.defaultPrice = pricesAvailable and 50 or nil
  for index, profession in ipairs(addon.routes) do
    for _, target in ipairs({ 75, 150, 225, 300 }) do
      for _, skill in ipairs({ 1, target - 1, target }) do
        local plan = addon.GetPlan(index, target, true, skill)
        for _, row in ipairs(addon.GetGuideSteps(index, plan)) do
          if row.pathSelector then
            local menu = row.choice
            local selected = menu.details[menu.selected]
            for group, option in pairs(selected.picks) do
              equal(plan.source.selectedPaths[group], option, "Active plan matches tab for " .. group)
            end
            for _, option in ipairs(menu.options) do
              local price = menu.details[option].toBuy
              assert(not price or (selected.toBuy and selected.toBuy <= price), "Cheaper default available in " .. menu.id)
            end
          end
        end
        for _, step in ipairs(plan.steps) do
          assert(not step.prep, "Buy prep-only reagents for " .. profession.name)
        end
        equal(plan.name, profession.name, "Plan profession")
        equal(plan.from, skill, "Plan starts at current skill")
        equal(plan.cap, target, "Plan ends at target")
        if skill == target then
          equal(#plan.steps, 0, "No remaining steps at the target")
        elseif skill == 1 then
          assert(#plan.steps > 0, "No starting route for " .. profession.name)
        end
        if pricesAvailable and skill < target then
          assert(plan.cost.gross, "Fully priced route has no total for " .. profession.name)
          equal(plan.cost.net, plan.cost.gross - plan.revenue, "Net cost accounts for proceeds")
        end
        local terms = addon.AuctionatorSearchTerms(plan)
        equal(#terms, #plan.auction, "One search per remaining auction item")
        for i, material in ipairs(plan.auction) do
          assert(terms[i].isExact and terms[i].searchString == material.name)
          equal(terms[i].quantity, material.quantity, "Exact search quantity for " .. material.name)
        end
        planCount = planCount + 1
      end
    end
  end
end
print(string.format("PASS %d plans and shopping searches across all %d professions", planCount, #addon.routes))

local function quantity(items, name)
  for _, item in ipairs(items) do
    if item.name == name then return item.quantity end
  end
  return 0
end

for _, profession in ipairs(addon.routes) do
  for _, source in ipairs({ profession.full, profession.rush }) do
    for _, item in ipairs(source.vendor) do
      assert(item.id, "Vendor item needs an ID for bag accounting: " .. item.name)
    end
  end
end

local emptyBags = addon.GetPlan(alchemy, 75, false, 1)
local neededVials = quantity(emptyBags.vendor, "Empty Vial")
assert(neededVials > 0, "Alchemy needs vendor vials")
wow.bags[3371] = 5
local someVials = addon.GetPlan(alchemy, 75, false, 1)
equal(quantity(someVials.vendor, "Empty Vial"), neededVials - 5, "Subtract owned vendor supplies")
wow.bags[3371] = neededVials
local enoughVials = addon.GetPlan(alchemy, 75, false, 1)
equal(quantity(enoughVials.vendor, "Empty Vial"), 0, "Do not buy vendor supplies already owned")
wow.bags[3371] = nil
print("PASS partial and complete vendor supplies in bags")

wow.defaultPrice = nil
local guide150 = addon.GetPlan(tailoring, 150, true, 1)
local oldSettings = addon.GetPlan(tailoring, 150, true, 1, nil, true)
equal(wow.shoppingSignature(oldSettings), wow.shoppingSignature(guide150), "Old Less wool preference migrates to guide")
equal(quantity(guide150.auction, "Wool Cloth"), 93, "Guide budgets the wool bolts")
local beforePrices = addon.GetPlan(tailoring, 300, true, 215)
wow.defaultPrice = 100
wow.prices[14048] = 1
local afterPrices = addon.GetPlan(tailoring, 300, true, 215)
equal(beforePrices.steps[1].recipe, "Red Mageweave Bag", "Unknown quotes use the published first option")
equal(afterPrices.steps[1].recipe, "Runecloth Belt", "Unpinned selection follows the cheaper within-guide option")
local manualBag = { ["tailor-215"] = "red-mageweave-bag" }
equal(addon.GetPlan(tailoring, 225, true, 215, nil, nil, 300, manualBag).steps[1].recipe, "Red Mageweave Bag",
  "Manual preference overrides a cheaper path")
assert(addon.AutomaticPathsChanged(beforePrices, true), "New quotes can reselect an unpinned option")
local exact = addon.GetPlan(tailoring, 225, true, 215, beforePrices, nil, 300, nil, nil, { freezePaths = true })
equal(exact.steps[1].recipe, "Red Mageweave Bag", "Shopping preserves the displayed choice after repricing")
wow.prices[14048] = nil
print("PASS automatic, pinned and displayed Tailoring paths across repricing")

local engineering = 4
wow.prices[2838], wow.prices[4377] = 10, 10000
local sheep = addon.GetPlan(engineering, 175, true, 160)
equal(sheep.steps[1].recipe, "Explosive Sheep", "Engineering resumes with the leveling recipe")
equal(quantity(sheep.auction, "Heavy Blasting Powder"), 30, "Buy the powder used by 15 Explosive Sheep")
equal(quantity(sheep.auction, "Heavy Stone"), 0, "No raw stone for prep-only powder")
assert(wow.shoppingQuantity(sheep, "Heavy Blasting Powder"), "Search for finished powder")
local powderLeveling = addon.GetPlan(engineering, 175, true, 135)
equal(powderLeveling.steps[1].recipe, "Heavy Blasting Powder", "Still make powder for skill from 135 to 140")
equal(powderLeveling.steps[1].keep, 13, "Reserve the powder made while leveling")
equal(quantity(powderLeveling.auction, "Heavy Blasting Powder"), 17, "Use leveling output before buying powder")
equal(quantity(powderLeveling.auction, "Heavy Stone"), 13, "Buy stone for the skill-up crafts")
wow.prices[2838], wow.prices[4377] = nil, nil
print("PASS Engineering buys prep powder and reserves powder crafted for skill")

local cooking = 7
local cookingPicks = {}
for _, group in ipairs(addon.routes[cooking].full.pathGroups) do cookingPicks[group.id] = group.options[1].id end
local plan = addon.GetPlan(cooking, 300, false, 1, nil, nil, nil, cookingPicks)
local materials = {}
for _, items in ipairs({ plan.auction, plan.vendor }) do
  for _, item in ipairs(items) do materials[item.name] = item.quantity end
end
for name, quantity in pairs({
  ["Raw Brilliant Smallfish"] = 50, ["Raw Longjaw Mud Snapper"] = 52, ["Raw Bristle Whisker Catfish"] = 52,
  ["Tangy Clam Meat"] = 27, ["Raptor Flesh"] = 52, ["Raw Spotted Yellowtail"] = 68,
  ["Raw Nightfin Snapper"] = 17, ["Refreshing Spring Water"] = 17, ["Hot Spices"] = 79,
  ["Expert Cookbook"] = 1, ["Giant Egg"] = 12, ["Zesty Clam Meat"] = 10, ["Alterac Swiss"] = 20,
}) do
  equal(materials[name], quantity, "Full Cooking route quantity for " .. name)
end
wow.bags[12207], wow.bags[8932] = 5, 20
local capped = addon.GetPlan(cooking, 300, true, 225, plan, nil, 225)
equal(capped.auction[1].quantity, 7, "Count Giant Eggs already in bags")
equal(quantity(capped.vendor, "Alterac Swiss"), 0, "Count Alterac Swiss already in bags")
assert(not wow.shoppingQuantity(addon.GetPlan(cooking, 225, true, 1), "Giant Egg"),
  "A target of 225 should omit Artisan turn-in items")
print("PASS Cooking material estimates and bag-aware Artisan shopping")

local firstAid = 8
local bandages = { ["aid-1"] = "bandages", ["aid-90"] = "bandages", ["aid-260"] = "bandages" }
local firstAidPlan = addon.GetPlan(firstAid, 300, true, 1, nil, nil, nil, bandages)
equal(firstAidPlan.name, "First Aid", "First Aid is a selectable guide")
equal(quantity(firstAidPlan.auction, "Linen Cloth"), 153, "First Aid linen rollup")
equal(quantity(firstAidPlan.auction, "Wool Cloth"), 147, "First Aid wool rollup")
equal(quantity(firstAidPlan.auction, "Silk Cloth"), 126, "First Aid silk rollup")
equal(quantity(firstAidPlan.auction, "Mageweave Cloth"), 92, "First Aid mageweave rollup")
equal(quantity(firstAidPlan.auction, "Runecloth"), 64, "First Aid runecloth rollup")
equal(firstAidPlan.vendorSpend, 17200, "First Aid budgets the Expert book and both manuals")
equal(quantity(addon.GetPlan(firstAid, 185, true, 150, nil, nil, 225).vendor, "Expert First Aid - Under Wraps"), 0,
  "A character who knows Expert First Aid needs no Expert book")
local shortFirstAid = addon.GetPlan(firstAid, 210, true, 150, nil, nil, 225)
equal(quantity(shortFirstAid.vendor, "Manual: Heavy Silk Bandage"), 1, "Buy the manual used within the target")
equal(quantity(shortFirstAid.vendor, "Manual: Mageweave Bandage"), 0, "Omit manuals beyond the target")
wow.bags[16112] = 1
local ownedManual = addon.GetPlan(firstAid, 210, true, 150, nil, nil, 225)
equal(#ownedManual.vendor, 0, "A manual in the bags requires no purchase")
wow.bags[16112] = nil
print("PASS First Aid cloth quantities and manual purchases")

local potions = { potions = true }
local potionPlan = addon.GetPlan(firstAid, 300, true, 1, nil, nil, nil, potions)
equal(potionPlan.steps[1].recipe, "Minor Healing Potion", "Potion route starts with Minor Healing Potion")
equal(quantity(potionPlan.auction, "Peacebloom"), 82, "Potion route Peacebloom")
equal(quantity(potionPlan.auction, "Linen Cloth"), 22, "Potion route retains the 75–80 bandages")
equal(quantity(potionPlan.auction, "Wool Cloth"), 11, "Potion route retains the 80–90 bandages")
equal(quantity(potionPlan.auction, "Spider Ichor"), 49, "Potion route Simple Poultice ingredients")
equal(quantity(potionPlan.auction, "Bruiseweed"), 29, "Potion route Healing Potion ingredients")
equal(quantity(potionPlan.auction, "Runecloth"), 18, "Potion route stops Runecloth Bandage at 275")
equal(quantity(potionPlan.auction, "Golden Sansam"), 27, "Potion route finishes with Major Healing Potion")
equal(quantity(potionPlan.vendor, "Mild Spices"), 131, "Potion route combines Mild Spices for potions and poultices")
equal(quantity(potionPlan.vendor, "Soothing Spices"), 81, "Major Healing Potion needs three Soothing Spices")
equal(quantity(potionPlan.vendor, "Manual: Major Healing Potion"), 1, "Potion route includes the Major Healing Potion manual")
local beforeMajor = addon.GetPlan(firstAid, 275, true, 260, nil, nil, 300, potions)
equal(quantity(beforeMajor.vendor, "Manual: Major Healing Potion"), 0, "Exclude the manual before its recipe is needed")
for skill = 1, 299 do
  local plan = addon.GetPlan(firstAid, skill + 1, true, skill, nil, nil, 300, potions)
  equal(#plan.steps, 1, "Potion route has a skill-up craft at skill " .. skill)
  equal(plan.steps[1].from, skill, "Potion route starts at the requested skill")
  equal(plan.steps[1].to, skill + 1, "Potion route reaches the requested target")
end
print("PASS First Aid potion materials, manual, and 299 partial routes")

local mixedAid = addon.GetPlan(firstAid, 75, true, 1, nil, nil, 75,
  { potions = true, ["aid-40"] = "Heavy Linen Bandage" })
equal(mixedAid.steps[1].recipe, "Minor Healing Potion", "Potion preset on first range")
equal(#mixedAid.steps, 1, "A partial old override cannot create an unauthored composite")
local mixedChapters = addon.GetPlan(firstAid, 150, true, 1, nil, nil, 225, { potions = true, ["aid-90"] = "bandages" })
assert(quantity(mixedChapters.auction, "Peacebloom") > 0 and quantity(mixedChapters.auction, "Wool Cloth") > 0)
equal(mixedChapters.source.selectedPaths["aid-90"], "bandages", "Individual authored choice overrides potion preset")
print("PASS First Aid preset and individually chosen chapters")

-- Branches must change the actual materials, including quest turn-ins and exports.
wow.defaultPrice = nil
local smith = 2
local defaultSmith = addon.GetPlan(smith, 245, true, 235, nil, false, 300)
local spurs = addon.GetPlan(smith, 245, true, 235, nil, false, 300,
  { ["smith-230"] = "Mithril Spurs", ["smith-240"] = "Mithril Spurs" })
equal(quantity(defaultSmith.auction, "Thick Leather"), 14, "Seven Big Black Maces use two Thick Leather each")
equal(quantity(spurs.auction, "Thick Leather"), 0, "Spurs replace boots materials")
equal(quantity(spurs.auction, "Thorium Bar"), 0, "Spurs remove belt materials and quest turn-in")
equal(quantity(spurs.auction, "Mithril Bar"), 84, "Both Spurs ranges budget 21 remaining crafts")
equal(quantity(spurs.auction, "Solid Grinding Stone"), 63, "Buy the grinding stones used by Spurs")
equal(quantity(spurs.auction, "Solid Stone"), 0, "Skip raw stone for prep")
assert(wow.shoppingQuantity(spurs, "Solid Grinding Stone"), "Shopping includes finished grinding stones")
local partial = addon.GetPlan(smith, 245, true, 240, nil, false, 300, { ["smith-240"] = "Mithril Spurs" })
equal(quantity(partial.auction, "Mithril Bar"), 52, "Choice works when starting at the second range")
wow.bags[3860] = 4
partial = addon.GetPlan(smith, 245, true, 240, nil, false, 300, { ["smith-240"] = "Mithril Spurs" })
equal(quantity(partial.auction, "Mithril Bar"), 48, "Choice accounts for owned materials")
wow.bags[3860] = nil
local belt = addon.GetPlan(tailoring, 240, true, 215, nil, false, 300, { ["tailor-215"] = "Runecloth Belt" })
local bag = addon.GetPlan(tailoring, 240, true, 215, nil, false, 300, { ["tailor-215"] = "Mageweave Bag" })
assert(quantity(belt.auction, "Bolt of Runecloth") > quantity(bag.auction, "Bolt of Runecloth"), "Belt choice changes shopping")
local visible = addon.GetGuideSteps(tailoring, belt)
local choicesSeen = 0
for _, step in ipairs(visible) do if step.choice and step.choice.id == "tailor-215" then choicesSeen = choicesSeen + 1 end end
equal(choicesSeen, 1, "Belt choice stays distinct from the next Belt range")
local shoulders = addon.GetPlan(tailoring, 300, true, 280, nil, false, 300, { ["tailor-finish"] = "Runecloth Shoulders" })
local turban = addon.GetPlan(tailoring, 300, true, 280, nil, false, 300, { ["tailor-finish"] = "Wizardweave Turban" })
assert(quantity(shoulders.auction, "Ironweb Spider Silk") > 0, "Shoulders materials")
assert(quantity(turban.auction, "Dream Dust") > 0, "Turban materials")
equal(quantity(turban.auction, "Ironweb Spider Silk"), 0, "Turban excludes Shoulders materials")
local cuffFallback = addon.GetPlan(tailoring, 300, false, 250, nil, false, 300, {
  ["tailor-250"] = "Runecloth Gloves", ["tailor-260"] = "Runecloth Shoulders", ["tailor-finish"] = "Runecloth Shoulders",
})
equal(quantity(cuffFallback.auction, "Pattern: Runecloth Shoulders"), 1, "Repeated recipes need only one pattern")
local redgill = addon.GetPlan(cooking, 300, false, 225, nil, false, 300, { ["cook-225"] = "Filet of Redgill" })
equal(quantity(redgill.auction, "Raw Redgill"), 68, "Redgill option uses its own fish")
equal(quantity(redgill.auction, "Raw Spotted Yellowtail"), 0, "Redgill replaces Yellowtail")
equal(quantity(redgill.auction, "Raw Nightfin Snapper"), 17, "Nightfin still finishes the route")
local oil = addon.GetPlan(alchemy, 300, false, 250)
equal(quantity(oil.auction, "Stonescale Eel"), 43, "Buy the fish used for Stonescale Oil")
equal(oil.steps[1].keep, 60, "Reserve brewed oil for the defense elixirs")
print("PASS selectable recipes, partial ranges, owned materials, and exports")

do
  wow.defaultPrice = 100
  local function selector(plan, id)
    for _, row in ipairs(addon.GetGuideSteps(2, plan)) do
      if row.pathSelector and row.choice.id == id then return row end
    end
  end
  local mixed = { ["smith-275"] = "Thorium Leggings", ["smith-290"] = "Imperial Plate Leggings" }
  local plan = addon.GetPlan(2, 300, true, 270, nil, false, 300, mixed)
  local menu = selector(plan, "smith-270").choice
  equal(#menu.options, 2, "Mixed legacy fragments resolve to the competitive authored pair")
  for _, id in ipairs(menu.options) do assert(id ~= "previous-selection", "No synthetic mixed path competes with guide options") end
  equal(menu.details[menu.selected].materialCost, plan.cost.gross, "Effective path cost matches its shopping")
  mixed["smith-270"] = "thorium"
  plan = addon.GetPlan(2, 300, true, 270, nil, false, 300, mixed)
  menu = selector(plan, "smith-270").choice
  equal(#menu.options, 2, "A named choice remains among the two competitive finishes")
  equal(menu.selected, "thorium", "Named path supersedes prior fragments")
  local price = menu.details.thorium.materialCost
  wow.bags[12359] = 8
  addon.RefreshShopping(plan)
  equal(menu.details.thorium.materialCost, price, "Gross includes the owned Thorium")
  equal(menu.details.thorium.toBuy, price - 800, "Path spend credits bags")
  wow.bags[12359] = nil
  local handoff = addon.GetPlan(2, 246, true, 242)
  local late = assert(selector(handoff, "smith-210"), "Spurs remain a choice at 242")
  equal(late.to, 245, "A longer alternate continues beyond the default handoff")
  local spurs = addon.GetPlan(2, 246, true, 242, nil, false, 300, { ["smith-210"] = "mithril-spurs" })
  equal(spurs.steps[1].recipe, "Mithril Spurs", "Remaining Spurs crafting")
  equal(spurs.steps[1].from, 242, "Resume at actual skill")
  equal(spurs.steps[1].to, 245, "Use late handoff")
  equal(spurs.steps[2].from, 245, "Trim next path to actual handoff")
end
print("PASS legacy routes resolve to authored paths, remaining path cost and variable handoffs")

do
  local function menu(index, first, last, pins, id)
    local route = addon.GetPlan(index, last, true, first, nil, nil, 300, pins)
    for _, row in ipairs(addon.GetGuideSteps(index, route)) do
      if row.choice and row.choice.id == id then return row.choice, route end
    end
    return nil, route
  end
  equal(menu(4, 260, 270, {}, "eng-260"), nil, "Both Engineering paths start with the same widgets")
  equal(menu(4, 282, 284, {}, "eng-260"), nil, "Widget-only partial target has no decision")
  local pins = { ["eng-260"] = "widgets", ["eng-280-grenades"] = "more-grenades" }
  equal(menu(4, 282, 290, pins, "eng-280-grenades"), nil, "Grenade continuation requires the earlier grenade path")
  pins["eng-260"] = "grenades"
  local continuation = menu(4, 282, 290, pins, "eng-280-grenades")
  equal(continuation.selected, "more-grenades", "Returning to the parent restores the saved child")
  equal(continuation.details["more-grenades"].iconRecipe, "Thorium Grenade", "Continuation has its authored subject icon")
  equal(menu(2, 255, 270, {}, "smith-240"), nil, "Past the world-drop recipes both paths make the same bracers")
  equal(menu(8, 260, 275, {}, "aid-260"), nil, "First Aid potion and bandage paths share the opening")
  local leather = menu(5, 235, 240, {}, "leather-235")
  equal(#leather.options, 2, "Short target offers only its two actual leather recipes")
  leather = menu(5, 235, 240, { ["leather-235"] = "boots" }, "leather-235")
  equal(leather.selected, "boots", "Equivalent path retains the explicit ID")
  assert(leather.details.boots and #leather.options == 2, "Equivalent pinned choice represents its matching siblings")
  assert(menu(5, 175, 185, {}, "leather-130"), "Different reachable child recipes keep the parent decision visible")
  local old = { ["eng-90"] = "coarse-dynamite" }
  equal(menu(4, 90, 95, nil, "eng-90"), nil, "Guide contingency is not a normal choice")
  equal(menu(4, 90, 95, old, "eng-90").selected, "coarse-dynamite", "Player can reset a saved contingency")
  old["eng-90"] = "coarse-blasting-powder"
  equal(menu(4, 90, 95, old, "eng-90"), nil, "Resetting the contingency removes its old selector")

  local officer = addon.GetAcquisition("Blacksmithing", "Officer's Gloves")
  local officerPicks = { ["smith-240"] = "imperial", ["smith-officer"] = "officer-s-gloves" }
  local hidden, route = menu(2, 250, 255, officerPicks, "smith-officer")
  equal(hidden, nil, "Officer's Gloves require the plan")
  wow.bags[officer.patternID] = 1
  assert(addon.PathAvailabilityChanged(route), "Acquiring the plan enables its nested choice")
  equal(menu(2, 250, 255, officerPicks, "smith-officer").selected, "officer-s-gloves", "Honor eligible saved Officer's Gloves")
  wow.bags[officer.patternID] = nil
  equal(menu(2, 180, 185, {}, "smith-180"), nil, "Extra Solid Grinding Stones require the Spurs plan")
  local spurs = addon.GetAcquisition("Blacksmithing", "Mithril Spurs")
  wow.bags[spurs.patternID] = 1
  assert(menu(2, 180, 185, {}, "smith-180"), "Spurs unlock the alternative stone craft")
  wow.bags[spurs.patternID] = nil
end
print("PASS real target/suffix equivalence, gated guide decisions, stable names and reversible legacy fallbacks")

do
  local function craft(name, count, mat)
    return { recipe = name, from = 1, to = 2, crafts = count, spellID = 77, mat = mat, yield = 1 }
  end
  local regular = craft("Ring", 1, { Metal = 1 })
  local options = {}
  for _, pair in ipairs({ { "regular", regular }, { "equivalent", regular },
    { "extra-craft", craft("Ring", 2, { Metal = 1 }) }, { "extra-metal", craft("Ring", 1, { Metal = 2 }) } }) do
    options[#options + 1] = { id = pair[1], name = pair[1], from = 1, to = 2, steps = { pair[2] } }
  end
  local index = #addon.routes + 1
  addon.routes[index] = { name = "Script fixture", full = { steps = { regular }, vendor = {}, intermediates = {},
    auction = { { id = 99, name = "Metal", quantity = 0 } },
    pathGroups = { { id = "rings", from = 1, to = 2, options = options } } } }
  local route = addon.GetPlan(index, 2, true, 1, nil, nil, 75, { rings = "equivalent" })
  local picks = addon.GetGuideSteps(index, route)[1].choice
  equal(#picks.options, 2, "Only the two cheapest genuinely different scripts appear")
  equal(picks.selected, "equivalent", "An authored equivalent represents the pinned script")
  assert(picks.details.equivalent and picks.details["extra-craft"])
  local metalRoute = addon.GetPlan(index, 2, true, 1, nil, nil, 75, { rings = "extra-metal" })
  local metal = addon.GetGuideSteps(index, metalRoute)[1].choice
  equal(metal.selected, "regular", "Third-place metal script cannot displace an equally priced earlier script")
  addon.routes[index] = nil
end
print("PASS same spells with different remaining craft counts or materials stay selectable")

do
  local leather, wax = { id = 910, name = "Light Leather", quantity = 0 }, { id = 911, name = "Wax", quantity = 0 }
  local straps = { id = 912, name = "Leather Strap", quantity = 0 }
  local first = { from = 1, to = 2, recipe = "Light Leather", mat = {}, crafts = 1, yield = 5 }
  local use = { from = 2, to = 3, recipe = "Finish", mat = { ["Leather Strap"] = 5 }, crafts = 1, yield = 1 }
  local index = #addon.routes + 1
  addon.routes[index] = { name = "Prep cost fixture", full = { steps = { first, use }, auction = { leather, wax },
    intermediates = { straps }, vendor = {}, prep = { ["Leather Strap"] = { mat = { ["Light Leather"] = 2, Wax = 1 }, yield = 1 } } } }
  wow.prices[910], wow.prices[911] = 10, 2
  local route = addon.GetPlan(index, 3, false, 1)
  local prep = route.steps[2]
  assert(prep.prep and prep.recipe == "Leather Strap" and prep.crafts == 5)
  equal(addon.RemainingPrepCost(prep, 0), 60, "Five crafted leather units are already charged on the first row")
  equal(addon.RemainingPrepCost(prep, 2), 56, "First two casts use four of the five crafted leather units")
  equal(addon.RemainingPrepCost(prep, 3), 44, "After three casts the remaining two require four purchased leather")
  equal(addon.RemainingPrepCost(prep, 5), 0, "Completed prep costs zero")
  wow.prices[911], wow.defaultPrice = nil, nil
  addon.RefreshShopping(route)
  equal(addon.RemainingPrepCost(prep, 4), nil, "Missing price for Wax leaves remaining cost unknown")
  equal(addon.RemainingPrepCost(prep, 5), 0, "No price is needed once prep is complete")
  wow.prices[910], addon.routes[index] = nil, nil
end
print("PASS remaining prep cost accounts for early intermediate credits and partial completion")

-- A single range isolates the odds, craft count, materials and bag allocation
-- without depending on a particular market snapshot or on guide revisions.
do
  local options = { source = "guide", overtimeRank = 0, actualSkill = 115 }
  local profession = "Quote fixture"
  local function recipe(name, mat, units, spell)
    return { from = 110, to = 120, recipe = name, crafts = 40, mat = { [mat] = units }, yield = 1,
      sellPrice = 0, spellID = spell, yellow = 100, green = 110, gray = 120 }
  end
  local a = recipe("First option", "Cloth", 1, 1)
  local b = recipe("Second option", "Thread", 2, 2)
  local c = recipe("Third option", "Dust", 3, 3)
  local paths = {}
  for _, step in ipairs({ a, b, c }) do
    paths[#paths + 1] = { id = step.recipe, name = step.recipe, steps = { step }, from = step.from, to = step.to }
  end
  local index = #addon.routes + 1
  addon.routes[index] = { name = profession, full = {
    steps = { a }, pathGroups = { { id = "pick", name = "Pick a path", from = 110, to = 120, options = paths } }, vendor = {}, intermediates = {}, auction = {
      { name = "Cloth", id = 801, quantity = 0 }, { name = "Thread", id = 802, quantity = 0 },
      { name = "Dust", id = 803, quantity = 0 },
    },
  } }
  addon.acquisition = addon.acquisition or {}
  addon.acquisition[profession] = {
    ["First option"] = { spellID = 1 }, ["Second option"] = { spellID = 2 }, ["Third option"] = { spellID = 3 },
  }
  wow.defaultPrice = nil
  wow.prices[801], wow.prices[802], wow.prices[803] = 10, 100, 2
  local function choose(name, start, target)
    return addon.GetPlan(index, target, true, start, nil, false, 300, { pick = name }, nil, options)
  end
  local plan = choose("Third option", 115, 117)
  local guide = addon.GetGuideSteps(index, plan)
  local choice, step = guide[1].choice, guide[2]
  assert(guide[1].pathSelector and not step.choice, "One selector precedes the ordinary craft row")
  -- 1 / .25 + 1 / .20 = 9 crafts. The third path needs 27 Dust.
  equal(step.crafts, 9, "Sum attempts over successive skill points")
  equal(step.details.chance, 0.25, "Actual skill 115 has a 25% green chance")
  equal(step.acquisition.spellID, 3, "Selected recipe controls the learning step")
  equal(choice.details["First option"].spellID, 1, "Exact alternate recipe ID")
  equal(choice.details["First option"].materialCost, 90, "Price alternate reagents and count")
  equal(step.details.materialCost, 54, "Price selected reagents and count")
  equal(plan.cost.gross, step.details.materialCost, "Row and plan use identical price and quantity")
  equal(quantity(plan.auction, "Dust"), 27, "Third option changes purchases")
  equal(quantity(plan.auction, "Cloth"), 0, "No materials leak from the first option")
  assert(wow.shoppingQuantity(plan, "Dust"), "Search for the third selection")
  wow.bags[803] = 4
  addon.RefreshShopping(plan)
  equal(step.details.toBuy, 46, "Only missing units require spending")
  equal(step.details.materialCost, 54, "Owned units retain their material value")
  equal(quantity(plan.auction, "Dust"), 23, "Shopping and remaining row spend agree")
  options.actualSkill = 116
  plan = choose("Third option", 116, 117)
  equal(plan.steps[1].details.chance, 0.20, "Skill 116 has a 20% green chance")
  equal(plan.steps[1].crafts, 5, "Expected attempts adjust from current skill")
  options.overtimeRank = 5
  wow.prices[801] = 250
  plan = choose("Second option", 116, 117)
  equal(plan.steps[1].details.chance, 0.40, "Working Overtime adds four points per rank")
  equal(plan.steps[1].crafts, 3, "Round up fractional expected attempts")
  equal(plan.cost.gross, 600, "Five perk ranks update selected materials and costs")
  equal(addon.GetGuideSteps(index, plan)[1].choice.details["Third option"].materialCost, 18, "Perk updates alternative costs")
  equal(addon.SkillUpChance(120, 100, 120, 5), 0, "Gray remains gray at rank five")
  equal(addon.SkillUpChance(101, 100, 120, 5), 1, "Odds cannot exceed 100%")
  wow.prices[802] = nil
  addon.RefreshShopping(plan)
  equal(plan.steps[1].details.materialCost, nil, "Missing quote is unknown")
  equal(plan.steps[1].details.missing[1], "Thread", "Unknown price identifies the ingredient")
  addon.routes[index], addon.acquisition[profession], wow.bags[803] = nil, nil, nil
  wow.prices[801], wow.prices[803] = nil, nil
end
print("PASS three-way choice odds, acquisition, budgets, shopping, fallback and repricing")

-- Both paths meet again at 8. The short opener must therefore include the
-- next three handoff crafts, consuming the gears it actually made first.
do
  local items = {
    { id = 901, name = "Ore", quantity = 0 }, { id = 902, name = "Crystal", quantity = 0 },
    { id = 903, name = "Flux", quantity = 0 }, { id = 904, name = "Gear", quantity = 0 },
    { id = 905, name = "Recipe sheet", quantity = 0 },
  }
  local function step(name, from, to, mat, spell)
    return { recipe = name, from = from, to = to, mat = mat, spellID = spell, yield = 1,
      yellow = 15, green = 20, gray = 30, crafts = to - from }
  end
  local short = step("Gear", 1, 5, { Ore = 1 }, 501)
  local long = step("Crystal Pin", 1, 8, { Crystal = 1 }, 502)
  long.pattern = "Recipe sheet"
  local handoff = step("Gear assembly", 5, 11, { Flux = 1, Gear = 1 }, 503)
  local option = function(id, recipe)
    return { id = id, name = recipe.recipe, from = recipe.from, to = recipe.to, steps = { recipe } }
  end
  local index = #addon.routes + 1
  addon.routes[index] = { name = "Handoff fixture", full = { steps = { short, handoff }, auction = items,
    vendor = {}, intermediates = {}, pathGroups = {
      { id = "opener", from = 1, to = 8, options = { option("short", short), option("long", long) } },
      { id = "finish", from = 5, to = 11, options = { option("gear", handoff) } },
    } } }
  local function build(pins)
    local route = addon.GetPlan(index, 8, true, 1, nil, nil, 75, pins)
    local rows = addon.GetGuideSteps(index, route)
    return route, rows[1].choice
  end
  local previousTrade = C_TradeSkillUI
  wow.defaultPrice = nil
  wow.prices[901], wow.prices[902], wow.prices[903], wow.prices[904], wow.prices[905] = 5, 15, 100, 500, 50
  local route, menu = build()
  equal(menu.selected, "long", "Comparison includes the short opener's subsequent handoff")
  equal(menu.details.short.comparisonTo, 8, "Short option priced through shared handoff")
  equal(menu.details.short.toBuy, 320, "Four ore and three flux, with crafted gears already reserved")
  equal(menu.details.long.toBuy, 155, "Seven crystals plus one recipe sheet")
  equal(menu.details.short.name, "Gear", "Stable guide name for short option")
  equal(menu.details.long.name, "Crystal Pin", "Stable guide name for long option")

  wow.bags[903] = 3
  assert(addon.AutomaticPathsChanged(route), "Acquiring the other path's flux triggers reevaluation")
  route, menu = build()
  equal(menu.selected, "short", "Bag-covered handoff changes the recommended path")
  equal(menu.details.short.toBuy, 20, "Only four ore remain to purchase")
  wow.prices[903] = nil
  route, menu = build()
  equal(menu.selected, "short", "Unknown price of fully owned flux does not hide known remaining spend")
  equal(menu.details.short.materialCost, nil, "Owned flux still has unknown gross value")
  equal(route.cost.toBuy, 20, "Shopping total uses the same known remaining spend")

  wow.bags[903], wow.prices[903], wow.prices[905] = nil, 100, 1000
  route, menu = build()
  equal(menu.selected, "short", "An unlearned expensive recipe reverses the winner")
  C_TradeSkillUI = { GetRecipeInfo = function(id) return { learned = id == 502 } end }
  route, menu = build()
  equal(menu.selected, "long", "Learning the recipe removes its one-time cost")
  equal(menu.details.long.toBuy, 105, "Learned path includes only the seven crystals")
  equal(select(2, build({ opener = "short" })).selected, "short", "Explicit pin wins over cheaper learned path")
  wow.prices[902], wow.prices[903] = nil, nil
  route, menu = build()
  equal(menu.selected, "short", "All unknown options use guide order")
  wow.prices[901], wow.prices[902], wow.prices[903] = 3, 3, 3
  route, menu = build()
  equal(menu.details.short.toBuy, menu.details.long.toBuy, "Both fixture paths cost 21")
  equal(menu.selected, "short", "Equal costs retain stable guide order")
  C_TradeSkillUI = previousTrade
  addon.routes[index] = nil
  for _, item in ipairs(items) do wow.prices[item.id] = nil end
  print("PASS common-horizon automatic path pricing, intermediate stock, known recipe costs, bags, unknowns and ties")
end

do
  local material = { name = "Test reagent", id = 804, price = 100, quantity = 0 }
  local pattern = { name = "Test tool pattern", id = 805, price = 50, quantity = 0 }
  local stone = { from = 1, to = 2, recipe = "Test tool", mat = { ["Test reagent"] = 4 },
    crafts = 1, yellow = 10, gray = 20, spellID = 1102, id = 806, pattern = pattern.name, yield = 1, sellPrice = 30 }
  local one = { from = 2, to = 3, recipe = "Test transmute", spellID = 1103, mat = { ["Test reagent"] = 1 },
    crafts = 1, yellow = 10, gray = 20, tool = stone.recipe, yield = 1, sellPrice = 0 }
  local two = {}
  for k, value in pairs(one) do two[k] = value end
  two.from, two.to, two.recipe = 3, 4, "Another transmute"
  local index = #addon.routes + 1
  addon.routes[index] = { name = "Tool fixture", full = { steps = { stone, one, two }, auction = {},
    vendor = { pattern, material }, intermediates = {}, tools = { [stone.recipe] = stone } } }
  local plan = addon.GetPlan(index, 4, true, 2)
  equal(#plan.steps, 3, "Build a missing reusable tool once")
  assert(plan.steps[1].prep and plan.steps[1].keep == 1, "Tool prep is retained")
  equal(plan.cost.gross, 650, "Four tool materials, two transmute materials and one pattern")
  plan = addon.GetPlan(index, 4, true, 1)
  equal(#plan.steps, 3, "Earlier skill-up already makes the reusable tool")
  equal(plan.steps[1].keep, 1, "Keep the skill-up tool")
  equal(plan.revenue, 0, "Do not sell the retained tool")
  wow.bags[806] = 1
  plan = addon.GetPlan(index, 4, true, 2)
  equal(#plan.steps, 2, "Already-owned tool needs no prep")
  equal(plan.cost.gross, 200, "Only transmute materials remain")
  wow.bags[806], addon.routes[index] = nil, nil
end
print("PASS reusable tool acquisition, bag credit, and retention")
