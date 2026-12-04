local wow = FPT_TEST
wow.professions = { { name = "Tailoring", rank = 1, maximum = 75, skillLine = 197 } }
wow.defaultPrice = 100
wow.bags[2589] = 5
local addon = wow.loadAddon()
SlashCmdList.FOREVERPROFESSIONTRAINER("tailoring")
local frame = assert(ForeverProfessionPlannerFrame)
assert(frame.costs[1]:GetText():sub(1, 1) == "-", "Materials total is an expense")
assert(not frame.costs[2]:GetText():find("^[+-]"), "To buy is an unsigned component")
assert(not frame.costs[3]:GetText():find("^[+-]"), "Owned is an unsigned component")
assert(frame.costs[3]:GetText() ~= "0c", "Owned materials have value")

C_CurrencyInfo = { GetCoinTextureString = function(value, size) return tostring(value) .. ":" .. size end }
SlashCmdList.FOREVERPROFESSIONTRAINER("tailoring")
assert(frame.costs[1]:GetText():find("−", 1, true) == 1, "Coin total is an expense")
for _, index in ipairs({ 2, 3 }) do
  local value = frame.costs[index]:GetText()
  assert(not value:find("+", 1, true) and value:find(":10", 1, true), "Components use smaller unsigned coins")
end
print("PASS material cost breakdown display")

-- The Thorium Leggings finish continues the bracers across the skill-270 decision.
wow.professions = { { name = "Blacksmithing", rank = 263, maximum = 300, skillLine = 164 } }
wow.prices[7077] = 5000
wow.bags[7910] = 9
C_TradeSkillUI = { GetRecipeInfo = function(id) return { learned = id == 16649 } end }
local function checkBracers(overtime, expected)
  addon.GetOvertimeRank = function() return overtime end
  SlashCmdList.FOREVERPROFESSIONTRAINER("blacksmithing")
  wow.slider:SetValue(300)
  local count, bracers = 0
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.searchName == "Imperial Plate Bracers" and not row.learning then
      count, bracers = count + 1, row
    end
  end
  wow.equal(count, 1, "Consecutive bracer crafts form one automatic row")
  wow.equal(bracers.skill:GetText(), "245 - 275", "Full selected skill range")
  wow.equal(bracers.recipe:GetText(), "Imperial Plate Bracers x"..expected, "Only crafts remaining from 263")
  wow.equal(bracers.copper, expected * 21 * wow.defaultPrice, "One ruby and twenty bars per bracer")
  local guide = addon.GetPlan(2, 300, true, 263, nil, false, 300)
  local ruby
  for _, item in ipairs(guide.shoppingAuction) do if item.name == "Star Ruby" then ruby = item end end
  wow.equal(ruby.quantity, expected, "Shopping uses the same rounded batch")
  wow.equal(ruby.remaining, expected - 9, "Shopping credits owned rubies")
end
checkBracers(0, 16)
checkBracers(1, 15)
print("PASS continuous bracer batch, cost and shopping from skill 263")
