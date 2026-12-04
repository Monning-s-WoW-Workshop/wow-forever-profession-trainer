local function playerFaction()
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  if faction == "Alliance" or faction == "Horde" then return faction end
end

local function factionText(common, alliance, horde, faction)
  if common then return common end
  if faction == "Alliance" then return alliance end
  if faction == "Horde" then return horde end
  if alliance and horde and alliance ~= horde then
    return "Alliance: " .. alliance .. "\nHorde: " .. horde
  end
  return alliance or horde
end

local action = { trainer = "Train with ", quest = "Quest · ", vendor = "Buy from ",
  drop = "Drop · ", dungeon = "Dungeon drop · " }

local function sourceLine(id, originalCaption, faction)
  local npc = sourceNPCs[id]
  local caption = originalCaption
  if not caption or not string.find(caption, npc.name, 1, true) then
    caption = action[npc.role] .. npc.name .. " · " .. npc.location
  end
  local trainerName = npc.role == "trainer" and npc.name or nil
  local pin
  if npc.mapID and npc.x and npc.y then
    pin = { npcID = id, name = npc.name, location = npc.location, mapID = npc.mapID,
      x = npc.x, y = npc.y, waypointLabel = npc.waypointLabel, caption = caption, faction = faction }
  end
  return { caption = caption, trainerName = trainerName, faction = faction, pin = pin }
end

local function hasID(ids, id)
  for _, other in ipairs(ids or {}) do if other == id then return true end end
  return false
end

function addon.GetAcquisition(profession, recipe)
  local record = addon.acquisition[profession] and addon.acquisition[profession][recipe]
  if not record then return end
  local faction = playerFaction()
  local sources, pins, seen = {}, {}, {}
  local function add(ids, caption, side, otherIDs)
    if not ids or #ids == 0 then
      sources[#sources + 1] = { caption = caption or "Profession Trainer", faction = side }
      return
    end
    for _, id in ipairs(ids or {}) do
      if not seen[id] then
        seen[id] = true
        local source = sourceLine(id, caption, not hasID(otherIDs, id) and side or nil)
        sources[#sources + 1] = source
        if source.pin then pins[#pins + 1] = source.pin end
      end
    end
  end
  if record.source or record.npcIDs then
    add(record.npcIDs, record.shortSource)
  else
    if faction ~= "Horde" then add(record.allianceNPCs, record.allianceShort, "Alliance", record.hordeNPCs) end
    if faction ~= "Alliance" then add(record.hordeNPCs, record.hordeShort, "Horde", record.allianceNPCs) end
  end
  return { spellID = record.spellID, outputID = record.outputID, patternID = record.patternID,
    skill = record.skill, level = record.characterLevel,
    description = factionText(record.source, record.alliance, record.horde, faction),
    shortSource = factionText(record.shortSource, record.allianceShort, record.hordeShort, faction),
    fromTrainer = record.sourceKind == "trainer", trainerScope = record.trainerScope,
    trainerName = #sources == 1 and sources[1].trainerName or nil,
    sources = sources, pins = pins }
end

function addon.GetGuidePins(profession)
  local faction, pins = playerFaction(), {}
  for _, ref in ipairs(guideNoteNPCs[profession] or {}) do
    if not ref.factionSpecific or not faction or ref.faction == faction then
      local source = sourceLine(ref.id, nil, ref.faction)
      if source.pin then pins[#pins + 1] = source.pin end
    end
  end
  return pins
end
