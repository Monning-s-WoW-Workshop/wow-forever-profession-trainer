local wow, equal = FPT_TEST, FPT_TEST.equal
local addon = wow.loadAddon()
local faction
UnitFactionGroup = function() return faction end

do
  local price = addon.GetAcquisitionPrice
  equal(price("Engineering", "Rough Blasting Powder"), 0, "Starter recipe costs zero")
  equal(price("Engineering", "Handful of Copper Bolts"), 115, "Recorded Forever trainer fee")
  local powderFee, qualifier = price("Engineering", "Solid Blasting Powder")
  equal(powderFee, 1000, "Fallback fee matches the recipe's spell")
  equal(qualifier, "Est.", "Unobserved trainer fee is marked as an estimate")
  equal(price("Alchemy", "Transmute: Iron to Gold"), 8000, "Scroll costs its own base buy price")
  equal(price("Alchemy", "Transmute: Mithril to Truesilver"), 8000, "Bound vendor scroll")
  equal(price("Blacksmithing", "Imperial Plate Bracers"), nil, "Quest materials belong in the route budget")
  equal(price("Blacksmithing", "Blessed Plate Belt"), 0, "A bound drop has no coin cost")
  equal(select(2, price("Blacksmithing", "Imperial Plate Bracers")), "20 Thorium Bars", "Quest price is its turn-in")
  equal(price("First Aid", "Runecloth Bandage"), 0, "Triage doctor teaches the recipe for free")
  local recipe = "Dazzling Mithril Rapier"
  wow.prices[7993], wow.prices[7944] = 37489, 2
  equal(price("Blacksmithing", recipe), 37489, "Exact tradable world-drop plan, not the blade")
  wow.prices[7993], wow.prices[7944] = nil, nil
  equal(price("Blacksmithing", recipe), nil, "Missing scroll price stays unknown")
  addon.vendorFactions[9304], faction = "Horde", "Alliance"
  wow.prices[9304] = 12345
  equal(price("Alchemy", "Transmute: Iron to Gold"), 12345, "Unavailable faction vendor uses tradable scroll quote")
  faction = "Horde"
  equal(price("Alchemy", "Transmute: Iron to Gold"), 8000, "Accessible vendor uses direct price")
  addon.vendorFactions[9304], wow.prices[9304] = nil, nil

  local spellType = 91
  Enum = Enum or {}
  Enum.TooltipDataType = { Spell = spellType }
  C_Trainer = { GetTrainerType = function() return 2 end }
  local observed = 785
  C_TooltipInfo = { GetTrainerService = function(i)
    return { type = i == 2 and 111 or spellType, id = i == 2 and 3922 or 12585 }
  end }
  GetNumTrainerServices = function() return 3 end
  GetTrainerServiceInfo = function(i) return "Localized service", i == 3 and "used" or "available" end
  GetTrainerServiceCost = function(i) return i == 3 and 0 or observed end
  local redraws = 0
  addon.OnAcquisitionPricesChanged = function() redraws = redraws + 1 end
  wow.broadcast("TRAINER_SHOW")
  wow.broadcast("TRAINER_UPDATE")
  wow.flushTimers()
  equal(price("Engineering", "Solid Blasting Powder"), 785, "Actual discounted trainer price takes precedence")
  equal(price("Engineering", "Handful of Copper Bolts"), 115, "Item tooltip cannot overwrite spell price")
  equal(redraws, 1, "Trainer events coalesce")
  wow.broadcast("TRAINER_UPDATE")
  wow.flushTimers()
  equal(redraws, 1, "Unchanged fees keep current layout")
  observed = 760
  wow.broadcast("TRAINER_UPDATE")
  wow.broadcast("TRAINER_CLOSED")
  wow.flushTimers()
  equal(price("Engineering", "Solid Blasting Powder"), 785, "Closing before sample retains known quote")
end
for _, side in ipairs({"Alliance", "Horde", "Neutral"}) do
  faction = side
  for profession, recipes in pairs(addon.acquisition) do
    for recipe in pairs(recipes) do
      local copper, caption = addon.GetAcquisitionPrice(profession, recipe)
      local record = recipes[recipe]
      if record.tradable and not copper then
        assert(caption and caption:find("No AH quote", 1, true), "Missing market price for " .. recipe)
        local market = { get = function(item)
          equal(item.id, record.patternID, "Price the exact recipe item for " .. recipe)
          return 789
        end }
        equal(addon.GetAcquisitionPrice(profession, recipe, market), 789, "Available market price for " .. recipe)
      elseif record.sourceKind == "quest" then
        assert(caption and caption:match("^%d+ Thorium Bars$"), "Missing turn-in for " .. recipe)
      else
        assert(type(copper) == "number" and copper >= 0, side .. " has no price for " .. recipe)
      end
    end
  end
end
print("PASS starter, recorded and live trainer, faction vendor, tradable auction and bound recipe acquisition prices")

local function checkPin(pin)
  assert(type(pin.name) == "string" and pin.name ~= "" and pin.location ~= "")
  assert(type(pin.mapID) == "number" and pin.mapID > 0)
  assert(pin.x > 0 and pin.x < 100 and pin.y > 0 and pin.y < 100)
  assert(not (pin.waypointLabel or ""):find("spawn", 1, true), "Targeted drop uses the NPC name or dungeon entrance")
end

local count, names, broad, restricted, world = 0, {}, 0, 0, 0
for profession, recipes in pairs(addon.acquisition) do
  for recipe, record in pairs(recipes) do
    count = count + 1
    if record.trainerScope == "broad" then broad = broad + 1 end
    if record.trainerScope == "restricted" then restricted = restricted + 1 end
    if record.sourceKind == "world" then world = world + 1 end
    for _, side in ipairs({"Alliance", "Horde", "Neutral"}) do
      faction = side
      local info = addon.GetAcquisition(profession, recipe)
      equal(info.fromTrainer, record.sourceKind == "trainer", recipe .. " acquisition type")
      assert(info.description and info.shortSource and #info.sources > 0)
      if record.trainerScope == "broad" or record.sourceKind == "world" then
        equal(#info.pins, 0, recipe .. " has no exemplar pin")
        equal(info.trainerName, nil, recipe .. " has no exemplar trainer")
        equal(#info.sources, 1, recipe .. " has one general source")
        local caption = record.trainerScope == "broad" and "From Trainer" or "World drop · Auction House"
        equal(info.sources[1].caption, caption, recipe .. " general source wording")
        assert(not info.description:find("including", 1, true), recipe .. " has no example mob")
      elseif record.trainerScope == "restricted" then
        assert(#info.pins > 0, recipe .. " has a named trainer pin")
      end
      for _, source in ipairs(info.sources) do
        local pin = source.pin
        assert(source.caption and source.caption ~= "")
        if pin then
          checkPin(pin)
          equal(source.caption, pin.caption, "Source and pin match")
          equal(source.faction, pin.faction, "Source and pin faction match")
          assert(info.description:find(pin.name, 1, true), "Unexpected NPC in " .. recipe)
          names[pin.npcID] = true
        end
      end
      for _, pin in ipairs(addon.GetGuidePins(profession)) do checkPin(pin) end
    end
  end
end
local unique = 0
for _ in pairs(names) do unique = unique + 1 end
assert(count >= 193 and unique >= 93 and broad >= 68 and restricted >= 49 and world >= 11, "All shipped sources are exercised")

faction = "Alliance"
local tube = addon.GetAcquisition("Engineering", "Thorium Tube")
equal(#tube.pins, 2, "Both Thorium Tube vendors on Alliance")
equal(tube.pins[2].name, "Kor'gar", "Second vendor")
equal(tube.pins[2].mapID, 2548, "Riverglades")
local doctor = addon.GetAcquisition("First Aid", "Runecloth Bandage")
equal(doctor.trainerName, "Doctor Gustaf VanHowzen", "Triage doctor teaches the bandage")
equal(doctor.fromTrainer, true, "Post-Triage instruction is training")
local imperial = addon.GetAcquisition("Blacksmithing", "Imperial Plate Bracers")
equal(imperial.fromTrainer, false, "Imperial Plate acquisition requires a quest")
equal(imperial.pins[1].name, "Derotain Mudsipper", "Imperial quest giver")
local gloves = addon.GetAcquisition("Blacksmithing", "Officer's Gloves")
equal(#gloves.sources, 2, "Both dungeon sources")
for _, s in ipairs(gloves.sources) do assert(s.pin.waypointLabel:find("entrance")) end
local spurs = addon.GetAcquisition("Blacksmithing", "Mithril Spurs")
assert(spurs.sources[1].caption:find("World drop · Auction House", 1, true))
equal(#spurs.pins, 0, "World-drop plans have no example waypoint")
local broadRecipe = addon.GetAcquisition("Leatherworking", "Fine Leather Belt")
equal(broadRecipe.trainerScope, "broad", "Widely taught despite an explicit recipe trainer list")
local kit = addon.GetAcquisition("Leatherworking", "Heavy Armor Kit")
equal(kit.trainerName, "Telonis", "Restricted exact-spell trainer before skill 150")
equal(addon.GetAcquisition("First Aid", "Silk Bandage").trainerScope, "broad", "Widely taught at skill 150")
equal(#addon.GetAcquisition("Engineering", "Dense Blasting Powder").pins, 2, "Both documented Artisan Engineering trainers")

faction = "Horde"
equal(#addon.GetAcquisition("Engineering", "Thorium Tube").pins, 1, "Horde neutral vendor")
local cuffs = addon.GetAcquisition("Tailoring", "Runecloth Cuffs")
equal(#cuffs.pins, 2, "Vendor and Horde quest")
equal(cuffs.pins[2].name, "Kal'tinzan", "Horde quest NPC")
equal(cuffs.pins[2].mapID, 2482, "Elderwild in Mount Hyjal")

faction = nil
local both = addon.GetAcquisition("First Aid", "Runecloth Bandage")
equal(#both.sources, 2, "Both possible faction doctors")
equal(both.fromTrainer, true, "Neutral player can identify training")
equal(both.trainerName, nil, "Neutral player has no single faction doctor")

-- A trainer can be verified even when a named NPC or position has not been established.
addon.acquisition.Test = { Unknown = { sourceKind = "trainer", source = "Learn from a profession trainer." },
  Partial = { sourceKind = "trainer", alliance = "Train with Doctor Gustaf VanHowzen.",
    horde = "Learn from a profession trainer.", allianceNPCs = {12939} } }
local generic = addon.GetAcquisition("Test", "Unknown")
equal(generic.fromTrainer, true, "Unknown trainer is still a trainer")
equal(generic.trainerName, nil, "No guessed NPC")
equal(#generic.pins, 0, "No guessed waypoint")
local partial = addon.GetAcquisition("Test", "Partial")
equal(#partial.sources, 2, "Keep named and unnamed faction sources")
equal(partial.trainerName, nil, "Unresolved faction stays generic")
equal(partial.sources[2].pin, nil, "Unnamed faction source has no pin")
faction = "Horde"
equal(#addon.GetAcquisition("Test", "Partial").pins, 0, "No other faction pin")
print("PASS " .. count .. " acquisition recipes, " .. unique .. " mapped NPCs, three factions and unnamed trainers")
