local _, addon = ...

local function makeBagReader()
  local getCount = C_Item and C_Item.GetItemCount or GetItemCount
  local counts = {}
  return function(item)
    local key = item.id or item.name
    if counts[key] == nil then counts[key] = getCount and getCount(key, false) or 0 end
    return counts[key]
  end
end

local function useBags(bags, used, item, quantity, vendor, costRoute)
  if not item then return quantity end
  local key = item.id or item.name
  local alreadyUsed = used[key] and used[key].quantity or 0
  local available = math.max(0, bags(item) - alreadyUsed)
  local taken = math.min(quantity, available)
  if taken > 0 then used[key] = { item = item, quantity = alreadyUsed + taken, vendor = vendor } end
  if taken > 0 and costRoute then
    if vendor then
      costRoute.ownedVendorSpend = (costRoute.ownedVendorSpend or 0) + taken * item.price
    else
      costRoute.ownedAuction = costRoute.ownedAuction or {}
      costRoute.ownedAuction[#costRoute.ownedAuction + 1] = { name = item.name, id = item.id, quantity = taken }
    end
  end
  return quantity - taken
end

local function quote(route, market)
  local cost = { missing = {}, available = market.available }
  if route.from and route.from >= route.cap then return cost end
  local gross = route.vendorSpend + (route.ownedVendorSpend or 0)
  local missing = {}
  for _, items in ipairs({ route.auction, route.ownedAuction or {} }) do
    for _, item in ipairs(items) do
      local price = market.get(item)
      if price then
        gross = gross + price * item.quantity
      elseif not missing[item.name] then
        missing[item.name] = true
        cost.missing[#cost.missing + 1] = item.name
      end
    end
  end
  cost.available = market.available
  if #cost.missing == 0 then
    cost.gross, cost.net = gross, gross - route.revenue
  end
  return cost
end

local function mergeItems(base, extra)
  local items, byName = {}, {}
  local function add(item)
    local row = byName[item.name]
    if row then
      row.quantity = row.quantity + item.quantity
      row.keep = row.keep or item.keep
    else
      row = { name = item.name, id = item.id, price = item.price, quantity = item.quantity, keep = item.keep }
      items[#items + 1] = row
      byName[row.name] = row
    end
  end
  for _, item in ipairs(base) do add(item) end
  for _, item in ipairs(extra or {}) do add(item) end
  table.sort(items, function(a, b) return a.name < b.name end)
  return items
end

-- The client tooltip gives 4% per Working Overtime rank but does not specify
-- how it combines with the base chance. As in BootyBayBroker 0.83.1's solver,
-- assume additive percentage points, capped at 100%, with gray still at zero.
function addon.SkillUpChance(skill, yellow, gray, rank)
  if type(skill) ~= "number" or not yellow or not gray then return nil end
  if skill >= gray then return 0 end
  if skill <= yellow then return 1 end
  local bonus = 0.04 * math.max(0, math.min(5, math.floor(tonumber(rank) or 0)))
  return math.min(1, (gray - skill) / (gray - yellow) + bonus)
end

local function expectedCrafts(step, from, to, rank)
  if step.yellow and step.gray and step.to <= step.gray then
    local expected = 0
    for skill = from, to - 1 do
      expected = expected + 1 / addon.SkillUpChance(skill, step.yellow, step.gray, rank)
    end
    return expected
  end
  -- Historical hand-modeled rows without difficulty thresholds.
  return math.max(to - from, (to - from) * step.crafts / (step.to - step.from))
end

local function newSection(from, cap)
  return { from = from, cap = cap, steps = {}, auction = {}, vendor = {}, vendorSpend = 0, revenue = 0 }
end

local function knowsManual(source, item, spell)
  spell = spell or (source.manualRecipes and source.manualRecipes[item])
  if not spell then return false end
  local getRecipeInfo = C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo
  local recipe = getRecipeInfo and getRecipeInfo(spell)
  return (recipe and recipe.learned) or (C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(spell))
end

local buyExtraLeather = { ["Light Leather"] = true, ["Medium Leather"] = true, ["Heavy Leather"] = true }
local keepTools = {
  ["Runed Copper Rod"] = true, ["Runed Silver Rod"] = true, ["Runed Golden Rod"] = true,
  ["Runed Truesilver Rod"] = true, ["Runed Arcanite Rod"] = true,
  ["Arclight Spanner"] = true, ["Gyromatic Micro-Adjustor"] = true,
}

-- Forever trainer services can include both spell and item tooltips. Only
-- spell IDs identify a recipe unambiguously. A used service can report zero.
local trainerFees = {}
local trainerOpen, samplePending
local function sampleTrainer()
  samplePending = false
  if not trainerOpen or not C_Trainer or not C_Trainer.GetTrainerType or C_Trainer.GetTrainerType() ~= 2
    or not C_TooltipInfo or not C_TooltipInfo.GetTrainerService or not Enum or not Enum.TooltipDataType
    or not GetNumTrainerServices or not GetTrainerServiceInfo or not GetTrainerServiceCost then return end
  local changed = false
  for index = 1, GetNumTrainerServices() do
    local _, service = GetTrainerServiceInfo(index)
    if service == "available" or service == "unavailable" then
      local tooltip = C_TooltipInfo.GetTrainerService(index)
      if tooltip and tooltip.type == Enum.TooltipDataType.Spell and tooltip.id then
        local fee = GetTrainerServiceCost(index)
        if type(fee) == "number" and fee >= 0 and trainerFees[tooltip.id] ~= fee then
          trainerFees[tooltip.id], changed = fee, true
        end
      end
    end
  end
  if changed and addon.OnAcquisitionPricesChanged then addon.OnAcquisitionPricesChanged() end
end
local trainerEvents = CreateFrame("Frame")
for _, event in ipairs({"TRAINER_SHOW", "TRAINER_UPDATE", "TRAINER_SERVICE_INFO_NAME_UPDATE", "TRAINER_CLOSED"}) do
  trainerEvents:RegisterEvent(event)
end
trainerEvents:SetScript("OnEvent", function(_, event)
  if event == "TRAINER_CLOSED" then trainerOpen = false; return end
  if event == "TRAINER_SHOW" then trainerOpen = true end
  if trainerOpen and not samplePending then
    samplePending = true
    C_Timer.After(0, sampleTrainer)
  end
end)

-- Acquisition is a separate display value. Purchases of recipe items and quest
-- reagents are already allocated in sectionPlans; do not charge them again.
function addon.GetAcquisitionPrice(profession, recipe, market)
  local record = addon.acquisition[profession] and addon.acquisition[profession][recipe]
  if not record then return end
  if record.sourceKind == "trainer" and trainerFees[record.spellID] ~= nil then return trainerFees[record.spellID] end
  local requiredFaction = record.patternID and addon.vendorFactions[record.patternID]
  if record.learnPrice ~= nil and (not requiredFaction
    or (UnitFactionGroup and UnitFactionGroup("player") == requiredFaction)) then
    return record.learnPrice
  end
  if record.tradable and record.patternID then
    local price = (market or addon.PriceReader()).get({ id = record.patternID })
    if price then return price end
    if record.sourceKind == "world" or record.sourceKind == "drop" then
      return nil, "Free to farm · No AH quote"
    end
    return nil, "No AH quote"
  end
  if record.estimatedTrainerFee then return record.estimatedTrainerFee, "Est." end
  if record.questThorium then return nil, record.questThorium .. " Thorium Bars" end
  if record.sourceKind == "drop" or record.sourceKind == "dungeon" then return 0 end
end

local function recipeDetails(profession, step, crafts, skill, rank)
  local acquisition = addon.acquisition and addon.acquisition[profession] and addon.acquisition[profession][step.recipe]
  local details = { units = {}, crafts = crafts, acquisition = acquisition, fallbackHint = step.fallbackHint, fallbackAt = step.fallbackAt,
    spellID = step.spellID or (acquisition and acquisition.spellID),
    outputID = step.outputID or (acquisition and acquisition.outputID),
    patternID = step.patternID or (acquisition and acquisition.patternID) }
  local green = step.green or (step.yellow and step.gray and math.floor((step.yellow + step.gray) / 2))
  if type(skill) == "number" and green and step.gray and skill >= green and skill < step.gray then
    details.chance = addon.SkillUpChance(skill, step.yellow, step.gray, rank)
  end
  return details
end

local function sectionPlans(base, start, target, preferBuying, bags, used, currentMaximum, options, profession, capture)
  local sections, prices, vendorPrices, heldTools = {}, {}, {}, {}
  local recipes, stock, patterns, allocated, turnIns = {}, {}, {}, {}, {}
  for _, item in ipairs(base.intermediates) do prices[item.name] = item end
  for _, item in ipairs(base.auction) do prices[item.name] = item end
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  for _, item in ipairs(base.vendor) do
    local seller = addon.vendorFactions and addon.vendorFactions[item.id]
    if seller and faction and seller ~= faction then
      prices[item.name] = item
    else
      vendorPrices[item.name] = item
    end
  end
  -- Earlier recipes can supply materials, but the player's previous outputs are unknown.
  for _, step in ipairs(base.steps) do
    if step.from >= start then break end
    recipes[step.outputName or step.recipe] = step
  end

  local section, shopping, currentPoint
  local function prepFor(name)
    if buyExtraLeather[name] then return end
    local recipe = recipes[name] or (base.prep and base.prep[name])
    if recipe then return recipe.mat, recipe.yield, recipe.action end
  end

  local function addStock(name, step, quantity, sellPrice)
    local lots = stock[name] or {}
    lots[#lots + 1] = { step = step, quantity = quantity, sellPrice = sellPrice or 0, section = section }
    stock[name] = lots
  end

  -- Allocate purchased/owned materials to the first row that needs them.
  -- Units supplied by an earlier craft are already charged to that craft.
  local function allocate(details, item, vendor, quantity)
    if not item or quantity <= 0 then return end
    local prior = allocated[item.name] or 0
    local unit = { item = item, quantity = quantity, prior = prior, vendor = vendor }
    if details then details.units[#details.units + 1] = unit end
    if capture and currentPoint >= capture.from then capture.units[#capture.units + 1] = unit end
    allocated[item.name] = prior + quantity
  end

  local function consume(name, remaining, details)
    for _, lot in ipairs(stock[name] or {}) do
      local used = math.min(lot.quantity, remaining)
      if used > 0 then
        lot.quantity = lot.quantity - used
        lot.step.keep = (lot.step.keep or 0) + used
        remaining = remaining - used
      end
      if remaining <= 0 then return end
    end

    local vendor = vendorPrices[name]
    local purchase = vendor or prices[name]
    local needed = remaining
    remaining = useBags(bags, used, purchase, remaining, vendor ~= nil, section)
    allocate(details, purchase, vendor ~= nil, needed - remaining)
    if remaining <= 0 then return end

    if preferBuying and purchase then
      allocate(details, purchase, vendor ~= nil, remaining)
      shopping[name] = (shopping[name] or 0) + remaining
      return
    end
    local ingredients, yield, action = prepFor(name)
    if not ingredients then
      allocate(details, purchase, vendor ~= nil, remaining)
      shopping[name] = (shopping[name] or 0) + remaining
      return
    end
    local crafts = math.ceil(remaining / yield)
    local prepDetails = { units = {}, crafts = crafts, materialsPerCraft = ingredients }
    for material, units in pairs(ingredients) do consume(material, units * crafts, prepDetails) end
    local previous = section.steps[#section.steps]
    local prep
    local caption = action or name
    if previous and previous.prep and not previous.from and previous.recipe == caption then
      previous.crafts = previous.crafts + crafts
      previous.keep = previous.keep + remaining
      previous.details.crafts = previous.crafts
      for _, allocation in ipairs(prepDetails.units) do table.insert(previous.details.units, allocation) end
      prep = previous
    else
      local acquisition = addon.acquisition and addon.acquisition[profession] and addon.acquisition[profession][caption]
      prepDetails.acquisition, prepDetails.spellID = acquisition, acquisition and acquisition.spellID
      prepDetails.outputID = (purchase and purchase.id) or (acquisition and acquisition.outputID)
      prepDetails.patternID = acquisition and acquisition.patternID
      prep = { recipe = caption, item = name, crafts = crafts, prep = true, keep = remaining,
        acquisition = acquisition, details = prepDetails }
      section.steps[#section.steps + 1] = prep
    end
    addStock(name, prep, crafts * yield - remaining, recipes[name] and recipes[name].sellPrice)
  end

  local function acquirePattern(step, spellID)
    local pattern = step.pattern
    if pattern and not patterns[pattern] then
      if not knowsManual(base, pattern, spellID) then consume(pattern, 1) end
      patterns[pattern] = true
    end
  end

  local function prepareTool(name)
    if not name or heldTools[name] then return end
    local tool = assert(base.tools and base.tools[name], "Missing recipe for required tool: " .. name)
    heldTools[name] = true
    if bags(tool) > 0 then return end
    local details = recipeDetails(profession, tool, 1, nil, 0)
    details.materialsPerCraft = tool.mat
    acquirePattern(tool, details.spellID)
    for material, units in pairs(tool.mat) do consume(material, units, details) end
    section.steps[#section.steps + 1] = { recipe = tool.recipe, item = name, crafts = 1, prep = true,
      keep = 1, details = details, acquisition = details.acquisition }
  end

  local boundsList = { { 1, 75 }, { 75, 150 }, { 150, 225 }, { 225, 300 } }
  -- Optional substitutions can begin halfway through a craft on the guide's
  -- main path. Split the accounting period there without resetting its odds.
  if capture then
    for index, bounds in ipairs(boundsList) do
      if bounds[1] < capture.from and capture.from < bounds[2] then
        table.insert(boundsList, index + 1, { capture.from, bounds[2] })
        bounds[2] = capture.from
        break
      end
    end
  end
  local lastRecipe, lastSkill, expectedBatch, roundedBatch
  for _, bounds in ipairs(boundsList) do
    local from, to = math.max(bounds[1], start), math.min(bounds[2], target)
    if to > from then
      currentPoint = from
      section, shopping = newSection(from, to), {}
      sections[#sections + 1] = section
      local rankCap = bounds[1]
      if base.rankMaterials and from == rankCap and (not currentMaximum or currentMaximum <= rankCap) then
        for material, units in pairs(base.rankMaterials[rankCap] or {}) do consume(material, units) end
      end
      for _, step in ipairs(base.steps) do
        if step.from < to and step.to > from then
          local stepFrom, stepTo = math.max(from, step.from), math.min(to, step.to)
          currentPoint = stepFrom
          -- A guide decision or rank boundary can divide a continuous recipe batch.
          -- Allocate the newly required whole crafts to this part of the batch.
          if lastRecipe ~= step.recipe or lastSkill ~= stepFrom then
            expectedBatch, roundedBatch = 0, 0
          end
          expectedBatch = expectedBatch + expectedCrafts(step, stepFrom, stepTo, options.overtimeRank)
          local rounded = math.ceil(expectedBatch - 1e-9)
          local crafts = rounded - roundedBatch
          lastRecipe, lastSkill, roundedBatch = step.recipe, stepTo, rounded
          if crafts > 0 then
            local firstPrep = #section.steps + 1
            local actual = options.actualSkill
            if actual == nil then actual = start end
            local details = recipeDetails(profession, step, crafts, actual, options.overtimeRank)
            local spellID = details.spellID
            prepareTool(step.tool)
            acquirePattern(step, spellID)
            for material, units in pairs(step.mat) do consume(material, units * crafts, details) end
            local turnInKey = spellID or step.recipe
            if step.turnIn and not turnIns[turnInKey] then
              if not knowsManual(base, step.pattern, spellID) then
                for material, units in pairs(step.turnIn) do consume(material, units) end
              end
              turnIns[turnInKey] = true
            end
            for i = firstPrep, #section.steps do
              section.steps[i].from, section.steps[i].to = stepFrom, stepTo
            end
            local row = { from = stepFrom, to = stepTo, recipe = step.recipe, crafts = crafts,
              acquisition = details.acquisition, details = details, fallbackHint = step.fallbackHint, fallbackAt = step.fallbackAt }
            if keepTools[step.recipe] then row.keep = crafts end
            local output = step.outputName or step.recipe
            local produced = crafts * step.yield
            if base.tools and base.tools[output] and not heldTools[output] then
              -- One reusable tool stays in the bags through every later use.
              heldTools[output] = true
              if bags(base.tools[output]) == 0 then
                row.keep = math.max(1, row.keep or 0)
                produced = produced - 1
              end
            end
            addStock(output, row, produced, step.sellPrice)
            recipes[output] = step
            section.steps[#section.steps + 1] = row
          end
        end
      end
      currentPoint = from
      local hammer = vendorPrices["Blacksmith Hammer"]
      if from == 1 and hammer then consume(hammer.name, 1) end
      for name, quantity in pairs(shopping) do
        local item = vendorPrices[name] or prices[name]
        assert(item, "Missing shopping-list item: " .. name)
        local count = math.ceil(quantity - 1e-9)
        local row = { name = name, id = item.id, price = item.price, quantity = count }
        if name == "Blacksmith Hammer" then row.keep = count end
        if vendorPrices[name] then
          section.vendor[#section.vendor + 1] = row
          section.vendorSpend = section.vendorSpend + count * row.price
        else
          section.auction[#section.auction + 1] = row
        end
      end
      section.auction = mergeItems(section.auction)
      section.vendor = mergeItems(section.vendor)
    end
    if to == target then break end
  end
  for name, lots in pairs(stock) do
    if not keepTools[name] then
      for _, lot in ipairs(lots) do
        lot.section.revenue = lot.section.revenue + math.floor(lot.quantity + 1e-9) * lot.sellPrice
      end
    end
  end
  return sections
end

local function shoppingProgress(purchases, matsInUse, bags)
  local rows = mergeItems(purchases, matsInUse)
  local needed = {}
  for _, item in ipairs(purchases) do needed[item.name] = item.quantity end
  for _, row in ipairs(rows) do
    row.inBags = bags(row)
    row.remaining = needed[row.name] or 0
    -- A bought stack can cover the last fraction of a planned reagent.
    row.quantity = math.ceil(row.quantity - 1e-9)
  end
  return rows
end

local function shoppingQuote(plan, market)
  local vendorValue, ownedValue = 0, 0
  for _, item in ipairs(plan.shoppingVendor) do
    vendorValue = vendorValue + item.quantity * item.price
    ownedValue = ownedValue + math.min(item.quantity, item.inBags) * item.price
  end
  local cost = quote({ from = plan.from, cap = plan.cap, auction = plan.shoppingAuction,
    vendorSpend = vendorValue, revenue = plan.revenue }, market)
  if cost.gross then
    for _, item in ipairs(plan.shoppingAuction) do
      ownedValue = ownedValue + math.min(item.quantity, item.inBags) * market.get(item)
    end
    cost.owned, cost.toBuy = ownedValue, cost.gross - ownedValue
  elseif plan.from < plan.cap then
    local remaining = vendorValue - ownedValue
    for _, item in ipairs(plan.shoppingAuction) do
      if item.remaining > 0 then
        local price = market.get(item)
        if not price then return cost end
        remaining = remaining + item.remaining * price
      end
    end
    cost.toBuy = remaining
  end
  return cost
end

local function priceRow(details, market, bags)
  local gross, toBuy, missing, unknownPurchase = 0, 0, {}, false
  for _, allocation in ipairs(details.units) do
    local item, needed = allocation.item, allocation.quantity
    local owned = math.max(0, bags(item) - allocation.prior)
    local price = allocation.vendor and item.price or market.get(item)
    if details.materialsPerCraft then allocation.unitPrice = price end
    if price then
      gross = gross + price * needed
      toBuy = toBuy + price * math.max(0, needed - owned)
    else
      missing[item.name] = true
      if needed > owned then unknownPurchase = true end
    end
  end
  details.missing = {}
  for name in pairs(missing) do table.insert(details.missing, name) end
  table.sort(details.missing)
  details.materialCost = not next(missing) and gross or nil
  details.toBuy = not unknownPurchase and toBuy or nil
  details.remainingCost = details.toBuy
end

-- Previously crafted intermediates supply the first casts in a prep batch.
-- Only units not already charged on earlier rows can contribute to its cost.
function addon.RemainingPrepCost(step, made)
  local detail = step.details
  local remaining = math.max(0, step.crafts - (made or 0))
  if remaining == 0 then return 0 end
  if not detail then return nil end
  if remaining == step.crafts then return detail.materialCost end
  if not detail.materialsPerCraft then return nil end
  local charged, cost = {}, 0
  for _, unit in ipairs(detail.units) do
    local name = unit.item.name
    local maximum = remaining * (detail.materialsPerCraft[name] or 0)
    local count = math.min(unit.quantity, maximum - (charged[name] or 0))
    if count > 0 then
      if not unit.unitPrice then return nil end
      cost = cost + count * unit.unitPrice
      charged[name] = (charged[name] or 0) + count
    end
  end
  return cost
end

local function priceRows(rows, market, bags)
  for _, row in ipairs(rows) do
    if row.details then priceRow(row.details, market, bags) end
    if row.choice then
      for _, detail in pairs(row.choice.details) do
        if detail ~= row.details then priceRow(detail, market, bags) end
      end
    end
  end
end

local function buildPlan(profession, source, start, cap, market, bags, preferBuying, currentMaximum, options)
  local used = {}
  options = options or {}
  local sections = sectionPlans(source, start, cap, preferBuying, bags, used, currentMaximum, options, profession.name)
  local plan = newSection(start, cap)
  plan.source, plan.options = source, options
  plan.name, plan.url, plan.notes, plan.sections = profession.name, source.url or profession.url, source.notes, sections
  for _, section in ipairs(sections) do
    section.name, section.url = plan.name, plan.url
    section.cost = quote(section, market)
    for _, step in ipairs(section.steps) do plan.steps[#plan.steps + 1] = step end
    plan.auction = mergeItems(plan.auction, section.auction)
    plan.vendor = mergeItems(plan.vendor, section.vendor)
    plan.vendorSpend = plan.vendorSpend + section.vendorSpend
    plan.revenue = plan.revenue + section.revenue
  end
  local ownedAuction, ownedVendor = {}, {}
  for _, entry in pairs(used) do
    local rows = entry.vendor and ownedVendor or ownedAuction
    local item = entry.item
    rows[#rows + 1] = { name = item.name, id = item.id, price = item.price, quantity = entry.quantity, keep = item.name == "Blacksmith Hammer" }
  end
  plan.shoppingAuction = shoppingProgress(plan.auction, ownedAuction, bags)
  plan.shoppingVendor = shoppingProgress(plan.vendor, ownedVendor, bags)
  plan.cost = shoppingQuote(plan, market)
  priceRows(plan.steps, market, bags)
  return plan
end

local function copy(record)
  local result = {}
  for key, value in pairs(record) do result[key] = value end
  return result
end

local function appendRange(destination, steps, first, last)
  for _, step in ipairs(steps) do
    local from, to = math.max(step.from, first), math.min(step.to, last)
    if from < to then
      local row = copy(step)
      row.from, row.to, row.choice = from, to, nil
      destination[#destination + 1] = row
    end
  end
end

local function covers(steps, recipe, first, last)
  local cursor = first
  for _, step in ipairs(steps) do
    if step.to > cursor and step.from <= cursor and step.recipe == recipe then
      cursor = step.to
      if cursor >= last then return true end
    end
  end
  return false
end

local function optionCovers(option, recipe, first, last)
  if covers(option.steps, recipe, first, last) then return true end
  for _, nested in ipairs(option.groups or {}) do
    if first >= nested.from and last <= nested.to then
      for _, child in ipairs(nested.options) do
        if optionCovers(child, recipe, first, last) then return true end
      end
    end
  end
  return false
end

-- The old format stored one recipe name per small range. Keep just enough
-- of that format to compare a saved route with the guide's named paths.
local function legacySteps(source, choices, potionSteps)
  local rows = {}
  for _, primary in ipairs(source.steps) do
    local row = primary
    for id, alternatives in pairs(source.choices or {}) do
      local options = alternatives.recipe and { alternatives } or alternatives
      if primary.from == options[1].from and primary.to == options[1].to then
        local requested = choices[id]
        if not requested and id:match("^tailor%-2[89]") then requested = choices["tailor-finish"] end
        if not requested then
          for _, preset in ipairs(potionSteps or {}) do
            if primary.from >= preset.from and primary.to <= preset.to then requested = preset.recipe; break end
          end
        end
        for _, option in ipairs(options) do
          if requested == option.recipe then row = option; break end
        end
        row = copy(row)
        row.legacyID = id
        break
      end
    end
    rows[#rows + 1] = row
  end
  return rows
end

local function legacyPath(group, legacy, choices, first, last, options)
  local requested = {}
  for _, row in ipairs(legacy) do
    local id = row.legacyID
    if id and row.from < last and row.to > first then
      local value = choices[id]
      if not value and id:match("^tailor%-2[89]") then value = choices["tailor-finish"] end
      if value == row.recipe then
        local applicable = row.from < options[1].to
        for _, option in ipairs(options) do
          if optionCovers(option, value, math.max(first, row.from), math.min(last, row.to)) then applicable = true end
        end
        if applicable then requested[#requested + 1] = row end
      end
    end
  end
  if #requested == 0 then return end
  if choices.potions then
    requested = {}
    for _, row in ipairs(legacy) do
      if row.from < last and row.to > first then requested[#requested + 1] = row end
    end
  end
  for _, option in ipairs(options) do
    local matches = true
    for _, row in ipairs(requested) do
      if not optionCovers(option, row.recipe, math.max(first, row.from), math.min(last, row.to)) then
        matches = false
        break
      end
    end
    if matches then return option end
  end
end

local function knowsOption(source, profession, option)
  local step = option.steps[1]
  if option.requiresRecipe then
    step = addon.GetAcquisition(profession, option.requiresRecipe)
    if not step then return false end
  end
  return knowsManual(source, step.pattern, step.spellID)
    or (step.patternID and C_Item and C_Item.GetItemCount and C_Item.GetItemCount(step.patternID, false) > 0) or false
end

local function recipeEligibility(source, profession)
  local eligibility = {}
  local function visit(groups)
    for _, group in ipairs(groups or {}) do
      for _, option in ipairs(group.options) do
        if group.knownOnly or option.knownOnly or option.requiresRecipe then
          eligibility[option] = knowsOption(source, profession, option)
        end
        visit(option.groups)
      end
    end
  end
  visit(source.pathGroups)
  visit(source.optionalPathGroups)
  return eligibility
end

function addon.PathAvailabilityChanged(plan)
  local count = C_Item and C_Item.GetItemCount or GetItemCount
  for id, owned in pairs(plan.ownedTools or {}) do
    if (count and count(id, false) > 0 or false) ~= owned then return true end
  end
  for option, known in pairs(plan.source.eligibility or {}) do
    if option.to > plan.from and option.from < plan.cap and knowsOption(plan.source, plan.name, option) ~= known then return true end
  end
  return false
end

local function baselineOption(steps, group)
  local first, several
  for _, step in ipairs(steps) do
    if step.to > group.from and step.from < group.to then
      if first and step.recipe ~= first then several = true; break end
      first = step.recipe
    end
  end
  return { id = "guide", name = not several and first or "Continue guide recipes", iconRecipe = first,
    from = group.from, to = group.to, steps = steps }
end

local function expandPaths(source, choices, potionSteps, start, cap, picks, legacy, eligibility, dependentEnds)
  local result = copy(source)
  result.steps, result.pathBlocks, result.selectedPaths, result.eligibility = {}, {}, {}, eligibility
  result.raw, result.choiceInputs, result.potionSteps, result.picks = source, choices, potionSteps, picks
  result.blocksByID = {}
  local function choose(group, options, first, last, nextDefault)
    for _, option in ipairs(options) do
      if option.id == choices[group.id] then return option, true end
    end
    local previous = legacyPath(group, legacy, choices, first, last, options)
    if previous then return previous, true end
    for _, option in ipairs(options) do
      if potionSteps and option.potion then return option, true end
    end
    for _, option in ipairs(options) do
      if nextDefault and nextDefault.group == group.id and nextDefault.option == option.id then return option end
    end
    return options[1], group.fallbackOnly
  end
  local function record(group, selected, options, first, last, parentID, preferred)
    local block = { group = group, selected = selected, from = first, to = last, parentID = parentID, options = options }
    block.preferred, block.dependentEnd = preferred, dependentEnds[group.id]
    result.blocksByID[group.id] = block
    result.pathBlocks[#result.pathBlocks + 1] = block
    result.selectedPaths[group.id] = selected.id
    return block
  end
  local function expand(steps, groups, first, last, parentID)
    local cursor, nextDefault = first, nil
    for _, group in ipairs(groups or {}) do
      local required = group.requiresPath
      if group.to > first and group.from < last
        and (not required or result.selectedPaths[required.group] == required.option) then
        appendRange(result.steps, steps, cursor, math.min(last, group.from))
        local entry = math.max(cursor, group.from)
        local options = {}
        for _, option in ipairs(group.options) do
          if eligibility[option] ~= false and (not option.savedOnly or choices[group.id] == option.id) then
            options[#options + 1] = option
          end
        end
        local selected, locked = choose(group, options, entry, math.min(last, group.to), nextDefault)
        local preferred = locked and selected.id
        for _, option in ipairs(options) do
          if picks[group.id] == option.id then selected = option; break end
        end
        local exit = math.min(last, selected.to)
        record(group, selected, options, entry, exit, parentID, preferred)
        expand(selected.steps, selected.groups, entry, exit, group.id)
        cursor, nextDefault = exit, selected.nextDefault
      end
    end
    appendRange(result.steps, steps, cursor, last)
  end
  expand(source.steps, source.pathGroups, 1, 300)
  for _, group in ipairs(source.optionalPathGroups or {}) do
    local guide = baselineOption(result.steps, group)
    local options, selected = { guide }, guide
    local locked = choices[group.id] == guide.id
    for _, option in ipairs(group.options) do
      if option.to > start and option.from < cap and eligibility[option] ~= false then
        options[#options + 1] = option
        if choices[group.id] == option.id then locked, selected = true, option end
      end
    end
    if #options > 1 then
      for _, option in ipairs(options) do
        if picks[group.id] == option.id then selected = option; break end
      end
      record(group, selected, options, group.from, group.to, nil, locked and choices[group.id])
      if selected ~= guide then
        local overlaid = {}
        appendRange(overlaid, result.steps, 1, selected.from)
        appendRange(overlaid, selected.steps, selected.from, selected.to)
        appendRange(overlaid, result.steps, selected.to, 300)
        result.steps = overlaid
      end
    end
  end
  return result
end

local function horizon(block, cap)
  local last = math.max(block.to, block.dependentEnd or 0)
  for _, option in ipairs(block.options) do last = math.max(last, option.to) end
  return math.min(cap, last)
end

-- Price each candidate over the same remaining skill interval, including any
-- handoff into the next chapter. Replaying the prefix gives both paths the same
-- prior bag allocations, learned plans, crafted stock and one-time turn-ins.
local function remainingScript(sections, first, units, bags)
  local parts, items, lastRecipe, lastTo, count, start = {}, {}, nil, nil, 0, nil
  local function finish()
    if lastRecipe then parts[#parts + 1] = start .. "-" .. lastTo .. ":" .. lastRecipe .. "*" .. count end
  end
  for _, section in ipairs(sections) do
    for _, row in ipairs(section.steps) do
      if row.from >= first then
        local recipe = (row.prep and "prep" or "") .. (row.details.spellID or row.recipe)
        if lastRecipe ~= recipe or lastTo ~= row.from then
          finish()
          start, count = row.from, 0
        end
        lastRecipe, lastTo, count = recipe, row.to, count + row.crafts
      end
    end
  end
  finish()
  for _, unit in ipairs(units) do
    local id = (unit.vendor and "vendor" or "auction") .. (unit.item.id or unit.item.name)
    local total = items[id] or { required = 0, purchase = 0 }
    total.required = total.required + unit.quantity
    total.purchase = total.purchase + math.max(0, unit.quantity - math.max(0, bags(unit.item) - unit.prior))
    items[id] = total
  end
  local amounts = {}
  for id, total in pairs(items) do amounts[#amounts + 1] = id .. "*" .. total.required .. "/" .. total.purchase end
  table.sort(amounts)
  return table.concat(parts, ",") .. ";" .. table.concat(amounts, ",")
end

local function pathQuote(context, candidate, block, option, market, bags, compare)
  local first = math.max(context.from, block.from)
  local last = horizon(block, context.cap)
  local preview = {}
  appendRange(preview, candidate.steps, block.from, last)
  local active = preview[#preview] or option.steps[1]
  for _, row in ipairs(preview) do
    if row.to > first then active = row; break end
  end
  if block.group.optional and option.id ~= "guide" then active = option.steps[1] end
  local actual = context.options.actualSkill
  if actual == nil then actual = context.from end
  local detail = recipeDetails(context.name, active, 0, actual, context.options.overtimeRank)
  detail.id, detail.name, detail.description, detail.iconRecipe = option.id, option.name, option.description, option.iconRecipe
  detail.from, detail.to, detail.recipe, detail.steps = math.max(block.from, option.from), math.min(context.cap, option.to), active.recipe, preview
  detail.comparisonFrom, detail.comparisonTo = first, last
  local sections = sectionPlans(candidate, context.from, last, context.preferBuying, bags, {},
    context.currentMaximum, context.options, context.name, { from = first, units = detail.units })
  for _, section in ipairs(sections) do
    for _, row in ipairs(section.steps) do
      if row.from >= first then
        detail.crafts = detail.crafts + row.crafts
      end
    end
  end
  priceRow(detail, market, bags)
  return detail, compare and remainingScript(sections, first, detail.units, bags)
end

local function follows(block, option, other, last)
  local required = other.group.requiresPath
  return other.parentID == block.group.id or (required and required.group == block.group.id)
    or (other.parentID == block.parentID and not other.group.optional
      and other.group.from > block.group.from and other.from < last and other.from >= option.to)
end

local function planGuide(profession, choices, context, market, bags)
  local raw = profession.full
  choices = copy(choices or {})
  if profession.name == "Enchanting" and not choices["enchant-finish"] then
    local early, late = choices["enchant-275"], choices["enchant-295"]
    if early == "shields" and late == "oil" then
      -- Preserve this explicitly saved combination without adding a fourth recommendation.
      choices["enchant-finish"] = "shields-then-oil"
    elseif early == "shields" then
      choices["enchant-finish"] = "shields"
    elseif late == "oil" then
      choices["enchant-finish"] = "oil"
    elseif early == "oil" or late == "shields" then
      choices["enchant-finish"] = "oil-then-shields"
    end
  end
  local preset = choices.potions and profession.potionSteps
  local eligibility = recipeEligibility(raw, profession.name)
  local legacyChoices = copy(choices)
  for option, known in pairs(eligibility) do
    if not known then
      for id, pick in pairs(legacyChoices) do
        if pick == option.steps[1].recipe then legacyChoices[id] = nil end
      end
    end
  end
  local legacy = next(legacyChoices) and legacySteps(raw, legacyChoices, preset) or {}
  local dependentEnds = {}
  local function collectEnds(groups)
    for index = #(groups or {}), 1, -1 do
      local group = groups[index]
      for _, option in ipairs(group.options) do collectEnds(option.groups) end
      if group.requiresPath then
        local parent = group.requiresPath.group
        dependentEnds[parent] = math.max(dependentEnds[parent] or 0, dependentEnds[group.id] or 0, group.to)
      end
    end
  end
  collectEnds(raw.pathGroups)
  local function expand(picks)
    return expandPaths(raw, choices, preset, context.from, context.cap, picks, legacy, eligibility, dependentEnds)
  end
  local source = expand({})
  local watch = { prices = {}, bags = {} }
  local observedMarket = { get = function(item)
    local value = market.get(item)
    if item.id then watch.prices[item.id] = value or false end
    return value
  end }
  local function observedBags(item)
    local value = bags(item)
    watch.bags[item.id or item.name] = value
    return value
  end
  local function visible(block)
    local standard = block.group.options[1].id
    return (not block.group.fallbackOnly or block.selected.id ~= standard)
      and block.from < context.cap and horizon(block, context.cap) > context.from
  end
  -- Two parents that currently recommend the same craft can still open
  -- different child choices. Compare the possible remaining recipe sequences,
  -- including eligible children and variable handoffs, before combining them.
  local evaluate
  local function effectivePaths(candidate, block, candidateScript, fixedPicks)
    local first, last = math.max(context.from, block.from), horizon(block, context.cap)
    local visited, paths = copy(fixedPicks), {}
    local function collect(state)
      for _, other in ipairs(state.pathBlocks) do
        local id = other.group.id
        if not other.group.fallbackOnly and not visited[id] and other.from < last and horizon(other, last) > first then
          local related = false
          for ancestor in pairs(visited) do
            local parent = state.blocksByID[ancestor]
            if parent and follows(parent, parent.selected, other, last) then related = true; break end
          end
          if related then
            visited[id] = true
            -- A third, hidden child is not a selectable difference between two
            -- otherwise identical parent paths.
            local _, ranked = evaluate(state, other)
            for _, entry in ipairs(ranked) do collect(entry.source) end
            visited[id] = nil
            return
          end
        end
      end
      local script = candidateScript
      if state ~= candidate then
        local capture = { from = first, units = {} }
        local sections = sectionPlans(state, context.from, last, context.preferBuying, observedBags, {},
          context.currentMaximum, context.options, context.name, capture)
        script = remainingScript(sections, first, capture.units, observedBags)
      end
      paths[script] = true
    end
    collect(candidate)
    local sorted = {}
    for path in pairs(paths) do sorted[#sorted + 1] = path end
    table.sort(sorted)
    return table.concat(sorted, "|")
  end
  local function startedOption(block)
    if block.from <= context.from and horizon(block, context.cap) > context.from then
      return context.startedPaths[block.group.id]
    end
  end
  local function cheaper(a, b)
    local aCost, bCost = a.detail.toBuy, b.detail.toBuy
    if aCost == bCost then return a.order < b.order end
    return aCost ~= nil and (bCost == nil or aCost < bCost)
  end
  local function preferred(entry, other)
    if entry.preference ~= other.preference then return entry.preference > other.preference end
    if entry.detail.toBuy ~= other.detail.toBuy then return cheaper(entry, other) end
    return entry.started > other.started
  end
  local function addDistinct(ranked, groups, block, entry)
    local variants = groups[entry.script] or {}
    local key
    for _, variant in ipairs(variants) do
      key = key or effectivePaths(entry.source, block, entry.script, entry.detail.picks)
      local prior = variant.entry
      variant.key = variant.key or effectivePaths(prior.source, block, prior.script, prior.detail.picks)
      if key == variant.key then
        if preferred(entry, prior) then
          entry.order = prior.order
          ranked[variant.position], variant.entry = entry, entry
        end
        return
      end
    end
    ranked[#ranked + 1] = entry
    variants[#variants + 1] = { position = #ranked, entry = entry, key = key }
    groups[entry.script] = variants
  end
  local function withPick(state, id, value)
    if state.selectedPaths[id] == value then return state end
    local picks = copy(state.picks)
    picks[id] = value
    return expand(picks)
  end
  -- A child starting with its parent is the actual recipe decision. Keep both
  -- saved IDs, but offer its individual recipes directly on the parent card.
  local function leaves(state, id, option, key, fixed, visit)
    local parent = state.blocksByID[id]
    for _, child in ipairs(option.groups or {}) do
      local block = state.blocksByID[child.id]
      if child.from == parent.group.from and block and block.to > context.from then
        for _, sub in ipairs(block.options) do
          local picks = copy(fixed)
          picks[child.id] = sub.id
          leaves(withPick(state, child.id, sub.id), child.id, sub, key .. "/" .. sub.id, picks, visit)
        end
        return
      end
    end
    visit(state, option, key, fixed)
  end
  function evaluate(base, block, menu)
    if not block or not visible(block) then return base, {} end
    local ranked, equivalent, order, hasChildren = {}, {}, 0, false
    if #block.options > 1 then watch.active = true end
    local last = horizon(block, context.cap)
    for _, option in ipairs(block.options) do
      local family, duplicates = {}, {}
      local id = block.group.id
      leaves(withPick(base, id, option.id), id, option, option.id, { [id] = option.id },
        function(candidate, label, key, fixed)
          order = order + 1
          if key ~= option.id then hasChildren = true end
          -- Replay subsequent stages without reselecting a recipe this card
          -- fixes. Quote all leaves through the parent's common endpoint.
          for _, other in ipairs(candidate.pathBlocks) do
            if not fixed[other.group.id] then
              for ancestor in pairs(fixed) do
                local owner = candidate.blocksByID[ancestor]
                if owner and follows(owner, owner.selected, other, last) then
                  candidate = evaluate(candidate, candidate.blocksByID[other.group.id])
                  break
                end
              end
            end
          end
          local detail, script = pathQuote(context, candidate, block, option, observedMarket, observedBags, true)
          detail.id, detail.name, detail.iconRecipe, detail.picks = key, label.name, label.iconRecipe, fixed
          local breakpoint = block.group.recipeSwitchAt
          if breakpoint and (detail.comparisonTo <= breakpoint or detail.comparisonFrom >= breakpoint) then
            -- This target or starting skill removes the switch. Identify the actual finishing recipe.
            local recipe = detail.steps[#detail.steps].recipe
            detail.name, detail.iconRecipe = recipe, recipe
          end
          local preference, started, manualMismatch, startedMismatch = 0, 0, false, false
          for groupID, pick in pairs(fixed) do
            local rawBlock = candidate.blocksByID[groupID]
            local committed = startedOption(rawBlock)
            if rawBlock.preferred then
              if rawBlock.preferred == pick then preference = preference + 1 else manualMismatch = true end
            end
            if committed then
              if committed == pick then started = started + 1 else startedMismatch = true end
            end
          end
          if manualMismatch then preference = 0 end
          if startedMismatch then started = 0 end
          local entry = { source = candidate, detail = detail, script = script, order = order,
            preference = preference, started = started }
          addDistinct(family, duplicates, block, entry)
        end)
      table.sort(family, cheaper)
      for index = 1, math.min(2, #family) do addDistinct(ranked, equivalent, block, family[index]) end
    end
    table.sort(ranked, cheaper)
    local limit = block.group.visibleLimit or (hasChildren and #ranked or 2)
    for index = #ranked, limit + 1, -1 do ranked[index] = nil end
    local selected = ranked[1]
    for index, entry in ipairs(ranked) do
      if preferred(entry, selected) then selected = entry end
      if menu then
        menu.options[index] = entry.detail.id
        menu.details[entry.detail.id] = entry.detail
      end
    end
    if menu then menu.selected = selected.detail.id end
    return selected.source, ranked
  end
  local function selectMain()
    for _, group in ipairs(raw.pathGroups) do
      local block = source.blocksByID[group.id]
      if block then source = evaluate(source, block, false) end
    end
  end
  selectMain()
  -- An optional owned recipe can replace steps across several main chapters.
  -- Recheck those chapters with the chosen substitution in effect.
  local overlaid = false
  for _, group in ipairs(raw.optionalPathGroups or {}) do
    local block = source.blocksByID[group.id]
    if block then
      source = evaluate(source, block, false)
      if source.selectedPaths[group.id] ~= "guide" then overlaid = true end
    end
  end
  if overlaid then selectMain() end
  -- Headings name the authored paths in order. Prices decide which paths make
  -- the menu and which is selected, independently of where their tabs appear.
  local function alignChoiceHeadings(menu, group)
    local left, right = (group.name or ""):match("^(.-) or (.+)$")
    if not left then return end
    local headings = {}
    for part in left:gmatch("[^,]+") do
      headings[#headings + 1] = part:match("^%s*(.-)%s*$")
    end
    headings[#headings + 1] = right
    if #headings ~= #group.options then return end
    local ordered = {}
    for i, option in ipairs(group.options) do
      for _, id in ipairs(menu.options) do
        local detail = menu.details[id]
        if detail.picks[group.id] == option.id then
          detail.heading = headings[i]
          ordered[#ordered + 1] = id
        end
      end
    end
    if #ordered == #menu.options then
      menu.options, menu.hasHeadings = ordered, true
    end
  end
  local function selectors()
    local result = {}
    for order, block in ipairs(source.pathBlocks) do
      local parent = block.parentID and source.blocksByID[block.parentID]
      if visible(block) and not (parent and parent.group.from == block.group.from) then
        local menu = { id = block.group.id, name = block.group.name, selected = block.selected.id,
          optional = block.group.optional, parentGroup = block.parentID, options = {}, details = {} }
        evaluate(source, block, menu)
        if #menu.options > 1 then
          alignChoiceHeadings(menu, block.group)
          result[#result + 1] = { pathSelector = true, from = block.from, to = horizon(block, context.cap),
            choice = menu, order = order }
        end
      end
    end
    table.sort(result, function(a, b)
      if a.from == b.from then return a.order < b.order end
      return a.from < b.from
    end)
    return result
  end
  return source, selectors, watch
end

function addon.AutomaticPathsChanged(plan, pricesChanged)
  local watch = plan.decisionInputs
  if not watch or not watch.active then return false end
  if pricesChanged then
    local market = addon.PriceReader()
    for id, previous in pairs(watch.prices) do
      if (market.get({ id = id }) or false) ~= previous then return true end
    end
  else
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    for key, previous in pairs(watch.bags) do
      if (count and count(key, false) or 0) ~= previous then return true end
    end
  end
  return false
end

function addon.GetPlan(index, target, preferBuying, currentSkill, pinnedPlan, skipWool, currentMaximum, choices, anchorSkill, options)
  local profession = addon.routes[index]
  local maximum = 300
  local cap = math.min(maximum, math.max(1, math.floor(target or maximum)))
  local start = math.max(1, math.floor(currentSkill or 1))
  if not options and pinnedPlan then
    local previous = pinnedPlan.options or {}
    options = { source = previous.source, overtimeRank = previous.overtimeRank }
    if previous.actualSkill == false then options.actualSkill = false end
  end
  options = copy(options or {})
  if options.overtimeRank == nil then options.overtimeRank = addon.GetOvertimeRank() end
  local market, bags = addon.PriceReader(), makeBagReader()
  local started = (pinnedPlan and pinnedPlan.startedPaths) or options.startedPaths or {}
  local source, selectors, watch = profession.full
  if pinnedPlan and (options.freezePaths or not pinnedPlan.source.raw) then
    source = pinnedPlan.source
  elseif source.pathGroups then
    local inputs = pinnedPlan and pinnedPlan.source.choiceInputs or choices
    source, selectors, watch = planGuide(profession, inputs,
      { from = start, cap = cap, name = profession.name, preferBuying = preferBuying, currentMaximum = currentMaximum,
        options = options, startedPaths = started }, market, bags)
  end
  local plan = buildPlan(profession, source, start, cap, market, bags, preferBuying, currentMaximum, options)
  plan.makeSelectors, plan.decisionInputs, plan.startedPaths = selectors, watch, {}
  if source.tools then
    plan.ownedTools = {}
    for _, tool in pairs(source.tools) do plan.ownedTools[tool.id] = bags(tool) > 0 end
  end
  for id, option in pairs(started) do
    local block = source.blocksByID and source.blocksByID[id]
    if block and block.selected.id == option and block.from <= start and horizon(block, cap) > start then
      plan.startedPaths[id] = option
    end
  end
  plan.missingPrices = market.missing
  return plan
end

function addon.RefreshShopping(plan)
  local bags = makeBagReader()
  if plan.source.manualRecipes then
    for i = #plan.shoppingVendor, 1, -1 do
      if knowsManual(plan.source, plan.shoppingVendor[i].name) then table.remove(plan.shoppingVendor, i) end
    end
  end
  local function refresh(rows)
    local purchases = {}
    for _, row in ipairs(rows) do
      row.inBags = bags(row)
      row.remaining = math.max(0, row.quantity - row.inBags)
      if row.remaining > 0 then
        purchases[#purchases + 1] = { name = row.name, id = row.id, price = row.price,
          quantity = row.remaining, keep = row.keep }
      end
    end
    return purchases
  end
  plan.auction, plan.vendor = refresh(plan.shoppingAuction), refresh(plan.shoppingVendor)
  plan.vendorSpend = 0
  for _, item in ipairs(plan.vendor) do plan.vendorSpend = plan.vendorSpend + item.quantity * item.price end
  local market = addon.PriceReader()
  plan.cost = shoppingQuote(plan, market)
  priceRows(plan.steps, market, bags)
  if plan.displaySteps then priceRows(plan.displaySteps, market, bags) end
  plan.displayedPrices = market.values
end

-- Poll only items that can change this guide, including alternatives outside the visible tabs.
function addon.PlanPricesChanged(plan)
  local market = addon.PriceReader()
  local function changed(prices)
    for id, previous in pairs(prices or {}) do
      if (market.get({ id = id }) or false) ~= previous then return true end
    end
    return false
  end
  local decisions = plan.decisionInputs
  return changed(plan.displayedPrices) or (decisions and decisions.active and changed(decisions.prices))
end

function addon.GetGuideSteps(index, plan, hideSelectors)
  local steps = {}
  local rangeStarts = {}
  if plan.makeSelectors then
    plan.selectors = plan.makeSelectors()
    plan.makeSelectors = nil
  end
  local selectors = not hideSelectors and plan.selectors
  local nextSelector = 1
  local function addStep(step, from)
    from = from or step.from
    while selectors and selectors[nextSelector] and selectors[nextSelector].from < step.to do
      steps[#steps + 1] = selectors[nextSelector]
      nextSelector = nextSelector + 1
    end
    local previous = steps[#steps]
    if previous and not previous.prep and not step.prep and not previous.pathSelector
      and previous.recipe == step.recipe and previous.to == from then
      if previous.to <= plan.from and step.to > plan.from then
        -- Keep the full skill range when resuming, with counts from the remaining plan.
        previous.crafts, previous.keep, previous.details = step.crafts, step.keep, step.details
      else
        previous.crafts = previous.crafts + step.crafts
        local combined = {}
        for k, value in pairs(step.details) do combined[k] = value end
        combined.crafts, combined.units = previous.crafts, {}
        for _, part in ipairs({ previous.details, step.details }) do
          for _, allocation in ipairs(part.units) do table.insert(combined.units, allocation) end
        end
        previous.details = combined
        if step.keep then previous.keep = (previous.keep or 0) + step.keep end
      end
      previous.to = step.to
      previous.fallbackHint = step.fallbackHint or previous.fallbackHint
      previous.fallbackAt = step.fallbackAt or previous.fallbackAt
      previous.details.fallbackHint, previous.details.fallbackAt = previous.fallbackHint, previous.fallbackAt
    else
      local row = {}
      for key, value in pairs(step) do row[key] = value end
      row.from = from
      steps[#steps + 1] = row
    end
  end

  if plan.from > 1 then
    -- Reconstruct earlier rows without assuming the player still owns those materials.
    local historyOptions = { actualSkill = plan.options.actualSkill, overtimeRank = plan.options.overtimeRank }
    if historyOptions.actualSkill == nil then historyOptions.actualSkill = plan.from end
    local history = buildPlan(addon.routes[index], plan.source, 1, plan.cap, addon.PriceReader(),
      function() return 0 end, true, nil, historyOptions)
    for _, step in ipairs(history.steps) do
      if step.to <= plan.from then
        -- History still names the recipes and their current chances. It has no
        -- remaining material demand, including when the previous option changes.
        step.details.crafts, step.details.units = 0, {}
        addStep(step)
      elseif not step.prep and step.from < plan.from then
        rangeStarts[step.to] = step.from
      end
    end
  end
  for _, step in ipairs(plan.steps) do
    addStep(step, step.from == plan.from and rangeStarts[step.to])
  end
  plan.displaySteps = steps
  priceRows(steps, addon.PriceReader(), makeBagReader())
  return steps
end

local requestedCastTimes = {}

local function clientCastTime(spellID)
  local info = C_Spell.GetSpellInfo(spellID)
  if info and not (issecretvalue and (issecretvalue(info) or issecretvalue(info.spellID)
      or issecretvalue(info.castTime))) and info.spellID == spellID then
    local value = info.castTime
    if type(value) == "number" and value >= 0 and value < math.huge then return value end
  end
end

function addon.GetCraftingMilliseconds(plan)
  -- Sum casts, including prep. A single cast may produce multiple items.
  -- Resolve by crafting spell ID: item names can identify another spell or no spell.
  local durations, pending = {}, {}
  local total, untimed = 0, 0
  for _, step in ipairs(plan.steps) do
    local spellID = (step.details and step.details.spellID) or step.spellID
    local count = step.crafts or 0
    if count > 0 then
      local duration = durations[spellID]
      if spellID and duration == nil then
        if C_Spell and C_Spell.GetSpellInfo then
          local ok, value = pcall(clientCastTime, spellID)
          if ok then duration = value end
          if duration == nil then
            pending[spellID] = true
            if not requestedCastTimes[spellID] and C_Spell.RequestLoadSpellData then
              requestedCastTimes[spellID] = true
              pcall(C_Spell.RequestLoadSpellData, spellID)
            end
          end
        end
        if duration == nil then duration = addon.craftTimesMS and addon.craftTimesMS[spellID] end
        durations[spellID] = duration or false
      end
      if type(duration) == "number" then total = total + count * duration
      else untimed = untimed + count end
    end
  end
  plan.pendingCastTimes, plan.castTimes = pending, durations
  if untimed > 0 then return nil, untimed, total end
  return total
end

function addon.GetShoppingBagSpace(plan)
  local container = C_Container
  if not container then return end
  if #plan.auction == 0 and #plan.vendor == 0 then return end

  local space = { free = 0, needed = 0, pending = {} }
  local purchases = {}
  local getItemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
  for _, items in ipairs({ plan.auction, plan.vendor }) do
    for _, item in ipairs(items) do
      local _, link, _, _, _, _, _, stackSize = getItemInfo(item.id or item.name)
      if stackSize and stackSize > 0 then
        local key = item.id or (link and tonumber(link:match("item:(%d+)"))) or item.name
        local purchase = purchases[key]
        if purchase then
          purchase.remaining = purchase.remaining + item.quantity
        else
          purchases[key] = { remaining = item.quantity, stackSize = stackSize }
        end
      else
        space.incomplete = true
        if item.id then space.pending[item.id] = true end
      end
    end
  end

  for bag = 0, NUM_BAG_SLOTS do
    local freeSlots, family = container.GetContainerNumFreeSlots(bag)
    if not family or family == 0 then space.free = space.free + freeSlots end
    for slot = 1, container.GetContainerNumSlots(bag) do
      local item = container.GetContainerItemInfo(bag, slot)
      local purchase = item and purchases[item.itemID]
      if purchase and not item.isLocked then
        local room = math.max(0, purchase.stackSize - item.stackCount)
        purchase.remaining = math.max(0, purchase.remaining - room)
      end
    end
  end
  for _, purchase in pairs(purchases) do
    space.needed = space.needed + math.ceil(purchase.remaining / purchase.stackSize)
  end
  return space
end

function addon.AuctionatorSearchTerms(plan)
  local terms = {}
  for _, item in ipairs(plan.auction) do
    if item.quantity > 0 then
      local name = item.id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(item.id)
      terms[#terms + 1] = { searchString = name or item.name, isExact = true, quantity = item.quantity }
    end
  end
  return terms
end
