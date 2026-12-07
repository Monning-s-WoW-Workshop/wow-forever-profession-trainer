local wow = FPT_TEST
local equal = wow.equal
local alchemy = { name = "Alchemy", rank = 76, maximum = 150, skillLine = 171 }
local tailoring = { name = "Tailoring", rank = 97, maximum = 150, skillLine = 197 }
wow.professions = { alchemy, tailoring }
ForeverProfessionPlannerSettings = { pickCheapest = false, target = 260, skipWool = true, routeSource = "live", useBrokerRoute = true, overtimeRank = 5 }
local addon = wow.loadAddon()
local settings = ForeverProfessionPlannerSettings
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
local getPlan, lastPlan = addon.GetPlan
function addon.GetPlan(...)
  lastPlan = getPlan(...)
  return lastPlan
end

-- A loaded stock window supplies the scale. Its size must not shrink FPT's new default.
ProfessionsFrame = CreateFrame("Frame")
ProfessionsFrame.ProfessionsOverviewTab = true
ProfessionsFrame:SetSize(750, 620)
slash("")
local frame = assert(ForeverProfessionPlannerFrame)
equal(frame:GetWidth(), 1024, "Default width with stock profession frame available")
equal(frame:GetHeight(), 790, "Default height with stock profession frame available")
ProfessionsFrame = nil
local slider = assert(wow.slider)

local function clickTab(index, button, inside)
  local tab = frame.tabs[index]
  tab.mouseUp(tab, button or "LeftButton", inside ~= false)
end
local function click(widget)
  assert(widget:GetScript("OnClick"), "Missing click handler")
  widget:RunScript("OnClick")
end
local function event(name, ...)
  wow.event(frame, name, ...)
  wow.flushTimers()
end
local function expectTarget(target)
  equal(settings.target, target, "Stored target")
  equal(slider.value, target, "Displayed slider target")
  equal(lastPlan.cap, target, "Route target")
end

clickTab(1)
expectTarget(150)
equal(slider.minimum, 76, "Exact skill is the slider minimum")
slider:SetValue(260)
expectTarget(260)
clickTab(1, "RightButton")
clickTab(1, "LeftButton", false)
expectTarget(260)
clickTab(1)
expectTarget(150)
clickTab(2)
expectTarget(75)

alchemy.maximum = 300
for _, test in ipairs({ { 74, 75 }, { 75, 150 }, { 149, 150 }, { 150, 225 },
  { 224, 225 }, { 225, 300 }, { 299, 300 }, { 300, 300 } }) do
  alchemy.rank = test[1]
  clickTab(1)
  expectTarget(test[2])
end

clickTab(6)
expectTarget(150)
assert(not frame.skipWool and not frame.sourceButtons and not settings.routeSource and not settings.useBrokerRoute and not settings.skipWool)
assert(not frame.overtimeUp and not frame.overtimeDown and not settings.overtimeRank, "Legacy manual rank is discarded")
assert(wow.shoppingQuantity(lastPlan, "Mageweave Cloth"), "Standard route starts Mageweave at 140")
slider:SetValue(165)
event("TRADE_SKILL_DETAILS_UPDATE")
slash("")
slash("")
expectTarget(165)
clickTab(6)
expectTarget(150)
print("PASS profession tab resets, milestone bounds, and Tailoring defaults")

tailoring.rank, tailoring.maximum = 55, 75
slash("tailoring")
slider:SetValue(150)
local function expectWoolStep(crafts)
  local wool
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.searchName == "Bolt of Woolen Cloth" and not row.learning and row.skill:GetText() ~= "Prep" then
      assert(not wool, "The wool leveling step should appear once")
      wool = row
    end
  end
  assert(wool and wool.marker:IsShown(), "The wool leveling step should be current")
  equal(wool.skill:GetText(), "55 - 80", "Wool step spans the training break")
  equal(wool.recipe:GetText(), "Bolt of Woolen Cloth x" .. crafts, "Wool craft count")
  assert(wool.keep:GetText():find("Keep ×" .. crafts, 1, true), "Wool keep count")
end

expectWoolStep(31)
tailoring.rank = 75
event("SKILL_LINES_CHANGED")
assert(frame.cappedBanner:IsShown(), "Training is still required at the rank cap")
click(wow.button("View plan"))
expectWoolStep(10)
tailoring.maximum = 150
event("SKILL_LINES_CHANGED")
expectWoolStep(10)
print("PASS one wool leveling row across training and after recalculation")

alchemy.rank, alchemy.maximum = 75, 75
clickTab(1)
expectTarget(150)
assert(frame.cappedBanner:IsShown() and not frame.planPage:IsShown(), "Capped tab should open Training")
click(wow.button("View plan"))
assert(frame.planPage:IsShown() and frame.trainingButton:IsShown(), "View plan should permit shopping ahead")
slider:SetValue(200)
click(frame.trainingButton)
expectTarget(200)
clickTab(1)
expectTarget(150)
assert(frame.cappedBanner:IsShown(), "Clicking the same capped tab should return to Training")
print("PASS capped Training and View plan navigation")

tailoring.rank, tailoring.maximum = 215, 300
slash("tailoring")
expectTarget(225)
local function nextLevelingRecipe()
  for _, step in ipairs(lastPlan.steps) do
    if not step.prep then return step.recipe end
  end
end
equal(lastPlan.steps[1].recipe, "Red Mageweave Bag", "Start with the skill-up recipe")
assert(wow.shoppingQuantity(lastPlan, "Bolt of Mageweave"), "Search for finished bolts for prep-only materials")
assert(not wow.shoppingQuantity(lastPlan, "Mageweave Cloth"), "Skip raw cloth for prep")
for _, row in ipairs(frame.steps) do
  assert(not row:IsShown() or row.skill:GetText() ~= "Prep", "Prep stays out of the Recipe list")
end
equal(nextLevelingRecipe(), "Red Mageweave Bag", "Provisional route while prices are missing")
assert(frame.priceStatus:GetText():lower():find("prices missing", 1, true), "Missing prices should be visible")
wow.defaultPrice = 50
wow.prices[4338] = 10000 -- Mageweave Cloth
wow.prices[4339] = 10000 -- Bolt of Mageweave
slash("")
slash("")
expectTarget(225)
equal(nextLevelingRecipe(), "Runecloth Belt", "Reopening applies prices acquired while the planner was closed")
clickTab(6)
local pricedRow
for _, candidate in ipairs(frame.steps) do
  local panel = candidate.choicePanels[2]
  if candidate:IsShown() and panel and panel:IsShown() and panel.choiceId == "tailor-215" then pricedRow = candidate end
end
equal(nextLevelingRecipe(), "Runecloth Belt", "Unpinned route uses current purchase costs")
assert(pricedRow and not pricedRow.choicePanels[2].price:GetText():find("missing"), "Fetched quotes reach the alternatives")
equal(pricedRow.choicePanels[2].optionID, "runecloth-belt", "Belt sits under the Belts heading")
pricedRow.choicePanels[2]:RunScript("OnClick", "LeftButton")
equal(nextLevelingRecipe(), "Runecloth Belt", "Selected route uses the priced alternative")
equal(frame.priceStatus:GetText(), "", "Missing-price warning clears")
print("PASS profession selection applies late Auctionator quotes")

tailoring.rank, tailoring.maximum = 117, 150
wow.bags[4306], wow.bags[4305] = 92, 59
NUM_BAG_SLOTS = 0
wow.freeBagSlots = 24
C_Container = {
  GetContainerNumFreeSlots = function() return wow.freeBagSlots, 0 end,
  GetContainerNumSlots = function() return 0 end,
}
C_Item.GetItemInfo = function() return nil, nil, nil, nil, nil, nil, nil, 20 end
slash("tailoring")
local originalPlan = lastPlan
local function displayedNumbers()
  local values = {}
  for _, row in ipairs(frame.steps) do
    if row:IsShown() then values[#values + 1] = row.recipe:GetText() end
  end
  for _, group in ipairs(frame.shoppingGroups) do
    for _, row in ipairs(group.rows) do
      if row:IsShown() then values[#values + 1] = row.name:GetText() .. row.count:GetText() end
    end
  end
  return table.concat(values, "\n")
end
local tracked = assert(originalPlan.shoppingAuction[1], "Shopping has an auction item")
local itemID, needed = tracked.id, tracked.quantity
wow.bags[itemID] = 0
event("BAG_UPDATE_DELAYED")
local before = tracked.remaining
wow.bags[itemID] = 3
event("BAG_UPDATE_DELAYED")
equal(tracked.inBags, 3, "Bag event updates owned count")
equal(tracked.quantity, needed, "Bag event preserves total need")
equal(tracked.remaining, math.max(0, needed - 3), "Bag event updates remaining purchase")
assert(tracked.remaining <= before, "Buying materials does not increase purchases")
local currentRecipe
for _, step in ipairs(lastPlan.steps) do
  if not step.prep and step.from <= 117 and step.to > 117 then currentRecipe = step.recipe; break end
end
assert(currentRecipe, "Found the tracked recipe")
local function currentEstimate()
  for _, estimate in ipairs(frame.steps) do
    if estimate:IsShown() and estimate.cost:IsShown() and estimate.searchName == currentRecipe and not estimate.skill:GetText():find("Prep") then
      return estimate
    end
  end
  error("Missing active estimate")
end
local attemptsBefore, copperBefore = currentEstimate().recipe:GetText(), currentEstimate().copper
wow.cast = { name = currentRecipe, id = "no-skill", startTime = wow.now * 1000 }
event("UNIT_SPELLCAST_START", "player")
wow.now = wow.now + 5
wow.bags[itemID] = 1
event("UNIT_SPELLCAST_SUCCEEDED", "player", "no-skill")
event("UNIT_SPELLCAST_SUCCEEDED", "player", "no-skill")
equal(frame.craftingFeedbackAnimation.plays, 1, "Duplicate craft success is ignored")
local lossShown = false
for _, group in ipairs(frame.shoppingGroups) do
  for _, row in ipairs(group.rows) do
    if row.itemKey == itemID and row:IsShown() and row.loss:IsShown() and row.loss:GetText() == "−2" then
      lossShown = true
    end
  end
end
assert(lossShown, "A failed skill-up shows consumed materials")
equal(tracked.quantity, needed, "A failed skill-up keeps material need unchanged")
equal(currentEstimate().recipe:GetText(), attemptsBefore, "A cast without a skill gain preserves the remaining expected attempts")
equal(currentEstimate().copper, copperBefore, "A cast without a skill gain preserves their total material cost")
local priorCrafts
for _, step in ipairs(lastPlan.steps) do
  if not step.prep and step.from <= 117 and step.to > 117 then priorCrafts = step.crafts; break end
end
assert(priorCrafts, "Found current leveling recipe")
tailoring.rank = 118
event("SKILL_LINES_CHANGED")
equal(lastPlan.from, 118, "Skill change refreshes the plan")
local nextCrafts
for _, step in ipairs(lastPlan.steps) do
  if not step.prep and step.to > 118 then nextCrafts = step.crafts; break end
end
local expected = 0
for _, step in ipairs(lastPlan.source.steps) do
  if step.recipe == currentRecipe and step.from <= 118 and step.to > 118 then
    for at = 118, math.min(150, step.to) - 1 do
      expected = expected + 1 / addon.SkillUpChance(at, step.yellow, step.gray, 0)
    end
    break
  end
end
equal(nextCrafts, math.ceil(expected - 1e-9), "Skill gain reprices the remaining skill points")
assert(nextCrafts < priorCrafts)
equal(currentEstimate().recipe:GetText(), currentRecipe .. " x" .. nextCrafts, "Estimates immediately follows the actual skill gain")
assert(currentEstimate().copper < copperBefore and frame.shoppingPage:IsShown(), "Skill gain lowers the inline estimate while Shopping stays visible")
for rank = 119, 120 do
  wow.cast = { name = currentRecipe, id = "skill-" .. rank, startTime = wow.now * 1000 }
  event("UNIT_SPELLCAST_START", "player")
  wow.now = wow.now + 5
  tailoring.rank = rank
  event("SKILL_LINES_CHANGED")
  event("UNIT_SPELLCAST_SUCCEEDED", "player", "skill-" .. rank)
end
local completed
for _, row in ipairs(frame.steps) do
  if row:IsShown() and row.searchName == currentRecipe and row.check:IsShown() then completed = row end
end
local function checkCompletedRow()
  assert(completed and completed.check:IsShown() and not completed.made, "Finished recipe has only a completion check")
  equal(completed.recipe:GetWidth(), frame.stepScroll:GetWidth() - 115 - 16 - completed.check:GetWidth(),
    "Finished recipe reclaims the old count column")
end
checkCompletedRow()
slash("")
slash("")
checkCompletedRow()
slider:SetValue(125)
tailoring.rank = 126
event("SKILL_LINES_CHANGED")
equal(lastPlan.cap, 125, "Passing the target keeps the selected target")
for _, row in ipairs(frame.steps) do
  if row:IsShown() then
    assert(not row.cost:IsShown() and not row.chance:IsShown(), "Completed row has no remaining estimate")
  end
end
print("PASS automatic bag counts and skill-up craft estimates")

tailoring.rank = 117
local silkCloth, silkBolt = 4306, 4305
wow.bags[silkCloth], wow.bags[silkBolt] = 92, 0
wow.prices[silkBolt] = 10000
slash("tailoring")
equal(nextLevelingRecipe(), "Bolt of Silk Cloth", "Leveling recipe produces a later reagent")
local function displayedNeed(itemID)
  for _, group in ipairs(frame.shoppingGroups) do
    for _, row in ipairs(group.rows) do
      if row.itemKey == itemID and row:IsShown() then
        return tonumber(row.count:GetText():match("/(%d+)$"))
      end
    end
  end
end
local silkNeeded = assert(displayedNeed(silkCloth), "Shopping lists Silk Cloth")
local function boltsToBuy()
  for _, item in ipairs(lastPlan.auction) do
    if item.id == silkBolt then return item.quantity end
  end
  return 0
end
local boltPurchases = boltsToBuy()
wow.bags[silkCloth], wow.bags[silkBolt] = 88, 1
event("BAG_UPDATE_DELAYED")
equal(displayedNeed(silkCloth), silkNeeded, "A bag update alone preserves Need")
tailoring.rank = 118
event("SKILL_LINES_CHANGED")
local updatedSilkNeed = displayedNeed(silkCloth)
assert(updatedSilkNeed < silkNeeded and updatedSilkNeed % 4 == 0, "New silk estimate reflects the remaining full crafts")
equal(boltsToBuy(), math.max(0, boltPurchases + (silkNeeded - updatedSilkNeed) / 4 - 1),
  "Recomputed remaining crafts and the new bolt in bags both count toward future purchases")
event("TRADE_SKILL_DETAILS_UPDATE")
equal(displayedNeed(silkCloth), updatedSilkNeed, "Another refresh does not subtract twice")
wow.prices[silkBolt] = nil
print("PASS skill-up credits crafted reagents in the shopping total")

slash("cooking")
expectTarget(75)
equal(lastPlan.steps[1].recipe, "Brilliant Smallfish", "Cooking preview recipe")
assert(not frame.tabs[7].skill, "Cooking starts unlearned")
wow.professions[5] = { name = "Cooking", rank = 150, maximum = 150, skillLine = 185 }
slash("cooking")
expectTarget(225)
equal(frame.tabs[7].skill.slot, 5, "Cooking is read from the Forever Cooking slot")
equal(frame.cappedTitle:GetText(), "Read |Hitem:16072|hExpert Cookbook|h", "Cooking Expert book action")
equal(frame.cappedLocations.lines[1].location.name, "Shandrina", "Alliance cookbook vendor")
equal(frame.cappedRequirements:GetText(), "Skill cap reached at 150", "Expert Cooking level requirement")
click(wow.button("View plan"))
equal(lastPlan.vendor[1].name, "Expert Cookbook", "Shopping ahead includes the Expert book")
wow.professions[5].rank, wow.professions[5].maximum = 225, 225
slash("cooking")
expectTarget(300)
equal(frame.cappedTitle:GetText(), "Complete Clamlette Surprise", "Cooking Artisan rank action")
equal(frame.cappedLocations.lines[1].location.name, "Dirge Quikcleave", "Artisan quest giver")
click(wow.button("View plan"))
assert(wow.shoppingQuantity(lastPlan, "Giant Egg"), "Shopping ahead includes quest items")
wow.professions[5].maximum = 300
event("SKILL_LINES_CHANGED")
assert(not wow.shoppingQuantity(lastPlan, "Giant Egg"), "Learning Artisan removes completed quest ingredients immediately")
settings.recipeChoices.Cooking = { ["cook-225"] = "spotted-yellowtail", ["cook-285"] = "nightfin-soup" }
clickTab(7)
local shoppingNames = {}
for _, item in ipairs(lastPlan.vendor) do shoppingNames[item.name] = true end
assert(shoppingNames["Recipe: Nightfin Soup"] and shoppingNames["Recipe: Spotted Yellowtail"] and shoppingNames["Refreshing Spring Water"])
equal(#lastPlan.vendor, 3, "Reselecting retains only needed recipes and water")
equal(#lastPlan.auction, 2, "Only the two fish remain after the Artisan unlock")
print("PASS Cooking preview, learned secondary slot, rank directions, and training refresh")

wow.prices[2589], wow.prices[2447], wow.prices[765] = 1, 1000, 1000
slash("first aid")
expectTarget(75)
equal(lastPlan.steps[1].recipe, "Linen Bandage", "First Aid opens a guide before learning the skill")
assert(not frame.tabs[8].skill, "First Aid starts unlearned")
equal(frame.tabs[8].previousTab, frame.tabs[7], "First Aid is grouped with Cooking")
assert(frame.potionRoute:IsShown() and not frame.potionRoute:GetChecked(), "First Aid defaults to bandages")
frame.potionRoute:SetChecked(true)
click(frame.potionRoute)
expectTarget(75)
equal(lastPlan.steps[1].recipe, "Minor Healing Potion", "Switching routes replaces the recipe")
assert(wow.shoppingQuantity(lastPlan, "Peacebloom"), "Potion route switches the auction list")
slash("cooking")
assert(not frame.potionRoute:IsShown(), "Potion route control is specific to First Aid")
slash("first aid")
assert(frame.potionRoute:GetChecked(), "Returning to First Aid keeps the potion selection")
equal(lastPlan.steps[1].recipe, "Minor Healing Potion", "First Aid remembers the selected route")
frame.potionRoute:SetChecked(false)
click(frame.potionRoute)
equal(lastPlan.steps[1].recipe, "Linen Bandage", "Unchecking returns to bandages")
local firstAid = { name = "First Aid", rank = 75, maximum = 75, skillLine = 129 }
wow.professions[3] = firstAid
slash("first aid")
equal(frame.tabs[8].skill.slot, 3, "First Aid is read from the Forever First Aid slot")
equal(frame.cappedTitle:GetText(), "Train Journeyman First Aid", "Journeyman First Aid uses the trainer")
equal(frame.cappedRequirements:GetText(), "Skill cap reached at 75", "Journeyman First Aid has no character level gate")
firstAid.rank, firstAid.maximum = 150, 150
slash("first aid")
equal(frame.cappedTitle:GetText(), "Read |Hitem:16084|hExpert First Aid - Under Wraps|h", "Expert First Aid uses the book")
equal(frame.cappedLocations.lines[1].location.name, "Deneb Walker", "Alliance Expert First Aid vendor")
click(wow.button("View plan"))
equal(#lastPlan.vendor, 3, "Shopping ahead includes the Expert book and both manuals")
firstAid.maximum = 225
event("SKILL_LINES_CHANGED")
equal(#lastPlan.vendor, 2, "Learning Expert First Aid removes its book from shopping")

local learnt
C_TradeSkillUI = { GetRecipeInfo = function(spellID) return { learned = spellID == learnt } end }
firstAid.rank = 180
event("SKILL_LINES_CHANGED")
equal(#lastPlan.vendor, 2, "Both recipe manuals are needed before learning them")
learnt = 7929
event("NEW_RECIPE_LEARNED", learnt)
equal(#lastPlan.vendor, 1, "Learning a manual removes it from shopping immediately")
equal(lastPlan.vendor[1].name, "Manual: Mageweave Bandage", "Future manual is still listed")
C_TradeSkillUI = nil
firstAid.rank = 225
slash("first aid")
equal(frame.cappedTitle:GetText(), "Complete Triage", "Artisan First Aid uses Triage")
equal(frame.cappedRequirements:GetText(), "Skill cap reached at 225 · Requires character level 35", "Triage level requirement")
equal(frame.cappedLocations.lines[1].location.name, "Doctor Gustaf VanHowzen", "Alliance Triage quest giver")
local allianceFaction = UnitFactionGroup
UnitFactionGroup = function() return "Horde" end
event("SKILL_LINES_CHANGED")
equal(frame.cappedLocations.lines[1].location.name, "Doctor Gregory Victor", "Horde Triage quest giver")
UnitFactionGroup = allianceFaction
firstAid.maximum = 300
event("SKILL_LINES_CHANGED")
assert(frame.planPage:IsShown(), "Completing Triage returns to the plan")
expectTarget(300)
assert(wow.shoppingQuantity(lastPlan, "Runecloth"), "Shopping includes First Aid cloth")
print("PASS First Aid preview, secondary slot, rank unlocks, and live manual shopping")

-- Exercise real row clicks with a profession UI that loads and switches asynchronously.
local openCount, openedSkillLine, baseInfo, changing = 0, nil, nil, false
local searchBox = CreateFrame("EditBox")
local searchChanges = 0
function searchBox:SetText(text)
  self.text = text
  searchChanges = searchChanges + 1
end
C_TradeSkillUI = {
  GetBaseProfessionInfo = function() return baseInfo end,
  IsDataSourceChanging = function() return changing end,
}
OpenProfessionUIToSkillLine = function(skillLine)
  openCount, openedSkillLine = openCount + 1, skillLine
  if not ProfessionsFrame then
    ProfessionsFrame = CreateFrame("Frame")
    ProfessionsFrame.CraftingPage = CreateFrame("Frame", nil, ProfessionsFrame)
    ProfessionsFrame.CraftingPage.RecipeList = { SearchBox = searchBox }
  end
  ProfessionsFrame:Show()
end
local function readyProfession(skillLine)
  baseInfo = { professionID = skillLine }
  ProfessionsFrame.CraftingPage.professionInfo = { professionID = skillLine }
  changing = false
end
local function firstRecipeRow()
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and not row.learning and not row.pathSelector then return row end
  end
  error("No recipe row to click")
end
slash("tailoring")
local recipeRow = firstRecipeRow()
local expectedRecipe = recipeRow.searchName
local beforeSearch = displayedNumbers()
assert(not recipeRow:GetScript("OnEnter"), "Craft rows have no explanatory hover panel")
click(recipeRow)
equal(openedSkillLine, 197, "Recipe click opens its profession")
wow.flushTimers()
equal(searchChanges, 0, "Wait for first profession load before searching")
readyProfession(197)
wow.flushTimers()
equal(searchBox:GetText(), expectedRecipe, "Loaded profession searches the clicked recipe")
equal(displayedNumbers(), beforeSearch, "Searching preserves plan values")

slash("cooking")
recipeRow = firstRecipeRow()
click(recipeRow)
equal(openedSkillLine, 185, "Reused row opens Cooking instead of Tailoring")
wow.flushTimers()
equal(searchChanges, 1, "Do not search the previous profession while switching")
readyProfession(185)
changing = true
wow.flushTimers()
equal(searchChanges, 1, "Wait for Blizzard to finish replacing its data source")
changing = false
wow.flushTimers()
equal(searchBox:GetText(), recipeRow.searchName, "Search after profession switch completes")

local beforeChanges = searchChanges
click(recipeRow)
local secondRow
for _, row in ipairs(frame.steps) do
  if row:IsShown() and not row.learning and not row.pathSelector and row ~= recipeRow then secondRow = row; break end
end
assert(secondRow)
assert(secondRow:IsShown(), "Cooking has a second recipe")
click(secondRow)
wow.flushTimers()
equal(searchChanges, beforeChanges + 1, "Only the newest pending click searches")
equal(searchBox:GetText(), secondRow.searchName, "Newest clicked recipe wins")

click(recipeRow)
ProfessionsFrame:Hide()
wow.flushTimers()
equal(searchChanges, beforeChanges + 1, "Closing the profession window cancels the search")
local beforeOpen = openCount
InCombatLockdown = function() return true end
click(recipeRow)
equal(openCount, beforeOpen, "Do not open professions in combat")
InCombatLockdown = nil
slash("first aid")
click(firstRecipeRow())
equal(openedSkillLine, 129, "First Aid recipes open the First Aid profession")
readyProfession(129)
wow.flushTimers()
equal(searchBox:GetText(), firstRecipeRow().searchName, "First Aid recipe fills the search")
beforeOpen = openCount
slash("blacksmithing")
click(firstRecipeRow())
equal(openCount, beforeOpen, "Unlearned preview cannot search another profession")
OpenProfessionUIToSkillLine = nil
slash("tailoring")
click(firstRecipeRow())
equal(openCount, beforeOpen, "Missing profession API is handled without an error")
print("PASS clickable recipes, delayed loading, profession switches, and unavailable searches")

slash("blacksmithing")
slider:SetValue(245)
local function choiceRow(id)
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.choicePanels[1] and row.choicePanels[1]:IsShown() and row.choicePanels[1].choiceId == id then return row end
  end
  error("Missing choice row " .. id)
end
local function optionPanel(id, option)
  for _, panel in ipairs(choiceRow(id).choicePanels) do
    if panel:IsShown() and panel.optionID == option then return panel end
  end
  error("Missing path option " .. option)
end

local function choose(id, option)
  local panel = optionPanel(id, option)
  local picks = panel.picks
  panel:RunScript("OnClick", "LeftButton")
  for groupID, optionID in pairs(picks) do
    equal(settings.recipeChoices.Blacksmithing[groupID], optionID, "Saved authored choice for " .. groupID)
  end
  assert(optionPanel(id, option).isSelected, "Selected path is visible")
end

wow.defaultPrice = nil -- Missing quotes keep the authored tie order in these nested groups.
wow.professions = { { name = "Blacksmithing", rank = 245, maximum = 300, skillLine = 164 } }
slash("blacksmithing")
slider:SetValue(300)
frame:SetSize(640, 560)
frame:RunScript("OnSizeChanged", 640, 560)
wow.flushTimers()
choose("smith-240", "imperial")
local priorShopping = wow.shoppingSignature(lastPlan)
choose("smith-240", "world-drop/hammer")
local shopping = wow.shoppingSignature(lastPlan)
assert(shopping ~= priorShopping, "The chosen world drop changes shopping")
local parentRow = choiceRow("smith-240")
equal(parentRow.optionCount, 3, "Imperial and two actual world-drop routes compete in one selector")
for _, candidate in ipairs(frame.steps) do
  assert(not candidate:IsShown() or candidate.groupID ~= "smith-world-drop", "One interaction chooses the complete route")
end
local learnAt, craftAt
for _, candidate in ipairs(frame.steps) do
  if candidate:IsShown() and candidate.searchName == "Runed Mithril Hammer" then
    if candidate.learning then
      assert(not learnAt, "Hammer acquisition appears once")
      learnAt = candidate.offset
    else
      assert(not candidate.pathSelector and candidate.optionCount == 0 and candidate.recipe:IsShown())
      craftAt = candidate.offset
    end
  end
end
assert(parentRow.offset < craftAt and craftAt < learnAt, "The flattened selector precedes the recipe and its Learn line")
local late = choiceRow("smith-270")
equal(late.optionCount, 2, "Two competitive late Blacksmithing paths")
assert(late:GetHeight() > 2 * late.choicePanels[1]:GetHeight() and frame.stepContent:GetHeight() >= late.offset + late:GetHeight(),
  "Narrow scroll extent includes every stacked path")
choose("smith-270", "thorium")
slash("")
slash("")
event("BAG_UPDATE_DELAYED")
equal(optionPanel("smith-270", "thorium").isSelected, true, "Reopening and bag updates preserve path")
wow.professions[1].rank = 246
event("SKILL_LINES_CHANGED")
equal(optionPanel("smith-240", "world-drop/hammer").isSelected, true, "Skill updates preserve the complete path")
local bootsPlanID = addon.GetAcquisition("Blacksmithing", "Blessed Plate Boots").patternID
wow.bags[bootsPlanID] = 1
event("BAG_UPDATE_DELAYED")
assert(optionPanel("smith-blessed", "blessed-boots").name:GetText() == "Blessed Plate Boots")
wow.bags[251438] = 1
event("BAG_UPDATE_DELAYED")
equal(choiceRow("smith-blessed").optionCount, 2, "The additional eligible recipe competes for two slots")
choose("smith-blessed", "blessed-pauldrons")
equal(choiceRow("smith-270").optionCount, 2, "Owned plans remain independent of late-path comparison")
choose("smith-blessed", "guide")
wow.bags[251438], wow.bags[bootsPlanID] = nil, nil
event("BAG_UPDATE_DELAYED")
for _, candidate in ipairs(frame.steps) do
  assert(not candidate:IsShown() or candidate.groupID ~= "smith-blessed", "An unavailable optional group leaves the list")
end
print("PASS nested Smithing paths, eligible owned plans, narrow scrolling, and two recommended late paths")

-- A short controlled four-way branch exercises the player entry points at known thresholds.
local originalFull = addon.routes[1].full
local options = {
  { recipe = "First Test Tonic", spellID = 701, material = "Leaf", id = 101 },
  { recipe = "Second Test Tonic", spellID = 702, material = "Root", id = 102 },
  { recipe = "Third Test Tonic", spellID = 703, material = "Bloom", id = 103 },
  { recipe = "Fourth Test Tonic", spellID = 704, material = "Bud", id = 104 },
}
local definitions, auction, learn, paths = {}, {}, {}, {}
for i, option in ipairs(options) do
  definitions[i] = { from = 100, to = 120, recipe = option.recipe, spellID = option.spellID,
    yellow = 100, green = 110, gray = 120, yield = 1, sellPrice = 0, mat = { [option.material] = i } }
  paths[i] = { id = tostring(i), name = option.recipe, from = 100, to = 120, steps = { definitions[i] } }
  auction[i] = { name = option.material, id = option.id, quantity = 0 }
  wow.prices[option.id] = 10 * i
  learn[option.recipe] = { spellID = option.spellID, skill = 100, characterLevel = 20,
    source = "Trainer " .. i .. " in Test Village", shortSource = "Trainer " .. i .. " · Test Village" }
end
addon.routes[1].full = { steps = { definitions[1] }, auction = auction, vendor = {}, intermediates = {},
  pathGroups = { { id = "tonics", name = "Tonics", from = 100, to = 120, options = paths } } }
local acquisition = addon.acquisition
addon.acquisition = { Alchemy = learn }
local priorLookup = addon.GetAcquisition
addon.GetAcquisition = function(profession, name) return learn[name] end
local known, selected, tree = {}, nil, nil
local liveSkill = { name = "Alchemy", rank = 115, maximum = 150, skillLine = 171 }
wow.professions = { liveSkill }
local infos = {}
for _, option in ipairs(options) do
  infos[option.spellID] = { name = option.recipe, recipeID = option.spellID }
end
C_TradeSkillUI = {
  GetBaseProfessionInfo = function() return { professionID = 171 } end,
  GetRecipeInfo = function(id)
    local info = infos[id]
    if info then info.learned = known[id] == true; return info end
  end,
}
local function recipeTree(ids)
  local nodes = {}
  for _, id in ipairs(ids) do
    local info = infos[id]
    nodes[#nodes + 1] = { GetData = function() return { recipeInfo = info } end }
  end
  return { EnumerateEntireRange = function() return ipairs(nodes) end }
end
local list = { SearchBox = searchBox, ScrollBox = { GetDataProvider = function() return tree end } }
local craftsPage = CreateFrame("Frame")
craftsPage.RecipeList = list
craftsPage.professionInfo = { professionID = 171 }
local spinner = CreateFrame("EditBox", nil, craftsPage)
craftsPage.CreateMultipleInputBox = spinner
craftsPage.SchematicForm = { GetRecipeInfo = function() return infos[selected] end }
infos[703].canCreateMultiple = true
function spinner:IsEnabled() return self.enabled end
local craftable = 3
function craftsPage:GetCraftableCount() return craftable end
function craftsPage:SelectRecipe(info)
  selected = info.recipeID
  spinner:SetEnabled(craftable > 0 and info.canCreateMultiple)
  spinner:SetShown(info.canCreateMultiple == true)
  spinner:SetValue(craftable > 0 and 1 or 0)
end
ProfessionsFrame = nil
OpenProfessionUIToSkillLine = function(line)
  equal(line, 171, "Correct profession opened")
  C_Timer.After(0, function()
    ProfessionsFrame = CreateFrame("Frame")
    ProfessionsFrame.CraftingPage = craftsPage
  end)
end
slash("alchemy")
slider:SetValue(120)
local function testedChoice() return choiceRow("tonics") end
local function expectPair(first, second, selected)
  local row = testedChoice()
  equal(row.optionCount, 2, "Two applicable paths displayed")
  for index, option in ipairs({first, second}) do
    local panel = row.choicePanels[index]
    equal(panel.optionID, tostring(option), "Sorted visible option " .. index)
    equal(panel.isSelected, option == selected, "Check mark follows the effective path")
  end
  for index = 3, #row.choicePanels do assert(not row.choicePanels[index]:IsShown(), "Recycled button hidden") end
  equal(lastPlan.source.selectedPaths["tonics"], tostring(selected), "Active guide agrees with selector")
  local expected, activeCraft = options[selected]
  for _, candidate in ipairs(frame.steps) do
    if candidate:IsShown() and candidate.details and not candidate.learning and not candidate.pathSelector then
      equal(candidate.searchName, expected.recipe, "Craft list follows effective route")
      activeCraft = candidate
    end
  end
  local estimate = assert(activeCraft)
  equal(estimate.recipe:GetText(), expected.recipe .. " x" .. activeCraft.details.crafts, "Estimate follows current craft count")
  if activeCraft.details.materialCost then
    assert(estimate.cost:GetText():find("Icon", 1, true), "Estimate has native coins for priced winner")
  else
    assert(estimate.cost:GetText():find("Price missing", 1, true), "Estimate distinguishes missing quotes")
  end
  for index, item in ipairs(options) do
    local quantity = wow.shoppingQuantity(lastPlan, item.material) or 0
    local wanted = math.max(0, activeCraft.details.crafts * selected - (wow.bags[item.id] or 0))
    equal(quantity, index == selected and wanted or 0, "Shopping follows effective path for " .. item.material)
  end
end
local function pricesChanged()
  addon.OnPricesChanged()
  wow.flushTimers()
end
local function learnRow()
  for _, candidate in ipairs(frame.steps) do
    if candidate:IsShown() and candidate.learning then return candidate end
  end
end
expectPair(1, 2, 1)
-- Three-way tie in remaining material spend; stable order uses guide declaration.
wow.prices[101], wow.prices[102], wow.prices[103], wow.prices[104] = 12, 6, 4, nil
pricesChanged()
expectPair(1, 2, 1)
wow.prices[101], wow.prices[102], wow.prices[103] = nil, nil, nil
pricesChanged()
expectPair(1, 2, 1)
wow.prices[104] = 5
pricesChanged()
expectPair(4, 1, 4)
wow.prices[101], wow.prices[102] = 10, 20
wow.prices[103], wow.prices[104] = 1, 1
pricesChanged()
expectPair(3, 4, 3)
wow.prices[103] = 2
pricesChanged()
expectPair(4, 3, 4)
wow.bags[102] = 1000
wow.event(frame, "BAG_UPDATE_DELAYED")
pricesChanged()
expectPair(2, 4, 2)
local automatic = optionPanel("tonics", "2")
assert(automatic.name:GetText() == "Second Test Tonic" and automatic.price:GetText():match("^0|T[^|]+CopperIcon"), "Owned stock covers the selected route")
automatic:RunScript("OnClick", "LeftButton")
wow.bags[102] = nil
event("BAG_UPDATE_DELAYED")
expectPair(4, 3, 4)
equal(settings.recipeChoices.Alchemy["tonics"], "2", "Saved preference survives leaving the competitive pair")
wow.prices[104], wow.prices[103] = 40, 30
pricesChanged()
expectPair(1, 2, 2)
optionPanel("tonics", "1"):RunScript("OnClick", "LeftButton")
wow.prices[103] = 5
pricesChanged()
expectPair(1, 3, 1)
local row = testedChoice()
local function selectedCraft()
  for _, candidate in ipairs(frame.steps) do
    if candidate:IsShown() and candidate.details and not candidate.pathSelector and not candidate.learning then return candidate end
  end
  error("Expected a selected craft")
end
local function learnCount()
  local n = 0
  for _, candidate in ipairs(frame.steps) do if candidate:IsShown() and candidate.learning then n = n + 1 end end
  return n
end
equal(learnCount(), 1, "One instruction before first use")
equal(learnRow().searchName, options[1].recipe, "Initial acquisition follows the chosen branch")
assert(row.offset < learnRow().offset, "Selector precedes the learn step")
assert(learnRow().recipe:GetText():find("Trainer 1", 1, true) and not learnRow().recipe:GetText():find("Character level", 1, true))
for _, region in ipairs({row, learnRow(), selectedCraft()}) do
  assert(not region:GetScript("OnEnter") and not region:GetScript("OnLeave"), "Guide rows are quiet on hover")
end
equal(row.optionCount, 2, "Two available decisions")
local originalCost = lastPlan.cost.gross
assert(selectedCraft().chance:GetText():find("25% skill-up chance", 1, true), "Rank zero at 115")
for i = 1, row.optionCount do
  local panel = row.choicePanels[i]
  equal(panel.name:GetText(), options[tonumber(panel.optionID)].recipe, "Single-recipe paths use the recipe title")
  assert(panel.icon and panel.price:GetText() ~= "" and not panel.summary)
  assert(not panel:GetScript("OnEnter") and not panel:GetScript("OnLeave"), "Route buttons have no hover actions")
end
optionPanel("tonics", "3"):RunScript("OnClick", "LeftButton")
row = testedChoice()
expectPair(1, 3, 3)
assert(selectedCraft().searchName == options[3].recipe, "Third-authored alternative selected")
equal(learnRow().searchName, options[3].recipe, "Acquisition replaces previous option")
assert(learnRow().recipe:GetText():find("Trainer 3", 1, true))
assert(wow.shoppingQuantity(lastPlan, "Bloom") and not wow.shoppingQuantity(lastPlan, "Leaf"))
assert(lastPlan.cost.gross ~= originalCost and lastPlan.cost.gross == selectedCraft().details.materialCost)
known[703] = true
event("NEW_RECIPE_LEARNED", 703)
equal(learnCount(), 0, "Known recipe clears the learn step")
liveSkill.rank = 116
event("SKILL_LINES_CHANGED")
row = testedChoice()
assert(selectedCraft().chance:GetText():find("20% skill-up chance", 1, true))
local craftsAtZero, costAtZero = selectedCraft().details.crafts, lastPlan.cost.gross
local oldTraits = C_Traits
C_Traits = {
  GetConfigIDByTreeID = function(tree) if tree == 1187 then return 1 end end,
  GetNodeInfo = function(_, id) return { ID = id, activeRank = 1 } end,
}
wow.broadcast("TRAIT_CONFIG_UPDATED", 1)
row = testedChoice()
assert(selectedCraft().chance:GetText():find("24% skill-up chance", 1, true))
assert(selectedCraft().details.crafts < craftsAtZero and lastPlan.cost.gross < costAtZero)
local prevTotal = lastPlan.cost.gross
wow.prices[103] = 7
addon.OnPricesChanged()
wow.flushTimers()
row = testedChoice()
assert(lastPlan.cost.gross > prevTotal and selectedCraft().details.materialCost == lastPlan.cost.gross,
  "Price refresh updates row and combined total on the selected branch")
expectPair(1, 3, 3)
assert(selectedCraft().searchName == options[3].recipe, "Price updates keep the qualifying selection")
infos[702].name = infos[703].name
tree = recipeTree({702, 703})
local searchBefore = searchBox:GetText()
row.choicePanels[1]:RunScript("OnClick", "RightButton")
wow.flushTimers()
equal(searchBox:GetText(), searchBefore, "Right-click on route performs no action")
assert(optionPanel("tonics", "3").isSelected, "Right-click cannot replace the pin")
click(selectedCraft())
wow.flushTimers()
equal(searchBox:GetText(), options[3].recipe, "Selected craft searches its exact recipe")
wow.flushTimers()
equal(selected, nil, "Search must rebuild the old list before selecting")
tree = recipeTree({702, 703})
wow.flushTimers()
equal(selected, 703, "Matching node opens the targeted crafting schematic")
assert(selectedCraft().remainingCasts > 3)
equal(spinner.value, 3, "Stock selection resets first, then available materials cap the batch")
spinner:SetValue(2)
wow.flushTimers()
equal(spinner.value, 2, "A manual edit survives after the planner fills the box")
craftable = 1000
-- The client can hydrate the localized display name after the first search.
local getRecipeInfo = C_TradeSkillUI.GetRecipeInfo
local cached = false
C_TradeSkillUI.GetRecipeInfo = function(id)
  if id ~= 703 or cached then return getRecipeInfo(id) end
end
selected = nil
click(selectedCraft())
wow.flushTimers()
equal(searchBox:GetText(), options[3].recipe, "Cold recipe starts with the guide name")
infos[703].name = "Localized Bloom"
cached = true
wow.flushTimers()
equal(searchBox:GetText(), "Localized Bloom", "Search follows the localized recipe name")
equal(selected, nil, "Wait for the localized result tree")
tree = recipeTree({702, 703})
wow.flushTimers()
equal(selected, 703, "Localized result still uses the exact ID")
equal(spinner.value, selectedCraft().remainingCasts, "Ample materials fill only the remaining casts")
do
  local function reopen()
    click(selectedCraft())
    wow.flushTimers()
    wow.flushTimers()
  end
  craftable = 0
  reopen()
  equal(spinner.value, 0, "Uncraftable quantity stays disabled")
  infos[703].canCreateMultiple, craftable = false, 100
  reopen()
  equal(spinner.value, 1, "Single-craft schematic stays at one")
  infos[703].canCreateMultiple = true
  local getInfo = craftsPage.SchematicForm.GetRecipeInfo
  craftsPage.SchematicForm.GetRecipeInfo = function() return infos[702] end
  reopen()
  equal(spinner.value, 1, "Do not fill a different schematic")
  craftsPage.SchematicForm.GetRecipeInfo = getInfo
end
C_TradeSkillUI.GetRecipeInfo = getRecipeInfo
local chatPrint, feedback = print
print = function(message) feedback = message end
row.choicePanels[1]:RunScript("OnClick", "LeftButton")
click(selectedCraft())
wow.flushTimers()
wow.flushTimers()
print = chatPrint
assert(feedback and feedback:find("Trainer 1", 1, true), "Opening an unlearned recipe gives acquisition guidance")
equal(selected, 703, "Unlearned recipe leaves the selected schematic alone")
-- At a saved narrow width the alternatives stack; each panel gets its own height.
frame:SetSize(640, 560)
frame:RunScript("OnSizeChanged", 640, 560)
assert(row:GetHeight() >= 2 * row.choicePanels[1]:GetHeight(), "Both alternatives fit at narrow width")
addon.GetAcquisition, addon.acquisition, addon.routes[1].full = priorLookup, acquisition, originalFull
C_Traits = oldTraits
wow.broadcast("TRAIT_CONFIG_UPDATED", 1)
print("PASS four candidate paths, two cheapest visible, stable ties, partial pricing, bag changes, protected choices, acquisition and craft estimates")

addon.IsAnimationDebugAccount = function() return true end
slash("debug")
local debugPage = assert(frame.debugPage, "Debug page opens")
local previews = assert(debugPage.previewButtons, "Craft previews exist")
click(previews[1])
equal(debugPage.sampleGroup.rows[1].count:GetText(), "16 / 20", "No-skill craft keeps material need")
equal(debugPage.sampleGroup.rows[1].loss:GetText(), "−4", "No-skill craft shows material loss")
click(previews[2])
equal(debugPage.sampleGroup.rows[1].count:GetText(), "16 / 16", "Skill-up craft reduces material need")
click(previews[3])
assert(frame.craftingFeedback:IsShown(), "Craft previews show duration")
print("PASS debug craft previews")

settings.windowWidth, settings.windowHeight = 1200, 655
settings.routeSource = "market"
wow.loadAddon()
SlashCmdList.FOREVERPROFESSIONTRAINER("alchemy")
local restored = ForeverProfessionPlannerFrame
equal(restored:GetWidth(), 1200, "Restore saved width")
equal(restored:GetHeight(), 655, "Restore saved height")
assert(not settings.routeSource and not restored.sourceButtons, "Legacy market preference opens the guide directly")
print("PASS default route and saved window dimensions")
