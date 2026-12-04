local addonName, addon = ...
local DAY = 86400
local houseOpen, houseSide, job, status
local neutralAuctioneers = { [8661]=true, [9857]=true, [9858]=true, [15677]=true, [15681]=true }
local neutralZones = { [1434]=true, [1446]=true, [1452]=true }

local function safe(fn, ...)
  if type(fn) ~= "function" then return end
  local ok, value, second, third = pcall(fn, ...)
  if ok and not (issecretvalue and (issecretvalue(value) or issecretvalue(second) or issecretvalue(third))) then
    return value, second, third
  end
end

local function now()
  return safe(GetServerTime) or safe(time)
end

local function store()
  if type(ForeverProfessionPlannerSettings) ~= "table" then ForeverProfessionPlannerSettings = {} end
  local db = ForeverProfessionPlannerSettings
  if type(db.scannedMarkets) ~= "table" then db.scannedMarkets = {} end
  return db
end

local function auctionSide()
  local guid = safe(UnitGUID, "npc")
  local id = type(guid) == "string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
  if neutralAuctioneers[id] then return "Neutral" end
  local faction, npc = safe(UnitFactionGroup, "player"), safe(UnitFactionGroup, "npc")
  if faction and npc == faction then return faction end
  if neutralZones[safe(C_Map and C_Map.GetBestMapForUnit, "player")] then return "Neutral" end
end

local function marketKey(side)
  local realm = safe(GetNormalizedRealmName) or safe(GetRealmName)
  local region = safe(GetCurrentRegion)
  if realm and realm ~= "" and region and side then
    return tostring(region) .. "/" .. realm .. "/" .. side
  end
end

local function positive(n)
  return type(n) == "number" and n > 0 and n < math.huge
end

-- Return price and the earliest/latest plausible times of its observation.
-- Auctionator's item history is dated by scan day. TSM DBMarket and Auctioneer's
-- GetMarketValue publish no comparable per-item timestamp.
local function auctionator(id, at)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if not api then return end
  local price = safe(api.GetAuctionPriceByItemID, addonName, id)
  if not positive(price) then return end
  local days = safe(api.GetAuctionAgeByItemID, addonName, id)
  local epoch = Auctionator.Constants and Auctionator.Constants.SCAN_DAY_0
  if at and type(days) == "number" and days >= 0 and days == math.floor(days) and type(epoch) == "number" then
    local start = epoch + (math.floor((at - epoch) / DAY) - days) * DAY
    return price, start, math.min(at, start + DAY - 1)
  end
  return price
end

local function broker(id, at)
  local api = BootyBayBrokerAPI
  if not api or api.VERSION ~= 1 then return end
  if api.PricesReady and not safe(api.PricesReady) then return end
  local price, _, age = safe(api.GetItemPrice, id)
  if not positive(price) then return end
  if at and type(age) == "number" and age >= 0 and age <= at then return price, at - age, at - age end
  return price
end

local function tsm(id)
  local get = TSM_API and TSM_API.GetCustomPriceValue
  local item = "i:" .. id
  local price = safe(get, "DBMarket", item)
  if positive(price) then return price end
  return (safe(get, "DBMinBuyout", item))
end

local function auctioneer(id, at)
  -- Auctioneer Forever's Statistics API accepts a commodity ID as a string.
  local stats = safe(Auctioneer and Auctioneer.Statistics, Auctioneer, tostring(id))
  if type(stats) == "table" then
    for _, stat in ipairs(stats) do
      local price = safe(stat.Best, stat)
      if positive(price) then
        local hour
        for _, point in ipairs(stat.points or {}) do
          if positive(point.timeslice) and at and point.timeslice <= at / 3600 then
            hour = math.max(hour or 0, math.floor(point.timeslice))
          end
        end
        if hour then return price, hour * 3600, math.min(at, (hour + 1) * 3600 - 1) end
        return price
      end
    end
  end
  local api = AucAdvanced and AucAdvanced.API
  if api and api.GetMarketValue then
    local _, link = safe((C_Item and C_Item.GetItemInfo) or GetItemInfo, id)
    if link then return (safe(api.GetMarketValue, link)) end
  end
end

local checks, witnesses = {}, {}
local function marketScope()
  local side = houseOpen and houseSide or (not houseOpen and safe(UnitFactionGroup, "player"))
  local key = marketKey(side)
  return key or side or "Unknown", key
end

function addon.PriceReader()
  local scope, key = marketScope()
  local snapshot = key and store().scannedMarkets[key]
  local values, sources = {}, {}
  local at = now()
  local reader = { available = false, missing = {}, values = values }
  function reader.get(item)
    local id = item.id
    if not id then return end
    if values[id] ~= nil then return values[id] or nil end
    local candidates, newest = {}, 0
    local function add(name, value, first, last)
      if not positive(value) then return end
      candidates[#candidates + 1] = { name, value, last }
      newest = math.max(newest, first or 0)
    end
    -- Stable tie/unknown-time order. Remove definitively older observations before
    -- applying priority; overlapping day/second time windows cannot be ordered.
    if type(snapshot) == "table" and type(snapshot.prices) == "table"
      and positive(snapshot.observedAt) and (not at or snapshot.observedAt <= at) then
      add("FPT", snapshot.prices[id], snapshot.observedAt, snapshot.observedAt)
    end
    if not houseOpen or (houseSide and houseSide ~= "Neutral") then
      add("BootyBayBroker", broker(id, at))
      add("Auctionator", auctionator(id, at))
      add("TSM", tsm(id))
      add("Auctioneer", auctioneer(id, at))
    end
    for _, entry in ipairs(candidates) do
      if not entry[3] or entry[3] >= newest then
        values[id], sources[id], reader.available = entry[2], entry[1], true
        witnesses[scope] = id
        if checks[scope] then checks[scope].found = true end
        return entry[2]
      end
    end
    values[id], reader.missing[id] = false, true
  end
  function reader.sourceFor(item)
    reader.get(item)
    return sources[item.id]
  end
  return reader
end

-- Per-item provider APIs do not enumerate their whole market. Check every
-- item used by any guide, plus any item our reader has actually priced. FPT
-- and Auctionator additionally expose their complete current-market tables.
function addon.CheckMarketPrices(force)
  local scope, key = marketScope()
  local state = checks[scope] or {}
  checks[scope] = state
  local function settle(value)
    state.pending, state.checked, state.found = nil, true, nil
    local changed = state.value ~= value
    state.value = value
    if changed and addon.OnMarketAvailabilityChanged and marketScope() == scope then
      addon.OnMarketAvailabilityChanged(value, scope)
    end
    return value
  end
  if not force and state.found then return settle(true), scope end
  if state.pending or (state.checked and not force) then return state.value, scope end

  local reader, witness = addon.PriceReader(), witnesses[scope]
  state.found = nil
  if witness and reader.get({id = witness}) then return settle(true), scope end
  local external = not houseOpen or (houseSide and houseSide ~= "Neutral")
  local brokerLoading = BootyBayBrokerAPI and BootyBayBrokerAPI.VERSION == 1 and BootyBayBrokerAPI.PricesReady
    and not safe(BootyBayBrokerAPI.PricesReady)
  local loading = external and (brokerLoading
    or (Auctionator and Auctionator.DatabaseMixin and not Auctionator.Database))
  local hasLookup = external and ((BootyBayBrokerAPI and BootyBayBrokerAPI.VERSION == 1
      and BootyBayBrokerAPI.GetItemPrice and not brokerLoading)
    or (Auctionator and Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.GetAuctionPriceByItemID)
    or (TSM_API and TSM_API.GetCustomPriceValue) or (Auctioneer and Auctioneer.Statistics)
    or (AucAdvanced and AucAdvanced.API and AucAdvanced.API.GetMarketValue))
  local snapshot = key and store().scannedMarkets[key]
  local at = now()
  local saved = type(snapshot) == "table" and positive(snapshot.observedAt)
    and (not at or snapshot.observedAt <= at) and snapshot.prices
  local auctionDB = external and Auctionator and Auctionator.Database and Auctionator.Database.db
  local sets = { type(saved) == "table" and saved or {}, type(auctionDB) == "table" and auctionDB or {},
    hasLookup and addon.itemIconTextures or {} }
  local stage, cursor = 1, nil
  local token = {}
  state.pending = token
  local function sample()
    if state.pending ~= token then return end
    if marketScope() ~= scope then state.pending, state.checked = nil, false; return end
    if state.found then settle(true); return end
    for i = 1, 24 do
      -- Auctionator can replace or remove keys between frames.
      local id, data = safe(next, sets[stage], cursor)
      cursor = id
      if id == nil then
        stage = stage + 1
        if stage > #sets then
          if loading or (houseOpen and not houseSide) then settle(nil) else settle(false) end
          return
        end
      else
        local itemID = tonumber(id)
        if positive(itemID) and (stage == 3 or (stage == 1 and positive(data))
          or (stage == 2 and type(data) == "table" and positive(data.m))) then
          if reader.get({id = itemID}) then settle(true); return end
        end
      end
    end
    C_Timer.After(0, sample)
  end
  sample()
  return state.value, scope
end

function addon.ScanStatus() return status end
function addon.AtAuctionHouse() return houseOpen == true end
function addon.IdentifiedMarket() local _, key = marketScope(); return key end
function addon.PriceScanInProgress() return job ~= nil end

local function finish(message)
  local requested = job and job.requestedByPlayer
  job, status = nil, message
  if requested and addon.OnPriceScanFinished then addon.OnPriceScanFinished(message) end
  local state = checks[marketScope()]
  if state then state.checked, state.pending = false, nil end
  if addon.OnPricesChanged then addon.OnPricesChanged() end
end

local function visitValid(active)
  return job == active and houseOpen and marketKey(houseSide) == active.key
end

local function collect(active)
  if job ~= active then return end
  if not visitValid(active) then
    finish("Auction market changed. Previous prices kept.")
    return
  end
  local api = C_AuctionHouse
  if safe(api.GetNumReplicateItems) ~= active.count then
    finish("Auction list changed. Previous prices kept.")
    return
  end
  local indices = active.indices
  local limit = indices and #indices or active.count
  for i = active.cursor, math.min(active.cursor + 249, limit) do
    local index = indices and indices[i] or i - 1
    local ok, _, _, quantity, _, _, _, _, _, _, buyout, _, _, _, _, _, _, id, complete =
      pcall(api.GetReplicateItemInfo, index)
    if not ok or (issecretvalue and (issecretvalue(id) or issecretvalue(quantity) or issecretvalue(buyout) or issecretvalue(complete))) then
      finish("Could not read the auction list. Previous prices kept.")
      return
    end
    if complete == false or not positive(id) or not positive(quantity) or type(buyout) ~= "number" then
      active.retry[#active.retry + 1] = index
      if positive(id) and not active.requested[id] then
        active.requested[id] = true
        safe(C_Item and C_Item.RequestLoadItemDataByID, id)
      end
    elseif buyout > 0 then
      local unit = math.ceil(buyout / quantity)
      active.prices[id] = math.min(unit, active.prices[id] or unit)
    end
  end
  active.cursor = active.cursor + 250
  if active.cursor <= limit then
    C_Timer.After(0, function() collect(active) end)
  elseif #active.retry > 0 and active.pass < 8 then
    active.indices, active.retry, active.cursor, active.pass = active.retry, {}, 1, active.pass + 1
    C_Timer.After(1, function() collect(active) end)
  elseif #active.retry > 0 or not next(active.prices) then
    finish("No complete buyout data. Previous prices kept.")
  else
    store().scannedMarkets[active.key] = { prices = active.prices, observedAt = active.started }
    finish("Auction scan complete.")
  end
end

function addon.StartPriceScan()
  if job then return false, status end
  local api, at = C_AuctionHouse, now()
  if not houseOpen then return false, "Open the auction house to scan." end
  houseSide = auctionSide() or houseSide
  local key = marketKey(houseSide)
  if not key then return false, "Could not identify this auction house. Close and reopen it." end
  if not at or not api or not api.ReplicateItems or not api.GetNumReplicateItems or not api.GetReplicateItemInfo then
    return false, "Full auction scans are unavailable on this client."
  end
  local db = store()
  local wait = (tonumber(db.scanRequestedAt) or 0) + 900 - at
  if wait > 0 then return false, ("Full scan available in %d min."):format(math.ceil(wait / 60)) end
  if api.IsThrottledMessageSystemReady and not safe(api.IsThrottledMessageSystemReady) then
    return false, "Auction house is busy. Try again when it is ready."
  end
  local active = { key = key, started = at, prices = {}, requested = {}, retry = {}, cursor = 1, pass = 1 }
  job, status = active, "Waiting for auction listings…"
  if not pcall(api.ReplicateItems) then
    finish("The auction house could not start the scan.")
    return false, status
  end
  active.requestedByPlayer = true
  db.scanRequestedAt = at
  C_Timer.After(60, function()
    if job == active and not active.count then finish("Auction scan timed out. Previous prices kept.") end
  end)
  return true, status
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
events:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_LOGIN" then
    local api = BootyBayBrokerAPI
    if api and api.VERSION == 1 then
      safe(api.RegisterForPriceUpdate, addonName, function()
        local state = checks[marketScope()]
        if state then state.checked, state.pending = false, nil end
        if addon.OnPricesChanged then addon.OnPricesChanged() end
      end)
    end
  elseif event == "AUCTION_HOUSE_SHOW" then
    houseOpen, houseSide, status = true, auctionSide(), nil
    local state = checks[marketScope()]
    if state then state.checked, state.pending = false, nil end
    if addon.OnPricesChanged then addon.OnPricesChanged() end
  elseif event == "AUCTION_HOUSE_CLOSED" then
    houseOpen, houseSide, status = false, nil, nil
    if job then
      finish("Auction scan interrupted. Previous prices kept.")
    elseif addon.OnPricesChanged then
      addon.OnPricesChanged()
    end
  elseif job and job.count then
    finish("Auction listings refreshed during the scan. Previous prices kept.")
  elseif job then
    local count = safe(C_AuctionHouse.GetNumReplicateItems)
    if not positive(count) then finish("No listings received. Previous prices kept.") return end
    job.count = count
    status = "Reading auction listings…"
    local active = job
    C_Timer.After(0, function() collect(active) end)
  end
end)

