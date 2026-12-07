local _, addon = ...
local routes = addon.routes
local plannerTitle = "Forever Profession Trainer"
local professionSlotCount = 7
local secondaryTabOrder = { Cooking = 1, ["First Aid"] = 2 }
local professionSkillLines = {
  Alchemy = 171, Blacksmithing = 164, Enchanting = 333,
  Engineering = 202, Leatherworking = 165, Tailoring = 197, Cooking = 185, ["First Aid"] = 129,
}
local professionIcons = {
  Alchemy = "Trade_Alchemy", Blacksmithing = "Trade_BlackSmithing", Enchanting = "Trade_Engraving",
  Engineering = "Trade_Engineering", Leatherworking = "Trade_LeatherWorking", Tailoring = "Trade_Tailoring",
  Cooking = "INV_Misc_Food_15",
  ["First Aid"] = "Spell_Holy_SealOfSacrifice",
}
addon.professionIcons = professionIcons
local gameIconPath = "Interface\\Icons\\"
local plannerIcon = "Interface\\AddOns\\ForeverProfessionPlanner\\Media\\AddonIcon"
-- Trainer locations and outdoor map coordinates follow the WoW Professions, Method, and Icy Veins Forever guides.
local nextRanks = {
  [75] = { name = "Journeyman", skill = 50, level = 10 },
  [150] = { name = "Expert", skill = 125, level = 20 },
  [225] = { name = "Artisan", skill = 200, level = 35 },
}
local cookingRanks = {
  [75] = { name = "Journeyman", skill = 50 },
  [150] = {
    name = "Expert", skill = 125, action = "Read |Hitem:16072|hExpert Cookbook|h",
    instructions = "Buy and read |Hitem:16072|hExpert Cookbook|h to unlock Cooking 225.",
  },
  [225] = {
    name = "Artisan", skill = 225, level = 35, action = "Complete Clamlette Surprise",
    instructions = "Bring 12 |Hitem:12207|hGiant Eggs|h, 10 |Hitem:7974|hZesty Clam Meat|h,\nand 20 |Hitem:8932|hAlterac Swiss|h to Dirge Quikcleave.",
  },
}
local expertCookingVendors = {
  Horde = { name = "Wulan", location = "Shadowprey Village, Desolace", mapID = 1443, x = 26.1, y = 69.7 },
  Alliance = { name = "Shandrina", location = "Silverwind Refuge, Ashenvale", mapID = 1440, x = 49.5, y = 67.1 },
}
local firstAidRanks = {
  [75] = { name = "Journeyman", skill = 50 },
  [150] = {
    name = "Expert", skill = 125, action = "Read |Hitem:16084|hExpert First Aid - Under Wraps|h",
    instructions = "Buy and read |Hitem:16084|hExpert First Aid - Under Wraps|h to unlock First Aid 225.",
  },
  [225] = {
    name = "Artisan", skill = 225, level = 35, action = "Complete Triage",
    instructions = "Use the doctor's triage bandages to save 15 patients and unlock First Aid 300.",
  },
}
local specialRanks = { Cooking = cookingRanks, ["First Aid"] = firstAidRanks }
local expertFirstAidVendors = {
  Horde = { name = "Balai Lok'Wein", location = "Brackenwall Village, Dustwallow Marsh", mapID = 1445, x = 36.5, y = 30.4 },
  Alliance = { name = "Deneb Walker", location = "Stromgarde Keep, Arathi Highlands", mapID = 1417, x = 27.1, y = 58.8 },
}
-- Each faction uses a capital trainer listed for this rank at wow-professions.com/forever/<profession>-trainers.
local apprenticeTrainers = {
  Alchemy = {
    Horde = { name = "Doctor Martin Felben", location = "The Apothecarium, Undercity", mapID = 1458, x = 46.7, y = 74.5 },
    Alliance = { name = "Milla Fairancora", location = "Craftsmen's Terrace, Darnassus", mapID = 1457, x = 55.3, y = 22.8 },
  },
  Blacksmithing = {
    Horde = { name = "Ug'thok", location = "Valley of Honor, Orgrimmar", mapID = 1454, x = 80.7, y = 23.6 },
    Alliance = { name = "Groum Stonebeard", location = "The Great Forge, Ironforge", mapID = 1455, x = 52.1, y = 41.9 },
  },
  Enchanting = {
    Horde = { name = "Jhag", location = "The Drag, Orgrimmar", mapID = 1454, x = 53.5, y = 38.4 },
    Alliance = { name = "Betty Quin", location = "The Canals, Stormwind City", mapID = 1453, x = 53.1, y = 73.8 },
  },
  Engineering = {
    Horde = { name = "Thund", location = "Valley of Honor, Orgrimmar", mapID = 1454, x = 75.9, y = 24.4 },
    Alliance = { name = "Jemma Quikswitch", location = "Tinker Town, Ironforge", mapID = 1455, x = 67.8, y = 44.2 },
  },
  Leatherworking = {
    Horde = { name = "Mak", location = "Thunder Bluff", mapID = 1456, x = 42.2, y = 43.3 },
    Alliance = { name = "Darianna", location = "Darnassus", mapID = 1457, x = 64.5, y = 21 },
  },
  Tailoring = {
    Horde = { name = "Victor Ward", location = "Magic Quarter, Undercity", mapID = 1458, x = 70.2, y = 29.7 },
    Alliance = { name = "Lawrence Schneider", location = "Mage Quarter, Stormwind City", mapID = 1453, x = 53.4, y = 81.5 },
  },
  Cooking = {
    Horde = { name = "Zamja", location = "The Drag, Orgrimmar", mapID = 1454, x = 57.5, y = 53.9 },
    Alliance = { name = "Stephen Ryback", location = "Old Town, Stormwind City", mapID = 1453, x = 78.2, y = 53.2 },
  },
  ["First Aid"] = {
    Horde = { name = "Arnok", location = "Valley of Spirits, Orgrimmar", mapID = 1454, x = 34.1, y = 84.4 },
    Alliance = { name = "Shaina Fuller", location = "Cathedral of Light, Stormwind City", mapID = 1453, x = 52.9, y = 44.7 },
  },
}
local journeymanTrainers = {
  Alchemy = {
    Horde = { name = "Doctor Marsh", location = "The Apothecarium, Undercity", mapID = 1458, x = 51.3, y = 74.1 },
    Alliance = { name = "Sylvanna Forestmoon", location = "Craftsmen's Terrace, Darnassus", mapID = 1457, x = 56.1, y = 24.1 },
  },
  Blacksmithing = {
    Horde = { name = "Snarl", location = "Valley of Honor, Orgrimmar", mapID = 1454, x = 79.6, y = 23.2 },
    Alliance = { name = "Rotgath Stonebeard", location = "The Great Forge, Ironforge", mapID = 1455, x = 51.9, y = 42.4 },
  },
  Enchanting = {
    Horde = { name = "Godan", location = "The Drag, Orgrimmar", mapID = 1454, x = 53.9, y = 38.4 },
    Alliance = { name = "Lucan Cordell", location = "The Canals, Stormwind City", mapID = 1453, x = 53.1, y = 74.3 },
  },
  Engineering = {
    Horde = { name = "Nogg", location = "Valley of Honor, Orgrimmar", mapID = 1454, x = 75.8, y = 25.4 },
    Alliance = { name = "Trixie Quikswitch", location = "Tinker Town, Ironforge", mapID = 1455, x = 67.6, y = 43.1 },
  },
  Leatherworking = {
    Horde = { name = "Tarn", location = "Thunder Bluff", mapID = 1456, x = 42.1, y = 43 },
    Alliance = { name = "Faldron", location = "Darnassus", mapID = 1457, x = 64.9, y = 21.6 },
  },
  Tailoring = {
    Horde = { name = "Rhiannon Davis", location = "Magic Quarter, Undercity", mapID = 1458, x = 70.1, y = 30.1 },
    Alliance = { name = "Sellandus", location = "Mage Quarter, Stormwind City", mapID = 1453, x = 52.3, y = 83.4 },
  },
  Cooking = apprenticeTrainers.Cooking,
  ["First Aid"] = apprenticeTrainers["First Aid"],
}
local expertTrainers = {
  Alchemy = {
    Horde = { name = "Doctor Herbert Halsey", location = "The Apothecarium, Undercity", mapID = 1458, x = 47.9, y = 73.1 },
    Alliance = { name = "Ainethil", location = "Craftsmen's Terrace, Darnassus", mapID = 1457, x = 54.9, y = 24 },
  },
  Blacksmithing = {
    Horde = { name = "Saru Steelfury", location = "Valley of Honor, Orgrimmar", mapID = 1454, x = 82.3, y = 23 },
    Alliance = { name = "Bengus Deepforge", location = "The Great Forge, Ironforge", mapID = 1455, x = 52.4, y = 41.2 },
  },
  Engineering = {
    Horde = { name = "Roxxik", location = "Valley of Honor, Orgrimmar", mapID = 1454, x = 76, y = 25.1 },
    Alliance = { name = "Springspindle Fizzlegear", location = "Ironforge", mapID = 1455, x = 68.5, y = 43.5 },
  },
  Leatherworking = {
    Horde = { name = "Una", location = "Thunder Bluff", mapID = 1456, x = 41.7, y = 42.6 },
    Alliance = { name = "Telonis", location = "Darnassus", mapID = 1457, x = 64.4, y = 21.5 },
  },
  Tailoring = {
    Horde = { name = "Josef Gregorian", location = "Magic Quarter, Undercity", mapID = 1458, x = 70.8, y = 30.6 },
    Alliance = { name = "Georgio Bolero", location = "Mage Quarter, Stormwind City", mapID = 1453, x = 53.3, y = 81.5 },
  },
}
local expertEnchantingTrainers = {
  Horde = { name = "Hgarth", location = "Sun Rock Retreat, Stonetalon Mountains", mapID = 1442, x = 49.2, y = 57.1 },
  Alliance = { name = "Kitta Firewind", location = "Tower of Azora, Elwynn Forest", mapID = 1429, x = 64.9, y = 70.6 },
}
local artisanTrainers = {
  Alchemy = {
    Horde = { name = "Rogvar", location = "Stonard, Swamp of Sorrows", mapID = 1435, x = 48.5, y = 55.8 },
    Alliance = { name = "Kylanna Windwhisper", location = "Feathermoon Stronghold, Feralas", mapID = 1444, x = 32.6, y = 43.8 },
  },
  Blacksmithing = { name = "Brikk Keencraft", location = "Booty Bay, Stranglethorn Vale", mapID = 1434, x = 29.0, y = 75.5 },
  Cooking = { name = "Dirge Quikcleave", location = "Gadgetzan, Tanaris", mapID = 1446, x = 52.6, y = 28.1 },
  ["First Aid"] = {
    Horde = { name = "Doctor Gregory Victor", location = "Hammerfall, Arathi Highlands", mapID = 1417, x = 73.4, y = 36.8 },
    Alliance = { name = "Doctor Gustaf VanHowzen", location = "Foothold Citadel, Dustwallow Marsh", mapID = 1445, x = 67.8, y = 49.0 },
  },
  Enchanting = {
    name = "Annora", location = "Inside Uldaman, Badlands", mapID = 1418, x = 65.3, y = 42.6,
    waypointLabel = "Uldaman's rear entrance",
  },
  Engineering = { name = "Buzzek Bracketswing", location = "Gadgetzan, Tanaris", mapID = 1446, x = 52.3, y = 27.7 },
  Leatherworking = {
    Horde = { name = "Hahrana Ironhide", location = "Camp Mojache, Feralas", mapID = 1444, x = 74.4, y = 43.1 },
    Alliance = { name = "Drakk Stonehand", location = "Wildhammer Keep, The Hinterlands", mapID = 1425, x = 13.4, y = 43.3 },
  },
  Tailoring = {
    Horde = { name = "Daryl Stack", location = "Tarren Mill, Hillsbrad Foothills", mapID = 1424, x = 63.7, y = 20.8 },
    Alliance = { name = "Timothy Worthington", location = "Theramore Isle, Dustwallow Marsh", mapID = 1445, x = 66.2, y = 51.8 },
  },
}

local frame
local plannerTheme
local active
local debugSelected
local stepRowHeight = 40
local rowPadding = 8
local targetStep = 5
local defaultTarget, maxTarget = 75, 300
local skillMilestones = { defaultTarget, 150, 225, maxTarget }
local defaultWindowWidth, defaultWindowHeight = 1024, 790
local stepColumns = { skill = 14, icon = 83, recipe = 115 }
local anchoredPlans = {}
local selectedPlan
local settings
local colors = {
  text = { 0.97, 0.92, 0.82 },
  gold = { 1.00, 0.82, 0.30 },
  muted = { 0.76, 0.69, 0.57 },
  tabNeutral = { 1, 1, 1 },
  current = { 0.95, 0.79, 0.47 },
  red = { 1.00, 0.45, 0.42 },
  green = { 0.56, 0.86, 0.68 },
  complete = { 0.57, 0.77, 0.59 },
  recipeComplete = { 0.57, 0.86, 0.62 },
  recipeCurrent = { 1.00, 0.85, 0.51 },
  window = { 0.105, 0.079, 0.054, 1 },
  windowBorder = { 0.94, 0.73, 0.43, 1 },
  panelBorder = { 0.72, 0.54, 0.31, 1 },
}
local copyText
local windowBackdrop = {
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
  edgeSize = 24,
  insets = { left = 5, right = 5, top = 5, bottom = 5 },
}
local insetBackdrop = {
  bgFile = "Interface\\Buttons\\WHITE8X8",
  edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  edgeSize = 12,
  insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local function nextSkillTarget(rank)
  for _, milestone in ipairs(skillMilestones) do
    if milestone > rank then return milestone end
  end
  return maxTarget
end

local function snapTarget(value, minimum, index)
  -- Enchanting can stop before the optional endgame rod on the last point.
  if value == 299 and index and routes[index].name == "Enchanting" then return math.max(value, minimum) end
  local snapped = math.min(maxTarget, math.floor(value / targetStep + 0.5) * targetStep)
  -- The first drag interval may be shorter than a full step.
  if value - minimum < snapped - value then return minimum end
  return math.max(minimum, snapped)
end

local function paint(region, color)
  region:SetTextColor(unpack(color))
end

local function hideTooltip(owner)
  if GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

local function createSideTab(parent, icon, onClick)
  local tab = CreateFrame("Frame", nil, parent, "LargeSideTabButtonTemplate")
  tab:EnableMouse(true)
  tab:SetFillToInterior(true)
  tab:SetChecked(false)
  tab.Icon:SetTexture(icon)
  tab:SetCustomOnMouseUpHandler(function(self, button, upInside)
    if button == "LeftButton" and upInside then onClick(self) end
  end)
  tab:HookScript("OnHide", hideTooltip)
  return tab
end

local function plannerFont(name, size, color)
  local font = CreateFont("ForeverProfessionPlanner" .. name .. "Font")
  font:SetFontObject(GameFontHighlight)
  local face, _, flags = GameFontHighlight:GetFont()
  font:SetFont(face, size, flags)
  paint(font, color)
  return font
end

local fonts = {
  title = plannerFont("Title", 19, colors.gold),
  heading = plannerFont("Heading", 17, colors.gold),
  trainingWarning = plannerFont("TrainingWarning", 22, colors.current),
  body = plannerFont("Body", 15, colors.text),
  note = plannerFont("Note", 12, colors.text),
  caption = plannerFont("Caption", 13, colors.muted),
}

local function centeredFontInset(height, font)
  local _, size = font:GetFont()
  return math.floor((height - size) / 2)
end

local function label(parent, font, x, y, width)
  local region = parent:CreateFontString(nil, "OVERLAY")
  region:SetFontObject(font)
  region:SetPoint("TOPLEFT", x, -y)
  region:SetWidth(width)
  region:SetJustifyH("LEFT")
  region:SetJustifyV("TOP")
  return region
end

local function labeledCheckButton(parent, caption, tooltip, onClick, after)
  local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  check:SetSize(24, 24)
  local title = check:CreateFontString(nil, "OVERLAY")
  title:SetFontObject(fonts.caption)
  title:SetPoint("LEFT", check, "RIGHT", 3, 0)
  title:SetWordWrap(false)
  title:SetText(caption)
  local labelWidth = math.ceil(title:GetUnboundedStringWidth()) + 2
  title:SetWidth(labelWidth)
  check.captionWidth = labelWidth
  if after then
    check:SetPoint("LEFT", after, "RIGHT", 10, 0)
  else
    check:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -(labelWidth + 3), -1)
  end
  check:SetHitRectInsets(0, -(labelWidth + 3), 0, 0)
  check:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(tooltip)
    GameTooltip:Show()
  end)
  check:SetScript("OnLeave", hideTooltip)
  check:SetScript("OnHide", hideTooltip)
  check:SetScript("OnClick", onClick)
  return check
end

local function floatAndFade(region, height, duration, fadeDelay)
  local animation = region:CreateAnimationGroup()
  local rise = animation:CreateAnimation("Translation")
  rise:SetOffset(0, height)
  rise:SetDuration(duration)
  rise:SetSmoothing("OUT")
  local fade = animation:CreateAnimation("Alpha")
  fade:SetFromAlpha(1)
  fade:SetToAlpha(0)
  fade:SetStartDelay(fadeDelay)
  fade:SetDuration(duration - fadeDelay)
  animation:SetScript("OnFinished", function() region:Hide() end)
  return animation
end

local function canPinLocation(location)
  if type(location) ~= "table" then return false end
  local mapID, x, y = location.mapID, location.x, location.y
  return type(mapID) == "number" and mapID > 0 and mapID % 1 == 0
    and type(x) == "number" and x >= 0 and x <= 100
    and type(y) == "number" and y >= 0 and y <= 100
    and C_Map and C_Map.SetUserWaypoint and C_Map.OpenWorldMap and UiMapPoint
    and UiMapPoint.CreateFromCoordinates and C_Map.CanSetUserWaypointOnMap
    and C_Map.CanSetUserWaypointOnMap(mapID) or false
end

local function waypointError(message)
  if UIErrorsFrame and UIErrorsFrame.AddMessage then
    UIErrorsFrame:AddMessage(message, unpack(colors.red))
  else
    print(message)
  end
end

local function openPinnedLocation(pin)
  local location = pin.location
  hideTooltip(pin)
  if InCombatLockdown and InCombatLockdown() then
    waypointError("Open the map after combat.")
    return
  end
  if not canPinLocation(location) then
    pin:Hide()
    waypointError("Waypoints are unavailable for this location.")
    return
  end
  local point = UiMapPoint.CreateFromCoordinates(location.mapID, location.x / 100, location.y / 100)
  if not point or C_Map.SetUserWaypoint(point) == false then
    waypointError("The map could not place this waypoint.")
    return
  end
  C_Map.OpenWorldMap(location.mapID)
  if WorldMapFrame and WorldMapFrame:IsShown() and frame then frame:Hide() end
end

local function createMapPin(parent)
  local pin = CreateFrame("Button", nil, parent)
  pin:SetSize(19, 19)
  local icon = pin:CreateTexture(nil, "ARTWORK")
  icon:SetAllPoints()
  icon:SetAtlas("Waypoint-MapPin-Untracked")
  pin:RegisterForClicks("LeftButtonUp")
  pin:SetScript("OnClick", openPinnedLocation)
  pin:SetScript("OnEnter", function(self)
    local location = self.location
    if not location then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(location.waypointLabel or location.name or location.zone or "Map waypoint")
    local context = location.location or location.zone
    local faction = self.faction or location.faction
    if faction then context = context and (faction .. " · " .. context) or faction end
    if context then GameTooltip:AddLine(context) end
    GameTooltip:Show()
  end)
  pin:SetScript("OnLeave", hideTooltip)
  pin:SetScript("OnHide", hideTooltip)
  pin:Hide()
  return pin
end

local function setMapPin(pin, location)
  hideTooltip(pin)
  local shown = canPinLocation(location)
  pin.location = shown and location or nil
  pin.faction = nil
  pin:SetShown(shown)
  return shown
end

local function surface(parent, x, y, width, height, r, g, b)
  local region = parent:CreateTexture(nil, "BACKGROUND", nil, 1)
  region:SetPoint("TOPLEFT", x, -y)
  region:SetSize(width, height)
  region:SetColorTexture(r, g, b, 1)
  return region
end

local function tintGradient(texture, bottom, top)
  if texture.SetGradient and CreateColor then
    texture:SetColorTexture(1, 1, 1, 1)
    texture:SetGradient("VERTICAL", CreateColor(unpack(bottom)), CreateColor(unpack(top)))
  end
end

local function styleWindow(window)
  window:SetBackdrop(windowBackdrop)
  window:SetBackdropColor(unpack(colors.window))
  window:SetBackdropBorderColor(unpack(colors.windowBorder))
end

local function button(parent, caption, x, y, width)
  local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  control:SetPoint("TOPLEFT", x, -y)
  control:SetSize(width, 24)
  control:SetNormalFontObject(fonts.body)
  control:SetHighlightFontObject(fonts.body)
  control:SetText(caption)
  return control
end

local function insetPanel(parent, point, x, y)
  local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  panel:SetPoint(point, x, -y)
  panel:SetBackdrop(insetBackdrop)
  panel:SetBackdropColor(0.085, 0.061, 0.041, 1)
  panel:SetBackdropBorderColor(unpack(colors.panelBorder))
  local shading = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
  shading:SetPoint("TOPLEFT", 5, -5)
  shading:SetPoint("BOTTOMRIGHT", -5, 5)
  shading:SetColorTexture(0.10, 0.074, 0.051, 1)
  tintGradient(shading, { 0.16, 0.115, 0.078, 1 }, { 0.085, 0.061, 0.041, 1 })
  panel.shading = shading
  return panel
end

local function money(value)
  local copper = math.floor(math.abs(value) + 0.5)
  local sign = value < 0 and "-" or (value > 0 and "+" or "")
  local gold = math.floor(copper / 10000)
  local silver = math.floor(copper / 100) % 100
  if gold > 0 then
    return string.format("%s%dg %02ds %02dc", sign, gold, silver, copper % 100)
  elseif silver > 0 then
    return string.format("%s%ds %02dc", sign, silver, copper % 100)
  end
  return string.format("%s%dc", sign, copper)
end

local function showMoney(region, value, net, component)
  local text = value and money(value) or "—"
  if component then text = text:gsub("^%+", "") end
  if value and C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
    local sign = value < 0 and "−" or (value > 0 and not component and "+" or "")
    text = sign .. C_CurrencyInfo.GetCoinTextureString(math.floor(math.abs(value) + 0.5), component and 10 or 12)
  end
  region:SetText(text)
  paint(region, (not value or component) and colors.muted or (net and value < 0 and colors.red)
    or (value > 0 and colors.green) or colors.text)
end

local function formatDuration(milliseconds, untimed, knownMilliseconds)
  if not milliseconds and (not knownMilliseconds or knownMilliseconds == 0) then return "Unknown" end
  local seconds = math.ceil((milliseconds or knownMilliseconds) / 1000)
  local text = seconds >= 60 and string.format("%dm %02ds", math.floor(seconds / 60), seconds % 60)
    or string.format("%ds", seconds)
  return untimed and (text .. " + unknown") or text
end

local function showCraftingFeedback(self, milliseconds)
  local seconds = string.format("%.1f", milliseconds / 1000):gsub("%.0$", "")
  local unit = seconds == "1" and "second" or "seconds"
  self.craftingFeedbackAnimation:Stop()
  self.craftingFeedback:SetText(string.format("-%s %s", seconds, unit))
  self.craftingFeedback:Show()
  self.craftingFeedbackAnimation:Play()
end

local function clearCraftingFeedback(self)
  self.craftingFeedbackAnimation:Stop()
  self.craftingFeedback:Hide()
end

local function showShoppingBagSpace(space)
  frame.bagSpace:SetShown(space ~= nil)
  if not space then return end

  local text
  if space.needed > space.free then
    local shortage = space.needed - space.free
    local minimum = space.incomplete and "+" or ""
    local slots = shortage == 1 and not space.incomplete and "slot" or "slots"
    text = string.format("Free %d%s bag %s", shortage, minimum, slots)
  elseif space.incomplete then
    local slots = space.free == 1 and "slot" or "slots"
    text = string.format("%d bag %s free · Check space", space.free, slots)
  else
    text = string.format("Bag slots: %d free / %d needed", space.free, space.needed)
  end
  frame.bagSpace:SetText(text)
  paint(frame.bagSpace, space.needed > space.free and colors.red or (space.incomplete and colors.gold or colors.muted))
end

local function stopWheelScroll(scroll)
  scroll.wheelTarget = nil
  scroll:SetScript("OnUpdate", nil)
end

local function animateWheelScroll(scroll, elapsed)
  local offset = scroll:GetVerticalScroll()
  local pixel = scroll.wheelPixel
  if math.abs(offset - scroll.wheelOffset) > pixel then
    stopWheelScroll(scroll)
    return
  end

  local maximum = scroll:GetVerticalScrollRange()
  scroll.wheelTarget = math.min(scroll.wheelTarget, maximum)
  local target = scroll.wheelTarget
  local position = math.min(scroll.wheelPosition, maximum)
  local distance = target - position
  local nextOffset
  if math.abs(distance) <= pixel then
    stopWheelScroll(scroll)
    nextOffset = target
  else
    position = position + distance * (1 - math.exp(-elapsed * 24))
    scroll.wheelPosition = position
    nextOffset = position
  end

  -- Keep the animation position fractional, but render on physical pixels.
  if nextOffset < maximum then nextOffset = math.min(maximum, math.floor(nextOffset / pixel + 0.5) * pixel) end
  if math.abs(nextOffset - offset) > 0.001 then scroll:SetVerticalScroll(nextOffset) end
  scroll.wheelOffset = scroll:GetVerticalScroll()
end

local function scrollArea(parent, x, y, width, height)
  local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", x, -y)
  scroll:SetSize(width, height)
  local content = CreateFrame("Frame", nil, scroll)
  content:SetSize(width, height)
  scroll:SetScrollChild(content)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    local offset = self:GetVerticalScroll()
    local target = self.wheelTarget
    if not target or math.abs(offset - self.wheelOffset) > self.wheelPixel then
      local _, screenHeight = GetPhysicalScreenSize()
      self.wheelPixel = UIParent:GetHeight() * UIParent:GetEffectiveScale() / (screenHeight * self:GetEffectiveScale())
      target = offset
      self.wheelPosition = offset
    end
    self.wheelTarget = math.max(0, math.min(target - delta * 18, self:GetVerticalScrollRange()))
    self.wheelOffset = offset
    self:SetScript("OnUpdate", animateWheelScroll)
  end)
  scroll:HookScript("OnHide", stopWheelScroll)
  return scroll, content
end

local searchRecipe, showRoute

local function acquisitionFor(profession, recipe)
  if addon.GetAcquisition then return addon.GetAcquisition(profession, recipe) end
end

local function acquisitionText(data, profession)
  if not data then return "" end
  local words = {}
  if data.skill then words[#words + 1] = profession .. " " .. data.skill end
  if data.level or data.characterLevel then words[#words + 1] = "Character level " .. (data.level or data.characterLevel) end
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  local source = data.description or (faction == "Horde" and data.horde) or (faction == "Alliance" and data.alliance) or data.source
  if source then words[#words + 1] = source end
  return table.concat(words, " · ")
end

-- Chat handles worldmap links natively. The guide notes reuse the same links
-- in an interactive frame, where clicks go through the planner's map opener.
local function locationLinks(text, pins)
  local matches, extra, destinations, nextPosition, seen = {}, {}, {}, {}, {}
  for _, pin in ipairs(pins or {}) do
    if pin.name and canPinLocation(pin) then
      local link = ("worldmap:%d:%d:%d"):format(pin.mapID, math.floor(pin.x * 100 + 0.5), math.floor(pin.y * 100 + 0.5))
      local source = pin.name .. link
      if not seen[source] then
        seen[source] = true
        destinations[link] = pin
        local first, last = text:find(pin.name, nextPosition[pin.name] or 1, true)
        local name = pin.name
        if not first and nextPosition[name] and pin.location then name = name .. " · " .. pin.location end
        if not first and pin.faction then name = name .. " (" .. pin.faction .. ")" end
        local caption = "|cffffd100|H" .. link .. "|h" .. name .. " |A:Waypoint-MapPin-Untracked:14:14|a|h|r"
        if first then
          matches[#matches + 1] = { first = first, last = last, caption = caption }
          nextPosition[pin.name] = last + 1
        else
          extra[#extra + 1] = caption
        end
      end
    end
  end
  table.sort(matches, function(a, b)
    if a.first == b.first then return a.last > b.last end
    return a.first < b.first
  end)
  local parts, cursor = {}, 1
  for _, match in ipairs(matches) do
    if match.first >= cursor then
      parts[#parts + 1] = text:sub(cursor, match.first - 1)
      parts[#parts + 1] = match.caption
      cursor = match.last + 1
    else
      extra[#extra + 1] = match.caption
    end
  end
  parts[#parts + 1] = text:sub(cursor)
  if #extra > 0 then parts[#parts + 1] = "  " .. table.concat(extra, "  ") end
  return table.concat(parts), destinations
end

local function needsRecipeSource(spellID, patternID)
  if spellID then
    local info = C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(spellID)
    if info and info.learned then return false end
    local inSpellBook = C_SpellBook and (C_SpellBook.IsSpellKnownOrInSpellBook or C_SpellBook.IsSpellKnown)
    if inSpellBook and inSpellBook(spellID) then return false end
  end
  local count = C_Item and C_Item.GetItemCount or GetItemCount
  return not (patternID and count and count(patternID, false) > 0)
end

local function displaySteps(steps, profession, rank)
  local result, seen = {}, {}
  for _, step in ipairs(steps) do
    result[#result + 1] = step
    if not step.pathSelector and step.to > rank then
      local data = acquisitionFor(profession, step.recipe) or step.acquisition
      local spellID = data and (data.spellID or (step.details and step.details.spellID) or step.spellID)
      local key = data and (spellID or step.recipe)
      if key and not seen[key] then
        seen[key] = true
        if needsRecipeSource(spellID, data.patternID or (step.details and step.details.patternID)) then
          result[#result + 1] = { learn = true, recipe = step.recipe, from = step.from, to = step.to,
            acquisition = data, outputID = step.details and step.details.outputID,
            patternID = step.details and step.details.patternID }
        end
      end
    end
  end
  return result
end

local function coinAmount(copper)
  copper = math.max(0, math.floor(copper + 0.5))
  local formatCoins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
  if formatCoins then
    local formatted = formatCoins(copper, 12)
    if formatted and formatted ~= "" then return formatted end
  end
  local parts = {}
  for _, coin in ipairs({ { 10000, "Gold" }, { 100, "Silver" }, { 1, "Copper" } }) do
    local amount = math.floor(copper / coin[1])
    copper = copper % coin[1]
    if amount > 0 or (coin[1] == 1 and #parts == 0) then
      parts[#parts + 1] = ("%.0f|TInterface\\MoneyFrame\\UI-%sIcon:12:12:1:0|t"):format(amount, coin[2])
    end
  end
  return table.concat(parts, " ")
end

local function chancePercent(chance)
  return (("%.1f"):format(chance * 100):gsub("%.0$", "")) .. "%"
end

local function chanceText(detail)
  return detail and detail.chance and (chancePercent(detail.chance) .. " skill-up chance") or ""
end

local function learningCaption(data, source)
  if not data then return "Learn recipe" end
  if data.fromTrainer then
    local name = source and source.trainerName or data.trainerName
    return "From " .. (name or "Trainer")
  end
  return (source and source.caption) or data.shortSource or "Learn recipe"
end

local function bindLearningSources(row, color)
  local data = row.learning and row.acquisition
  local sources = data and data.sources
  local count = row.learning and math.max(1, sources and #sources or 0) or 0
  row.learnSourceCount = count
  if count > 0 and not row.learnSources then row.learnSources = {} end
  row.fullSourceWidth = 0
  for i = 1, count do
    local source = sources and sources[i]
    local location = source and source.pin
    if not source and data and data.pins then location = data.pins[1] end
    local line = row.learnSources[i]
    if not line then
      line = { label = i == 1 and row.recipe or label(row, fonts.note, stepColumns.recipe, 0, 1) }
      line.label:SetWordWrap(true)
      row.learnSources[i] = line
    end
    local caption = learningCaption(data, source)
    if i > 1 then caption = caption:gsub("^Buy from ", "or "):gsub("^From ", "or ") end
    line.caption = caption
    line.label:SetText(caption)
    paint(line.label, color)
    line.label:Show()
    if location and not line.pin then line.pin = createMapPin(row) end
    if line.pin and setMapPin(line.pin, location) and source then line.pin.faction = source.faction end
    local pinned = line.pin and line.pin:IsShown()
    line.shortCaption = nil
    if count > 1 then
      if pinned and location.name and location.location then
        local town = " · " .. location.location
        if caption:sub(-#town) == town and caption:find(location.name, 1, true) then
          line.shortCaption = caption:sub(1, -#town - 1)
        end
      end
      row.fullSourceWidth = row.fullSourceWidth + math.ceil(line.label:GetUnboundedStringWidth()) + 1
        + (pinned and line.pin:GetWidth() + 3 or 0) + (i > 1 and 12 or 0)
    end
  end
  if row.learnSources then
    for i = count + 1, #row.learnSources do
      local line = row.learnSources[i]
      if i > 1 then line.label:Hide() end
      if line.pin then setMapPin(line.pin, nil) end
    end
  end
end

local function layoutLearning(row, width)
  local left, top = stepColumns.recipe + row.icon:GetWidth() + 6, 5
  local bandHeight = 19 -- Center the note text and recipe scroll with the waypoint button.
  local textInset = centeredFontInset(bandHeight, fonts.note)
  row.icon:SetPoint("TOPLEFT", stepColumns.recipe, -(top + math.floor((bandHeight - row.icon:GetHeight()) / 2)))
  local available = math.max(1, width - left - rowPadding)
  local priceWidth = math.min(available, math.ceil(row.learnPrice:GetUnboundedStringWidth()) + 1)
  local used, lineHeight = 0, 0
  for i = 1, row.learnSourceCount do
    local line = row.learnSources[i]
    local text, pin = line.label, line.pin
    local caption = row.fullSourceWidth + 12 + priceWidth > available and line.shortCaption or line.caption
    if text:GetText() ~= caption then text:SetText(caption) end
    local hasPin = pin and pin:IsShown()
    local gap = hasPin and pin:GetWidth() + 3 or 0
    local ink = math.ceil(text:GetUnboundedStringWidth())
    local pairWidth = math.min(available, ink + 1 + gap)
    if used > 0 and used + pairWidth > available then
      top, used, lineHeight = top + lineHeight + 3, 0, 0
    end
    local x = left + used
    text:SetWidth(math.max(1, math.min(ink + 1, available - gap)))
    text:SetPoint("TOPLEFT", x, -(top + textInset))
    if hasPin then pin:SetPoint("TOPLEFT", x + text:GetWidth() + 2, -top) end
    lineHeight = math.max(lineHeight, bandHeight, textInset + math.ceil(text:GetStringHeight()))
    used = used + pairWidth + 12
  end
  if used + priceWidth > available then
    top, used, lineHeight = top + lineHeight + 2, 0, 0
  end
  row.learnPrice:SetWidth(priceWidth)
  row.learnPrice:SetPoint("TOPLEFT", left + used, -(top + textInset))
  return top + math.max(lineHeight, bandHeight, textInset + math.ceil(row.learnPrice:GetStringHeight())) + 4
end

local function addChoicePanel(row)
  local panel = CreateFrame("Button", nil, row)
  panel.tint = panel:CreateTexture(nil, "BACKGROUND")
  panel.tint:SetAllPoints()
  local hover = panel:CreateTexture(nil, "HIGHLIGHT")
  hover:SetAllPoints()
  hover:SetColorTexture(0.72, 0.86, 1.0, 0.12)
  panel:SetHighlightTexture(hover)
  panel.selection = panel:CreateTexture(nil, "OVERLAY")
  panel.selection:SetColorTexture(1.0, 0.78, 0.26, 1)
  panel.selection:SetPoint("BOTTOMLEFT")
  panel.selection:SetPoint("BOTTOMRIGHT")
  panel.selection:SetHeight(2)
  panel.icon = panel:CreateTexture(nil, "ARTWORK")
  panel.icon:SetPoint("TOPLEFT", 8, -6)
  panel.icon:SetSize(15, 15)
  panel.name = label(panel, fonts.caption, 29, 6, 1)
  panel.price = label(panel, fonts.caption, 0, 4, 1)
  panel.price:SetWordWrap(false)
  panel.price:SetJustifyH("RIGHT")
  panel.name:SetWordWrap(true)
  panel:RegisterForClicks("LeftButtonUp")
  panel:SetScript("OnClick", function(self, mouseButton)
    if mouseButton ~= "LeftButton" then return end
    local choices = settings.recipeChoices[row.profession] or {}
    settings.recipeChoices[row.profession] = choices
    local id = self.choiceId
    local changed = false
    for groupID, optionID in pairs(self.picks) do
      if choices[groupID] ~= optionID then
        choices[groupID] = optionID
        changed = true
      end
    end
    if not changed then return end
    local scroll = frame.stepScroll
    local relativeTop = row.offset - scroll:GetVerticalScroll()
    anchoredPlans[active].refreshInputs = true
    showRoute(active, true)
    for _, candidate in ipairs(frame.steps) do
      if candidate:IsShown() and candidate.groupID == id then
        stopWheelScroll(scroll)
        scroll:SetVerticalScroll(math.max(0, math.min(scroll:GetVerticalScrollRange(), candidate.offset - relativeTop)))
        break
      end
    end
  end)
  row.choicePanels[#row.choicePanels + 1] = panel
end

local function addStepRow()
  local row = CreateFrame("Button", nil, frame.stepContent)
  row.background = row:CreateTexture(nil, "BACKGROUND")
  row.background:SetAllPoints()
  local highlight = row:CreateTexture(nil, "HIGHLIGHT")
  highlight:SetAllPoints()
  highlight:SetColorTexture(1, 0.82, 0.52, 0.09)
  row:SetHighlightTexture(highlight)
  row.marker = surface(row, 4, rowPadding, 2, 24, 0.84, 0.65, 0.34)
  row.skill = label(row, fonts.caption, stepColumns.skill, rowPadding, stepColumns.icon - stepColumns.skill - 4)
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetPoint("TOPLEFT", stepColumns.icon, -rowPadding)
  row.icon:SetSize(24, 24)
  row.recipe = label(row, fonts.body, stepColumns.recipe, 5, 1)
  row.recipe:SetWordWrap(true)
  row.learnPrice = label(row, fonts.note, stepColumns.recipe, 0, 1)
  paint(row.learnPrice, colors.muted)
  row.chance = label(row, fonts.caption, 0, 5, 1)
  row.cost = label(row, fonts.caption, 0, 5, 1)
  row.cost:ClearAllPoints()
  row.chance:ClearAllPoints()
  row.chance:SetJustifyH("RIGHT")
  row.cost:SetWordWrap(false)
  row.comparison = label(row, fonts.caption, 0, 0, 1)
  row.comparison:SetJustifyH("CENTER")
  row.comparison:SetWordWrap(true)
  row.keep = label(row, fonts.caption, stepColumns.recipe, 5, 1)
  row.keep:SetWordWrap(true)
  paint(row.keep, colors.muted)
  row.check = row:CreateTexture(nil, "ARTWORK")
  row.check:SetSize(16, 16)
  row.check:SetPoint("TOPRIGHT", -rowPadding, -(rowPadding + (row.icon:GetHeight() - row.check:GetHeight()) / 2))
  row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  row.choicePanels = {}
  row:SetScript("OnClick", function(self)
    if not self.pathSelector then
      searchRecipe(self.profession, self.searchName, self.details and self.details.spellID, self.remainingCasts)
    end
  end)
  frame.steps[#frame.steps + 1] = row
end

-- Reused frames always point at their current item/spell, even if the server
-- completes an earlier request after the player changes professions or choices.
local iconRows = {}
local function paintIcon(row)
  local icon = addon.ResolveIcon(row.iconItemID, row.iconSpellID, row.iconLabel, row.iconProfession)
  if row.iconName ~= icon then
    row.icon:SetTexture(icon)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.iconName = icon
  end
end

local function bindIcon(row, itemID, spellID, name, profession, complete)
  row.iconItemID, row.iconSpellID, row.iconLabel, row.iconProfession = itemID, spellID, name, profession
  iconRows[row] = itemID or spellID
  paintIcon(row)
  local desaturated = not not complete
  if row.iconDesaturated ~= desaturated then
    row.icon:SetDesaturated(desaturated)
    row.iconDesaturated = desaturated
  end
end

local function bindRecipeIcon(row, details, acquisition, name, profession, learn, complete)
  if learn then
    -- Item-taught recipes use their teaching item. Without one, ResolveIcon uses the book.
    local patternID = (details and details.patternID) or (acquisition and acquisition.patternID)
    bindIcon(row, patternID, nil, nil, nil, complete)
    return
  end
  local itemID = (details and details.outputID) or (acquisition and acquisition.outputID)
  local spellID = (details and details.spellID) or (acquisition and acquisition.spellID)
  bindIcon(row, itemID, spellID, name, profession, complete)
end

local function showShoppingItems(group, items)
  group.heading:SetShown(#items > 0)
  for i, item in ipairs(items) do
    local row = group.rows[i]
    if not row then
      row = CreateFrame("Frame", nil, frame.itemContent)
      row.icon = row:CreateTexture(nil, "ARTWORK")
      row.icon:SetPoint("TOPLEFT", 3, -4)
      row.icon:SetSize(17, 17)
      row.name = label(row, fonts.body, 27, 4, 1)
      row.name:SetWordWrap(true)
      row.count = label(row, fonts.caption, 0, 1, 1)
      row.count:ClearAllPoints()
      row.count:SetPoint("TOPRIGHT", -3, -4)
      row.count:SetJustifyH("RIGHT")
      row.count:SetWordWrap(false)
      row.loss = label(row, fonts.body, 0, 0, 54)
      row.loss:ClearAllPoints()
      row.loss:SetPoint("TOPRIGHT", row.count, "BOTTOMRIGHT", 0, 0)
      row.loss:SetJustifyH("RIGHT")
      paint(row.loss, colors.red)
      row.loss:Hide()
      row.lossAnimation = floatAndFade(row.loss, -18, 1.1, 0.35)
      row.check = row:CreateTexture(nil, "ARTWORK")
      row.check:SetPoint("TOPRIGHT", row.count, "TOPLEFT", 0, 0)
      row.check:SetSize(14, 14)
      row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
      row.check:SetDesaturated(true)
      row.check:SetVertexColor(unpack(colors.complete))
      group.rows[i] = row
    end
    local ready = item.remaining == 0
    if row.itemKey ~= (item.id or item.name) then
      row.lossAnimation:Stop()
      row.loss:Hide()
      row.itemKey = item.id or item.name
    end
    bindIcon(row, item.id, nil, item.name, nil, ready)
    addon.BindTooltipTarget(row, "iconTarget", row.icon, item.id)
    addon.BindTooltipTarget(row, "nameTarget", row.name, item.id, nil, true)
    row.name:SetText(item.name)
    if row.nameTarget then
      row.nameTarget.inkWidth = item.keep and math.ceil(row.name:GetUnboundedStringWidth()) or nil
    end
    if item.keep then row.name:SetText(item.name .. "  |cff91c497Keep|r") end
    row.count:SetText(string.format("%d/%d", item.inBags, item.quantity))
    row.count:SetWidth(math.ceil(row.count:GetUnboundedStringWidth()) + 2)
    paint(row.count, ready and colors.complete or colors.text)
    row.check:SetShown(ready)
    row:Show()
  end
  for i = #items + 1, #group.rows do group.rows[i]:Hide() end
end

local function showMaterialLosses(losses, groups)
  for _, group in ipairs(groups or frame.shoppingGroups) do
    for _, row in ipairs(group.rows) do
      local quantity = row.itemKey and losses[row.itemKey]
      if quantity and quantity > 0 and row:IsShown() then
        row.lossAnimation:Stop()
        row.loss:SetText("−" .. quantity)
        row.loss:Show()
        row.lossAnimation:Play()
      end
    end
  end
end

local function learnedProfessions()
  local learned = {}
  if not GetProfessions or not GetProfessionInfo then return learned end
  -- Match the stock Professions frame's order, including empty slots.
  local slots = { GetProfessions() }
  for slot = 1, professionSlotCount do
    local index = slots[slot]
    if index then
      local _, icon, rank, maximum, _, _, skillLine = GetProfessionInfo(index)
      if skillLine and type(rank) == "number" and rank > 0 then
        learned[skillLine] = { rank = rank, maximum = maximum, icon = icon, slot = slot }
      end
    end
  end
  return learned
end

addon.ProfessionSkillLines = professionSkillLines
addon.LearnedProfessions = learnedProfessions

local recipeSearchRequest = 0
searchRecipe = function(profession, recipe, spellID, remainingCasts)
  recipeSearchRequest = recipeSearchRequest + 1
  local request = recipeSearchRequest
  local line = professionSkillLines[profession]
  local guidance = acquisitionFor(profession, recipe)
  local function how()
    return locationLinks(acquisitionText(guidance, profession), guidance and guidance.pins)
  end
  spellID = spellID or (guidance and guidance.spellID)
  if not line or not learnedProfessions()[line] then
    print(plannerTitle .. ": Learn " .. profession .. " before opening " .. recipe .. ". " .. how())
    return
  end
  if InCombatLockdown and InCombatLockdown() then
    print(plannerTitle .. ": Wait until combat ends to open the profession window.")
    return
  end
  local api = C_TradeSkillUI
  if not OpenProfessionUIToSkillLine or not api or not api.GetBaseProfessionInfo then
    print(plannerTitle .. ": The profession search is unavailable.")
    return
  end

  OpenProfessionUIToSkillLine(line)
  local attempts, searched, previousTree = 0
  local seenWindow = ProfessionsFrame and ProfessionsFrame:IsShown()
  local function selectWhenReady()
    if request ~= recipeSearchRequest or (InCombatLockdown and InCombatLockdown()) then return end
    local window = ProfessionsFrame
    local visible = window and window:IsShown()
    if seenWindow and not visible then return end
    seenWindow = seenWindow or visible
    local page = visible and window.CraftingPage
    local info = page and page.professionInfo
    local base = api.GetBaseProfessionInfo()
    local changing = api.IsDataSourceChanging and api.IsDataSourceChanging()
    if info and base and (base.parentProfessionID or base.professionID) == line
      and (info.parentProfessionID or info.professionID) == line and not changing and page:IsShown() then
      local list = page.RecipeList
      local box = list and list.SearchBox
      local target = spellID and api.GetRecipeInfo and api.GetRecipeInfo(spellID)
      local scroll = list and list.ScrollBox
      local tree = scroll and scroll:GetDataProvider()
      local searchName = target and target.name or recipe
      if searched and box and box:GetText() ~= searched then return end
      if box and searched ~= searchName then
        searched = searchName
        if box:GetText() ~= searched then previousTree = tree end
        box:SetText(searched)
        box:ClearFocus()
      elseif box and searched then
        if target and target.learned == false then
          print(plannerTitle .. ": Learn " .. recipe .. ". " .. how())
          return
        end
        -- The stock page replaces this tree when the search takes effect. Inspect the
        -- same nodes it renders; a stale prefix match must never open a different recipe.
        if tree and tree ~= previousTree and tree.EnumerateEntireRange then
          local match
          for _, node in tree:EnumerateEntireRange() do
            local data = node:GetData()
            local candidate = data and data.recipeInfo
            if candidate and (spellID and candidate.recipeID == spellID or not spellID and candidate.name == searched) then
              if match and match.recipeID ~= candidate.recipeID then
                print(plannerTitle .. ": Multiple recipes are named " .. recipe .. ". Select the one you know in the recipe list.")
                return
              end
              match = candidate
            end
          end
          if match and match.learned ~= false and page.SelectRecipe then
            page:SelectRecipe(match, false)
            -- SelectRecipe synchronously validates the schematic and resets its quantity.
            -- Apply once, after that reset, only to the enabled spinner for this recipe.
            local form, spinner = page.SchematicForm, page.CreateMultipleInputBox
            local selected = form and form:GetRecipeInfo()
            if remainingCasts and remainingCasts > 0 and selected and selected.recipeID == match.recipeID
              and selected.learned and selected.canCreateMultiple and spinner and spinner:IsShown() and spinner:IsEnabled() then
              local craftable = page:GetCraftableCount()
              if craftable > 0 then spinner:SetValue(math.min(remainingCasts, craftable)) end
            end
            return
          elseif match and match.learned == false then
            print(plannerTitle .. ": Learn " .. recipe .. ". " .. how())
            return
          end
        end
      end
    end
    attempts = attempts + 1
    if attempts < 35 then
      C_Timer.After(0.1, selectWhenReady)
    else
      print(plannerTitle .. ": " .. recipe .. " is unavailable in the current recipe list. Check your recipe filters. " .. how())
    end
  end
  C_Timer.After(0, selectWhenReady)
end

local function craftingSkillUpChance(name, spellID, skills)
  for profession, recipes in pairs(addon.acquisition) do
    local skill = skills[professionSkillLines[profession]]
    if skill then
      local recipe = recipes[name]
      if spellID and (not recipe or recipe.spellID ~= spellID) then
        recipe = nil
        for _, candidate in pairs(recipes) do
          if candidate.spellID == spellID then recipe = candidate; break end
        end
      end
      if recipe then
        local chance = addon.SkillUpChance(skill.rank, recipe.yellow, recipe.gray, addon.GetOvertimeRank())
        if chance and skill.maximum and skill.rank >= skill.maximum then return 0 end
        return chance
      end
    end
  end
end

local function updateCastProgress(bar)
  local remaining = bar.finish - GetTime()
  if remaining <= 0 then bar:Hide(); return end
  bar:SetValue(bar.finish - bar.start - remaining)
  local tenths = math.ceil(remaining * 10)
  if tenths ~= bar.tenths then
    bar.timer:SetFormattedText("%.1fs", tenths / 10)
    bar.tenths = tenths
  end
end

local function trackCraftingCast(self)
  local bar = self.castBar
  local name, _, _, startTime, endTime, isTradeSkill, castID, _, spellID = UnitCastingInfo("player")
  if (issecretvalue and (issecretvalue(name) or issecretvalue(startTime) or issecretvalue(castID)
      or issecretvalue(isTradeSkill) or issecretvalue(spellID))) or not isTradeSkill or not castID or not startTime or not name then
    bar:Hide()
    return
  end
  local skills = learnedProfessions()
  if active and not debugSelected and self:IsShown() and not (issecretvalue and issecretvalue(endTime))
    and endTime and endTime > startTime and endTime > GetTime() * 1000 and castID ~= bar.finishedID then
    local chance = craftingSkillUpChance(name, spellID, skills)
    bar.label:SetText(chance and (name .. "  " .. chancePercent(chance) .. " chance to skill up") or name)
    bar.id, bar.start, bar.finish = castID, startTime / 1000, endTime / 1000
    bar:SetMinMaxValues(0, bar.finish - bar.start)
    updateCastProgress(bar)
    bar:Show()
  else
    bar:Hide()
  end
  local guide = active and anchoredPlans[active]
  if not guide or (self.craftingCast and self.craftingCast.id == castID) then return end
  local skill = skills[professionSkillLines[guide.plan.name]]
  if not skill or skill.rank >= guide.plan.cap then return end

  local recipe = name:lower()
  local matched, prep
  for _, step in ipairs(guide.steps) do
    local plannedID = step.details and step.details.spellID
    local matches = spellID and plannedID and spellID == plannedID
    if not (spellID and plannedID) then matches = step.recipe and step.recipe:lower() == recipe end
    if matches and not step.pathSelector and not step.learn and skill.rank < step.to then
      if not step.prep and step.from <= skill.rank then
        matched = step
        break
      elseif step.prep and (guide.made[step] or 0) < step.crafts then
        prep = prep or step
      end
    end
  end
  local step = matched or prep
  if step then
    local before = {}
    local getCount = C_Item and C_Item.GetItemCount or GetItemCount
    if matched and getCount then
      for _, items in ipairs({ guide.plan.shoppingAuction, guide.plan.shoppingVendor }) do
        for _, item in ipairs(items) do
          local key = item.id or item.name
          before[key] = getCount(key, false) or 0
        end
      end
    end
    local paths = {}
    if matched then
      for _, selector in ipairs(guide.plan.selectors or {}) do
        local choice = selector.choice
        local distinctCraft = false
        for _, optionID in ipairs(choice.options) do
          for _, candidate in ipairs(choice.details[optionID].steps) do
            if candidate.from <= skill.rank and skill.rank < candidate.to and candidate.recipe ~= step.recipe then
              distinctCraft = true
              break
            end
          end
          if distinctCraft then break end
        end
        for groupID, optionID in pairs(choice.details[choice.selected].picks) do
          local block = guide.plan.source.blocksByID[groupID]
          if distinctCraft and block and skill.rank >= math.max(block.from, block.selected.from)
            and skill.rank < math.min(block.to, block.selected.to) then
            paths[groupID] = optionID
          end
        end
      end
    end
    self.craftingCast = { id = castID, startTime = startTime, guide = guide, step = step,
      rank = skill.rank, before = before, paths = paths }
  end
end

local pendingPathNames = {}
local function paintPathName(panel, requestIfMissing)
  -- Single-recipe titles can use the client's translation. Sequence and
  -- acquisition titles describe the whole path, even halfway through it.
  local id = panel.pathTitle == panel.iconLabel and panel.iconSpellID
  local recipe = id and C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(id)
  local name = recipe and recipe.name
  if not name and id and C_Spell and C_Spell.GetSpellInfo then
    local spell = C_Spell.GetSpellInfo(id)
    name = spell and spell.name
    if not name and requestIfMissing and not pendingPathNames[id] and C_Spell.RequestLoadSpellData then
      pendingPathNames[id] = true
      addon.RequestRecipeSpellData(id)
    end
  end
  local caption = name or panel.pathTitle
  if panel.name:GetText() ~= caption then
    panel.name:SetText(caption)
    return true
  end
end

local function renderPaths(row, choice)
  row.optionCount = choice and #choice.options or 0
  row.hasChoiceHeadings = choice and choice.hasHeadings
  row.recipe:SetShown(not row.hasChoiceHeadings)
  if choice and not row.pathRule then
    row.pathRule = row:CreateTexture(nil, "ARTWORK")
    row.pathRule:SetPoint("BOTTOMLEFT", 5, 0)
    row.pathRule:SetPoint("BOTTOMRIGHT", -5, 0)
    row.pathRule:SetHeight(1)
    row.pathRule:SetColorTexture(0.42, 0.58, 0.72, 0.55)
  end
  if row.pathRule then row.pathRule:SetShown(not not choice) end
  while #row.choicePanels < row.optionCount do addChoicePanel(row) end
  for i, panel in ipairs(row.choicePanels) do
    local id = choice and choice.options[i]
    panel:SetShown(id ~= nil)
    if id then
      local detail = choice.details[id]
      panel.headingText = row.hasChoiceHeadings and detail.heading
      if panel.headingText and not panel.heading then
        panel.heading = label(panel, fonts.heading, 0, 0, 1)
        panel.heading:SetJustifyH("CENTER")
        panel.heading:SetWordWrap(true)
        panel.separator = label(panel, fonts.heading, 0, 0, 1)
        panel.separator:SetText("or")
        panel.separator:SetWidth(math.ceil(panel.separator:GetUnboundedStringWidth()) + 2)
        panel.separator:SetJustifyH("CENTER")
        paint(panel.heading, colors.gold)
        paint(panel.separator, colors.gold)
      end
      if panel.heading then
        panel.heading:Hide()
        panel.separator:Hide()
      end
      local selected = id == choice.selected
      panel.choiceId, panel.optionID, panel.isSelected, panel.picks = choice.id, id, selected, detail.picks
      panel.tint:SetColorTexture(0.53, 0.72, 0.90, selected and 0.26 or 0.08)
      panel.selection:SetShown(selected)
      local price = detail.toBuy and coinAmount(detail.toBuy) or "Price missing"
      panel.pathTitle = detail.name
      local recipe = detail.iconRecipe or detail.recipe
      local acquisition = acquisitionFor(row.profession, recipe)
      bindRecipeIcon(panel, acquisition or detail, acquisition, recipe, row.profession, false, false)
      paintPathName(panel, true)
      panel.price:SetText(price)
      panel.priceInk = math.ceil(panel.price:GetUnboundedStringWidth()) + 1
      paint(panel.name, selected and colors.recipeCurrent or colors.text)
    else
      panel.picks = nil
      iconRows[panel] = nil
    end
  end
end

-- The resize minimum still accommodates the full estimates. Rows use their rendered content below.
local costWidth, chanceWidth = 144, 146
local estimateWidth
local panelSizing = { outer = 36, gap = 10, guideInsets = 36, shoppingShare = 0.30, shoppingMin = 248, recipeMin = 180 }

local function measureEstimateColumns(parent)
  local ruler = parent:CreateFontString(nil, "OVERLAY")
  ruler:SetFontObject(fonts.body)
  -- Measure all significant digits against WoW's current font and actual coin
  -- textures. This also accommodates fonts where the digit widths differ.
  for digit = 1, 9 do
    local gold = tonumber(tostring(digit):rep(7))
    ruler:SetText("−" .. coinAmount(gold * 10000 + digit * 1111))
    costWidth = math.max(costWidth, math.ceil(ruler:GetUnboundedStringWidth()) + 12)
  end
  ruler:SetFontObject(fonts.caption)
  ruler:SetText("99.9% skill-up chance")
  chanceWidth = math.max(chanceWidth, math.ceil(ruler:GetUnboundedStringWidth()) + 8)
  ruler:SetText("  ·  999m 59s")
  estimateWidth = costWidth + chanceWidth + math.ceil(ruler:GetUnboundedStringWidth())
  ruler:Hide()
end

local function updateRowDuration(row, plan)
  local id = row.details and row.details.spellID
  local duration = plan.castTimes[id]
  local text = row.remainingCasts and formatDuration(duration and duration * row.remainingCasts)
  if row.durationText ~= text then
    row.durationText = text
    row.fittedWidth = nil
  end
end

local function fitRowCost(row, width)
  if row.fittedWidth == width then return end
  row.fittedWidth = width
  local copper = row.copper
  local expense = copper and copper > 0
  local sign = expense and "−" or ""
  paint(row.cost, expense and colors.red or (copper and colors.text or colors.muted))
  row.cost:SetText(copper and (sign .. coinAmount(copper)) or "Price missing")
  if copper and row.cost:GetUnboundedStringWidth() > width then
    -- Unusually high totals use a short gold amount in the reserved slot.
    local gold = copper / 10000
    local amount = gold >= 1000000000000 and ("%.3gT"):format(gold / 1000000000000)
      or gold >= 1000000000 and ("%.3gB"):format(gold / 1000000000)
      or gold >= 1000000 and ("%.3gM"):format(gold / 1000000)
      or gold >= 1000 and ("%.3gK"):format(gold / 1000) or ("%.3g"):format(gold)
    row.cost:SetText(sign .. amount .. "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:1:0|t")
  end
  if row.durationText then
    row.cost:SetText(row.cost:GetText() .. "  |cffc8bca5·  " .. row.durationText .. "|r")
  end
end

local function estimateColumns(cost, chance)
  local chanceSpace = chance > 0 and chance + rowPadding or 0
  return { cost = cost, chance = chance, chanceSpace = chanceSpace, width = cost + chanceSpace }
end

local function measureRouteEstimates(rows)
  local cost, chance = 0, 0
  for _, row in ipairs(rows) do
    if not row:IsShown() then break end
    if row.cost:IsShown() then
      fitRowCost(row, costWidth - 6)
      row.costInk = math.ceil(row.cost:GetUnboundedStringWidth()) + 1
      row.chanceInk = row.chance:GetText() ~= "" and math.ceil(row.chance:GetUnboundedStringWidth()) + 1 or 0
      cost = math.max(cost, row.costInk)
      chance = math.max(chance, row.chanceInk)
    end
  end
  return estimateColumns(cost, chance)
end

local function layoutRowEstimate(row, width, top, columns)
  local wrapChance = columns.chance > 0 and width - 2 * rowPadding < columns.width
  local costRight = -rowPadding - (wrapChance and 0 or columns.chanceSpace)
  row.cost:SetPoint("TOPRIGHT", costRight, -top)
  row.cost:SetWidth(columns.cost)
  local costBottom = top + math.ceil(row.cost:GetStringHeight())
  local chanceTop = wrapChance and row.chanceInk > 0 and costBottom + 2 or top
  row.chance:SetPoint("TOPRIGHT", -rowPadding, -chanceTop)
  row.chance:SetWidth(columns.chance)
  if row.chanceInk == 0 then return costBottom end
  return math.max(costBottom, chanceTop + math.ceil(row.chance:GetStringHeight()))
end

local function layoutCraft(row, width, columns)
  local recipeTop = rowPadding + centeredFontInset(row.icon:GetHeight(), fonts.body)
  local captionTop = rowPadding + centeredFontInset(row.icon:GetHeight(), fonts.caption)
  row.skill:SetPoint("TOPLEFT", stepColumns.skill, -captionTop)
  local recipeInk = math.ceil(row.recipe:GetUnboundedStringWidth()) + 1
  local nameSpace = math.min(recipeInk, panelSizing.recipeMin)
  local available = width - stepColumns.recipe - 2 * rowPadding
  local inline = false
  if row.cost:IsShown() then
    -- Keep the shared columns where they fit. A short estimate can reclaim
    -- another row's unused price or chance space to stay beside its recipe.
    if row.comparison:IsShown() or recipeInk + columns.width > available then
      local own = estimateColumns(row.costInk, row.chanceInk)
      if row.comparison:IsShown() or columns.width > width - 2 * rowPadding
        or recipeInk + own.width <= available or nameSpace + columns.width > available then
        columns = own
      end
    end
    inline = nameSpace + columns.width <= available
  end
  local right = width - rowPadding
  if row.check:IsShown() then
    right = right - row.check:GetWidth() - rowPadding
  elseif inline then
    right = right - columns.width - rowPadding
  end
  local stackComparison = false
  if row.comparison:IsShown() then
    local ink = math.ceil(row.comparison:GetUnboundedStringWidth()) + 2
    local left = math.floor((width - ink) / 2)
    stackComparison = left - stepColumns.recipe - rowPadding < nameSpace or left + ink + rowPadding > right
    if not stackComparison then
      row.comparison:SetPoint("TOPLEFT", left, -captionTop)
      row.comparison:SetWidth(ink)
      right = left - rowPadding
    end
  end
  row.recipe:SetWidth(math.max(1, right - stepColumns.recipe))
  row.recipe:SetPoint("TOPLEFT", stepColumns.recipe, -recipeTop)
  local bottom = recipeTop + math.ceil(row.recipe:GetStringHeight()) + 4
  if row.keep:IsShown() then
    local keepX = stepColumns.recipe + math.ceil(row.recipe:GetUnboundedStringWidth()) + 7
    local keepWidth = math.ceil(row.keep:GetUnboundedStringWidth()) + 1
    local beside = keepX + keepWidth <= right
    row.keep:SetWidth(keepWidth)
    row.keep:SetPoint("TOPLEFT", beside and keepX or stepColumns.recipe, beside and -captionTop or -bottom)
    if not beside then bottom = bottom + math.ceil(row.keep:GetStringHeight()) + 2 end
  end
  if stackComparison then
    -- Give the comparison a centered line when the name or the estimates need the space.
    -- Inline estimates still occupy the first line at wide window sizes.
    row.comparison:SetPoint("TOPLEFT", rowPadding, -bottom)
    row.comparison:SetWidth(math.max(1, width - 2 * rowPadding))
    bottom = bottom + math.ceil(row.comparison:GetStringHeight()) + 4
  end
  if row.cost:IsShown() then
    local estimateBottom = layoutRowEstimate(row, width, inline and captionTop or bottom, columns)
    bottom = math.max(bottom, estimateBottom)
  end
  if row.fallback and row.fallback:IsShown() then
    row.fallback:SetWidth(math.max(1, width - stepColumns.recipe - 6))
    row.fallback:SetPoint("TOPLEFT", stepColumns.recipe, -bottom)
    bottom = bottom + math.ceil(row.fallback:GetStringHeight()) + 4
  end
  if row.hasLearningLine then return math.max(rowPadding + 24, bottom) end
  return math.max(stepRowHeight, bottom + rowPadding)
end

local function remainingCraft(step, made)
  if step.prep and made and made > 0 then
    return math.max(0, step.crafts - made), addon.RemainingPrepCost(step, made)
  end
  return step.crafts, step.details and step.details.materialCost
end

local function layoutChoiceHeadings(row, first, last, inset, gap, top)
  local tabs = row.choicePanels
  local separatorWidth = tabs[first].separator:GetWidth()
  if first > 1 and tabs[first - 1].headingText ~= tabs[first].headingText then
    local separator = tabs[first].separator
    separator:SetPoint("TOP", row, "TOP", 0, -top)
    separator:Show()
    top = top + math.ceil(separator:GetStringHeight()) + 2
  end
  local height, i = 16, first
  while i <= last do
    local tab, finish = tabs[i], i
    while finish < last and tabs[finish + 1].headingText == tab.headingText do finish = finish + 1 end
    local span = tabs[finish].left + tabs[finish]:GetWidth() - tab.left
    local padding = math.ceil(separatorWidth / 2) + 3
    tab.heading:SetText(tab.headingText)
    if i == 1 then
      local skillSpace = stepColumns.skill + math.ceil(row.skill:GetUnboundedStringWidth()) + 5 - inset
      if tab.heading:GetUnboundedStringWidth() > span - 2 * skillSpace then
        top = top + math.ceil(row.skill:GetStringHeight()) + 2
      else
        padding = math.max(padding, skillSpace)
      end
    end
    tab.heading:SetWidth(math.max(1, span - 2 * padding))
    tab.heading:SetPoint("TOPLEFT", row, "TOPLEFT", inset + tab.left + padding, -top)
    tab.heading:Show()
    height = math.max(height, math.ceil(tab.heading:GetStringHeight()))
    if i > first then
      tab.separator:SetPoint("TOPLEFT", row, "TOPLEFT", inset + tab.left - (gap + separatorWidth) / 2, -top)
      tab.separator:Show()
    end
    i = finish + 1
  end
  return top + height + 6
end

local function layoutPathTabs(row, width)
  row.skill:SetPoint("TOPLEFT", stepColumns.skill, -rowPadding)
  local inset, gap = rowPadding, 6
  local available = math.max(1, width - 2 * inset)
  local minTabWidth = 162
  for i = 1, row.optionCount do
    minTabWidth = math.max(minTabWidth, row.choicePanels[i].priceInk + 86)
  end
  local columns = math.max(1, math.min(row.optionCount, math.floor((available + gap) / (minTabWidth + gap))))
  local top = rowPadding
  if not row.hasChoiceHeadings then
    row.recipe:SetPoint("TOPLEFT", stepColumns.recipe, -rowPadding)
    row.recipe:SetWidth(math.max(1, width - stepColumns.recipe - inset))
    top = top + math.max(16, math.ceil(row.recipe:GetStringHeight())) + 6
  end
  for first = 1, row.optionCount, columns do
    local last = math.min(first + columns - 1, row.optionCount)
    local bandHeight = 27
    for i = first, last do
      local tab = row.choicePanels[i]
      local column = i - first
      local left = math.floor((available + gap) * column / columns)
      local right = math.floor((available + gap) * (column + 1) / columns) - gap
      local tabWidth = right - left
      local priceWidth = math.min(tab.priceInk, math.max(1, tabWidth - 30))
      local priceLeft = tabWidth - 8 - priceWidth
      local titleWidth = math.max(1, priceLeft - 35)
      tab.left = left
      if tab.heading then
        tab.heading:Hide()
        tab.separator:Hide()
        tab.separator:ClearAllPoints()
      end
      tab:SetWidth(tabWidth)
      tab.name:SetWidth(titleWidth)
      local titleHeight = math.ceil(tab.name:GetStringHeight())
      tab.price:SetPoint("TOPLEFT", priceLeft, -6)
      tab.price:SetWidth(priceWidth)
      bandHeight = math.max(bandHeight, titleHeight + 12, math.ceil(tab.price:GetStringHeight()) + 12)
    end
    if row.hasChoiceHeadings then top = layoutChoiceHeadings(row, first, last, inset, gap, top) end
    for i = first, last do
      local tab = row.choicePanels[i]
      tab:SetPoint("TOPLEFT", row, "TOPLEFT", inset + tab.left, -top)
      tab:SetHeight(bandHeight)
    end
    top = top + bandHeight + gap
  end
  return top
end

local function updateScrollAreas()
  local stepWidth, stepHeight = frame.stepScroll:GetSize()
  local itemWidth, itemHeight = frame.itemScroll:GetSize()
  local columns = measureRouteEstimates(frame.steps)
  local y = 0
  for _, row in ipairs(frame.steps) do
    if not row:IsShown() then break end
    local height = stepRowHeight
    if row.optionCount > 0 then
      height = layoutPathTabs(row, stepWidth)
    elseif row.learning then
      height = layoutLearning(row, stepWidth)
    else
      height = layoutCraft(row, stepWidth, columns)
    end
    if y > 0 and not row.learning then y = y + 2 end
    row.offset = y
    row:SetPoint("TOPLEFT", 0, -y)
    row:SetPoint("TOPRIGHT", 0, -y)
    row:SetHeight(height)
    y = y + height
  end
  frame.stepContent:SetSize(stepWidth, math.max(stepHeight, y))
  frame.itemContent:SetWidth(itemWidth)
  local y = 0
  for _, group in ipairs(frame.shoppingGroups) do
    if group.heading:IsShown() then
      if y > 0 then y = y + 7 end
      group.heading:SetPoint("TOPLEFT", 0, -y)
      y = y + math.max(16, math.ceil(group.heading:GetStringHeight())) + 6
      for _, row in ipairs(group.rows) do
        if not row:IsShown() then break end
        row:SetPoint("TOPLEFT", 0, -y)
        row:SetPoint("TOPRIGHT", 0, -y)
        local countWidth = row.count:GetWidth() + (row.check:IsShown() and 14 or 0)
        row.name:SetWidth(math.max(1, itemWidth - countWidth - 38))
        addon.SizeTooltipName(row.nameTarget)
        local height = math.max(17, math.ceil(row.name:GetStringHeight()), math.ceil(row.count:GetStringHeight())) + 8
        row:SetHeight(height)
        y = y + height + 6
      end
    end
  end
  frame.shoppingCountHeading:SetShown(y > 0)
  frame.itemContent:SetHeight(math.max(itemHeight, y))
  for _, scroll in ipairs({ frame.stepScroll, frame.itemScroll }) do
    scroll:UpdateScrollChildRect()
    local maximum = scroll:GetVerticalScrollRange()
    if scroll:GetVerticalScroll() > maximum then scroll:SetVerticalScroll(maximum) end
  end
end

local function nextTrainer(profession, maximum)
  local faction = UnitFactionGroup and UnitFactionGroup("player")
  local trainers = (maximum == 225 and artisanTrainers[profession])
    or (maximum == 150 and profession == "Enchanting" and expertEnchantingTrainers)
    or (maximum == 150 and profession == "Cooking" and expertCookingVendors)
    or (maximum == 150 and profession == "First Aid" and expertFirstAidVendors)
    or (maximum == 150 and expertTrainers[profession])
    or (maximum == 75 and journeymanTrainers[profession])
    or (maximum == 0 and apprenticeTrainers[profession])
  if trainers then
    local trainer = trainers.name and trainers or trainers[faction]
    if trainer then return { trainer } end
    return { trainers.Alliance, trainers.Horde }
  end
  return nil, "Ask a guard in a capital city for the " .. profession .. " trainer."
end

local function nextTraining(profession, maximum)
  local ranks = specialRanks[profession] or nextRanks
  return ranks[maximum]
end

local function createRankLocations(parent, x, y, font, width)
  local group = CreateFrame("Frame", nil, parent)
  group:SetPoint("TOPLEFT", x, -y)
  group:SetWidth(width)
  group.lines = {}
  for i = 1, 2 do
    local caption = label(group, font, 0, 0, width)
    caption:SetWordWrap(true)
    caption:Hide()
    group.lines[i] = { caption = caption, pin = createMapPin(group) }
  end
  return group
end

local function layoutRankLocations(group, width)
  local y = 0
  group:SetWidth(width)
  for _, line in ipairs(group.lines) do
    if line.caption:IsShown() then
      local pin = line.pin
      local textWidth = math.max(1, math.min(line.textWidth, width - (pin:IsShown() and 23 or 0)))
      line.caption:SetPoint("TOPLEFT", 0, -y)
      line.caption:SetWidth(textWidth)
      pin:SetPoint("TOPLEFT", textWidth + 3, -y + 3)
      y = y + (textWidth < line.textWidth and math.max(20, math.ceil(line.caption:GetStringHeight()) + 4) or 20)
    end
  end
  group:SetHeight(math.max(1, y))
  return y
end

local function setRankLocations(group, locations, fallback)
  for i, line in ipairs(group.lines) do
    local location = locations and locations[i]
    local faction = locations and #locations > 1 and (i == 1 and "Alliance" or "Horde")
    local pinned = setMapPin(line.pin, location)
    line.location = location
    line.pin.faction = faction
    local caption = location and (location.name .. " · " .. location.location) or (i == 1 and fallback)
    if pinned and location.waypointLabel then caption = caption .. " · pin at " .. location.waypointLabel end
    if faction then caption = faction .. " · " .. caption end
    line.caption:SetText(caption or "")
    line.caption:SetShown(caption and caption ~= "" or false)
    if line.caption:IsShown() then line.textWidth = math.ceil(line.caption:GetUnboundedStringWidth()) + 1 end
  end
  return layoutRankLocations(group, group:GetWidth())
end

local function showNextTrainer(profession, rank, maximum)
  local training = nextTraining(profession, maximum)
  if training then
    local status = training.action or ("Train " .. training.name)
    if rank < training.skill then status = string.format("%s at skill %d", status, training.skill) end
    if training.level then status = string.format("%s (character level %d)", status, training.level) end
    frame.trainerStatus:SetText(status)
    setRankLocations(frame.trainerLocations, nextTrainer(profession, maximum))
  else
    frame.trainerStatus:SetText("Highest rank in this guide learned")
    setRankLocations(frame.trainerLocations)
  end
end

local function professionGuide(index, minimum, skill, resetPlan)
  local rank, maximum = skill and skill.rank or 1, skill and skill.maximum
  local guide = anchoredPlans[index]
  local decisionsChanged
  if guide and (guide.checkBags or guide.checkPrices) then
    decisionsChanged = (guide.checkPrices and addon.AutomaticPathsChanged(guide.plan, true))
      or (guide.checkBags and (addon.PathAvailabilityChanged(guide.plan) or addon.AutomaticPathsChanged(guide.plan, false)))
    guide.checkBags, guide.checkPrices = nil, nil
  end
  local overtimeRank = addon.GetOvertimeRank and addon.GetOvertimeRank() or 0
  local options = { overtimeRank = overtimeRank, actualSkill = skill and rank or false }
  local choices = not settings.pickCheapest and settings.recipeChoices[routes[index].name] or nil
  if not guide or guide.learned ~= (skill ~= nil) or rank < guide.plan.from then
    local target = snapTarget(settings.target, minimum, index)
    local plan = addon.GetPlan(index, target, true, rank, nil, false, maximum,
      choices, nil, options)
    guide = {
      plan = plan, steps = addon.GetGuideSteps(index, plan, settings.pickCheapest), made = {},
      anchorSkill = rank, overtimeRank = overtimeRank,
      requestedTarget = settings.target, learned = skill ~= nil, maximum = maximum,
    }
    anchoredPlans[index] = guide
  elseif guide.refreshInputs or resetPlan or decisionsChanged or rank > guide.plan.from or maximum ~= guide.maximum
    or guide.requestedTarget ~= settings.target or guide.overtimeRank ~= overtimeRank then
    local oldSteps, oldMade = guide.steps, guide.made
    -- Keep the guide object that owns the current cast and rebind surviving rows below.
    guide.maximum, guide.overtimeRank, guide.requestedTarget = maximum, overtimeRank, settings.target
    guide.refreshInputs = nil
    options.startedPaths = guide.plan.startedPaths
    local target = guide.plan.cap
    if resetPlan or target ~= settings.target then target = snapTarget(settings.target, minimum, index) end
    guide.plan = addon.GetPlan(index, target, true, rank, nil, false, maximum,
      choices, guide.anchorSkill, options)
    guide.steps, guide.made = addon.GetGuideSteps(index, guide.plan, settings.pickCheapest), {}
    for _, step in ipairs(guide.steps) do
      for _, old in ipairs(oldSteps) do
        if step.recipe and old.recipe == step.recipe and old.from == step.from and old.to == step.to and old.prep == step.prep then
          guide.made[step] = oldMade[old]
          if frame.craftingCast and frame.craftingCast.guide == guide and frame.craftingCast.step == old then
            frame.craftingCast.step = step
          end
          break
        end
      end
    end
  end
  addon.RefreshShopping(guide.plan)
  guide.craftingTime = formatDuration(addon.GetCraftingMilliseconds(guide.plan))
  guide.bagSpace = addon.GetShoppingBagSpace(guide.plan)
  return guide
end

local function updateProfessionTabs(index)
  local learned = learnedProfessions()
  local orderedTabs = {}
  local primaryEnd = professionSlotCount + #frame.tabs
  for i, tab in ipairs(frame.tabs) do
    tab.skill = learned[professionSkillLines[routes[i].name]]
    local secondary = secondaryTabOrder[routes[i].name]
    local position = secondary and primaryEnd + secondary
      or (tab.skill and tab.skill.slot or professionSlotCount + i)
    orderedTabs[position] = tab
    tab.Background:SetVertexColor(unpack(tab.skill and colors.gold or colors.tabNeutral))
    tab:SetChecked(i == index)
    if not tab.skill and anchoredPlans[i] and anchoredPlans[i].learned then
      anchoredPlans[i] = nil
    end
  end

  local previousTab = frame
  for position = 1, primaryEnd + 2 do
    local tab = orderedTabs[position]
    if tab then
      local scale = tab.skill and 1 or 0.7
      if tab:GetScale() ~= scale then tab:SetScale(scale) end
      if tab.previousTab ~= previousTab then
        tab:ClearAllPoints()
        if previousTab == frame then
          tab:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, -60)
        else
          local gap = position == primaryEnd + 1 and 18 or 2
          tab:SetPoint("TOPLEFT", previousTab, "BOTTOMLEFT", 0, -gap)
        end
        tab.previousTab = previousTab
      end
      previousTab = tab
    end
  end
end

showRoute = function(index, keepScroll, resetPlan)
  keepScroll = keepScroll and active == index
  if debugSelected then
    debugSelected = nil
    frame.debugPage:Hide()
    frame.debugTab:SetChecked(false)
    clearCraftingFeedback(frame)
    frame.clearSkillFeedback()
  end
  if active ~= index or resetPlan then
    clearCraftingFeedback(frame)
    frame.clearSkillFeedback()
    frame.viewingCappedPlan = nil
  end
  active = index
  updateProfessionTabs(index)
  local skill = index and frame.tabs[index].skill
  local rank, maximum = skill and skill.rank or 1, skill and skill.maximum
  if resetPlan then
    settings.target = nextSkillTarget(rank)
  end
  local profession = index and routes[index].name
  local portraitIcon = profession and gameIconPath .. professionIcons[profession] or plannerIcon
  frame.PortraitContainer.portrait:SetTexture(portraitIcon)
  frame.TitleContainer.TitleText:SetText(profession and (plannerTitle .. " · " .. profession) or plannerTitle)
  frame.welcome:SetShown(index == nil)
  frame.targetControls:SetShown(index ~= nil)
  frame.applyEnchant:SetShown(profession == "Enchanting")
  if not index then
    frame.potionRoute:Hide()
    frame.guideFooter:Hide()
    frame.planPage:Hide()
    frame.trainPage:Show()
    frame.cappedBanner:Hide()
    selectedPlan = nil
    frame.copyPanel:Hide()
    return
  end
  local minimum = skill and math.min(rank, maxTarget) or targetStep
  local guide = professionGuide(index, minimum, skill, resetPlan)
  local route = guide.plan
  local target = route.cap
  frame.syncTarget(target, minimum, skill and rank)
  local training = nextTraining(profession, maximum)
  local capped = training ~= nil and rank == maximum
  if not capped then frame.viewingCappedPlan = nil end
  local showTraining = capped and not frame.viewingCappedPlan
  local choices = settings.recipeChoices[profession]
  frame.potionRoute:SetChecked(choices ~= nil and choices.potions == true)
  frame.potionRoute:SetShown(profession == "First Aid" and not settings.pickCheapest and not showTraining)
  frame.pickCheapest:SetChecked(settings.pickCheapest)
  frame.planPage:SetShown(not showTraining)
  frame.guideFooter:SetShown(not showTraining)
  frame.trainPage:SetShown(showTraining)
  frame.cappedBanner:SetShown(showTraining)
  frame.trainingButton:SetShown(capped and not showTraining)
  frame.craftingTime:SetText("Est. crafting  |cfff7ead1" .. guide.craftingTime .. "|r")
  trackCraftingCast(frame)
  if showTraining then
    selectedPlan = nil
    frame.copyPanel:Hide()
    frame.cappedIcon:SetTexture(skill.icon or gameIconPath .. professionIcons[profession])
    frame.cappedTitle:SetText(training.action or string.format("Train %s %s", training.name, profession))
    frame.cappedWarning:SetText(training.instructions or string.format(
      "You cannot gain more %s skill until you\nlearn %s (%s) from your trainer", profession, profession, training.name))
    local requirements = string.format("Skill cap reached at %d", maximum)
    if training.level then
      requirements = string.format("%s · Requires character level %d", requirements, training.level)
    end
    frame.cappedRequirements:SetText(requirements)
    local locationHeight = setRankLocations(frame.cappedLocations, nextTrainer(profession, maximum))
    frame.cappedBanner:SetHeight(77 + locationHeight + 13)
    return
  end
  selectedPlan = route
  if frame.copyPanel and not keepScroll then frame.copyPanel:Hide() end
  if capped then
    showNextTrainer(profession, rank, maximum)
  elseif rank >= target then
    frame.trainerStatus:SetText(string.format("Target reached at skill %d", rank))
    setRankLocations(frame.trainerLocations)
  elseif skill then
    showNextTrainer(profession, rank, maximum)
  else
    frame.trainerStatus:SetText("Learn " .. profession)
    setRankLocations(frame.trainerLocations, nextTrainer(profession, 0))
  end
  frame.layoutRankPanels(frame, frame:GetSize())
  local cost = route.cost
  frame.updateMarketPrompt()
  showMoney(frame.costs[1], cost.gross and -cost.gross)
  showMoney(frame.costs[2], cost.toBuy, false, true)
  showMoney(frame.costs[3], cost.owned, false, true)
  showMoney(frame.costs[4], route.from < route.cap and route.revenue or nil)
  showMoney(frame.costs[5], cost.net and -cost.net, true)
  showShoppingBagSpace(guide.bagSpace)
  local latestCompletedRow, currentSelector
  local display = displaySteps(guide.steps, profession, rank)
  local learningMarket = addon.PriceReader()
  local groupIndex = 0
  while #frame.steps < #display do addStepRow() end
  for i, row in ipairs(frame.steps) do
    local step = display[i]
    row:SetShown(step ~= nil)
    if step then
      if not step.learn then groupIndex = groupIndex + 1 end
      local recipeStep = step.learn and display[i - 1] or step
      local made = guide.made[recipeStep]
      local complete = rank >= step.to or (recipeStep.prep and made and made >= recipeStep.crafts)
      local current = not complete and rank >= step.from and rank < step.to
      if rank >= step.to then latestCompletedRow = i end
      row.profession, row.searchName, row.learning = profession, step.recipe, step.learn
      row.pathSelector, row.groupID = step.pathSelector, step.pathSelector and step.choice.id
      row.details = not complete and step.details or nil
      row.acquisition = step.acquisition or (step.recipe and acquisitionFor(profession, step.recipe))
      local craft = not step.pathSelector and not step.learn
      row.hasLearningLine = craft and display[i + 1] and display[i + 1].learn
      renderPaths(row, step.pathSelector and step.choice)
      row.marker:SetShown(not not (current and craft))
      row.icon:SetShown(not step.pathSelector)
      if step.pathSelector then
        iconRows[row] = nil
        if current and not currentSelector then currentSelector = i end
      else
        bindRecipeIcon(row, step.details or step, row.acquisition, step.item or step.recipe, profession, step.learn, complete)
      end
      row.check:SetShown(craft and not not complete)
      if step.pathSelector then
        row.background:SetColorTexture(0.12, 0.19, 0.26, 1)
      elseif current then
        row.background:SetColorTexture(0.78, 0.52, 0.20, 0.16)
      else
        row.background:SetColorTexture(0.94, 0.76, 0.54, groupIndex % 2 == 1 and 0.035 or 0)
      end
      local color = complete and colors.complete or (current and colors.current) or colors.text
      if craft then row.icon:SetPoint("TOPLEFT", stepColumns.icon, -rowPadding) end
      row.skill:SetShown(not step.learn)
      if not step.learn then
        row.skill:SetText(step.prep and "Prep" or string.format("%d - %d", step.from, step.to))
      end
      row.icon:SetSize(step.learn and 14 or 24, step.learn and 14 or 24)
      row.recipe:SetFontObject(step.pathSelector and fonts.heading or step.learn and fonts.note or fonts.body)
      paint(row.skill, color)
      paint(row.recipe, step.pathSelector and colors.gold or color)
      local remaining, copper
      if craft and not complete then
        remaining, copper = remainingCraft(step, made)
      end
      local comparison
      if craft and not step.prep and (complete or current) and skill then
        local spell = step.details and step.details.spellID
        comparison = addon.GetCraftComparison(profession, spell, step.from, step.to)
      end
      row.comparison:SetShown(comparison ~= nil)
      row.comparison:SetText(comparison or "")
      row.remainingCasts = remaining
      updateRowDuration(row, route)
      if craft then
        local quantity = remaining or step.crafts
        row.recipe:SetText(quantity and (step.recipe .. " x" .. quantity) or step.recipe)
      elseif step.pathSelector then
        row.recipe:SetText(step.choice.name or "Choose a path")
      end
      bindLearningSources(row, colors.muted)
      row.learnPrice:SetShown(not not step.learn)
      if step.learn then
        local price, caption = addon.GetAcquisitionPrice(profession, step.recipe, learningMarket)
        if price then
          local amount = price == 0 and "Free" or coinAmount(price)
          row.learnPrice:SetText(caption and (caption .. " " .. amount) or amount)
        else
          row.learnPrice:SetText(caption or "Price unknown")
        end
      end
      local hint = craft and not complete and step.fallbackAt and step.to >= step.fallbackAt and step.fallbackHint
      if hint then
        if not row.fallback then
          row.fallback = label(row, fonts.caption, stepColumns.recipe, 0, 1)
          row.fallback:SetWordWrap(true)
          paint(row.fallback, colors.muted)
        end
        row.fallback:SetText(hint)
      end
      if row.fallback then row.fallback:SetShown(not not hint) end
      if row.copper ~= copper then row.fittedWidth = nil end
      row.copper = copper
      row.chance:SetText(remaining and chanceText(step.details) or "")
      row.chance:SetShown(remaining ~= nil)
      row.cost:SetShown(remaining ~= nil)
      if not row.cost:IsShown() then row.cost:SetText(""); row.fittedWidth = nil end
      row.keep:SetText(step.keep and ("Keep ×" .. step.keep) or "")
      row.keep:SetShown(craft and step.keep ~= nil)
    end
  end

  showShoppingItems(frame.shoppingGroups[1], route.shoppingAuction)
  showShoppingItems(frame.shoppingGroups[2], route.shoppingVendor)
  frame.emptyShopping:SetShown(#route.shoppingAuction == 0 and #route.shoppingVendor == 0)
  frame.emptySteps:SetShown(#guide.steps == 0)
  frame.layoutShopping()
  if not keepScroll or latestCompletedRow ~= frame.latestCompletedRow then
    local scroll = frame.stepScroll
    local focus = currentSelector or (latestCompletedRow and math.min(latestCompletedRow + 1, #display))
    local offset = focus and frame.steps[focus].offset or 0
    stopWheelScroll(scroll)
    scroll:SetVerticalScroll(math.min(offset, scroll:GetVerticalScrollRange()))
  end
  frame.latestCompletedRow = latestCompletedRow
  if not keepScroll then
    stopWheelScroll(frame.itemScroll)
    frame.itemScroll:SetVerticalScroll(0)
  end
end

local function canUseDebug()
  return addon.IsAnimationDebugAccount and addon.IsAnimationDebugAccount()
end

local function refreshDebugTab(self)
  local allowed = canUseDebug()
  if not allowed and debugSelected then showRoute(active, true) end
  self.debugTab:SetShown(not not allowed)
end

local function showDebugPage()
  if debugSelected or not canUseDebug() then return end
  if not frame.debugPage then
    local page = insetPanel(frame, "TOPLEFT", 0, 0)
    page:ClearAllPoints()
    page:SetPoint("TOPLEFT", frame.targetControls, "BOTTOMLEFT", 0, -10)
    page:SetPoint("TOPRIGHT", frame.targetControls, "BOTTOMRIGHT", 0, -10)
    page:SetHeight(290)
    local skill = button(page, "Skill up (+1)", 14, 12, 174)
    skill:SetScript("OnClick", function() frame.previewSkillFeedback(true, false) end)
    local milestone = button(page, "Slider slide and splash", 196, 12, 174)
    milestone:SetScript("OnClick", function() frame.previewSkillFeedback(false, true) end)
    local both = button(page, "Both skill-up effects", 14, 44, 174)
    both:SetScript("OnClick", function() frame.previewSkillFeedback(true, true) end)
    local craft = button(page, "Crafting time (-23s)", 196, 44, 174)
    craft:SetScript("OnClick", function() showCraftingFeedback(frame, 23000) end)
    local balto = button(page, "Play Balto entrance", 14, 76, 174)
    balto:SetScript("OnClick", function() addon.PlayBaltoEntrance(frame) end)
    local heading = label(page, fonts.heading, 14, 148, 350)
    heading:SetText("Sample materials  ·  Have / Need")
    local sampleGroup = { rows = {} }
    for i, name in ipairs({ "Cloth", "Thread" }) do
      local row = CreateFrame("Frame", nil, page)
      row:SetPoint("TOPLEFT", 14, -172 - (i - 1) * 32)
      row:SetSize(350, 28)
      row.itemKey = name
      row.name = label(row, fonts.body, 0, 0, 180)
      row.name:SetText(name)
      row.count = label(row, fonts.caption, 190, 0, 80)
      row.count:SetText("20 / 20")
      row.loss = label(row, fonts.body, 285, 0, 54)
      paint(row.loss, colors.red)
      row.loss:Hide()
      row.lossAnimation = floatAndFade(row.loss, -18, 1.1, 0.35)
      sampleGroup.rows[i] = row
    end
    local function previewCraft(skillUp, milestone)
      for i, row in ipairs(sampleGroup.rows) do
        row.lossAnimation:Stop()
        row.loss:Hide()
        local used = i == 1 and 4 or 1
        row.count:SetText(string.format("%d / %d", 20 - used, skillUp and 20 - used or 20))
      end
      showCraftingFeedback(frame, 23000)
      if skillUp then
        frame.previewSkillFeedback(true, milestone)
      else
        frame.clearSkillFeedback()
        frame.syncTarget(100, 74, 74)
        showMaterialLosses({ Cloth = 4, Thread = 1 }, { sampleGroup })
      end
    end
    local noSkill = button(page, "Craft: no skill up", 196, 76, 174)
    noSkill:SetScript("OnClick", function() previewCraft(false, false) end)
    local withSkill = button(page, "Craft: skill up", 14, 108, 174)
    withSkill:SetScript("OnClick", function() previewCraft(true, false) end)
    local milestoneCraft = button(page, "Craft: milestone", 196, 108, 174)
    milestoneCraft:SetScript("OnClick", function() previewCraft(true, true) end)
    page.previewButtons = { noSkill, withSkill, milestoneCraft }
    page.sampleGroup = sampleGroup
    frame.debugPage = page
  end

  debugSelected = true
  for _, tab in ipairs(frame.tabs) do tab:SetChecked(false) end
  frame.debugTab:SetChecked(true)
  frame.PortraitContainer.portrait:SetTexture(gameIconPath .. "INV_Misc_Gear_01")
  frame.TitleContainer.TitleText:SetText(plannerTitle .. " · Animation Debug")
  frame.welcome:Hide()
  frame.planPage:Hide()
  frame.trainPage:Hide()
  frame.copyPanel:Hide()
  frame.potionRoute:Hide()
  frame.applyEnchant:Hide()
  clearCraftingFeedback(frame)
  frame.craftingTime:SetText("Est. crafting  |cfff7ead11m 00s|r")
  frame.clearSkillFeedback()
  frame.targetControls:Show()
  frame.syncTarget(100, 74, 74)
  frame.castBar:Hide()
  frame.debugPage:Show()
end

local function selectProfession(index, resetPlan)
  frame.viewingCappedPlan = nil
  showRoute(index, nil, resetPlan)
end

local function showGuideLink(plan)
  copyText = plan.url
  frame.copyHeading:SetText("Copy guide link (Ctrl+C)")
  local notes = frame.copyNotes
  local pins = addon.GetGuidePins and addon.GetGuidePins(plan.name)
  local text, links = locationLinks(plan.notes or "", pins)
  notes.destinations = links
  notes.label:SetText(text)
  notes:SetShown(text ~= "")
  frame.copyPanel:Show()
  local notesHeight = text ~= "" and math.ceil(notes.label:GetStringHeight()) or 0
  notes:SetHeight(math.max(1, notesHeight))
  frame.copyPanel:SetHeight(110 + (text ~= "" and notesHeight + 10 or 0))
  frame.copyBox:SetText(copyText)
  frame.copyBox:SetFocus()
  frame.copyBox:HighlightText()
end

local function plannerScreenSize()
  local scale = UIParent:GetEffectiveScale() / frame:GetEffectiveScale()
  return UIParent:GetWidth() * scale, UIParent:GetHeight() * scale
end

local function setPlannerSize(professions, width, height)
  if professions and professions.ProfessionsOverviewTab then
    frame:SetScale(professions:GetEffectiveScale() / UIParent:GetEffectiveScale())
  end
  local guideSpace = math.max(stepColumns.recipe + panelSizing.recipeMin, estimateWidth)
    + 2 * rowPadding + panelSizing.guideInsets + panelSizing.gap
  local minWidth = panelSizing.outer + math.max(guideSpace + panelSizing.shoppingMin,
    math.ceil(guideSpace / (1 - panelSizing.shoppingShare)))
  local minHeight = 560
  local screenWidth, screenHeight = plannerScreenSize()
  local tabOverhang = SidePanelTabButtonMixin.CalculateTabSizeBasedOnTabArt()
  local maxWidth = math.max(1, screenWidth - 24 - tabOverhang)
  local maxHeight = math.max(1, screenHeight - 24)
  minWidth, minHeight = math.min(minWidth, maxWidth), math.min(minHeight, maxHeight)
  frame:SetResizeBounds(minWidth, minHeight, maxWidth, maxHeight)
  frame:SetSize(math.min(maxWidth, math.max(minWidth, width or defaultWindowWidth)),
    math.min(maxHeight, math.max(minHeight, height or defaultWindowHeight)))
end

local function registerPlannerEvents(scheduleRefresh)
  frame:RegisterEvent("BAG_UPDATE_DELAYED")
  frame:RegisterEvent("SKILL_LINES_CHANGED")
  frame:RegisterEvent("CHAT_MSG_SKILL")
  frame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
  frame:RegisterEvent("TRADE_SKILL_DETAILS_UPDATE")
  frame:RegisterEvent("TRADE_SKILL_ITEM_CRAFTED_RESULT")
  frame:RegisterEvent("NEW_RECIPE_LEARNED")
  frame:RegisterEvent("SPELLS_CHANGED")
  frame:RegisterEvent("ITEM_DATA_LOAD_RESULT")
  frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
  frame:RegisterEvent("SPELL_DATA_LOAD_RESULT")
  frame:RegisterEvent("BN_CONNECTED")
  frame:RegisterEvent("BN_INFO_CHANGED")
  frame:RegisterUnitEvent("UNIT_SPELL_HASTE", "player")
  frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
  frame:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
  frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
  frame:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
  frame:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
  frame:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
  frame:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
  local timeRefreshPending
  local function scheduleCraftTimeRefresh()
    if timeRefreshPending or not selectedPlan or not frame:IsShown() or debugSelected then return end
    timeRefreshPending = true
    C_Timer.After(0, function()
      timeRefreshPending = nil
      local guide = active and anchoredPlans[active]
      if guide and guide.plan == selectedPlan and frame:IsShown() and not debugSelected then
        guide.craftingTime = formatDuration(addon.GetCraftingMilliseconds(guide.plan))
        frame.craftingTime:SetText("Est. crafting  |cfff7ead1" .. guide.craftingTime .. "|r")
        for _, row in ipairs(frame.steps) do
          if row:IsShown() and row.remainingCasts then updateRowDuration(row, guide.plan) end
        end
        frame.layoutShopping()
      end
    end)
  end
  frame:SetScript("OnEvent", function(self, event, ...)
    if event == "UNIT_SPELL_HASTE" or event == "PLAYER_EQUIPMENT_CHANGED" then
      scheduleCraftTimeRefresh()
      return
    end
    if event == "ITEM_DATA_LOAD_RESULT" or event == "GET_ITEM_INFO_RECEIVED" or event == "SPELL_DATA_LOAD_RESULT" then
      local id, success = ...
      local isSpell = event == "SPELL_DATA_LOAD_RESULT"
      addon.RefreshHoveredRecipe(isSpell, id, success)
      if isSpell and success and selectedPlan and selectedPlan.pendingCastTimes and selectedPlan.pendingCastTimes[id] then
        scheduleCraftTimeRefresh()
      end
      local refreshName = isSpell and pendingPathNames[id]
      if refreshName then pendingPathNames[id] = nil end
      local refreshIcon = addon.IconDataReady(isSpell, id, success)
      if refreshIcon or (refreshName and success ~= false) then
        for row in pairs(iconRows) do
          if (isSpell and row.iconSpellID == id) or (not isSpell and row.iconItemID == id) then
            if refreshIcon then paintIcon(row) end
            if refreshName and row.optionID and row:IsShown() and row:GetParent():IsShown() then
              if paintPathName(row) then frame.requestRowLayout() end
            end
          end
        end
      end
      return
    end
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
      trackCraftingCast(self)
      return
    end
    if event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_FAILED"
      or event == "UNIT_SPELLCAST_SUCCEEDED" then
      local _, id = ...
      if not (issecretvalue and issecretvalue(id)) and id and id == self.castBar.id then
        self.castBar.finishedID = id
        self.castBar:Hide()
      end
      if event ~= "UNIT_SPELLCAST_SUCCEEDED" then return end
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
      local cast = self.craftingCast
      local _, castID = ...
      if not cast or cast.finished or (issecretvalue and issecretvalue(castID)) or castID ~= cast.id then return end
      cast.finished = true
      local made = cast.guide.made
      made[cast.step] = (made[cast.step] or 0) + 1
      local plan = cast.guide.plan
      for group, option in pairs(cast.paths) do
        if plan.source.selectedPaths[group] == option then
          plan.startedPaths[group] = option
        end
      end
      local elapsed = GetTime() * 1000 - cast.startTime
      if elapsed > 0 and self:IsShown() and not debugSelected and anchoredPlans[active] == cast.guide then
        showCraftingFeedback(self, elapsed)
      end
      if not cast.step.prep and next(cast.before) then
        C_Timer.After(0.5, function()
          if not self:IsShown() or debugSelected or anchoredPlans[active] ~= cast.guide then return end
          local current = learnedProfessions()[professionSkillLines[cast.guide.plan.name]]
          if not current or current.rank ~= cast.rank then return end
          local getCount = C_Item and C_Item.GetItemCount or GetItemCount
          if not getCount then return end
          local losses = {}
          for key, count in pairs(cast.before) do
            local difference = count - (getCount(key, false) or 0)
            if difference > 0 then losses[key] = difference end
          end
          showRoute(active, true)
          showMaterialLosses(losses)
        end)
      end
    end
    if event == "BAG_UPDATE_DELAYED" and active and anchoredPlans[active] then
      anchoredPlans[active].checkBags = true
    end
    if event == "NEW_RECIPE_LEARNED" or event == "TRADE_SKILL_LIST_UPDATE" then
      for _, guide in pairs(anchoredPlans) do guide.refreshInputs = true end
    end
    if not self:IsShown() then return end
    if event == "BN_CONNECTED" or event == "BN_INFO_CHANGED" then
      refreshDebugTab(self)
      return
    end
    scheduleRefresh()
  end)
end

local function createPlanner()
  local sizing
  local tabOverhang = SidePanelTabButtonMixin.CalculateTabSizeBasedOnTabArt()
  frame = CreateFrame("Frame", "ForeverProfessionPlannerFrame", UIParent, "PortraitFrameTemplate")
  frame:SetPoint("CENTER")
  measureEstimateColumns(frame)
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:SetClampRectInsets(-13, tabOverhang, 16, -3)
  frame:SetMovable(true)
  frame:SetResizable(true)
  setPlannerSize(ProfessionsFrame, tonumber(settings.windowWidth), tonumber(settings.windowHeight))
  frame:EnableMouse(true)
  frame.Bg:SetColorTexture(unpack(colors.window))
  table.insert(UISpecialFrames, frame:GetName())

  local header = frame.TitleContainer
  header:EnableMouse(true)
  header:RegisterForDrag("LeftButton")
  header:SetScript("OnDragStart", function() frame:StartMoving() end)
  header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
  local title = header.TitleText
  title:SetFontObject(fonts.title)
  title:ClearAllPoints()
  title:SetPoint("CENTER", frame, "TOP", 0, -12)
  title:SetJustifyH("CENTER")

  frame.CloseButton:SetScript("OnClick", function() frame:Hide() end)
  frame.tabs = {}
  for i, route in ipairs(routes) do
    local index = i
    local tab = createSideTab(frame, gameIconPath .. professionIcons[route.name], function()
      selectProfession(index, true)
    end)
    tab.Background:SetDesaturated(true)
    tab:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText(route.name)
      if self.skill then
        GameTooltip:AddLine("Skill " .. self.skill.rank)
      else
        GameTooltip:AddLine("Preview from skill 1")
      end
      GameTooltip:Show()
    end)
    tab:SetScript("OnLeave", hideTooltip)
    frame.tabs[i] = tab
  end
  local debugTab = createSideTab(frame, gameIconPath .. "INV_Misc_Gear_01", function()
    if debugSelected then showRoute(active, true) else showDebugPage() end
  end)
  debugTab:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 0, 8)
  debugTab.Background:SetDesaturated(true)
  debugTab:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Animation Debug")
    GameTooltip:Show()
  end)
  debugTab:SetScript("OnLeave", hideTooltip)
  debugTab:Hide()
  frame.debugTab = debugTab
  frame:HookScript("OnShow", refreshDebugTab)

  local contentTop = 36
  local targetControlsHeight = 68
  local trainPage = CreateFrame("Frame", nil, frame)
  trainPage:SetPoint("TOPLEFT", 18, -contentTop)
  trainPage:SetPoint("BOTTOMRIGHT", -18, 18)
  frame.trainPage = trainPage

  local welcome = insetPanel(trainPage, "CENTER", 0, 0)
  welcome:SetSize(476, 160)
  frame.welcome = welcome
  local welcomeIcon = welcome:CreateTexture(nil, "ARTWORK")
  welcomeIcon:SetPoint("TOP", 0, -20)
  welcomeIcon:SetSize(36, 36)
  welcomeIcon:SetTexture(plannerIcon)
  local welcomeTitle = label(welcome, fonts.title, 28, 68, 420)
  welcomeTitle:SetJustifyH("CENTER")
  welcomeTitle:SetText("Choose a profession")
  local welcomeText = label(welcome, fonts.body, 28, 98, 420)
  welcomeText:SetJustifyH("CENTER")
  welcomeText:SetSpacing(4)
  welcomeText:SetText("Select a tab to open its guide. Gold borders mark learned professions.")

  local cappedBanner = insetPanel(trainPage, "TOP", 0, targetControlsHeight + 14)
  cappedBanner:SetWidth(604)
  frame.cappedBanner = cappedBanner
  addon.EnableItemLinks(cappedBanner)

  frame.cappedIcon = cappedBanner:CreateTexture(nil, "ARTWORK")
  frame.cappedIcon:SetPoint("TOPLEFT", 16, -13)
  frame.cappedIcon:SetSize(40, 40)

  frame.cappedTitle = label(cappedBanner, fonts.title, 68, 12, 520)
  frame.cappedRequirements = label(cappedBanner, fonts.caption, 68, 36, 520)
  surface(cappedBanner, 16, 63, 572, 1, 0.38, 0.28, 0.15)
  frame.cappedLocations = createRankLocations(cappedBanner, 16, 77, fonts.body, 572)

  local cappedWarning = cappedBanner:CreateFontString(nil, "OVERLAY")
  cappedWarning:SetFontObject(fonts.trainingWarning)
  cappedWarning:SetPoint("TOP", cappedBanner, "BOTTOM", 0, -26)
  cappedWarning:SetWidth(588)
  cappedWarning:SetJustifyH("CENTER")
  cappedWarning:SetSpacing(4)
  frame.cappedWarning = cappedWarning

  local viewPlan = button(trainPage, "View plan", 0, 0, 144)
  viewPlan:ClearAllPoints()
  viewPlan:SetPoint("TOP", cappedWarning, "BOTTOM", 0, -20)
  viewPlan:SetScript("OnClick", function()
    frame.viewingCappedPlan = true
    showRoute(active)
  end)

  local body = CreateFrame("Frame", nil, frame)
  body:SetPoint("TOPLEFT")
  body:SetPoint("BOTTOMRIGHT")
  frame.planPage = body
  local targetControls = insetPanel(frame, "TOPLEFT", 18, contentTop)
  targetControls:SetPoint("TOPRIGHT", -18, -contentTop)
  targetControls:SetHeight(targetControlsHeight)
  frame.targetControls = targetControls
  -- The stock portrait ring extends into the first line of the target panel.
  label(targetControls, fonts.caption, 52, 8, 110):SetText("Skill target")

  frame.targetValue = targetControls:CreateFontString(nil, "OVERLAY")
  frame.targetValue:SetFontObject(fonts.heading)
  frame.targetValue:SetPoint("TOP", 0, -6)
  paint(frame.targetValue, colors.text)

  local skillGain = targetControls:CreateFontString(nil, "OVERLAY")
  skillGain:SetFontObject(fonts.body)
  skillGain:SetPoint("BOTTOMLEFT", frame.targetValue, "TOPLEFT", 0, -2)
  skillGain:Hide()
  local skillGainAnimation = floatAndFade(skillGain, 18, 0.85, 0.20)

  frame.craftingTime = targetControls:CreateFontString(nil, "OVERLAY")
  frame.craftingTime:SetFontObject(fonts.caption)
  frame.craftingTime:SetPoint("TOPRIGHT", -13, -8)

  frame.craftingFeedback = targetControls:CreateFontString(nil, "OVERLAY")
  frame.craftingFeedback:SetFontObject(fonts.body)
  frame.craftingFeedback:SetPoint("BOTTOMRIGHT", frame.craftingTime, "TOPRIGHT", 0, 2)
  paint(frame.craftingFeedback, colors.green)
  frame.craftingFeedback:Hide()

  frame.craftingFeedbackAnimation = floatAndFade(frame.craftingFeedback, 24, 1.2, 0.35)
  frame:HookScript("OnHide", clearCraftingFeedback)

  do
    local bar = CreateFrame("StatusBar", nil, targetControls)
    frame.castBar = bar
    bar:SetPoint("TOPLEFT", 13, -targetControlsHeight)
    bar:SetPoint("TOPRIGHT", -13, -targetControlsHeight)
    bar:SetHeight(20)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(0.42, 0.30, 0.13)
    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.11, 0.09, 0.06, 1)
    bar.timer = bar:CreateFontString(nil, "OVERLAY")
    bar.timer:SetFontObject(fonts.caption)
    bar.timer:SetPoint("RIGHT", -7, 0)
    bar.timer:SetJustifyH("RIGHT")
    bar.label = bar:CreateFontString(nil, "OVERLAY")
    bar.label:SetFontObject(fonts.body)
    bar.label:SetPoint("LEFT", 7, 0)
    bar.label:SetPoint("RIGHT", bar.timer, "LEFT", -10, 0)
    bar.label:SetJustifyH("LEFT")
    bar.label:SetWordWrap(false)
    bar:Hide()
    bar:SetScript("OnUpdate", updateCastProgress)
    frame:HookScript("OnHide", function() bar:Hide() end)
    frame:HookScript("OnShow", trackCraftingCast)
  end

  local targetBar = CreateFrame("Frame", nil, targetControls)
  targetBar:SetPoint("TOPLEFT", 13, -27)
  targetBar:SetPoint("TOPRIGHT", -13, -27)
  targetBar:SetHeight(22)

  local targetSlider = CreateFrame("Slider", nil, targetBar)
  targetSlider:SetPoint("TOPRIGHT")
  targetSlider:SetHeight(22)
  targetSlider:SetOrientation("HORIZONTAL")
  targetSlider:EnableMouse(true)
  targetSlider:SetValueStep(1)
  targetSlider:SetObeyStepOnDrag(true)

  local track = targetBar:CreateTexture(nil, "BACKGROUND")
  track:SetPoint("LEFT")
  track:SetPoint("RIGHT")
  local trackHeight = 14
  track:SetHeight(trackHeight)
  track:SetColorTexture(0.51, 0.36, 0.19, 1)

  local trough = targetBar:CreateTexture(nil, "BACKGROUND", nil, 1)
  trough:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
  trough:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", -1, 1)
  trough:SetColorTexture(0.075, 0.052, 0.033, 1)

  local thumbWidth = 10
  local thumb = targetSlider:CreateTexture(nil, "OVERLAY")
  thumb:SetSize(thumbWidth, 18)
  thumb:SetColorTexture(0.96, 0.75, 0.37, 1)
  tintGradient(thumb, { 0.64, 0.41, 0.16, 1 }, { 1, 0.86, 0.52, 1 })
  targetSlider:SetThumbTexture(thumb)

  local completed = targetBar:CreateTexture(nil, "ARTWORK")
  completed:SetPoint("TOPLEFT", trough)
  completed:SetPoint("BOTTOMLEFT", trough)
  completed:SetColorTexture(0.36, 0.62, 0.40, 1)
  tintGradient(completed, { 0.22, 0.41, 0.24, 1 }, { 0.57, 0.77, 0.59, 1 })

  local fill = targetBar:CreateTexture(nil, "ARTWORK")
  fill:SetPoint("BOTTOMRIGHT", thumb, "CENTER", 0, 1 - trackHeight / 2)
  fill:SetColorTexture(0.73, 0.47, 0.18, 1)
  tintGradient(fill, { 0.49, 0.25, 0.07, 1 }, { 0.88, 0.62, 0.25, 1 })

  local sparkLayer = CreateFrame("Frame", nil, targetBar)
  sparkLayer:SetAllPoints()
  sparkLayer:SetFrameLevel(targetSlider:GetFrameLevel() + 1)
  local spark = sparkLayer:CreateTexture(nil, "OVERLAY")
  spark:SetAtlas("ui-castingbar-pip")
  spark:SetBlendMode("ADD")
  spark:SetSize(9, 22)
  spark:SetPoint("CENTER", completed, "RIGHT")

  local splash = sparkLayer:CreateTexture(nil, "OVERLAY", nil, 1)
  splash:SetAtlas("ui-castingbar-pip")
  splash:SetBlendMode("ADD")
  splash:SetVertexColor(0.66, 1, 0.78)
  splash:SetPoint("CENTER", spark, "CENTER")
  splash:Hide()

  local ticks = {}
  for _, milestone in ipairs(skillMilestones) do
    local tick = CreateFrame("Button", nil, targetBar)
    tick:SetSize(34, 18)
    tick:SetFrameLevel(targetSlider:GetFrameLevel() + 1)

    local mark = tick:CreateTexture(nil, "ARTWORK")
    mark:SetPoint("CENTER")
    mark:SetSize(17, 14)
    mark:SetAtlas("ui-hud-actionbar-pageuparrow-up")

    local highlight = tick:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAtlas("ui-hud-actionbar-pageuparrow-mouseover")
    tick:SetHighlightTexture(highlight)
    highlight:SetAllPoints(mark)

    tick:SetScript("OnClick", function() targetSlider:SetValue(milestone) end)
    tick:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("Plan to skill " .. milestone)
      GameTooltip:Show()
    end)
    tick:SetScript("OnLeave", hideTooltip)
    tick:SetScript("OnHide", hideTooltip)
    ticks[milestone] = tick
  end

  local targetMinimum, trackMinimum = targetStep, targetStep
  local visualMinimum, displayedSkill = targetStep, nil
  local slideFrom, slideElapsed
  local slideDuration, splashDuration = 0.22, 0.32
  local pixelsPerSkill
  local updatingTarget

  local function layoutEarnedSkill()
    local edge = thumbWidth / 2 + (visualMinimum - trackMinimum) * pixelsPerSkill
    -- The last point of skill fills the remaining half-thumb of track.
    local endPadding = (thumbWidth / 2 - 1) * math.max(0, visualMinimum - (maxTarget - 1))
    completed:SetWidth(math.max(0, math.min(edge - 1 + endPadding, targetBar:GetWidth() - 2)))
  end

  local function stopSkillSlide()
    slideElapsed = nil
    sparkLayer:SetScript("OnUpdate", nil)
    splash:Hide()
  end

  local function animateSkillSlide(_, elapsed)
    slideElapsed = slideElapsed + elapsed
    local remaining = 1 - math.min(1, slideElapsed / slideDuration)
    visualMinimum = targetMinimum - (targetMinimum - slideFrom) * remaining ^ 2
    layoutEarnedSkill()

    local splashProgress = (slideElapsed - slideDuration) / splashDuration
    if splashProgress >= 1 then
      stopSkillSlide()
    elseif splashProgress >= 0 then
      splash:SetSize(14 + 28 * splashProgress, 20 + 8 * splashProgress)
      splash:SetAlpha(0.85 * (1 - splashProgress) ^ 2)
      splash:Show()
    end
  end

  local function playSkillGain(amount)
    local color = ChatTypeInfo.SKILL
    skillGainAnimation:Stop()
    skillGain:SetTextColor(color.r, color.g, color.b)
    skillGain:SetFormattedText("+%d", amount)
    skillGain:Show()
    skillGainAnimation:Play()
  end

  local function startSkillSlide()
    slideFrom, slideElapsed = visualMinimum, 0
    splash:Hide()
    sparkLayer:SetScript("OnUpdate", animateSkillSlide)
  end

  frame.clearSkillFeedback = function()
    displayedSkill = nil
    skillGainAnimation:Stop()
    skillGain:Hide()
    stopSkillSlide()
  end
  targetControls:HookScript("OnHide", frame.clearSkillFeedback)

  local function layoutTargetBar(bar)
    local width = bar:GetWidth()
    pixelsPerSkill = math.max(0, width - thumbWidth) / (maxTarget - trackMinimum)
    -- The slider's interactive range follows the earned skill immediately.
    local offset = (targetMinimum - trackMinimum) * pixelsPerSkill
    targetSlider:SetPoint("TOPLEFT", offset, 0)
    layoutEarnedSkill()
    for milestone, tick in pairs(ticks) do
      local x = thumbWidth / 2 + (milestone - trackMinimum) * pixelsPerSkill
      tick:SetPoint("TOP", bar, "BOTTOMLEFT", x, 0)
    end
  end
  targetBar:SetScript("OnSizeChanged", layoutTargetBar)

  frame.syncTarget = function(target, minimum, currentSkill)
    updatingTarget = true
    if not debugSelected and displayedSkill and currentSkill and currentSkill > displayedSkill then
      playSkillGain(currentSkill - displayedSkill)
      if minimum > targetMinimum and math.floor(minimum / targetStep) > math.floor(targetMinimum / targetStep) then
        startSkillSlide()
      end
    elseif displayedSkill and (not currentSkill or currentSkill < displayedSkill) then
      frame.clearSkillFeedback()
    end
    displayedSkill = currentSkill

    if targetMinimum ~= minimum and minimum < maxTarget then
      targetSlider:SetMinMaxValues(minimum, maxTarget)
    end
    targetMinimum = minimum
    if not slideElapsed then visualMinimum = minimum end
    local hasSkill = currentSkill ~= nil
    trackMinimum = hasSkill and 0 or targetStep
    layoutTargetBar(targetBar)
    targetSlider:SetShown(minimum < maxTarget)
    targetSlider:EnableMouse(not debugSelected)
    targetSlider:SetValue(target)
    completed:SetShown(hasSkill)
    spark:SetShown(hasSkill)
    fill:SetPoint("TOPLEFT", hasSkill and completed or trough, hasSkill and "TOPRIGHT" or "TOPLEFT")
    fill:SetShown(target > minimum)
    local skillColor = hasSkill and "91c497" or "b7a68b"
    frame.targetValue:SetText(string.format("|cff%s%d|r / |cfff5c173%d|r", skillColor, currentSkill or 0, target))
    for milestone, tick in pairs(ticks) do
      local enabled = not debugSelected and milestone >= minimum
      tick:SetEnabled(enabled)
      tick:SetAlpha(enabled and 1 or 0.35)
    end
    updatingTarget = false
  end

  frame.previewSkillFeedback = function(showGain, showMilestone)
    local rank = showMilestone and 75 or 73
    frame.clearSkillFeedback()
    frame.syncTarget(100, rank - 1, rank - 1)
    if showMilestone then startSkillSlide() end
    frame.syncTarget(100, rank, rank)
    if showGain then playSkillGain(1) end
  end

  targetSlider:SetMinMaxValues(targetMinimum, maxTarget)
  targetSlider:SetScript("OnValueChanged", function(_, value)
    if updatingTarget or debugSelected then return end
    local target = snapTarget(value, targetMinimum, active)
    if target ~= snapTarget(settings.target, targetMinimum, active) then
      settings.target = target
      showRoute(active)
    elseif value ~= target then
      updatingTarget = true
      targetSlider:SetValue(target)
      updatingTarget = false
    end
  end)
  local refreshPending
  local function scheduleRefresh()
    if refreshPending or not frame:IsShown() or debugSelected then return end
    refreshPending = true
    C_Timer.After(0, function()
      refreshPending = nil
      if frame:IsShown() and not debugSelected then showRoute(active, true) end
    end)
  end
  addon.OnCraftHistoryChanged = scheduleRefresh
  addon.OnAcquisitionPricesChanged = scheduleRefresh
  local function refreshPrices()
    if active and anchoredPlans[active] then anchoredPlans[active].checkPrices = true end
    scheduleRefresh()
  end
  addon.OnPricesChanged = function()
    if frame:IsShown() then frame.updateMarketPrompt(addon.CheckMarketPrices(true)) end
    refreshPrices()
  end
  -- Auction sources without change notifications are checked only while the planner is visible.
  local priceTicker
  frame:HookScript("OnShow", function()
    if priceTicker or not C_Timer.NewTicker then return end
    priceTicker = C_Timer.NewTicker(15, function()
      if sizing or debugSelected or not frame:IsShown() then return end
      frame.updateMarketPrompt(addon.CheckMarketPrices(true))
      if selectedPlan and addon.PlanPricesChanged(selectedPlan) then refreshPrices() end
    end)
  end)
  frame:HookScript("OnHide", function()
    if priceTicker then priceTicker:Cancel(); priceTicker = nil end
  end)
  addon.OnLegacyRankChanged = function()
    if frame:IsShown() and active and not debugSelected then showRoute(active, true) end
  end
  registerPlannerEvents(scheduleRefresh)

  local trainerTop = contentTop + targetControlsHeight + 10
  frame.trainerStatus = label(body, fonts.heading, 30, trainerTop, 1)
  addon.EnableItemLinks(body)
  frame.trainerStatus:SetPoint("TOPRIGHT", -168, -trainerTop)
  frame.trainingButton = button(body, "Training", 0, 0, 128)
  frame.trainingButton:ClearAllPoints()
  frame.trainingButton:SetPoint("TOPRIGHT", -30, -trainerTop)
  frame.trainingButton:SetScript("OnClick", function() selectProfession(active) end)
  frame.trainerLocations = createRankLocations(body, 30, trainerTop + 20, fonts.caption, 572)
  local panelTop = trainerTop + 49
  local stepPanel = insetPanel(body, "TOPLEFT", 18, panelTop)
  local rightPanel = insetPanel(body, "TOPRIGHT", -18, panelTop)
  local itemPanel = rightPanel
  frame.shoppingPage = itemPanel
  local stepHeaderTop = 12
  local stepScrollTop = 37
  local stepInset = 9
  local columnRule = surface(stepPanel, stepInset, 33, 1, 1, 0.38, 0.28, 0.15)
  columnRule:SetPoint("TOPRIGHT", -12, -33)
  label(stepPanel, fonts.heading, stepInset + stepColumns.skill, stepHeaderTop, 66):SetText("Skill")
  local recipeHeading = label(stepPanel, fonts.heading, stepInset + stepColumns.recipe, stepHeaderTop, 170)
  recipeHeading:SetText("Recipe")
  recipeHeading:SetWidth(math.ceil(recipeHeading:GetUnboundedStringWidth()) + 1)
  frame.pickCheapest = labeledCheckButton(stepPanel, "Pick cheapest for me",
    "Choose the guide path with the lowest known remaining purchase cost. Uncheck to choose recipes yourself.", function(self)
      settings.pickCheapest = not not self:GetChecked()
      for _, guide in pairs(anchoredPlans) do guide.refreshInputs = true end
      showRoute(active, true)
    end, recipeHeading)
  frame.estimateHeading = label(stepPanel, fonts.heading, 0, stepHeaderTop, 100)
  frame.estimateHeading:ClearAllPoints()
  frame.estimateHeading:SetJustifyH("RIGHT")
  frame.estimateHeading:SetText("Estimates")
  frame.estimateHeading:SetWidth(math.ceil(frame.estimateHeading:GetUnboundedStringWidth()) + 1)
  local checkWidth = frame.pickCheapest:GetWidth() + 3 + frame.pickCheapest.captionWidth
  local headerWidth = stepColumns.recipe + recipeHeading:GetWidth() + 10 + checkWidth
    + rowPadding + frame.estimateHeading:GetWidth() + rowPadding
  frame.emptySteps = label(stepPanel, fonts.body, stepInset + stepColumns.skill, stepScrollTop + 8, 295)
  frame.emptySteps:SetText("No recipes for this skill range.")
  frame.stepScroll, frame.stepContent = scrollArea(stepPanel, stepInset, stepScrollTop, 1, 1)
  frame.steps = {}

  frame.shoppingHeading = label(itemPanel, fonts.heading, 12, 10, 160)
  frame.shoppingHeading:SetText("Shopping")
  frame.itemScroll, frame.itemContent = scrollArea(itemPanel, 12, 1, 1, 1)
  frame.emptyShopping = label(frame.itemContent, fonts.caption, 0, 0, 180)
  frame.emptyShopping:SetText("No materials needed")
  frame.emptyShopping:Hide()
  frame.shoppingCountHeading = label(frame.itemContent, fonts.caption, 0, 1, 1)
  frame.shoppingCountHeading:ClearAllPoints()
  frame.shoppingCountHeading:SetPoint("TOPRIGHT", -3, -1)
  frame.shoppingCountHeading:SetJustifyH("RIGHT")
  frame.shoppingCountHeading:SetWordWrap(false)
  frame.shoppingCountHeading:SetText("Have / Need")
  frame.shoppingCountHeading:SetWidth(math.ceil(frame.shoppingCountHeading:GetUnboundedStringWidth()) + 2)

  frame.shoppingGroups = {}
  for i, caption in ipairs({ "Auction House", "Vendor supplies" }) do
    local heading = label(frame.itemContent, fonts.body, 0, 0, 130)
    paint(heading, colors.current)
    heading:SetText(caption)
    heading:Hide()
    frame.shoppingGroups[i] = { heading = heading, rows = {} }
  end

  frame.scan = button(itemPanel, "Scan AH", 0, 0, 76)
  frame.scan:ClearAllPoints()
  frame.scan:SetPoint("TOPLEFT", 12, -37)
  local prompt = CreateFrame("Frame", nil, frame)
  frame.marketPrompt = prompt
  prompt:SetAllPoints(frame)
  prompt:SetFrameLevel(frame:GetFrameLevel() + 30)
  prompt:EnableMouse(true)
  prompt:EnableMouseWheel(true)
  local shade = prompt:CreateTexture(nil, "BACKGROUND")
  shade:SetAllPoints()
  shade:SetColorTexture(0, 0, 0, 0.55)
  local dialog = CreateFrame("Frame", nil, prompt, "BackdropTemplate")
  dialog:SetPoint("CENTER")
  dialog:SetSize(380, 162)
  styleWindow(dialog)
  label(dialog, fonts.heading, 18, 17, 344):SetText("No auction prices available")
  prompt.message = label(dialog, fonts.body, 18, 45, 344)
  prompt.message:SetWordWrap(true)
  prompt.scan = button(dialog, "Scan AH", 81, 120, 90)
  prompt.dismiss = button(dialog, "Continue without prices", 181, 120, 181)
  prompt:Hide()
  local sessionDismissed = {}
  local function dismissals(scope)
    if scope ~= addon.IdentifiedMarket() then return sessionDismissed end
    if type(settings.dismissedMarketPrompts) ~= "table" then settings.dismissedMarketPrompts = {} end
    return settings.dismissedMarketPrompts
  end
  local function dismiss()
    if prompt.scope then dismissals(prompt.scope)[prompt.scope] = true end
    prompt:Hide()
  end
  prompt.dismiss:SetScript("OnClick", dismiss)
  local function scan()
    local ok, message = addon.StartPriceScan()
    if ok then dismiss() elseif message then print(plannerTitle .. ": " .. message) end
    scheduleRefresh()
  end
  addon.OnPriceScanFinished = function(message) print(plannerTitle .. ": " .. message) end
  prompt.scan:SetScript("OnClick", scan)
  frame.scan:SetScript("OnClick", scan)
  frame.updateMarketPrompt = function(available, scope)
    if not frame:IsShown() then return end
    if not scope then available, scope = addon.CheckMarketPrices() end
    local atHouse, scanning = addon.AtAuctionHouse(), addon.PriceScanInProgress()
    local dismissed = dismissals(scope)
    if available then dismissed[scope] = nil end
    prompt.scope = scope
    local nextAction = atHouse and "Scan this auction house to add prices."
      or "At an auction house, choose Scan AH in Shopping to add prices."
    prompt.message:SetText("You can follow the guide and use Shopping without prices.\n" .. nextAction)
    prompt.scan:SetShown(atHouse)
    prompt:SetShown(available == false and not dismissed[scope] and not scanning and not debugSelected)
    frame.scan:SetShown(available == false and atHouse and not scanning)
    local status = scanning and addon.ScanStatus() or ""
    local cost = selectedPlan and selectedPlan.cost
    if cost and #cost.missing > 0 and available ~= false then
      local missing = ("Prices missing for %d item%s."):format(#cost.missing, #cost.missing == 1 and "" or "s")
      status = status and status ~= "" and status .. "\n" .. missing or missing
    end
    status = status or ""
    if frame.priceStatus:GetText() ~= status then
      frame.priceStatus:SetText(status)
      if frame.layoutShopping then frame.layoutShopping() end
    end
  end
  addon.OnMarketAvailabilityChanged = frame.updateMarketPrompt
  frame:HookScript("OnShow", function() frame.updateMarketPrompt() end)

  local totalRule = surface(itemPanel, 12, 149, 1, 1, 0.36, 0.26, 0.15)
  totalRule:SetPoint("TOPRIGHT", -12, -149)
  frame.costs = {}
  for i, caption in ipairs({ "All materials", "To buy", "Already owned", "Vendor sales", "Net cost" }) do
    local y = i == 5 and 155 or 68 + (i - 1) * 20
    local component = i == 2 or i == 3
    label(itemPanel, component and fonts.note or (i == 5 and fonts.body or fonts.caption),
      component and 24 or 12, y, 98):SetText(caption)
    local value = label(itemPanel, component and fonts.note or fonts.body, 0, y, component and 110 or 128)
    value:ClearAllPoints()
    value:SetPoint("TOPRIGHT", -12, -y)
    value:SetJustifyH("RIGHT")
    value:SetMaxLines(1)
    frame.costs[i] = value
  end
  frame.priceStatus = label(itemPanel, fonts.note, 12, 176, 1)
  frame.priceStatus:SetWordWrap(true)
  paint(frame.priceStatus, colors.muted)
  frame.bagSpace = label(itemPanel, fonts.note, 12, 176, 1)
  frame.bagSpace:SetWordWrap(true)
  local shoppingRule = surface(itemPanel, 12, 0, 1, 1, 0.38, 0.28, 0.15)

  local footer = CreateFrame("Frame", nil, frame)
  footer:SetPoint("BOTTOMLEFT", 18, 10)
  footer:SetPoint("BOTTOMRIGHT", -18, 10)
  footer:SetHeight(25)

  frame.potionRoute = labeledCheckButton(footer, "Potion path",
    "Use potions and poultices at skill 1–75, 90–150, and 275–300.", function(self)
      local choices = settings.recipeChoices["First Aid"] or {}
      settings.recipeChoices["First Aid"] = choices
      choices.potions = not not self:GetChecked()
      if anchoredPlans[active] then anchoredPlans[active].refreshInputs = true end
      showRoute(active, true)
    end)

  local applyEnchant = button(footer, "Apply enchant", 0, 0, 128)
  applyEnchant:ClearAllPoints()
  applyEnchant:SetPoint("TOPRIGHT", footer, "TOPRIGHT", 0, -1)
  applyEnchant:Hide()
  applyEnchant:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Apply selected enchant")
    GameTooltip:AddLine("In the Enchanting window, select an enchant and put an item in its target slot.", 1, 1, 1, true)
    GameTooltip:AddLine("Replaces the existing enchant on that item.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  applyEnchant:SetScript("OnLeave", hideTooltip)
  applyEnchant:SetScript("OnHide", hideTooltip)
  applyEnchant:SetScript("OnClick", function()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    local info = page and page:IsVisible() and page.professionInfo
    local transaction = info and (info.parentProfessionID or info.professionID) == professionSkillLines.Enchanting
      and page.SchematicForm:GetTransaction()
    if not transaction or not transaction:GetEnchantAllocation() then
      print(plannerTitle .. ": Select an enchant and place an item in the Enchanting window's target slot.")
      return
    end
    local create = page.CreateButton
    if not create:IsVisible() or not create:IsEnabled() or StaticPopup_FindVisible("REPLACE_ENCHANT") then return end
    -- Based on the WoW Professions macro. Accept only the overwrite prompt from this craft.
    create:Click()
    local overwrite = StaticPopup_FindVisible("REPLACE_ENCHANT")
    if overwrite then overwrite:GetButton1():Click() end
  end)
  frame.applyEnchant = applyEnchant

  local guideFooter = CreateFrame("Frame", nil, footer)
  guideFooter:SetAllPoints()
  frame.guideFooter = guideFooter
  local divider = guideFooter:CreateTexture(nil, "BACKGROUND")
  divider:SetPoint("TOPLEFT")
  divider:SetPoint("TOPRIGHT")
  divider:SetHeight(1)
  divider:SetColorTexture(0.38, 0.30, 0.21, 0.75)

  local credit = guideFooter:CreateFontString(nil, "OVERLAY")
  credit:SetFontObject(fonts.note)
  paint(credit, colors.muted)
  credit:SetPoint("TOPLEFT", 0, -5)
  credit:SetText("Guide data from")

  local guideLink = CreateFrame("Button", nil, guideFooter)
  frame.guideLink = guideLink
  guideLink:SetPoint("LEFT", credit, "RIGHT", 4, 0)
  local linkText = guideLink:CreateFontString(nil, "OVERLAY")
  linkText:SetFontObject(fonts.note)
  linkText:SetPoint("LEFT")
  linkText:SetText("WoW Professions")
  paint(linkText, colors.current)
  guideLink:SetSize(linkText:GetStringWidth() + 2, 18)
  guideLink:SetScript("OnEnter", function(self)
    paint(linkText, colors.gold)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Copy guide link")
    GameTooltip:Show()
  end)
  guideLink:SetScript("OnLeave", function(self)
    paint(linkText, colors.current)
    hideTooltip(self)
  end)
  guideLink:SetScript("OnHide", hideTooltip)
  guideLink:SetScript("OnClick", function()
    if selectedPlan then showGuideLink(selectedPlan) end
  end)

  local shop = button(itemPanel, "Shop in Auctionator", 0, 0, 1)
  shop:ClearAllPoints()
  shop:SetPoint("BOTTOMLEFT", 12, 10)
  shop:SetPoint("BOTTOMRIGHT", -12, 10)
  shop:SetHeight(28)
  frame.shopButton = shop
  shop:SetScript("OnClick", function()
    local search = Auctionator and Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.MultiSearchAdvanced
    local function feedback(message)
      UIErrorsFrame:AddMessage(message, unpack(colors.gold))
    end
    if type(search) ~= "function" then feedback("Enable Auctionator to use its shopping search.") return end
    if not ((AuctionHouseFrame and AuctionHouseFrame:IsShown()) or (AuctionFrame and AuctionFrame:IsShown())) then
      feedback("Open the auction house to shop in Auctionator.")
      return
    end
    if not selectedPlan then feedback("Choose a profession to shop for its materials.") return end
    -- Re-read bags on click, including intermediates bought since the last bag event.
    local skill = learnedProfessions()[professionSkillLines[selectedPlan.name]]
    local plan = addon.GetPlan(active, selectedPlan.cap, true, skill and skill.rank or selectedPlan.from,
      selectedPlan, false, skill and skill.maximum, nil, nil,
      { freezePaths = true, overtimeRank = selectedPlan.options.overtimeRank, actualSkill = skill and skill.rank or false })
    local terms = addon.AuctionatorSearchTerms(plan)
    if #terms == 0 then feedback("You have all the auction materials for this path.") return end
    if not pcall(search, "Forever Profession Trainer", terms) then
      feedback("Auctionator is not ready. Reopen the auction house and try again.")
    end
  end)

  frame.copyPanel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
  frame.copyPanel:SetFrameLevel(frame:GetFrameLevel() + 8)
  frame.copyPanel:SetSize(584, 110)
  frame.copyPanel:SetPoint("CENTER")
  frame.copyPanel:EnableMouse(true)
  styleWindow(frame.copyPanel)
  frame.copyHeading = label(frame.copyPanel, fonts.heading, 14, 14, 526)
  local dismiss = button(frame.copyPanel, "Close", 502, 72, 68)
  dismiss:ClearAllPoints()
  dismiss:SetPoint("BOTTOMRIGHT", -14, 14)
  dismiss:SetScript("OnClick", function() frame.copyPanel:Hide() end)
  local box = CreateFrame("EditBox", nil, frame.copyPanel, "InputBoxTemplate")
  box:SetPoint("TOPLEFT", 17, -42)
  box:SetSize(550, 25)
  box:SetAutoFocus(false)
  box:SetFontObject(fonts.body)
  box:SetScript("OnEscapePressed", function() frame.copyPanel:Hide() end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self:SetText(copyText)
      self:HighlightText()
    end
  end)
  frame.copyBox = box
  local notes = CreateFrame("Frame", nil, frame.copyPanel)
  notes:SetPoint("TOPLEFT", 14, -76)
  notes:SetWidth(552)
  notes:EnableMouse(true)
  addon.EnableItemLinks(notes)
  notes.label = label(notes, fonts.note, 0, 0, 552)
  notes.label:SetWordWrap(true)
  notes:SetScript("OnHyperlinkClick", function(self, link, _, buttonName)
    if buttonName ~= "LeftButton" then return end
    local location = self.destinations and self.destinations[link]
    if location then
      if canPinLocation(location) then
        self.location = location
        openPinnedLocation(self)
      else
        waypointError("Waypoints are unavailable for this location.")
      end
    end
  end)
  frame.copyNotes = notes
  frame.copyPanel:SetScript("OnHide", function() box:ClearFocus() end)
  frame.copyPanel:Hide()

  local resize = CreateFrame("Button", nil, frame)
  resize:SetSize(18, 18)
  resize:SetPoint("BOTTOMRIGHT", -1, 1)
  resize:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  resize:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  resize:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")

  frame.layoutShopping = function()
    local itemWidth, panelHeight = rightPanel:GetSize()
    frame.priceStatus:SetWidth(itemWidth - 24)
    frame.bagSpace:SetWidth(itemWidth - 24)
    local y = 176
    local priceStatus = frame.priceStatus:GetText()
    if priceStatus and priceStatus ~= "" then
      y = y + math.max(12, math.ceil(frame.priceStatus:GetStringHeight())) + 5
    end
    if frame.bagSpace:IsShown() then
      frame.bagSpace:SetPoint("TOPLEFT", 12, -y)
      y = y + math.max(12, math.ceil(frame.bagSpace:GetStringHeight())) + 8
    end
    shoppingRule:SetPoint("TOPLEFT", 12, -y)
    shoppingRule:SetPoint("TOPRIGHT", -12, -y)
    local top = y + 9
    frame.itemScroll:SetPoint("TOPLEFT", 12, -top)
    frame.itemScroll:SetSize(itemWidth - 39, math.max(1, panelHeight - top - 47))
    updateScrollAreas()
  end

  local layoutDirty, layoutScheduled
  local lastWidth, lastHeight, lastTrainerHeight, lastCastSpace
  local function layoutPanels(_, width, height)
    local locations = frame.trainerLocations
    if locations:GetWidth() ~= width - 60 then layoutRankLocations(locations, width - 60) end
    local trainerHeight = math.max(20, locations:GetHeight())
    local castSpace = frame.castBar:IsShown() and frame.castBar:GetHeight() + 5 or 0
    if castSpace ~= lastCastSpace then
      targetControls:SetHeight(targetControlsHeight + castSpace)
      body:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -castSpace)
      cappedBanner:SetPoint("TOP", 0, -(targetControlsHeight + castSpace + 14))
    elseif width == lastWidth and height == lastHeight and trainerHeight == lastTrainerHeight then
      return
    end
    lastCastSpace = castSpace
    lastWidth, lastHeight, lastTrainerHeight, layoutDirty = width, height, trainerHeight, true
    local contentWidth = width - panelSizing.outer
    panelTop = trainerTop + 29 + trainerHeight
    stepPanel:SetPoint("TOPLEFT", 18, -panelTop)
    rightPanel:SetPoint("TOPRIGHT", -18, -panelTop)
    local itemWidth = math.max(panelSizing.shoppingMin, math.floor(contentWidth * panelSizing.shoppingShare))
    local stepWidth = contentWidth - panelSizing.gap - itemWidth
    local panelHeight = height - castSpace - panelTop - footer:GetHeight() - 17
    stepPanel:SetSize(stepWidth, panelHeight)
    rightPanel:SetSize(itemWidth, panelHeight)
    local recipeWidth = stepWidth - panelSizing.guideInsets
    local scrollTop = stepScrollTop
    frame.pickCheapest:ClearAllPoints()
    if recipeWidth >= headerWidth then
      frame.pickCheapest:SetPoint("LEFT", recipeHeading, "RIGHT", 10, 0)
    else
      local checkLeft = math.max(0, math.min(stepColumns.recipe, recipeWidth - checkWidth - rowPadding))
      frame.pickCheapest:SetPoint("TOPLEFT", stepInset + checkLeft, -stepHeaderTop - 19)
      scrollTop = scrollTop + frame.pickCheapest:GetHeight()
    end
    frame.estimateHeading:SetPoint("TOPRIGHT", frame.stepScroll, "TOPRIGHT", -rowPadding, scrollTop - stepHeaderTop)
    columnRule:SetPoint("TOPLEFT", stepInset, -scrollTop + 4)
    columnRule:SetPoint("TOPRIGHT", -12, -scrollTop + 4)
    frame.emptySteps:SetPoint("TOPLEFT", stepInset + stepColumns.skill, -scrollTop - 8)
    frame.stepScroll:SetPoint("TOPLEFT", stepInset, -scrollTop)
    frame.stepScroll:SetSize(recipeWidth, panelHeight - scrollTop - 8)
  end
  frame.layoutRankPanels = layoutPanels
  local function finishLayout()
    if layoutDirty then
      layoutDirty = false
      frame.layoutShopping()
    end
  end
  frame.requestRowLayout = function()
    layoutDirty = true
    if not sizing and not layoutScheduled then
      layoutScheduled = true
      C_Timer.After(0, function()
        layoutScheduled = false
        if not sizing then finishLayout() end
      end)
    end
  end
  local function layoutCastSpace()
    layoutPanels(frame, frame:GetSize())
    if layoutDirty then frame.requestRowLayout() end
  end
  frame.castBar:SetScript("OnShow", layoutCastSpace)
  frame.castBar:SetScript("OnHide", layoutCastSpace)
  frame:SetScript("OnSizeChanged", function(self, width, height)
    layoutPanels(self, width, height)
    if layoutDirty then frame.requestRowLayout() end
  end)
  resize:SetScript("OnMouseDown", function(_, mouseButton)
    if mouseButton == "LeftButton" then
      sizing = true
      frame:StartSizing("BOTTOMRIGHT")
    end
  end)
  local function stopResizing()
    if not sizing then return end
    frame:StopMovingOrSizing()
    sizing = false
    settings.windowWidth, settings.windowHeight = frame:GetSize()
    layoutPanels(frame, settings.windowWidth, settings.windowHeight)
    finishLayout()
  end
  resize:SetScript("OnMouseUp", stopResizing)
  frame:HookScript("OnHide", stopResizing)
  layoutPanels(frame, frame:GetSize())
  finishLayout()
  frame:Hide()
  if plannerTheme then plannerTheme(frame) end
end

function addon.SetPlannerTheme(applyTheme)
  if plannerTheme == applyTheme then return end
  plannerTheme = applyTheme
  if frame then plannerTheme(frame) end
end

local function ensurePlanner()
  if not frame then
    if type(ForeverProfessionPlannerSettings) ~= "table" then ForeverProfessionPlannerSettings = {} end
    settings = ForeverProfessionPlannerSettings
    if not settings.compactWidthMigrated then
      local width = tonumber(settings.windowWidth)
      if width then settings.windowWidth = math.floor(width * 0.8 + 0.5) end
      settings.compactWidthMigrated = true
    end
    settings.routeSource, settings.useBrokerRoute, settings.skipWool = nil, nil, nil
    settings.overtimeRank = nil
    settings.pickCheapest = settings.pickCheapest ~= false
    if type(settings.recipeChoices) ~= "table" then settings.recipeChoices = {} end
    for profession, choices in pairs(settings.recipeChoices) do
      if type(choices) ~= "table" then settings.recipeChoices[profession] = nil end
    end
    local legacyTarget = settings.stopAt150 == false and settings.fullTarget or settings.shortTarget
    local target = tonumber(settings.target) or tonumber(legacyTarget) or defaultTarget
    if settings.rush150 == true then
      target = math.min(150, tonumber(settings.rushTarget) or 150)
    elseif settings.rush150 == false and target == 150 then
      -- The old default was saved even before the player moved the slider.
      target = defaultTarget
    end
    if tonumber(settings.target) and target >= 1 and settings.rush150 == nil then
      settings.target = math.min(maxTarget, math.max(1, math.floor(target + 0.5)))
    else
      settings.target = target <= 1 and defaultTarget or snapTarget(target, targetStep)
    end
    settings.rush150, settings.rushTarget = nil, nil
    settings.stopAt150, settings.shortTarget, settings.fullTarget = nil, nil, nil
    settings.preferBuying = nil
    createPlanner()
  end
end

local function showPlanner(index, resetPlan)
  local guide = index and anchoredPlans[index]
  if guide then guide.refreshInputs = true end
  local resume = not frame:IsShown() and index == active and guide
  selectProfession(index, resetPlan and not resume)
  frame:Show()
  frame:Raise()
  frame.updateMarketPrompt(addon.CheckMarketPrices(true))
end

SLASH_FOREVERPROFESSIONTRAINER1 = "/fpt"
SLASH_FOREVERPROFESSIONTRAINER2 = "/foreverprofessiontrainer"
SlashCmdList.FOREVERPROFESSIONTRAINER = function(message)
  local requested = message and message:match("^%s*(.-)%s*$"):lower()
  if requested == "debug" then
    if not canUseDebug() then
      print(plannerTitle .. ": Animation Debug is unavailable on this account.")
      return
    end
    ensurePlanner()
    if not frame:IsShown() then showPlanner(active) end
    showDebugPage()
    frame:Raise()
    return
  end
  ensurePlanner()
  if requested and requested ~= "" then
    for i, route in ipairs(routes) do
      if route.name:lower() == requested then
        showPlanner(i, true)
        return
      end
    end
  end
  if frame:IsShown() then
    frame:Hide()
  else
    showPlanner(active)
  end
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_Professions", function()
  local professions = ProfessionsFrame
  if not professions or not professions.ProfessionsOverviewTab then return end

  local launcher = createSideTab(professions, nil, function(tab)
    ensurePlanner()
    setPlannerSize(professions, tonumber(settings.windowWidth), tonumber(settings.windowHeight))

    local right, top = tab:GetRight(), professions:GetTop()
    if right and top then
      local left = right + 16
      local screenWidth = plannerScreenSize()
      if left + frame:GetWidth() + frame.tabs[1]:GetWidth() + 12 <= screenWidth then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
      end
    end
    showPlanner(active)
  end)
  launcher.Icon:SetColorTexture(unpack(colors.window))
  local initials = launcher:CreateFontString(nil, "ARTWORK")
  initials:SetFontObject(fonts.title)
  initials:SetPoint("CENTER", launcher.Icon, "CENTER")
  initials:SetText("FPT")
  launcher.tooltipText = plannerTitle
  launcher.smartNavigationIgnored = true

  local function positionLauncher()
    local overview = professions.ProfessionsOverviewTab
    local last = overview
    for _, tab in ipairs(professions.rightProfessionTabs) do
      if tab:IsShown() then last = tab end
    end
    launcher:ClearAllPoints()
    local tabBottom, panelBottom = last:GetBottom(), professions:GetBottom()
    -- Leave room for buttons attached to the bottom of the side rail.
    if tabBottom and panelBottom and tabBottom - panelBottom < 2 * launcher:GetHeight() + 14 then
      launcher:SetPoint("BOTTOMLEFT", overview, "TOPLEFT", 0, 2)
    else
      launcher:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -2)
    end
  end
  hooksecurefunc(professions, "RefreshRightTabs", positionLauncher)
  positionLauncher()
end)
