local wow, equal = FPT_TEST, FPT_TEST.equal
local skill = {name = "Blacksmithing", skillLine = 164, rank = 270, maximum = 300}
wow.professions, wow.defaultPrice = {skill}, 13
local known, tickers = {}, {}
C_TradeSkillUI = { GetRecipeInfo = function(id) return {learned = known[id] or false} end }
C_Timer.NewTicker = function(seconds, callback)
  local ticker = {callback = callback, seconds = seconds, Cancel = function(self) self.cancelled = true end}
  tickers[#tickers + 1] = ticker
  return ticker
end
local originalCreate = CreateFrame
ProfessionsFrame = CreateFrame("Frame")
ProfessionsFrame.rightProfessionTabs = {}
ProfessionsFrame.ProfessionsOverviewTab = CreateFrame("Frame")
local noCoordinate = function() end
ProfessionsFrame.GetTop, ProfessionsFrame.GetBottom = noCoordinate, noCoordinate
ProfessionsFrame.ProfessionsOverviewTab.GetBottom = noCoordinate
local launcher
CreateFrame = function(kind,name,parent,template)
  local object = originalCreate(kind,name,parent,template)
  if parent == ProfessionsFrame and template == "LargeSideTabButtonTemplate" then
    launcher = object
    launcher.GetRight = noCoordinate
  end
  return object
end
EventUtil.ContinueOnAddOnLoaded = function(name, callback)
  if name == "Blizzard_Professions" then callback() end
end
hooksecurefunc = function() end
ForeverProfessionPlannerSettings = { pickCheapest = false }
local addon = wow.loadAddon()
local plan, builds
local build = addon.GetPlan
addon.GetPlan = function(...)
  builds = (builds or 0) + 1
  plan = build(...)
  return plan
end
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
slash("blacksmithing")
local frame = ForeverProfessionPlannerFrame
wow.slider:SetValue(300)
local radiant = "Radiant Boots"
local formula = addon.acquisition.Blacksmithing[radiant]
for _, row in ipairs(frame.steps) do
  for _, tab in ipairs(row.choicePanels or {}) do
    if row:IsShown() and tab:IsShown() and tab.optionID == "radiant" then tab:RunScript("OnClick", "LeftButton") end
  end
end
equal(ForeverProfessionPlannerSettings.recipeChoices.Blacksmithing["smith-270"],"radiant","Explicit finish pinned")
wow.cast = {name = radiant, id = "reopen-craft", startTime = wow.now * 1000}
wow.event(frame,"UNIT_SPELLCAST_START","player")
local cast = assert(frame.craftingCast)
local guide = cast.guide
local function assertInputs(rank)
  equal(plan.from,rank,"Reopen reads current skill")
  equal(plan.source.selectedPaths["smith-270"],"radiant","Refresh retains explicit path")
  equal(guide.plan,plan,"Guide identity survives refresh")
end
slash("")
assert(tickers[#tickers].cancelled, "Hidden planner stops refreshing prices")
known[formula.spellID] = true
wow.bags[12359] = 30
wow.prices[7077] = 14
skill.rank = 271
slash("")
assertInputs(271)
for _, item in ipairs(plan.shoppingAuction) do
  assert(item.id ~= formula.patternID,"Silent recipe learning removed the pattern purchase")
  if item.id == 12359 then equal(item.inBags,30,"Reopen reads bags") end
end
for _, row in ipairs(frame.steps) do
  assert(not (row:IsShown() and row.learning and row.searchName == radiant),"Learning row disappeared")
end
wow.event(frame,"UNIT_SPELLCAST_SUCCEEDED","player",cast.id)
equal(guide.made[cast.step],1,"Cast that spanned reopening counted once")
local before = builds
local function tick()
  for i = #tickers, 1, -1 do
    local t = tickers[i]
    if t.seconds == 15 and not t.cancelled then t.callback(); wow.flushTimers(); return end
  end
  error("No active quote refresh")
end
tick()
equal(builds,before,"Unchanged prices do not rebuild the route")
wow.prices[7077] = 15
tick()
assert(builds > before, "Provider change without a callback reprices the path")
equal(guide.made[frame.craftingCast.step],1,"Price refresh preserves made count")

frame:Hide()
skill.rank = 272
slash("blacksmithing")
assertInputs(272)
frame:Hide()
skill.rank = 273
launcher.mouseUp(launcher,"LeftButton",true)
assertInputs(273)
wow.prices[7077] = 16
local cost = plan.cost.toBuy
launcher.mouseUp(launcher,"LeftButton",true)
assert(plan.cost.toBuy ~= cost,"Book tab rechecks prices when raised")
equal(guide.made[frame.craftingCast.step],1,"Launcher preserves completed craft progress")
local hasUpdate = pcall(wow.button,"Update plan")
assert(not hasUpdate,"Update plan has been removed")
print("PASS plain slash, named slash and profession book reopen; silent recipe/bag/price changes, timer and craft continuity")
