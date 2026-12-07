local wow = FPT_TEST
ForeverProfessionPlannerSettings={pickCheapest = false, routeSource="market"}
wow.professions={{name="Blacksmithing",rank=1,maximum=300,skillLine=164}}
wow.defaultPrice=1000
local handle
local captures,active={},false
local met=getmetatable(UIParent)
local index=met.__index
met.__index=function(self,k)
  if k=="SetPoint" then
    local original=index(self,k)
    return function(obj,anchor,...)
      if obj.captionWidth then obj.testCheckAnchor={anchor,...} end
      if anchor=="TOPLEFT" then obj.testLeftAnchor={...} end
      if anchor=="TOPRIGHT" then obj.testRightAnchor={...} end
      return original(obj,anchor,...)
    end
  end
  if k=="SetNormalTexture" then return function(region,v) if type(v)=="string" and v:find("SizeGrabber%-Up") then handle=region end end end
  if k=="SetTextColor" then return function(region, ...) region.testColor = {...} end end
  if k=="SetJustifyH" then return function(region, value) region.testJustifyH = value end end
  if k=="StartSizing" or k=="StopMovingOrSizing" then return function() end end
  if k=="GetStringHeight" or k=="GetStringWidth" or k=="GetUnboundedStringWidth" then
    local f=index(self,k)
    return function(obj,...) if active then captures.measures=captures.measures+1 end;return f(obj,...) end
  end
  return index(self,k)
end
local addon=wow.loadAddon()
local getPlan, priceReader=addon.GetPlan,addon.PriceReader
addon.GetPlan=function(...) if active then captures.plans=captures.plans+1 end; return getPlan(...) end
addon.PriceReader=function(...) if active then captures.prices=captures.prices+1 end; return priceReader(...) end
local slash=SlashCmdList.FOREVERPROFESSIONTRAINER
slash("blacksmithing")
wow.slider:SetValue(300)
local frame=ForeverProfessionPlannerFrame
local layout=frame.layoutShopping
frame.layoutShopping=function(...) if active then captures.layouts=captures.layouts+1 end; return layout(...) end
wow.flushTimers()
captures={plans=0,prices=0,layouts=0,measures=0}
active=true
handle:RunScript("OnMouseDown","LeftButton")
for i=1,120 do frame:SetSize(1240-i,910-i); frame:RunScript("OnSizeChanged",1240-i,910-i) end
assert(captures.layouts==0,"Heavy row layout is deferred while dragging")
handle:RunScript("OnMouseUp","LeftButton")
wow.flushTimers()
active=false
wow.equal(captures.layouts,1,"Final layout count per drag")
wow.equal(captures.plans,0,"Dragging never rebuilds a route")
wow.equal(captures.prices,0,"Dragging never reads price providers")
wow.equal(ForeverProfessionPlannerSettings.windowWidth,1120,"Actual released width saved")
wow.equal(ForeverProfessionPlannerSettings.windowHeight,790,"Actual released height saved")
print(("PASS 120 resize events: %d full layout, %d text measurements, %d route builds, %d price reads")
  :format(captures.layouts,captures.measures,captures.plans,captures.prices))

assert(frame.shoppingPage:IsShown() and frame.estimateHeading:GetText() == "Estimates")
assert(frame.shoppingHeading:GetParent()==frame.shoppingPage and frame.shoppingHeading:IsShown())
wow.equal(frame.shoppingHeading:GetText(), "Shopping", "Shopping has a visible heading on its permanent panel")
assert(not frame.estimatesTab and not frame.shoppingTab and not frame.estimatesPage and not frame.estimateScroll,
  "Shopping is the only right panel")
local checks, coinRows = 0, 0
local ids = {Alchemy=171,Blacksmithing=164,Enchanting=333,Engineering=202,Leatherworking=165,Tailoring=197,Cooking=185,["First Aid"]=129}
wow.defaultPrice=257044
local busy, adjacent
for _, guide in ipairs(addon.routes) do
  wow.professions={{name=guide.name,rank=1,maximum=300,skillLine=ids[guide.name]}}
  slash(guide.name:lower())
  wow.slider:SetValue(300)
  assert(frame.shoppingPage:IsShown(), "Shopping remains visible as professions change")
  busy, adjacent = nil, nil
  for _, row in ipairs(frame.steps) do
    if row:IsShown() then
      if row.learning then
        assert(row.learnPrice:IsShown() and row.learnPrice:GetText() ~= "" and not row.skill:IsShown())
        assert(not row.cost:IsShown() and not row.chance:IsShown())
        assert(row.recipe:GetText() ~= "" and row.recipe:GetStringHeight() <= row:GetHeight())
      elseif row.pathSelector then
        assert(not row.cost:IsShown() and not row.chance:IsShown())
      elseif row.details then
        assert(row.recipe:GetText():match(" x%d+$") and row.cost:IsShown())
        wow.equal(row.copper,row.details.materialCost,"Inline price uses remaining craft materials")
        for _,field in ipairs({row.cost,row.chance}) do
          assert(field:GetUnboundedStringWidth() <= field:GetWidth()+1, "Clipped inline estimate " .. field:GetText())
        end
        if row.cost:GetText():find("|T") then coinRows=coinRows+1 end
        checks=checks+1
        if not row.keep:IsShown() and not (row.fallback and row.fallback:IsShown()) then
          if busy then adjacent = row else busy = row end
        end
      end
    end
  end
end
assert(busy and adjacent and coinRows > 100)
local longest = ""
for _, recipes in pairs(addon.acquisition) do
  for title in pairs(recipes) do if #title > #longest then longest = title end end
end
local function leftAnchor(field)
  local right = field.testRightAnchor
  if right then return {frame.stepScroll:GetWidth() + right[1] - field:GetWidth(), right[2]} end
  return assert(field.testLeftAnchor)
end
local function geometry(row)
  local values = {row:GetHeight()}
  for _, field in ipairs({row.recipe,row.skill,row.cost,row.chance}) do
    local anchor = leftAnchor(field)
    assert(anchor[1] >= 0 and anchor[1] + field:GetWidth() <= frame.stepScroll:GetWidth())
    assert(-anchor[2] + field:GetStringHeight() <= row:GetHeight())
    values[#values+1] = anchor[1]
    values[#values+1] = anchor[2]
    values[#values+1] = field:GetWidth()
  end
  return table.concat(values,"/")
end
local function render(row,copper,chance)
  row.recipe:SetText(longest .. " x999")
  row.chance:SetText(chance and "25% skill-up chance" or "")
  row.copper = copper
  row.fittedWidth = nil
end
local defaultCostX, defaultChanceX
local minimum = frame.resizeBounds[1]
assert(minimum > 640 and minimum <= 1280, "Measured column widths set a usable minimum")
for _, width in ipairs({640,minimum,918,1024,1120,1280,1600}) do
  frame:SetSize(width,790)
  frame:RunScript("OnSizeChanged",width,790)
  wow.flushTimers()
  for _, group in ipairs(frame.shoppingGroups) do
    for _, item in ipairs(group.rows) do
      if item:IsShown() then
        local name, count = item.name.testLeftAnchor, item.count.testRightAnchor
        wow.equal(name[2], count[2], "Shopping names and quantities align")
        wow.equal(count[1], frame.shoppingCountHeading.testRightAnchor[1], "Have / Need aligns with quantities")
        assert(item.icon.testLeftAnchor[1] + item.icon:GetWidth() + 6 <= name[1])
        assert(-name[2] + item.name:GetStringHeight() + 4 <= item:GetHeight())
      end
    end
  end
  for case, test in ipairs({{36,false},{9999999,true},{nil,false},{9999999,false},
      {0,false},{7,true},{3.987654321234567e18,true},{36,false}}) do
    render(busy,test[1],test[2])
    render(adjacent,test[1] == 9999999 and 56 or 9999999,not test[2])
    frame.layoutShopping()
    local current = geometry(busy)
    local other = geometry(adjacent)
    if width >= 1120 then
      wow.equal(current, other, "Adjacent rows share estimate slots at wide sizes")
    end
    local text = busy.cost:GetText()
    if test[1] == nil then assert(text:find("Price missing",1,true))
    else
      assert(text:find("|T",1,true), "Native currency on priced estimates")
      wow.equal(text:find("−",1,true), test[1] > 0 and 1 or nil, "Only expenses have a minus sign")
      if test[1] > 0 then
        local r, g, b = unpack(busy.cost.testColor)
        assert(r == 1 and g == 0.45 and b == 0.42, "Expenses use the shopping list red")
      end
    end
    if test[1] == 9999999 then
      assert(text:find("999",1,true) and text:find("SilverIcon",1,true) and text:find("CopperIcon",1,true))
    elseif test[1] == 36 then
      assert(text:find("36",1,true) and not text:find("GoldIcon",1,true))
    end
    if not test[2] then wow.equal(busy.chance:GetText(), "", "No placeholder for absent chance") end
    for _, field in ipairs({busy.cost,busy.chance}) do
      assert(field:GetUnboundedStringWidth() <= field:GetWidth() + 1, "Overflowing estimate " .. field:GetText())
    end
    local p, c = leftAnchor(busy.cost), leftAnchor(busy.chance)
    local heading = frame.estimateHeading.testRightAnchor
    assert(heading[1] == frame.stepScroll and heading[2] == "TOPRIGHT" and frame.estimateHeading.testJustifyH == "RIGHT")
    wow.equal(heading[3], busy.chance.testRightAnchor[1], "Heading and rightmost estimate share the right edge")
    wow.equal(heading[3], -8, "Estimate gutter stays fixed through resizing")
    if c[2] < p[2] then wow.equal(busy.cost.testRightAnchor[1], heading[3], "Wrapped lines share the same right edge") end
    wow.equal(busy.cost.testJustifyH, "LEFT", "The first coin starts at the cost column's left edge")
    if test[2] then assert(p[1] + busy.cost:GetWidth() < c[1] or p[2] > c[2]) end
    if width >= 1120 then
      local baseline = busy.recipe.testLeftAnchor[2]
      for _, field in ipairs({busy.skill, busy.cost, busy.chance}) do
        wow.equal(leftAnchor(field)[2], baseline, "Skill, recipe and estimates share the first line")
      end
      assert(busy.recipe:GetWidth() >= 180 and busy.recipe.testLeftAnchor[1] + busy.recipe:GetWidth() + 8 <= p[1])
    end
    if case == 2 then
      if width == 1280 then defaultCostX, defaultChanceX = p[1], c[1] end
      if width == 1600 then assert(p[1] > defaultCostX and c[1] > defaultChanceX, "Estimate slots follow the panel's right edge") end
      print(("PASS %d window, %d guide viewport, cost/chance x = %d/%d")
        :format(width, frame.stepScroll:GetWidth(), p[1], c[1]))
    end
  end
end
local recipeWithOdds = busy.recipe:GetWidth()
for _, row in ipairs(frame.steps) do
  if row:IsShown() then row.chance:SetText("") end
end
frame.layoutShopping()
wow.equal(busy.cost.testRightAnchor[1], -8, "Prices use the right edge when no guide row has odds")
assert(busy.recipe:GetWidth() > recipeWithOdds, "Recipe names reclaim the unused chance column")
-- This intermediate has no purchasable output; the normal planner emits a prep
-- batch. Each cast makes two units and costs three powder, independently of skill.
local savedAlchemy = addon.routes[1].full
addon.routes[1].full = {
  steps = {{from=1,to=10,recipe="Sample Tonic",spellID=940001,yellow=10,gray=20,
    crafts=9,yield=1,sellPrice=0,mat={["Sample Concentrate"]=2}}},
  prep = {["Sample Concentrate"]={action="Mix Sample Concentrate",yield=2,mat={["Sample Powder"]=3}}},
  auction = {{name="Sample Powder",id=940002}}, vendor={}, intermediates={},
}
addon.acquisition.Alchemy["Mix Sample Concentrate"] = {spellID=940003, source="Test trainer"}
addon.craftTimesMS[940003] = 3000
wow.prices[940002]=11
wow.professions={{name="Alchemy",rank=1,maximum=75,skillLine=171}}
slash("alchemy")
wow.slider:SetValue(5)
assert(frame.shoppingPage:IsShown())
local function expectPrep(casts,copper)
  local preparation, leveling
  for _, estimate in ipairs(frame.steps) do
    if estimate:IsShown() and estimate.cost:IsShown() then
      if estimate.searchName=="Mix Sample Concentrate" then preparation=estimate end
      if estimate.searchName=="Sample Tonic" then leveling=estimate end
    end
  end
  for _, craft in ipairs(frame.steps) do
    if craft:IsShown() and not craft.learning and craft.searchName=="Mix Sample Concentrate" then
      if casts > 0 then
        wow.equal(craft.copper,copper,"Guide price follows the remaining prep batch")
        assert(craft.cost:GetText():find("Icon",1,true), "Guide prep price includes a native coin")
      else
        assert(not craft.cost:IsShown() and craft.cost:GetText()=="", "Finished prep has a blank cost")
      end
    end
  end
  if casts==0 then assert(not preparation, "Completed preparation leaves Estimates") else
    assert(preparation and preparation.skill:GetText():find("Prep") and preparation.cost:GetText():find("|T",1,true))
    wow.equal(preparation.recipe:GetText(),"Mix Sample Concentrate x"..casts,"Remaining batch casts")
    wow.equal(preparation.copper,copper,"Remaining batch's material value")
    wow.equal(preparation.remainingCasts, casts, "Spinner count uses casts for a two-output preparation")
    assert(preparation.cost:GetText():find("·  "..(casts*3).."s",1,true), "Time beside cost uses the remaining prep casts")
  end
  wow.equal(leveling.recipe:GetText(),"Sample Tonic x4","Prep success must not reduce skill-up attempts")
end
expectPrep(4,132)
for i=1,4 do
  local id = "prep-"..i
  wow.cast={name="Mix Sample Concentrate",id=id,startTime=wow.now*1000}
  wow.event(frame,"UNIT_SPELLCAST_START","player")
  wow.now=wow.now+3
  wow.event(frame,"UNIT_SPELLCAST_SUCCEEDED","player",id)
  wow.event(frame,"UNIT_SPELLCAST_SUCCEEDED","player",id)
  wow.flushTimers()
  expectPrep(4-i,(4-i)*33)
end
wow.cast=nil
addon.routes[1].full=savedAlchemy
frame:SetSize(640,560)
frame:RunScript("OnSizeChanged",640,560)
wow.flushTimers()
assert(frame.shoppingPage:IsShown() and frame.scan:GetParent()==frame.shoppingPage)
print("PASS remaining prep batch counts and total cost after individual crafts; compact guide and Shopping layout")

-- Early Engineering uses earlier outputs again. The displayed material cost and
-- Keep count must account for that relationship on both layout widths.
wow.defaultPrice = 1000
wow.bags, wow.prices = {}, {}
wow.professions = {{name="Engineering", rank=1, maximum=300, skillLine=202}}
slash("engineering")
wow.slider:SetValue(75)
local function engineeringCosts(firstCost)
  local costs = {["Rough Blasting Powder"]=firstCost, ["Handful of Copper Bolts"]=26000,
    ["Arclight Spanner"]=6000, ["Rough Copper Bomb"]=54000}
  local kept = {["Rough Blasting Powder"]=46, ["Handful of Copper Bolts"]=25, ["Arclight Spanner"]=1}
  local found = 0
  for _, craft in ipairs(frame.steps) do
    if craft:IsShown() and craft.learning then
      assert(craft.learnPrice:IsShown() and craft.learnPrice:GetText() ~= "", "Learning shows the recipe price")
    elseif craft:IsShown() and craft.details then
      local name = craft.searchName
      wow.equal(craft.copper, costs[name], "Guide shows full remaining material value for " .. name)
      wow.equal(craft.keep:GetText(), kept[name] and ("Keep ×" .. kept[name]) or "", "Guide keep quantity for " .. name)
      assert(craft.cost:GetText():find("Icon", 1, true) and craft.cost:GetUnboundedStringWidth()<=craft.cost:GetWidth()+1)
      local ca, na = leftAnchor(craft.cost), leftAnchor(craft.recipe)
      assert(ca[1]+craft.cost:GetWidth()<=frame.stepScroll:GetWidth() and -ca[2]+craft.cost:GetStringHeight()<=craft:GetHeight())
      if ca[2]==na[2] then assert(na[1]+craft.recipe:GetWidth()<=ca[1], "Recipe clears its inline cost") end
      if craft.keep:IsShown() then
        local ka=craft.keep.testLeftAnchor
        assert((ka[1]+craft.keep:GetWidth()<=ca[1] or -ka[2]+craft.keep:GetStringHeight()<=-ca[2])
          and craft.keep:GetUnboundedStringWidth()<=craft.keep:GetWidth()+1, "Keep count fits clear of the estimate")
      end
      found=found+1
    end
  end
  wow.equal(found,4,"Four visible Engineering craft costs from 1 to 75")
end
for _, width in ipairs({640,918,1024,1280}) do
  frame:SetSize(width,790)
  frame:RunScript("OnSizeChanged",width,790)
  wow.flushTimers()
  engineeringCosts(46000)
end
wow.prices[2835]=2000 -- Rough Stone for the powder
addon.OnPricesChanged()
wow.flushTimers()
engineeringCosts(92000)
wow.prices[2835], wow.defaultPrice = nil, nil
addon.OnPricesChanged()
wow.flushTimers()
local checkedMissing, checkedLearning = false, false
for _, row in ipairs(frame.steps) do
  if row:IsShown() and row.searchName == "Rough Blasting Powder" then
    if row.learning then
      checkedLearning = row.learnPrice:IsShown() and row.learnPrice:GetText() == "Free"
    else
      checkedMissing = row.copper == nil and row.cost:GetText():find("Price missing", 1, true)
      assert(row.recipe:GetText():match(" x%d+$"), "Missing prices still show the expected craft count")
    end
  end
end
assert(checkedMissing and checkedLearning, "Only the craft reports missing material prices")
wow.defaultPrice = 1000
-- A newly observed fee refreshes an open guide even when no skill or market price changed.
Enum = Enum or {}
Enum.TooltipDataType = {Spell=91}
C_Trainer = {GetTrainerType=function() return 2 end}
C_TooltipInfo = {GetTrainerService=function() return {type=91,id=3922} end}
GetNumTrainerServices=function() return 1 end
GetTrainerServiceInfo=function() return "Handful of Copper Bolts","available" end
GetTrainerServiceCost=function() return 98 end
wow.broadcast("TRAINER_SHOW")
wow.flushTimers()
wow.flushTimers()
local observed
for _, row in ipairs(frame.steps) do
  if row:IsShown() and row.learning and row.searchName=="Handful of Copper Bolts" then observed=row end
end
wow.equal(addon.GetAcquisitionPrice("Engineering", "Handful of Copper Bolts"),98,"Observed fee is still available to pricing")
assert(observed and observed.learnPrice:GetText():find("98", 1, true), "Observed fee updates the learning line")
print("PASS four Engineering craft costs, three Keep counts and Rough Stone repricing at compact and default widths")

wow.professions = {{name = "Blacksmithing", rank = 245, maximum = 300, skillLine = 164}}
slash("blacksmithing")
wow.slider:SetValue(270)
for _, width in ipairs({640, 918, 1024, 1120, 1280, 1600}) do
  frame:SetSize(width, 790)
  frame:RunScript("OnSizeChanged", width, 790)
  wow.flushTimers()
  local selector
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.groupID == "smith-240" then selector = row end
  end
  wow.equal(selector.optionCount, 3, "The baseline and two distinct world-drop routes fit at each width")
  local previous
  for i = 1, selector.optionCount do
    local panel = selector.choicePanels[i]
    local anchor = panel.testLeftAnchor
    assert(anchor[3] >= 0 and anchor[3] + panel:GetWidth() <= frame.stepScroll:GetWidth())
    assert(-anchor[4] + panel:GetHeight() <= selector:GetHeight())
    local price = panel.price
    local titleX = panel.name.testLeftAnchor[1]
    local titleY = panel.name.testLeftAnchor[2]
    wow.equal(price.testLeftAnchor[2], titleY, "Tab price sits beside the title")
    assert(-price.testLeftAnchor[2] + price:GetStringHeight() <= panel:GetHeight())
    assert(titleX >= panel.icon.testLeftAnchor[1] + panel.icon:GetWidth())
    assert(titleX + panel.name:GetWidth() <= price.testLeftAnchor[1] - 2)
    assert(price.testLeftAnchor[1] + price:GetWidth() <= panel:GetWidth())
    assert(price:GetUnboundedStringWidth() <= price:GetWidth())
    assert(panel:GetHeight() <= 48 and not panel.checkBox, "Compact path tab uses a single strip with no card frame")
    if previous then
      local p = previous.testLeftAnchor
      if width == 640 and anchor[4] ~= p[4] then assert(-anchor[4] >= -p[4] + previous:GetHeight(), "Wrap tabs without overlap")
      else
        assert(anchor[4] == p[4] and anchor[3] >= p[3] + previous:GetWidth(), "All default-size tabs share one strip")
        wow.equal(price.testLeftAnchor[2], previous.price.testLeftAnchor[2], "Whole-path prices share a baseline")
      end
    end
    previous = panel
  end
end
print(("PASS default-size material costs and line widths on %d guide craft rows; compact learning rows"):format(checks))

wow.professions = {{name = "Enchanting", rank = 21, maximum = 150, skillLine = 333}}
wow.bags[10938] = 100 -- Owned essence makes the second path cheaper to complete.
slash("enchanting")
wow.slider:SetValue(75)
addon.OnPricesChanged()
wow.flushTimers()
local function choiceRow(id)
  for _, row in ipairs(frame.steps) do
    if row:IsShown() and row.groupID == id then return row end
  end
  error("Missing choice row " .. id)
end
for _, width in ipairs({1280, 640, 1280}) do
  frame:SetSize(width, 790)
  frame:RunScript("OnSizeChanged", width, 790)
  wow.flushTimers()
  for _, sample in ipairs({
    {"enchant-21", "Strange Dust", "enchant-chest-inferior-stamina", "Lesser Magic Essence", "enchant-bracer-minor-deflect"},
    {"enchant-70", "Strange Dust", "dust", "Lesser Magic Essence", "essence"},
  }) do
    local row = choiceRow(sample[1])
    wow.equal(row.skill:GetText(), sample[1] == "enchant-21" and "21 - 70" or "70 - 75", "Space both sides of the range")
    assert(row.skill:GetUnboundedStringWidth() <= row.skill:GetWidth(), "Skill range fits its column")
    local left, right = unpack(row.choicePanels)
    assert(not row.recipe:IsShown() and right.separator:IsShown())
    for index, tab in ipairs({left, right}) do
      wow.equal(tab.heading:GetText(), sample[index * 2], "Authored heading")
      wow.equal(tab.optionID, sample[index * 2 + 1], "Option under its own heading")
      wow.equal(tab.heading.testJustifyH, "CENTER", "Center heading text")
      local heading, button = tab.heading.testLeftAnchor, tab.testLeftAnchor
      wow.equal(heading[3] + tab.heading:GetWidth()/2, button[3] + tab:GetWidth()/2, "Center above button")
      assert(-heading[4] + tab.heading:GetStringHeight() <= -button[4])
    end
    local l, r = left.testLeftAnchor, right.testLeftAnchor
    if l[4] == r[4] then
      wow.equal(right.separator.testLeftAnchor[3] + right.separator:GetWidth()/2,
        (l[3] + left:GetWidth() + r[3])/2, "Center or over the gap")
    else
      assert(-right.heading.testLeftAnchor[4] > -l[4] + left:GetHeight(), "Stack each heading with its option")
    end
  end
end
local dust, essence = unpack(choiceRow("enchant-21").choicePanels)
assert(essence.isSelected, "Expected cheaper essence on the right: " .. dust.price:GetText() .. " / " .. essence.price:GetText())
choiceRow("enchant-21").choicePanels[1]:RunScript("OnClick", "LeftButton")
assert(choiceRow("enchant-21").choicePanels[1].isSelected, "Picking dust keeps it on the left")
print("PASS Enchanting heading order, centered gaps, compact reflow and selection")
-- Reproduce the compact layouts from the Alchemy and Blacksmithing screenshots.
do
  local function resizeTo(width)
    frame:SetSize(width,790)
    frame:RunScript("OnSizeChanged",width,790)
    wow.flushTimers()
  end
  local function checkGuide(profession, recipe, learning)
    slash(profession)
    wow.slider:SetValue(profession == "alchemy" and 75 or 300)
    wow.flushTimers()
    for _, width in ipairs({918,frame.resizeBounds[1],640,1280}) do
      resizeTo(width)
      local viewport = frame.stepScroll
      local headingTop = -viewport.testLeftAnchor[2] - frame.estimateHeading.testRightAnchor[4]
      wow.equal(headingTop,12,"Estimates aligns with Skill and Recipe at "..width)
      local check = frame.pickCheapest
      local point = check.testCheckAnchor
      local checkWidth = check:GetWidth() + 3 + check.captionWidth
      if point[1] == "LEFT" then
        local recipeHeading = point[2]
        local checkRight = recipeHeading.testLeftAnchor[1] + recipeHeading:GetWidth() + point[4] + checkWidth
        local estimateLeft = viewport.testLeftAnchor[1] + viewport:GetWidth() - 8 - frame.estimateHeading:GetWidth()
        assert(checkRight + 8 <= estimateLeft, "Checkbox label clears Estimates")
      else
        wow.equal(point[1],"TOPLEFT","Checkbox wraps into a dedicated header line")
        assert(-point[3] >= headingTop + frame.estimateHeading:GetStringHeight())
        assert(point[2] + checkWidth <= viewport.testLeftAnchor[1] + viewport:GetWidth())
        assert(-point[3] + check:GetHeight() <= -viewport.testLeftAnchor[2])
      end
      if width >= 918 then
        wow.equal(viewport.testLeftAnchor[2],-37,"One header line at "..width)
      end
      local found = false
      for i,row in ipairs(frame.steps) do
        if row:IsShown() and row.searchName == recipe and not row.learning and not row.pathSelector then
          found = true
          local right = leftAnchor(row.cost)
          wow.equal(not not row.hasLearningLine,learning,"Correct acquisition state for screenshot case")
          if width >= 918 then
            wow.equal(right[2],row.recipe.testLeftAnchor[2],recipe.." cost and duration share the recipe line at "..width)
            assert(row.recipe:GetUnboundedStringWidth() <= row.recipe:GetWidth(), "Name fits on the first line")
            assert(row.recipe.testLeftAnchor[1] + row.recipe:GetWidth() <= right[1])
            assert(row:GetHeight() <= (learning and 32 or 40), "No extra vertical estimate space")
            if learning then
              local source = frame.steps[i + 1]
              assert(source.learning and source:IsShown() and source.learnPrice:IsShown())
              wow.equal(source.offset,row.offset + row:GetHeight(),"Source immediately follows recipe")
            end
          end
          assert(right[1] >= 0 and right[1]+row.cost:GetWidth() <= viewport:GetWidth())
          assert(-right[2] + row.cost:GetStringHeight() <= row:GetHeight())
          assert(row.cost:GetText():find("·",1,true), "Duration is still displayed with cost")
          break
        end
      end
      assert(found, "Missing "..recipe)
    end
  end
  wow.professions = {}
  checkGuide("alchemy","Elixir of Minor Force",true)
  wow.professions = {{name="Blacksmithing",rank=299,maximum=300,skillLine=164}}
  ForeverProfessionPlannerSettings.pickCheapest = false
  ForeverProfessionPlannerSettings.recipeChoices.Blacksmithing = {["smith-270"]="radiant"}
  C_SpellBook = { IsSpellKnown = function(id) return id == addon.acquisition.Blacksmithing["Radiant Leggings"].spellID end }
  checkGuide("blacksmithing","Radiant Leggings",false)
end
print("PASS measured header and compact recipe rows for unlearned Alchemy and Radiant Leggings at saved, minimum and wide sizes")
