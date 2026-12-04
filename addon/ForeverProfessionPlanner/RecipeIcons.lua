local _, addon = ...

-- Built-in icons for crafted outputs and enchantments in the profession guides.
addon.recipeIcons = {
  ["Linen Bandage"] = "inv_misc_bandage_15",
  ["Heavy Linen Bandage"] = "inv_misc_bandage_18",
  ["Wool Bandage"] = "inv_misc_bandage_14",
  ["Heavy Wool Bandage"] = "inv_misc_bandage_17",
  ["Silk Bandage"] = "inv_misc_bandage_01",
  ["Heavy Silk Bandage"] = "inv_misc_bandage_02",
  ["Mageweave Bandage"] = "inv_misc_bandage_19",
  ["Heavy Mageweave Bandage"] = "inv_misc_bandage_20",
  ["Runecloth Bandage"] = "inv_misc_bandage_11",
  ["Heavy Runecloth Bandage"] = "inv_misc_bandage_12",
  ["Minor Healing Potion"] = "inv_potion_49",
  ["Simple Poultice"] = "inv_10_alchemy2_quenchingfluid_color2",
  ["Healing Potion"] = "inv_potion_51",
  ["Major Healing Potion"] = "inv_potion_54",
  ["Arclight Spanner"] = "inv_misc_wrench_01",
  ["Azure Silk Hood"] = "inv_helmet_29",
  ["Barbaric Harness"] = "inv_chest_leather_04",
  ["Barbaric Shoulders"] = "inv_shoulder_08",
  ["Black Mageweave Leggings"] = "inv_pants_09",
  ["Black Mageweave Shoulders"] = "inv_shoulder_25",
  ["Blackmouth Oil"] = "inv_drink_12",
  ["Bolt of Linen Cloth"] = "inv_fabric_linen_02",
  ["Bolt of Mageweave"] = "inv_fabric_mageweave_03",
  ["Bolt of Runecloth"] = "inv_fabric_purplefire_02",
  ["Bolt of Silk Cloth"] = "inv_fabric_silk_03",
  ["Bolt of Woolen Cloth"] = "inv_fabric_wool_03",
  ["Brilliant Smallfish"] = "inv_misc_fish_07",
  ["Bristle Whisker Catfish"] = "inv_misc_fish_30",
  ["Bronze Framework"] = "inv_gizmo_bronzeframework_01",
  ["Bronze Shortsword"] = "inv_sword_04",
  ["Bronze Tube"] = "inv_gizmo_pipe_01",
  ["Bronze Warhammer"] = "inv_hammer_18",
  ["Coarse Blasting Powder"] = "inv_misc_dust_02",
  ["Coarse Dynamite"] = "inv_misc_bomb_06",
  ["Coarse Grinding Stone"] = "inv_stone_grindingstone_02",
  ["Copper Tube"] = "inv_gizmo_pipe_02",
  ["Crimson Silk Pantaloons"] = "inv_pants_06",
  ["Crimson Silk Vest"] = "inv_shirt_04",
  ["Cured Heavy Hide"] = "inv_misc_pelt_wolf_02",
  ["Cured Light Hide"] = "inv_misc_pelt_wolf_01",
  ["Cured Medium Hide"] = "inv_misc_pelt_bear_02",
  ["Dark Leather Belt"] = "inv_belt_03",
  ["Dark Leather Pants"] = "inv_pants_09",
  ["Dense Blasting Powder"] = "inv_misc_ammo_gunpowder_01",
  ["Dense Sharpening Stone"] = "inv_stone_sharpeningstone_05",
  ["Double-stitched Woolen Shoulders"] = "inv_shoulder_06",
  ["Elixir of Fire Power"] = "inv_potion_55",
  ["Elixir of Greater Defense"] = "inv_potion_66",
  ["Elixir of Greater Intellect"] = "inv_potion_10",
  ["Elixir of Minor Defense"] = "inv_potion_63",
  ["Elixir of Minor Force"] = "inv_potion_77",
  ["Elixir of Minor Fortitude"] = "inv_potion_42",
  ["Elixir of Wisdom"] = "inv_potion_06",
  ["Embossed Leather Gloves"] = "inv_gauntlets_05",
  ["Embossed Leather Pants"] = "inv_pants_02",
  ["Enchant Boots - Lesser Agility"] = "trade_engraving",
  ["Enchant Boots - Minor Stamina"] = "trade_engraving",
  ["Enchant Bracer - Inferior Stamina"] = "trade_engraving",
  ["Enchant Bracer - Minor Stamina"] = "trade_engraving",
  ["Enchant Chest - Inferior Stamina"] = "trade_engraving",
  ["Enchant Cloak - Greater Defense"] = "trade_engraving",
  ["Enchant Cloak - Minor Protection"] = "trade_engraving",
  ["Enchant Gloves - Agility"] = "trade_engraving",
  ["Enchant Shield - Greater Stamina"] = "trade_engraving",
  ["Explosive Sheep"] = "spell_nature_polymorph",
  ["Fine Leather Belt"] = "inv_belt_04",
  ["Fire Oil"] = "inv_potion_38",
  ["Goblin Deviled Clams"] = "inv_misc_shell_01",
  ["Flying Tiger Goggles"] = "inv_helmet_47",
  ["Gloves of Meditation"] = "inv_gauntlets_05",
  ["Golden Scale Bracers"] = "inv_bracer_10",
  ["Greater Magic Wand"] = "inv_staff_07",
  ["Green Iron Bracers"] = "inv_bracer_06",
  ["Green Iron Leggings"] = "inv_pants_05",
  ["Guardian Gloves"] = "inv_gauntlets_05",
  ["Gyromatic Micro-Adjustor"] = "inv_misc_screwdriver_02",
  ["Handful of Copper Bolts"] = "inv_misc_gear_06",
  ["Heavy Blasting Powder"] = "inv_misc_dust_06",
  ["Heavy Grinding Stone"] = "inv_stone_grindingstone_03",
  ["Heavy Leather"] = "inv_misc_leatherscrap_07",
  ["Heavy Mithril Axe"] = "inv_axe_14",
  ["Heavy Mithril Boots"] = "inv_boots_plate_01",
  ["Heavy Mithril Breastplate"] = "inv_chest_plate10",
  ["Hi-Explosive Bomb"] = "inv_misc_bomb_07",
  ["Hillman's Leather Gloves"] = "inv_gauntlets_05",
  ["Hillman's Shoulders"] = "inv_shoulder_08",
  ["Imperial Plate Belt"] = "inv_belt_01",
  ["Imperial Plate Boots"] = "inv_boots_plate_01",
  ["Imperial Plate Bracers"] = "inv_bracer_19",
  ["Imperial Plate Leggings"] = "inv_pants_04",
  ["Iron Buckle"] = "inv_misc_armorkit_12",
  ["Lesser Magic Essence"] = "inv_enchant_essencemagicsmall",
  ["Lesser Magic Wand"] = "inv_staff_02",
  ["Lesser Mana Oil"] = "inv_potion_99",
  ["Lesser Mana Potion"] = "inv_potion_71",
  ["Lesser Wizard Oil"] = "inv_potion_103",
  ["Light Armor Kit"] = "inv_misc_armorkit_17",
  ["Light Leather"] = "inv_misc_leatherscrap_03",
  ["Light Leather Pants"] = "inv_pants_02",
  ["Linen Bag"] = "inv_misc_bag_01",
  ["Linen Belt"] = "inv_belt_05",
  ["Longjaw Mud Snapper"] = "inv_misc_fish_32",
  ["Mageweave Bag"] = "inv_misc_bag_10_black",
  ["Mana Potion"] = "inv_potion_72",
  ["Medium Leather"] = "inv_misc_leatherscrap_05",
  ["Minor Mana Oil"] = "inv_potion_98",
  ["Minor Mana Potion"] = "inv_potion_70",
  ["Mithril Casing"] = "inv_gizmo_mithrilcasing_01",
  ["Mithril Plate Pants"] = "inv_pants_04",
  ["Mithril Tube"] = "inv_musket_01",
  ["Nature Protection Potion"] = "inv_potion_06",
  ["Nightscape Headband"] = "inv_belt_24",
  ["Nightscape Pants"] = "inv_pants_11",
  ["Patterned Bronze Bracers"] = "inv_bracer_07",
  ["Reinforced Linen Cape"] = "inv_misc_cape_07",
  ["Roast Raptor"] = "inv_misc_food_50",
  ["Rough Blasting Powder"] = "inv_misc_dust_01",
  ["Rough Bronze Leggings"] = "inv_pants_03",
  ["Rough Copper Bomb"] = "inv_misc_bomb_09",
  ["Rough Dynamite"] = "inv_misc_bomb_06",
  ["Rough Grinding Stone"] = "inv_stone_grindingstone_01",
  ["Rough Sharpening Stone"] = "inv_stone_sharpeningstone_01",
  ["Runecloth Belt"] = "inv_belt_15",
  ["Runecloth Gloves"] = "inv_gauntlets_25",
  ["Runecloth Shoulders"] = "inv_shoulder_21",
  ["Runed Arcanite Rod"] = "inv_wand_09",
  ["Runed Copper Belt"] = "inv_belt_03",
  ["Runed Copper Rod"] = "inv_staff_goldfeathered_01",
  ["Runed Golden Rod"] = "inv_staff_10",
  ["Runed Silver Rod"] = "inv_staff_01",
  ["Runed Truesilver Rod"] = "inv_staff_11",
  ["Runic Leather Headband"] = "inv_misc_bandage_11",
  ["Silver Contact"] = "inv_ingot_04",
  ["Silver Rod"] = "inv_staff_01",
  ["Small Silk Pack"] = "inv_misc_bag_07",
  ["Soft-soled Linen Boots"] = "inv_boots_09",
  ["Solid Blasting Powder"] = "inv_misc_powder_black",
  ["Spotted Yellowtail"] = "inv_misc_fish_01",
  ["Solid Grinding Stone"] = "inv_stone_grindingstone_04",
  ["Standard Scope"] = "inv_misc_spyglass_02",
  ["Thorium Tube"] = "inv_gizmo_pipe_04",
  ["Thorium Widget"] = "inv_gizmo_04",
  ["Unstable Trigger"] = "inv_battery_01",
  ["Whirring Bronze Gizmo"] = "inv_gizmo_02",
  ["Wicked Leather Gauntlets"] = "inv_gauntlets_31",
  ["Wizardweave Turban"] = "inv_helmet_63",
  ["Woolen Cape"] = "inv_misc_cape_10",
}

local function texture(value)
  local id = tonumber(value)
  if id then return id > 0 and id ~= 134400 and id or nil end
  if type(value) ~= "string" or value == "" or value:lower():find("inv_misc_questionmark", 1, true) then return end
  if value:find("[/\\]") then return value end
  return "Interface\\Icons\\" .. value
end

local itemIcons, spellIcons = {}, {}
local itemRequests, spellRequests = {}, {}

local function itemTexture(id)
  local icon = C_Item and C_Item.GetItemIconByID and texture(C_Item.GetItemIconByID(id))
  if not icon and C_Item and C_Item.GetItemInfoInstant then
    icon = texture(select(5, C_Item.GetItemInfoInstant(id)))
  end
  return icon
end

local function spellTexture(id)
  local info = C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo and C_TradeSkillUI.GetRecipeInfo(id)
  return texture(info and info.icon) or (C_Spell and C_Spell.GetSpellTexture and texture(C_Spell.GetSpellTexture(id)))
end

local function resolveID(id, cache, requests, fetch, request, fallback)
  if type(id) ~= "number" or id <= 0 then return end
  if cache[id] then return cache[id] end
  local icon = fetch(id)
  if icon then
    cache[id] = icon
  elseif not requests[id] then
    requests[id] = true
    if request then request(id) end
  end
  return icon or (fallback and texture(fallback[id]))
end

function addon.ResolveIcon(itemID, spellID, name, profession)
  -- Many crafting spells share a profession icon. The output item identifies the
  -- art seen on the crafted item itself, even before the spell data is available.
  return resolveID(itemID, itemIcons, itemRequests, itemTexture, C_Item and C_Item.RequestLoadItemDataByID, addon.itemIconTextures)
    or resolveID(spellID, spellIcons, spellRequests, spellTexture, C_Spell and C_Spell.RequestLoadSpellData, addon.recipeIconTextures)
    or texture(addon.recipeIcons[name]) or texture(addon.professionIcons and addon.professionIcons[profession])
    or "Interface\\Icons\\INV_Misc_Book_09"
end

-- Path captions and spell-only recipe art use the same client data request.
function addon.RequestRecipeSpellData(id)
  if not spellRequests[id] and C_Spell and C_Spell.RequestLoadSpellData then
    spellRequests[id] = true
    C_Spell.RequestLoadSpellData(id)
  end
end

function addon.IconDataReady(isSpell, id, success)
  local requests = isSpell and spellRequests or itemRequests
  if not requests[id] then return false end
  if success == false then
    -- A later player action may retry. Do not redraw from a failed request.
    requests[id] = nil
    return false
  end
  local cache = isSpell and spellIcons or itemIcons
  local fetch = isSpell and spellTexture or itemTexture
  local icon = fetch(id)
  requests[id] = nil
  if not icon then return false end
  cache[id] = icon
  return true
end

-- Hit regions are motion-only. The row or path button under the region still
-- owns its click and the profession scroll frame still owns the mouse wheel.
local hoveredTarget, waitingForData
local function dismissTarget(target)
  if hoveredTarget == target then hoveredTarget, waitingForData = nil, nil end
  if GameTooltip:IsOwned(target) then GameTooltip:Hide() end
end

local function showTarget(target, request)
  local item, spell = target.itemID, target.spellID
  if not item and not spell then return end
  hoveredTarget, waitingForData = target, nil
  GameTooltip:SetOwner(target, "ANCHOR_RIGHT")
  if item and GameTooltip.SetItemByID then
    GameTooltip:SetItemByID(item)
  elseif spell and GameTooltip.SetSpellByID then
    GameTooltip:SetSpellByID(spell)
  else
    GameTooltip:SetHyperlink(item and ("item:" .. item) or ("spell:" .. spell))
  end
  GameTooltip:Show()
  if not request or hoveredTarget ~= target then return end
  if item and C_Item and C_Item.RequestLoadItemDataByID and C_Item.IsItemDataCachedByID
      and not C_Item.IsItemDataCachedByID(item) then
    waitingForData = true
    C_Item.RequestLoadItemDataByID(item)
  elseif spell and C_Spell and C_Spell.GetSpellInfo and not C_Spell.GetSpellInfo(spell) then
    waitingForData = true
    addon.RequestRecipeSpellData(spell)
  end
end

function addon.RefreshHoveredRecipe(isSpell, id, success)
  local target = hoveredTarget
  if not waitingForData or not target or not GameTooltip:IsOwned(target) then return end
  if (isSpell and target.spellID == id) or (not isSpell and target.itemID == id) then
    -- Pricing hooks can deliver another load event while drawing the tooltip.
    waitingForData = nil
    if success ~= false then showTarget(target, false) end
  end
end

function addon.BindTooltipTarget(row, key, region, itemID, spellID, text)
  local target = row[key]
  if not itemID and not spellID then
    if target then
      dismissTarget(target)
      target.itemID, target.spellID = nil, nil
      target:Hide()
    end
    return
  end
  if not target then
    target = CreateFrame("Frame", nil, row)
    target:SetMouseMotionEnabled(true)
    target:SetMouseClickEnabled(false)
    if text then
      target.label = region
      target:SetPoint("TOPLEFT", region, "TOPLEFT")
    else
      target:SetAllPoints(region)
    end
    target:SetScript("OnEnter", function(self) showTarget(self, true) end)
    target:SetScript("OnLeave", dismissTarget)
    target:SetScript("OnHide", dismissTarget)
    row[key] = target
  end
  if itemID then spellID = nil end
  local changed = target.itemID ~= itemID or target.spellID ~= spellID
  target.itemID, target.spellID = itemID, spellID
  target:Show()
  if changed and hoveredTarget == target and GameTooltip:IsOwned(target) then showTarget(target, true) end
end

function addon.SizeTooltipName(target)
  if not target or not target:IsShown() then return end
  local label = target.label
  local width = math.min(label:GetWidth(), target.inkWidth or math.ceil(label:GetUnboundedStringWidth()))
  target:SetSize(math.max(1, width), math.max(1, math.ceil(label:GetStringHeight())))
end

-- Prose uses native hyperlink hit testing so only the named item's glyphs
-- respond, including when the line wraps. NPC map links keep their own behavior.
function addon.EnableItemLinks(region)
  region:SetHyperlinksEnabled(true)
  region:SetMouseMotionEnabled(true)
  region:HookScript("OnHyperlinkEnter", function(self, link)
    local kind, id = link:match("^(%a+):(%d+)$")
    if kind == "item" or kind == "spell" then
      self.itemID = kind == "item" and tonumber(id) or nil
      self.spellID = kind == "spell" and tonumber(id) or nil
      showTarget(self, true)
    end
  end)
  region:HookScript("OnHyperlinkLeave", dismissTarget)
  region:HookScript("OnHide", dismissTarget)
end
