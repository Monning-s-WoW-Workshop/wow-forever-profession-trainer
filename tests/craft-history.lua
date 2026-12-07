local wow, equal = FPT_TEST, FPT_TEST.equal
local frames, addon, skill, sequence = {}, nil, nil, 0
local originalFrame = CreateFrame
function CreateFrame(...)
  local frame = originalFrame(...)
  frames[#frames + 1] = frame
  return frame
end
local met, originalIndex = getmetatable(UIParent), getmetatable(UIParent).__index
met.__index = function(obj, key)
  if key == "SetPoint" then
    return function(field, point, x, y, ...)
      if point == "TOPLEFT" then field.left, field.top = x, y end
    end
  end
  return originalIndex(obj, key)
end
local function event(name, ...)
  for _, f in ipairs(frames) do
    if f.events[name] then f:RunScript("OnEvent", name, ...) end
  end
end
local function reload()
  wow.flushTimers()
  frames, wow.addon, wow.cast, ForeverProfessionPlannerFrame = {}, {}, nil, nil
  addon = wow.loadAddon()
  event("PLAYER_LOGIN")
end
local function character(name, line, rank, saved)
  skill = { name = name, skillLine = line, rank = rank, maximum = 300 }
  wow.professions = {skill}
  ForeverProfessionTrainerCraftHistory = saved
  ForeverProfessionPlannerSettings = {pickCheapest = false, windowWidth = 918, compactWidthMigrated = true,
    recipeChoices = {Blacksmithing = {["smith-270"] = "radiant"}}}
  reload()
end
local function id(name) return addon.acquisition[skill.name][name].spellID end
local function start(name, spell)
  sequence = sequence + 1
  wow.cast = {name = name, spellID = spell or id(name), id = "cast-"..sequence,
    startTime = wow.now * 1000, endTime = (wow.now + 1) * 1000}
  event("UNIT_SPELLCAST_START", "player", wow.cast.id, wow.cast.spellID)
  return wow.cast.id
end
local function gain()
  skill.rank = skill.rank + 1
  event("SKILL_LINES_CHANGED")
end
local function craft(name, advance, skillFirst)
  local guid = start(name)
  local spell = id(name)
  if advance and skillFirst then gain() end
  wow.cast = nil
  event("UNIT_SPELLCAST_SUCCEEDED", "player", guid, spell)
  if advance and not skillFirst then gain() end
  event("UNIT_SPELLCAST_SUCCEEDED", "player", guid, spell)
  wow.flushTimers()
  return guid
end
local function score(name, first, last)
  return addon.GetCraftComparison(skill.name, id(name), first, last)
end
local function open()
  SlashCmdList.FOREVERPROFESSIONTRAINER(skill.name:lower())
  wow.slider:SetValue(300)
  wow.flushTimers()
  return ForeverProfessionPlannerFrame
end
local function step(frame, name, first, last)
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and not row.learning and not row.pathSelector and row.searchName == name
      and row.skill:GetText() == first.." - "..last then return row end
  end
  error("Missing guide row for "..name.." "..first.."-"..last)
end
local boots = "Radiant Boots"
character("Blacksmithing",164,270)
equal(score(boots,270,290),"0 / 22 crafts","Observed start has a real zero")
local cancelled = start(boots)
event("UNIT_SPELLCAST_INTERRUPTED","player",cancelled,id(boots))
event("UNIT_SPELLCAST_SUCCEEDED","player",cancelled,id(boots))
equal(ForeverProfessionTrainerCraftHistory.totals[id(boots)],nil,"Cancelled attempt is not a success")
craft(boots,false)
craft(boots,true,true)
assert(not ForeverProfessionPlannerFrame, "Tracking works before the planner is created")
local frame = open()
local row = step(frame,boots,270,290)
equal(row.comparison:GetText(),"2 / 22 crafts","Opening shows previously observed casts immediately")
assert(row.recipe:GetText():match("^Radiant Boots x%d+$") and row.cost:IsShown())
for _, width in ipairs({918,frame.resizeBounds[1],1280}) do
  frame:SetSize(width,790)
  frame:RunScript("OnSizeChanged",width,790)
  wow.flushTimers()
  assert(row.comparison:GetUnboundedStringWidth() <= row.comparison:GetWidth())
  assert(row.cost:GetText():find("·",1,true) and row.cost:GetUnboundedStringWidth() <= row.cost:GetWidth())
  assert(row.recipe.left + row.recipe:GetWidth() <= row.comparison.left
    or -row.comparison.top >= -row.recipe.top + row.recipe:GetStringHeight())
end
craft(boots,false)
equal(step(frame,boots,270,290).comparison:GetText(),"3 / 22 crafts","No-gain success increments live row")
frame:Hide()
local guid = craft(boots,true,false)
reload()
event("UNIT_SPELLCAST_SUCCEEDED","player",guid,id(boots))
equal(score(boots,270,290),"4 / 22 crafts","Persistent step ignores duplicate after reload")
-- A guide-data edit or a price refresh cannot move the denominator mid-run.
for _, def in ipairs(addon.publishedCrafts) do
  if def[1] == id(boots) and def[2] == 270 then def[4] = 99 end
end
craft(boots,false)
while skill.rank < 290 do craft(boots,true,skill.rank % 2 == 0) end
equal(score(boots,270,290),"23 / 22 crafts · On target","Completed actual vs frozen published projection")
frame = open()
for _, width in ipairs({918,frame.resizeBounds[1],1280}) do
  frame:SetSize(width,790)
  frame:RunScript("OnSizeChanged",width,790)
  wow.flushTimers()
  row = step(frame,boots,270,290)
  equal(row.comparison:GetText(),"23 / 22 crafts · On target","Completed guide row")
  assert(row.check:IsShown() and row.recipe:GetText():match("^Radiant Boots x%d+$"))
  local scoreField, recipe = row.comparison, row.recipe
  local chart = frame.stepScroll:GetWidth()
  assert(scoreField:GetUnboundedStringWidth() <= scoreField:GetWidth() and scoreField.left >= 0)
  assert(math.abs(scoreField.left + scoreField:GetWidth()/2 - chart/2) < 1)
  assert(recipe.left + recipe:GetWidth() <= scoreField.left or -scoreField.top >= -recipe.top + recipe:GetStringHeight())
  assert(-scoreField.top + scoreField:GetStringHeight() <= row:GetHeight())
end
frame:Hide()
local leggings = "Radiant Leggings"
for i=1,70 do craft(leggings,false) end
reload()
event("UNIT_SPELLCAST_SUCCEEDED","player",guid,id(boots))
equal(ForeverProfessionTrainerCraftHistory.totals[id(boots)],23,"Old GUID from a prior step counts once across a long batch and reload")
equal(score(leggings,290,300),"70 / 10 crafts","Delayed duplicate leaves the current step untouched")
local savedSmith = ForeverProfessionTrainerCraftHistory
character("Blacksmithing",164,285)
equal(score(boots,270,290),nil,"Partway through a range has no historical score")
craft(boots,true)
equal(ForeverProfessionTrainerCraftHistory.totals[id(boots)],1,"Another character has an independent lifetime tally")
character("Blacksmithing",164,290,savedSmith)
equal(score(boots,270,290),"23 / 22 crafts · On target","First character retains its result")
skill.rank = 270
event("SKILL_LINES_CHANGED")
equal(score(boots,270,290),"0 / 22 crafts","Releveling begins a fresh run")
craft("Imperial Plate Boots",false)
craft(boots,true)
equal(score(boots,270,290),nil,"Mixed guide recipes invalidate the interval")
equal(ForeverProfessionTrainerCraftHistory.totals[id(boots)],24,"Lifetime spans the two runs")
equal(ForeverProfessionTrainerCraftHistory.totals[id("Imperial Plate Boots")],1,"Alternative recipe tracked")
local bracers = "Patterned Bronze Bracers"
character("Blacksmithing",164,95)
for i=1,5 do craft(bracers,true) end
equal(score(bracers,95,100),"5 / 5 crafts · On target","First occurrence of recipe")
skill.rank=115
event("SKILL_LINES_CHANGED")
craft(bracers,false)
equal(score(bracers,115,126),"1 / 11 crafts","Repeat recipe starts its own count")
equal(ForeverProfessionTrainerCraftHistory.totals[id(bracers)],6,"Lifetime stays independent of step")
character("Alchemy",171,130)
craft("Fire Oil",false)
equal(score("Fire Oil",130,150),"1 / 20 crafts","Multi-output cast counts once")
skill.rank=134
event("SKILL_LINES_CHANGED")
equal(score("Fire Oil",130,150),nil,"Unobserved skill jump invalidates open step")
character("Alchemy",171,150)
skill.maximum=150
craft("Elixir of Fire Power",false)
equal(score("Elixir of Fire Power",150,166),nil,"Rank-capped work cannot earn a luck verdict")
equal(ForeverProfessionTrainerCraftHistory.totals[id("Elixir of Fire Power")],1,"Rank-capped success still counts for lifetime")
character("Alchemy",171,195)
craft("Nature Protection Potion",true)
equal(score("Nature Protection Potion",195,235),"1 / 67 crafts","Merged range sums full published allowances")
ForeverProfessionPlannerSettings.pickCheapest = true
local combined = step(open(),"Nature Protection Potion",195,235)
equal(combined.comparison:GetText(),"1 / 67 crafts","Merged planner row shows the same projection")
character("Blacksmithing",164,270)
equal(score("Imperial Plate Bracers",270,275),nil,"Published 8–11 range has no single denominator")
for _, case in ipairs({{23,"Unlucky"},{19,"Lucky"},{22,"On target"}}) do
  character("Alchemy",171,250)
  local elixir="Elixir of Greater Intellect"
  for i=1,case[1] do craft(elixir, i > case[1]-15) end
  local expected = case[1].." / 21 crafts · "..case[2]
  equal(score(elixir,250,265),expected,"Round relative difference before classifying")
  ForeverProfessionPlannerSettings.recipeChoices.Alchemy = {["alchemy-250"]="mana"}
  equal(step(open(),elixir,250,265).comparison:GetText(),expected,"Verdict rendered on the chosen alternative")
end
print("PASS durable character craft totals, published projections, live and completed rows, batch event ordering, reload, repeated recipes, uncertainty, rounding and compact layout")
