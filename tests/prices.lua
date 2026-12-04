local wow = FPT_TEST
local equal = wow.equal
local current, realm, faction, npc, guid = 1796342400, "Forever Test", "Horde", "Horde", ""
function GetServerTime() return current end
function GetCurrentRegion() return 1 end
function GetNormalizedRealmName() return realm end
function UnitFactionGroup(unit) return unit == "npc" and npc or faction end
function UnitGUID() return guid end

local requests, ready, listingCount, unresolved = 0, true, 4, false
local delegate = CreateFrame
local scanEvents
function CreateFrame(...)
  local frame = delegate(...)
  local register = frame.RegisterEvent
  function frame:RegisterEvent(event)
    if event == "REPLICATE_ITEM_LIST_UPDATE" then scanEvents = self end
    register(self,event)
  end
  return frame
end
local delayed = {}
local function due(seconds)
  current = current + seconds
  local pending = delayed
  delayed = {}
  for _, timer in ipairs(pending) do
    if timer.at <= current then timer.fn() else delayed[#delayed + 1] = timer end
  end
end
C_Timer.After = function(delay, cb) delayed[#delayed + 1] = { at=current + delay, fn=cb } end

C_AuctionHouse = {
  IsThrottledMessageSystemReady = function() return ready end,
  ReplicateItems = function() requests = requests + 1 end,
  GetNumReplicateItems = function() return listingCount end,
  GetReplicateItemInfo = function(index)
    assert(index >= 0 and index < listingCount)
    local id = index == 2 and 12345 or index == 3 and 765 or 2447
    local stack = index == 0 and 10 or 2
    local buyout = index == 0 and 500 or index == 1 and 60 or index == 3 and 80 or 0
    return "", 1, stack, 1, true, 1, "", 1, 0, buyout, 0, false, nil, nil, nil, 0, id, not unresolved
  end,
}
local addon = wow.loadAddon()
local function event(name) wow.event(scanEvents, name) end
local item = { id = 2447 }
local function check(value, source)
  local market = addon.PriceReader()
  equal(market.get(item), value, "Resolved copper")
  equal(market.sourceFor(item), source, "Internal provenance")
end
local function auctionator(price, age)
  Auctionator = { Constants = { SCAN_DAY_0 = 0 }, API = { v1 = {
    GetAuctionPriceByItemID = function(caller,id) assert(caller and id); return price end,
    GetAuctionAgeByItemID = function() return age end,
  } } }
end
local function broker(price, age)
  BootyBayBrokerAPI = { VERSION = 1, PricesReady = function() return true end,
    GetItemPrice = function() return price, "scan", age end }
end
local function clear()
  BootyBayBrokerAPI, TSM_API, Auctionator, Auctioneer, AucAdvanced = nil,nil,nil,nil,nil
end
clear()
check(nil,nil)
auctionator(125, 3)
check(125,"Auctionator")
broker(132, 90)
check(132,"BootyBayBroker")
broker(132, 5*86400)
check(125,"Auctionator")
auctionator(125,nil)
check(132,"BootyBayBroker")
clear()
broker(240, nil)
check(240,"BootyBayBroker")
clear()
TSM_API = { GetCustomPriceValue = function(source, str)
  assert(str == "i:2447"); return source == "DBMarket" and 155 or nil end }
check(155,"TSM")
auctionator(nil, 0)
broker(0, 1)
check(155,"TSM")
clear()
Auctioneer = { Statistics = function(self, id)
  assert(self == Auctioneer and id == "2447")
  return {{ Best = function() return 172, "median" end,
    points = {{timeslice = (current - 7200) / 3600}} }}
end }
check(172,"Auctioneer")
broker(100, 86400)
check(172,"Auctioneer")
clear()
auctionator(nil,nil)
broker(nil,nil)
TSM_API = { GetCustomPriceValue = function() error("no data") end }
Auctioneer = { Statistics = function() return {} end }
check(nil,nil)
local brokerChanged
BootyBayBrokerAPI.RegisterForPriceUpdate = function(owner, fn)
  assert(type(owner) == "string")
  brokerChanged = fn
  return true
end
event("PLAYER_LOGIN")
assert(type(brokerChanged) == "function")
local repaintOnUpdate = addon.OnPricesChanged
local notifications = 0
addon.OnPricesChanged = function() notifications = notifications + 1 end
brokerChanged()
equal(notifications, 1, "Late broker prices trigger a new quote")
addon.OnPricesChanged = repaintOnUpdate
assert(not addon.StartPriceScan())
event("AUCTION_HOUSE_SHOW")
ready = false
assert(not addon.StartPriceScan() and requests == 0)
ready = true
clear()
wow.professions = {{ name="Alchemy", rank=1, maximum=75, skillLine=171 }}
SlashCmdList.FOREVERPROFESSIONTRAINER("alchemy")
local frame = ForeverProfessionPlannerFrame
wow.slider:SetValue(5)
equal(frame.priceStatus:GetText(), "", "Empty-market explanation belongs to the dismissible dialog")
assert(frame.marketPrompt:IsShown() and frame.marketPrompt.scan:IsShown(), "No usable prices at AH offers scanner")
assert(frame.marketPrompt.message:GetText():find("use Shopping without prices", 1, true))
equal(frame.marketPrompt.dismiss:GetText(), "Continue without prices", "Continuation is explicit")
assert(frame.marketPrompt.message:GetStringHeight() < 120 - 45 - 5, "Dialog copy clears its actions")
assert(not frame.priceStatus:GetText():find("Scan"), "No routine scan reminder in Shopping")
frame.marketPrompt.dismiss:RunScript("OnClick")
assert(ForeverProfessionPlannerSettings.dismissedMarketPrompts["1/Forever Test/Horde"],
  "Known market persists the dismissal across UI reload")
assert(not frame.marketPrompt:IsShown() and frame.scan:IsShown(), "Dismissing leaves the AH fallback available")
equal(frame.priceStatus:GetText(), "", "No routine empty-market reminder after dismissing")
frame.updateMarketPrompt()
assert(not frame.marketPrompt:IsShown(), "Dismissal survives ordinary redraws")
local updates, repaint = 0, addon.OnPricesChanged
addon.OnPricesChanged = function() updates = updates + 1; repaint() end
frame.scan:RunScript("OnClick")
assert(requests == 1)
assert(not addon.StartPriceScan())
check(nil,nil)
event("REPLICATE_ITEM_LIST_UPDATE")
due(0)
equal(updates,1,"Completed scan triggers repricing")
due(0)
assert(not frame.priceStatus:GetText():find("missing"), "Scan completion reprices the visible guide")
assert(frame.costs[1]:GetText():find("-"), "Visible route now has a materials total")
assert(not frame.scan:IsShown() and not frame.marketPrompt:IsShown(), "Completed scan clears fallback controls")
equal(ForeverProfessionPlannerSettings.dismissedMarketPrompts["1/Forever Test/Horde"],nil,
  "Prices returning reset a persisted empty-market episode")
check(30,"FPT")
local market = addon.PriceReader()
equal(market.get({id=12345}),nil,"Bid-only listing has no buyout")
local guide = {actualSkill=false}
local index
for i, r in ipairs(addon.routes) do if r.name=="Alchemy" then index=i end end
local plan = addon.GetPlan(index,2,true,1,nil,false,nil,nil,nil,guide)
equal(plan.steps[1].recipe,"Elixir of Minor Force","Price the normal Alchemy starting recipe")
equal(plan.cost.gross,44,"Saved scan Silverleaf at 40 copper and vendor vial at 4 copper")
auctionator(170, 2)
broker(48, 0)
check(30,"FPT") -- same observed second
due(2)
broker(48, 0)
check(48,"BootyBayBroker")
clear()
assert(not addon.StartPriceScan() and requests == 1)
due(901)
assert(addon.StartPriceScan())
unresolved = true
event("REPLICATE_ITEM_LIST_UPDATE")
due(0)
event("AUCTION_HOUSE_CLOSED")
due(1)
check(30,"FPT")
due(901)
event("AUCTION_HOUSE_SHOW")
assert(addon.StartPriceScan())
due(60)
assert(addon.ScanStatus():find("timed out"))
check(30,"FPT")
due(901)
unresolved = false
assert(addon.StartPriceScan())
event("REPLICATE_ITEM_LIST_UPDATE")
realm = "Another Realm"
due(0)
assert(addon.ScanStatus():find("market changed"))
event("AUCTION_HOUSE_CLOSED")
check(nil,nil)
realm, faction = "Forever Test","Alliance"
check(nil,nil)
faction, npc, guid = "Horde", nil, "Creature-0-1-2-3-8661-00000001"
event("AUCTION_HOUSE_SHOW")
check(nil,nil)
event("AUCTION_HOUSE_CLOSED")
check(30,"FPT")
auctionator(nil,0)
TSM_API={GetCustomPriceValue=function(_, key) if key=="i:12345" then return 87 end end}
local mixed=addon.PriceReader()
equal(mixed.get(item),30,"Market-scoped saved result")
equal(mixed.get({id=12345}),87,"Per-item fallback for missing listing")
-- Price availability applies to the whole current market, even when the open
-- Alchemy route lacks its only auction ingredient. Opaque providers get a
-- bounded pass over all guide item IDs, including other professions' recipes.
clear()
realm, faction, npc, guid = "Discovery tests", "Alliance", "Alliance", ""
local function settle()
  addon.CheckMarketPrices(true)
  for i = 1, 45 do due(0) end
  frame.updateMarketPrompt()
  return addon.CheckMarketPrices()
end
local readyForPrices = false
BootyBayBrokerAPI = { VERSION=1, PricesReady=function() return readyForPrices end, GetItemPrice=function() end }
equal(settle(), nil, "A provider still initializing does not prove an empty market")
assert(not frame.marketPrompt:IsShown() and not frame.scan:IsShown())
readyForPrices = true
equal(settle(), false, "An initialized provider returning no positive observations is empty")
assert(frame.marketPrompt:IsShown() and not frame.marketPrompt.scan:IsShown(), "Away from AH explains where to scan")
frame.marketPrompt.dismiss:RunScript("OnClick")
event("AUCTION_HOUSE_SHOW")
due(0)
frame.updateMarketPrompt()
assert(not frame.marketPrompt:IsShown() and frame.scan:IsShown(), "Can scan later at the AH after dismissal")
event("AUCTION_HOUSE_CLOSED")
due(0)
clear()
local calls = 0
TSM_API = {GetCustomPriceValue=function(_, item)
  calls = calls + 1
  if item == "i:7993" then return 1 end -- a Blacksmithing plan
end}
addon.CheckMarketPrices(true)
assert(calls <= 50, "Opaque price discovery spreads item checks across frames")
equal(settle(), true, "One positive price outside this profession prevents empty-data prompt")
assert(not frame.marketPrompt:IsShown() and not frame.scan:IsShown())
assert(not frame.priceStatus:GetText():find("Scan"), "Partial data leaves per-item missing info only")
clear()
local scanKey = "1/" .. realm .. "/" .. faction
local scans = ForeverProfessionPlannerSettings.scannedMarkets
scans[scanKey] = {observedAt=current, prices={[9999999]=300}} -- outside every guide
equal(settle(),true,"Any usable local buyout in this market suppresses prompt")
scans[scanKey] = {observedAt=current + 30, prices={[9999999]=300}}
equal(settle(),false,"Future data is not usable; previous stable availability is not sticky")
assert(frame.marketPrompt:IsShown(), "A new empty-market episode can offer the scan again")
scans[scanKey] = nil
Auctionator = {Database={db={["9999999"]={m=42}}},API={v1={GetAuctionPriceByItemID=function(_, id)
  return id == 9999999 and 42 or nil
end}}}
equal(settle(),true,"Other items positively quoted in Auctionator's active database count")
assert(not frame.marketPrompt:IsShown(), "Late non-route provider data dismisses an open prompt")
clear()
realm = "Reload test"
equal(settle(), false, "New market starts its own empty episode")
frame.marketPrompt.dismiss:RunScript("OnClick")
frame:Hide()
wow.addon = {}
local reloaded = wow.loadAddon()
SlashCmdList.FOREVERPROFESSIONTRAINER("alchemy")
local freshFrame = ForeverProfessionPlannerFrame
assert(freshFrame ~= frame and not freshFrame.marketPrompt:IsShown(), "Reload retains the previous dismissal")
equal(reloaded.CheckMarketPrices(), false, "Reloaded market remains empty")
print("PASS empty versus partial markets, startup, relevant and unrelated prices, dismiss/reopen and AH-only fallback")
print("PASS four price providers, mixed coverage, age windows, empty providers, AH scan, throttling, interruptions and market isolation")

