local wow, equal = FPT_TEST, FPT_TEST.equal
local cache, requests, events = {}, {}, {}
C_Item.IsItemDataCachedByID = function(id) return cache[id] == true end
C_Item.RequestLoadItemDataByID = function(id) requests[id] = (requests[id] or 0) + 1 end
function GameTooltip:SetItemByID(id) events[#events + 1] = "item:" .. id end
function GameTooltip:SetSpellByID(id) events[#events + 1] = "spell:" .. id end
local mt, original = getmetatable(UIParent), getmetatable(UIParent).__index
mt.__index = function(self, key)
  if key == "SetMouseClickEnabled" then return function(t, value) t.clickEnabled = value end end
  if key == "SetMouseMotionEnabled" then return function(t, value) t.motionEnabled = value end end
  return original(self, key)
end
wow.professions = {
  {name="Blacksmithing", rank=245, maximum=300, skillLine=164},
  {name="Enchanting", rank=269, maximum=300, skillLine=333},
}
ForeverProfessionPlannerSettings = { pickCheapest = false }
local addon = wow.loadAddon()
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
slash("blacksmithing")
wow.slider:SetValue(300)
local f = ForeverProfessionPlannerFrame
local function rowFor(rows, matches)
  for _, row in ipairs(rows) do if row:IsShown() and matches(row) then return row end end
  error(debug.traceback("Expected a visible test row"))
end
local function option(group, key)
  local row = rowFor(f.steps, function(r) return r.pathSelector and r.choicePanels[1].choiceId == group end)
  return rowFor(row.choicePanels, function(r) return r.optionID == key end)
end
local function hover(target, link)
  assert(target and target:IsShown() and target.motionEnabled and target.clickEnabled == false)
  target:RunScript("OnEnter")
  equal(events[#events], link, "Native tooltip uses represented ID")
  assert(GameTooltip:IsOwned(target) and GameTooltip:IsShown())
end
local function quiet(row)
  assert(not row.iconTarget and not row.nameTarget and not row:GetScript("OnEnter"),
    "Recipe icons and labels have no tooltip hit regions")
end
local hammer = option("smith-240", "world-drop/hammer")
quiet(hammer)
hammer:RunScript("OnClick", "LeftButton")
for _, row in ipairs(f.steps) do
  if row:IsShown() then quiet(row) end
end
local other = option("smith-240", "imperial")
other:RunScript("OnClick", "LeftButton")
equal(ForeverProfessionPlannerSettings.recipeChoices.Blacksmithing["smith-240"], "imperial")

local shopping = rowFor(f.shoppingGroups[1].rows, function(r) return r.iconItemID ~= nil end)
local material = shopping.iconItemID
hover(shopping.nameTarget, "item:" .. material)
assert(requests[material], "Uncached shopping item requested")
local before = #events
cache[material] = true
local drawItem = GameTooltip.SetItemByID
function GameTooltip:SetItemByID(id)
  drawItem(self, id)
  assert(#events <= before + 2, "Pricing hook recursively reopened the tooltip")
  wow.event(f, "ITEM_DATA_LOAD_RESULT", id, true)
end
wow.event(f, "ITEM_DATA_LOAD_RESULT", material, true)
wow.event(f, "GET_ITEM_INFO_RECEIVED", material, true)
equal(#events, before + 1, "Both item events produce one refresh after the item loads")
hover(shopping.iconTarget, "item:" .. material)
equal(#events, before + 2, "Cached shopping item draws once with a synchronous pricing hook")
shopping.iconTarget:RunScript("OnLeave")
assert(not GameTooltip:IsShown())
GameTooltip.SetItemByID = drawItem

slash("enchanting")
wow.slider:SetValue(300)
local rodChoice = option("enchant-299", "runed-arcanite-rod")
rodChoice:RunScript("OnClick", "LeftButton")
local rod = rowFor(f.steps, function(r) return not r.learning and r.searchName == "Runed Arcanite Rod" end)
quiet(rod)
f.guideLink:RunScript("OnClick")
assert(f.copyNotes.label:GetText():find("|Hitem:16207|hRuned Arcanite Rod|h", 1, true))
f.copyNotes:RunScript("OnHyperlinkEnter", "item:16207")
equal(events[#events], "item:16207", "Rod mention in guide notes")
f.copyNotes:RunScript("OnHyperlinkLeave", "item:16207")
local count = #events
f.copyNotes:RunScript("OnHyperlinkEnter", "worldmap:1418:6530:4260")
equal(#events, count, "NPC links do not produce item tooltips")
f.copyPanel:Hide()
wow.professions = {{name="Cooking", rank=225, maximum=225, skillLine=185}}
slash("cooking")
assert(f.cappedWarning:GetText():find("|Hitem:7974|hZesty Clam Meat|h", 1, true))
f.cappedBanner:RunScript("OnHyperlinkEnter", "item:7974")
equal(events[#events], "item:7974", "Quest material in rank instructions")
f.cappedBanner:RunScript("OnHyperlinkLeave", "item:7974")
assert(not GameTooltip:IsShown())
wow.professions = {{name="Blacksmithing", rank=126, maximum=300, skillLine=164}}
slash("blacksmithing")
wow.slider:SetValue(140)
local warhammer = option("smith-126", "warhammer")
quiet(warhammer)
equal(warhammer.iconItemID, 7956)
local beforeSwitch = #events
warhammer:RunScript("OnEnter")
warhammer:RunScript("OnClick", "LeftButton")
local craft = rowFor(f.steps, function(r)
  return r.searchName == "Bronze Warhammer" and not r.learning and not r.pathSelector
end)
quiet(craft)
craft:RunScript("OnEnter")
wow.event(f, "ITEM_DATA_LOAD_RESULT", 7956, true)
equal(#events, beforeSwitch, "Swapping to Bronze Warhammer never starts an item tooltip")
print("PASS recipe swaps without hover tooltips, shopping item loads and guide links")
