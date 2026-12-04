local _, addon = ...

-- Forever 1.60.1: Professions Legacy tree and its Working Overtime node.
local treeID, nodeID = 1187, 110290
local cachedRank = 0

local function readRank()
  if not C_Traits or not C_Traits.GetConfigIDByTreeID or not C_Traits.GetNodeInfo then return 0 end
  local config = C_Traits.GetConfigIDByTreeID(treeID)
  if type(config) ~= "number" or config <= 0 or config % 1 ~= 0 then return 0 end
  local node = C_Traits.GetNodeInfo(config, nodeID)
  if type(node) ~= "table" or (node.ID ~= nil and node.ID ~= nodeID) then return 0 end
  local rank = node.activeRank
  if type(rank) ~= "number" or rank < 0 or rank > 5 or rank % 1 ~= 0 then return 0 end
  return rank
end

local function refresh()
  -- Traits can be restricted or not initialized while the player is loading.
  local ok, value = pcall(readRank)
  local rank = ok and value or 0
  if cachedRank ~= rank then
    cachedRank = rank
    if addon.OnLegacyRankChanged then addon.OnLegacyRankChanged(rank) end
  end
end

function addon.GetOvertimeRank() return cachedRank end

local events = CreateFrame("Frame")
for _, event in ipairs({
  "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ADDON_LOADED",
  "TRAIT_CONFIG_CREATED", "TRAIT_CONFIG_DELETED", "TRAIT_CONFIG_LIST_UPDATED", "TRAIT_CONFIG_UPDATED",
  "TRAIT_NODE_CHANGED", "TRAIT_NODE_CHANGED_PARTIAL", "TRAIT_TREE_CHANGED",
}) do
  events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, id)
  if event == "ADDON_LOADED" and id ~= "Blizzard_LegacySystem" then return end
  if event == "TRAIT_TREE_CHANGED" and id ~= treeID then return end
  if (event == "TRAIT_NODE_CHANGED" or event == "TRAIT_NODE_CHANGED_PARTIAL") and id ~= nodeID then return end
  refresh()
end)
refresh()

