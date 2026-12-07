local _, addon = ...

-- A run belongs to one character and one uninterrupted progression through a profession.
-- Store only observed casts and snapshots of full published intervals.
local lineBySpell, starts = {}, {}
for profession, recipes in pairs(addon.acquisition) do
  for _, recipe in pairs(recipes) do lineBySpell[recipe.spellID] = addon.ProfessionSkillLines[profession] end
end
local function stepKey(spell, first, last)
  return spell .. ":" .. first .. ":" .. last
end
for _, row in ipairs(addon.publishedCrafts) do
  local line, first = lineBySpell[row[1]], row[2]
  starts[line] = starts[line] or {}
  starts[line][first] = starts[line][first] or {}
  table.insert(starts[line][first], row)
end

local db, casting
local awaitingGain, present = {}, {}
local function observeRank(line, rank)
  if not starts[line] then return end
  local runs = db.professions[line]
  if not runs then runs = {}; db.professions[line] = runs end
  local run = runs[#runs]
  if not run or run.retired or rank < run.rank then
    run = { open = {}, finished = {} }
    runs[#runs + 1] = run
    awaitingGain[line] = nil
  end
  if run.rank == rank then return end
  local gain = awaitingGain[line]
  for key, record in pairs(run.open) do
    if not gain or gain.spell ~= record.spell or GetTime() > gain.expires or rank ~= run.rank + 1 then
      run.open[key] = nil
    elseif rank == record.to then
      run.finished[key], run.open[key] = record, nil
    end
  end
  awaitingGain[line] = nil
  run.rank = rank
  for _, row in ipairs(starts[line][rank] or {}) do
    local spell, first, last, projected = unpack(row)
    run.open[stepKey(spell, first, last)] = {spell = spell, to = last, projected = projected, actual = 0}
  end
end

local function syncRanks(skills, checkRemoval)
  for line, skill in pairs(skills) do
    present[line] = true
    -- A skill event may precede the matching success event. Settle that point
    -- only after the outcome is known, against the rank observed at cast start.
    if not casting or casting.line ~= line then observeRank(line, skill.rank) end
  end
  if checkRemoval then
    for line in pairs(present) do
      if not skills[line] then
        local runs = db.professions[line]
        if runs then runs[#runs].retired = true end
        present[line], awaitingGain[line] = nil, nil
      end
    end
  end
end

local function changed()
  if addon.OnCraftHistoryChanged then addon.OnCraftHistoryChanged() end
end

local function secret(value)
  return issecretvalue and issecretvalue(value)
end

local function startCast()
  local _, _, _, _, _, trade, id, _, spell = UnitCastingInfo("player")
  if secret(trade) or not trade or secret(id) or not id or secret(spell) or not spell then return end
  if casting and casting.id == id then return end
  casting = nil
  local skills = addon.LearnedProfessions()
  syncRanks(skills)
  local line = lineBySpell[spell]
  if not line and C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoByRecipeID then
    local ok, info = pcall(C_TradeSkillUI.GetProfessionInfoByRecipeID, spell)
    if ok and info then
      if skills[info.parentProfessionID] then line = info.parentProfessionID
      elseif skills[info.professionID] then line = info.professionID end
    end
  end
  if line then awaitingGain[line] = nil end
  local skill = skills[line]
  casting = {id = id, spell = spell, line = line, rank = skill and skill.rank,
    capped = skill and skill.maximum and skill.rank >= skill.maximum}
end

-- Keep one key per resolved guide cast. Replayed successes after a long batch or
-- a reload must not affect the lifetime total or invalidate a different step.
local function remember(id)
  if db.resolved[id] then return false end
  db.resolved[id] = true
  return true
end

local function success(id, spell)
  if secret(id) or not id or secret(spell) then return end
  local cast = casting and casting.id == id and casting
  if cast then
    casting = nil
    if spell and spell ~= cast.spell then return end
    spell = cast.spell
  end
  local known = lineBySpell[spell]
  if known then
    if not remember(id) then return end
    db.totals[spell] = (db.totals[spell] or 0) + 1
  elseif not cast then
    return
  end
  local line = known or cast.line
  local skills = addon.LearnedProfessions()
  if line and not db.professions[line] and skills[line] then observeRank(line, skills[line].rank) end
  if line and db.professions[line] then
    local runs = db.professions[line]
    local run = runs[#runs]
    for key, record in pairs(run.open) do
      if cast and not cast.capped and cast.rank == run.rank and record.spell == spell then
        record.actual = record.actual + 1
      else
        run.open[key] = nil
      end
    end
    -- A late skill notification from this craft is expected in the same event burst.
    -- An unrelated point observed much later cannot establish attribution.
    awaitingGain[line] = cast and cast.rank == run.rank and {spell = spell, expires = GetTime() + 2} or nil
  elseif not line then
    -- An unidentified trade craft could belong to any open interval.
    for _, runs in pairs(db.professions) do runs[#runs].open = {} end
  end
  syncRanks(skills)
  changed()
end

function addon.GetCraftComparison(profession, spell, first, last)
  local runs = db and db.professions[addon.ProfessionSkillLines[profession]]
  local run = runs and runs[#runs]
  if not run or run.retired or not spell then return end
  local key = stepKey(spell, first, last)
  local record = run.finished[key] or run.open[key]
  if not record or not record.projected or record.projected <= 0 then return end
  local text = ("%d / %d crafts"):format(record.actual, record.projected)
  if not run.finished[key] then return text end
  local delta = record.actual - record.projected
  local percent = math.floor(math.abs(delta) * 100 / record.projected + 0.5)
  local verdict = percent < 10 and "On target" or (delta > 0 and "Unlucky" or "Lucky")
  return text .. " · " .. verdict
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LOGOUT")
events:RegisterEvent("SKILL_LINES_CHANGED")
events:RegisterEvent("CHAT_MSG_SKILL")
events:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
events:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
events:SetScript("OnEvent", function(self, event, unit, id, spell)
  if event == "PLAYER_LOGIN" then
    ForeverProfessionTrainerCraftHistory = ForeverProfessionTrainerCraftHistory or { totals = {}, professions = {} }
    db = ForeverProfessionTrainerCraftHistory
    if not db.resolved then
      db.resolved = {}
      for _, id in ipairs(db.recent or {}) do db.resolved[id] = true end
      db.recent = nil
    end
    syncRanks(addon.LearnedProfessions())
    startCast()
  elseif not db then
    return
  elseif event == "PLAYER_LOGOUT" then
    syncRanks(addon.LearnedProfessions())
  elseif event == "UNIT_SPELLCAST_START" then
    startCast()
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    success(id, spell)
  elseif event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED" then
    if casting and not secret(id) and casting.id == id then
      if lineBySpell[casting.spell] then remember(id) end
      casting = nil
      syncRanks(addon.LearnedProfessions())
    end
  else
    syncRanks(addon.LearnedProfessions(), event == "SKILL_LINES_CHANGED")
    changed()
  end
end)
