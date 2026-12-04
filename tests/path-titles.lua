local wow = FPT_TEST
wow.defaultPrice = 100
C_TradeSkillUI = { GetRecipeInfo = function() return {learned = true} end }
ForeverProfessionPlannerSettings = {pickCheapest = false, recipeChoices = {}}
local addon = wow.loadAddon()
local slash = SlashCmdList.FOREVERPROFESSIONTRAINER
local frame
local function findGroup(id)
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.groupID == id then return row end
  end
  error("Missing selectable group " .. id)
end
local function selectOption(group, id)
  for _, panel in ipairs(findGroup(group).choicePanels) do
    if panel:IsShown() and panel.optionID == id then
      panel:RunScript("OnClick", "LeftButton")
      return
    end
  end
  error(group .. " missing choice " .. id)
end

local groupsChecked, titlesChecked = 0, 0
local function inspect(group)
  if group.fallbackOnly then
    for _, row in ipairs(frame.steps) do assert(not row:IsShown() or row.groupID ~= group.id, "Batch fallback became a selector") end
    return
  end
  if group.requiresPath then
    local parent = findGroup(group.requiresPath.group)
    local available = false
    for _, panel in ipairs(parent.choicePanels) do
      if panel:IsShown() and panel.picks[group.requiresPath.group] == group.requiresPath.option then available = true end
    end
    if not available then return end
    selectOption(group.requiresPath.group, group.requiresPath.option)
  end
  local definitions = {}
  for _, option in ipairs(group.options) do definitions[option.id] = option end
  local row = findGroup(group.id)
  local seenTitles, parentCards, mergedChildren, selected = {}, {}, {}, 0
  assert(row.pathRule:IsShown() and row.optionCount >= 2, group.id .. " has a distinct selector")
  for _, panel in ipairs(row.choicePanels) do
    if panel:IsShown() then
      local title = wow.visibleText(panel.name:GetText())
      assert(title ~= "" and not title:match("^Path%s*%d") and not seenTitles[title], group.id .. " ambiguous: " .. title)
      local parentID = assert(panel.picks[group.id], "Each displayed route selects a parent")
      local option = definitions[parentID]
      assert(option or parentID == "guide", "Displayed path must be authored")
      parentCards[parentID] = panel.optionID
      seenTitles[title] = true
      local expected = option and option.name
      for _, child in ipairs(option and option.groups or {}) do
        if panel.picks[child.id] then
          mergedChildren[child.id] = true
          local childName
          for _, leaf in ipairs(child.options) do
            if leaf.id == panel.picks[child.id] then childName = leaf.name end
          end
          expected = assert(childName, "Flattened path must name its actual guide option")
        end
      end
      if expected then wow.equal(title, expected, group.id .. " authored path title") end
      assert(not panel.checkBox and panel.selection:GetHeight() == 2 and panel.selection:IsShown() == panel.isSelected,
        title .. " has a selected-tab underline")
      assert(panel.price:GetText() ~= "" and panel.iconName and not panel:GetScript("OnEnter"))
      assert(math.max(panel.name:GetStringHeight(), panel.price:GetStringHeight()) + 8 <= panel:GetHeight() + 1,
        title .. " text overflows its tab")
      assert(panel.price:GetUnboundedStringWidth() <= panel.price:GetWidth() + 1, title .. " clipped price")
      if panel.isSelected then selected = selected + 1 end
      titlesChecked = titlesChecked + 1
    end
  end
  wow.equal(selected, 1, "One active path tab in " .. group.id)
  if not next(mergedChildren) then assert(row.optionCount <= (group.visibleLimit or 2), "Path count follows guide group limit") end
  groupsChecked = groupsChecked + 1
  for _, option in ipairs(group.options) do
    if option.groups and parentCards[option.id] then
      selectOption(group.id, parentCards[option.id])
      for _, child in ipairs(option.groups) do
        if mergedChildren[child.id] then
          for _, candidate in ipairs(frame.steps) do
            assert(not candidate:IsShown() or candidate.groupID ~= child.id, "Flattened selector shown twice")
          end
        else
          inspect(child)
        end
      end
    end
  end
end

for _, width in ipairs({640, 1280}) do
  for _, profession in ipairs(addon.routes) do
    local choices = {}
    for _, group in ipairs(profession.full.optionalPathGroups or {}) do choices[group.id] = "guide" end
    ForeverProfessionPlannerSettings.recipeChoices[profession.name] = choices
    slash(profession.name:lower())
    wow.slider:SetValue(300)
    frame = ForeverProfessionPlannerFrame
    frame:SetSize(width, 790)
    frame:RunScript("OnSizeChanged", width, 790)
    wow.flushTimers()
    if profession.name == "Engineering" then
      local seen, nextRecipe = {}, {}
      local prior
      for _, row in ipairs(frame.steps) do
        if row:IsShown() and not row.pathSelector and not row.learning and row.searchName then
          if prior then nextRecipe[prior] = row.searchName end
          prior = row.searchName
        end
        if row:IsShown() and row.fallback and row.fallback:IsShown() then
          assert(not seen[row.searchName], "Repeated fallback on split row")
          assert(row.fallback:GetStringHeight() + row.recipe:GetStringHeight() + 8 <= row:GetHeight())
          seen[row.searchName] = row.fallback:GetText()
        end
      end
      wow.equal(seen["Coarse Blasting Powder"], "Start next step", "Powder progression prompt")
      wow.equal(seen["Coarse Dynamite"], "Start next step", "Dynamite progression prompt")
      wow.equal(nextRecipe["Coarse Blasting Powder"], "Coarse Dynamite", "Powder still leads to the dynamite recipe")
      wow.equal(nextRecipe["Coarse Dynamite"], "Silver Contact", "Dynamite still leads to the silver recipe")
    end
    for _, group in ipairs(profession.full.pathGroups) do inspect(group) end
    for _, group in ipairs(profession.full.optionalPathGroups or {}) do inspect(group) end
  end
end
local function checkMidPath(profession, line, rank, group, labels)
  wow.professions = {{name = profession, skillLine = line, rank = rank, maximum = 300}}
  slash(profession:lower())
  wow.slider:SetValue(300)
  local row = findGroup(group)
  for _, panel in ipairs(row.choicePanels) do
    if panel:IsShown() then
      wow.equal(wow.visibleText(panel.name:GetText()), labels[panel.optionID], "Stable title halfway through " .. group)
      labels[panel.optionID] = nil
    end
  end
  wow.equal(row.optionCount, 2, "Two distinct remaining paths at this skill")
end
checkMidPath("Blacksmithing", 164, 227, "smith-210",
  {["heavy-mithril"] = "Heavy Mithril Axe & Coif", ["mithril-spurs"] = "Mithril Spurs"})
checkMidPath("Blacksmithing", 164, 295, "smith-270",
  {radiant = "Radiant Boots & Leggings", thorium = "Imperial Bracers → Thorium Leggings", imperial = "Imperial Plate Boots & Leggings"})
checkMidPath("Engineering", 202, 275, "eng-260",
  {widgets = "Thorium Widgets", grenades = "Thorium Widgets & Grenades"})
print(("PASS authored titles, selected underline, inline prices and bounds on %d groups / %d tabs across compact and default widths")
  :format(groupsChecked, titlesChecked))

