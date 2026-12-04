local wow, equal = FPT_TEST, FPT_TEST.equal
local frames = {}
local create = CreateFrame
CreateFrame = function(...)
  local frame = create(...)
  frames[#frames + 1] = frame
  return frame
end
ForeverProfessionPlannerSettings = { overtimeRank = 5 }
local addon = wow.loadAddon()
CreateFrame = create
local events
for _, frame in ipairs(frames) do
  if frame.events.TRAIT_NODE_CHANGED then events = frame end
end
assert(events, "Legacy trait events registered")
local changes = {}
addon.OnLegacyRankChanged = function(rank) changes[#changes + 1] = rank end
equal(addon.GetOvertimeRank(), 0, "Unavailable traits use zero")

local tree, config, node = 1187, 447, 110290
local reads, response = 0, { ID = node, activeRank = 3, currentRank = 5 }
C_Traits = {
  GetConfigIDByTreeID = function(id)
    equal(id, tree, "Working Overtime tree")
    reads = reads + 1
    return config
  end,
  GetNodeInfo = function(id, requested)
    equal(id, config, "Character's current config")
    equal(requested, node, "Working Overtime node")
    return response
  end,
}
wow.event(events, "PLAYER_LOGIN")
equal(addon.GetOvertimeRank(), 3, "Use active rather than staged rank")
equal(changes[1], 3, "Login delivers the actual rank")
for _ = 1, 20 do equal(addon.GetOvertimeRank(), 3, "Cached rank") end
wow.event(events, "TRAIT_NODE_CHANGED", 1)
wow.event(events, "TRAIT_TREE_CHANGED", 1)
wow.event(events, "ADDON_LOADED", "Other")
equal(reads, 1, "Getters and unrelated events do not read traits")
wow.event(events, "PLAYER_ENTERING_WORLD")
equal(#changes, 1, "Repeated state does not notify the planner")
for rank = 0, 5 do
  response.activeRank = rank
  wow.event(events, "TRAIT_NODE_CHANGED", node)
  equal(addon.GetOvertimeRank(), rank, "Observed rank")
  equal(changes[#changes], rank, "Rank change callback")
end
for _, invalid in ipairs({ -1, 6, 2.5, "5", false, 0/0 }) do
  response.activeRank = invalid
  wow.event(events, "TRAIT_CONFIG_UPDATED", config)
  equal(addon.GetOvertimeRank(), 0, "Invalid rank uses zero")
end
response = { ID = node + 1, activeRank = 4 }
wow.event(events, "TRAIT_TREE_CHANGED", tree)
equal(addon.GetOvertimeRank(), 0, "Wrong node uses zero")
response = { ID = node, activeRank = 2 }
wow.event(events, "ADDON_LOADED", "Blizzard_LegacySystem")
equal(addon.GetOvertimeRank(), 2, "Late Legacy data becomes available")
C_Traits.GetNodeInfo = function() error("Restricted") end
wow.event(events, "TRAIT_NODE_CHANGED_PARTIAL", node, {})
equal(addon.GetOvertimeRank(), 0, "Restricted data uses zero")
print("PASS automatic Legacy rank, late data, directed trait events, invalid values and cached reads")
