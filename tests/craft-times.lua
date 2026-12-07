local wow, equal = FPT_TEST, FPT_TEST.equal
local addon = wow.loadAddon()
local byID = addon.craftTimesMS
local function step(spellID, count, yield)
  return {recipe = "Localized label", yield = yield, crafts = count,
    details = {spellID = spellID, outputID = 2840}}
end
local function check(plan, expected, untimed, subtotal)
  local time, missing, known = addon.GetCraftingMilliseconds(plan)
  equal(time, expected, "Total crafting milliseconds")
  equal(missing, untimed, "Number of untimed crafts")
  equal(known, subtotal, "Known portion when incomplete")
end

-- The two output quantities deliberately differ from the number of casts.
local batches = {steps={step(7837,3,2), step(19800,2,200), step(2964,2,1)}}
check(batches, 3*5000 + 2*8000 + 2*5125)
check({steps={step(2331,1),step(9964,1),step(18401,2)}}, 88000)
check({steps={step(0,0)}},0)

local seen, requests, responses = {}, {}, {}
C_Spell = {
  GetSpellInfo = function(id)
    assert(type(id)=="number","Always query the crafting spell ID")
    seen[id] = (seen[id] or 0) + 1
    return responses[id]
  end,
  RequestLoadSpellData = function(id) requests[id]=(requests[id] or 0)+1 end,
}
responses[7837] = {spellID=7837,castTime=2500}
responses[19800] = {spellID=19800,castTime=0}
responses[2964] = {spellID=2840,castTime=999}
check({steps={step(7837,2),step(7837,3),step(19800,50),step(2964,1)}}, 17625)
equal(seen[7837],1,"One lookup for the same spell in a batch estimate")
assert(not seen[2840],"Never look up the output item")
local incomplete = {steps={step(99999999,2),step(9964,3),{recipe="Only an item name",crafts=1}}}
check(incomplete,nil,3,180000)
check(incomplete,nil,3,180000)
equal(requests[99999999],1,"An unknown spell has only one outstanding data request")
responses[99999999] = {spellID=99999999,castTime=500}
check(incomplete,nil,1,181000)
responses[7837] = {spellID=7837,castTime=-1}
check({steps={step(7837,1)}},5000)

local covered = {}
for _, profession in ipairs(addon.routes) do
  for _, record in pairs(addon.acquisition[profession.name]) do
    local ms = byID[record.spellID]
    assert(type(ms)=="number" and ms>=0, profession.name.." missing cast time for "..record.spellID)
    covered[record.spellID]=true
  end
end
local coverage, short = 0,0
for id,ms in pairs(byID) do
  assert(covered[id],"Unexpected cast-time record "..id)
  coverage=coverage+1
  if ms==3000 then short=short+1 end
end
assert(coverage>0 and short>0 and short<coverage)

-- Exercise the same refresh and label used by the normal profession tab.
wow.professions = {{name="Tailoring",skillLine=197,rank=140,maximum=225}}
SlashCmdList.FOREVERPROFESSIONTRAINER("tailoring")
wow.slider:SetValue(145)
local frame = ForeverProfessionPlannerFrame
local function rowTime(text)
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.details and row.details.spellID == 3865 and not row.learning then
      assert(row.cost:IsShown() and row.cost:GetText():find("·  "..text.."|r",1,true), "Time beside row cost: "..text)
      return
    end
  end
  error("Missing Mageweave row")
end
rowTime("40s")
assert(frame.craftingTime:GetText():find("40s",1,true),"Five Bolts of Mageweave take forty seconds")
responses[3865] = {spellID=3865,castTime=1500}
wow.event(frame,"SPELL_DATA_LOAD_RESULT",3865,true)
wow.flushTimers()
assert(frame.craftingTime:GetText():find("8s",1,true),"Late cast data updates the visible time")
rowTime("8s")
responses[3865].castTime = 0
wow.event(frame,"UNIT_SPELL_HASTE","player")
wow.flushTimers()
assert(frame.craftingTime:GetText():find("0s",1,true),"A verified instant craft is zero")
rowTime("0s")
local saved = byID[3865]
responses[3865],byID[3865]=nil,nil
wow.event(frame,"PLAYER_EQUIPMENT_CHANGED",16)
wow.flushTimers()
assert(frame.craftingTime:GetText():find("Unknown",1,true),"An unavailable duration is visible as unknown")
rowTime("Unknown")
byID[3865]=saved
print(("PASS %d Forever crafting spell durations (%d at three seconds), batches, spell identity, zero/unknown and live estimate refresh"):format(coverage,short))

