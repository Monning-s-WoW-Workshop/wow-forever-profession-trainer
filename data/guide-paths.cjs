// Each option describes an entire guide path between decisions. Intervals not
// overridden here follow the published main sequence in guide-routes.cjs.
const p = (id, name, ...rows) => ({ id, name, rows });
const g = (id, name, from, to, ...options) => ({ id, name, from, to, options });
const simple = (id, name, from, to, ...recipes) => g(id, name, from, to,
  ...recipes.map(recipe => p(recipe.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/-$/, ''),
    recipe, [from, to, recipe])));

const spurs = 'Mithril Spurs', bracers = 'Imperial Plate Bracers';
const blessed = [
  ['pauldrons','Pauldrons',240,280], ['boots','Boots',240,280],
  ['gauntlets','Gauntlet',245,285], ['bracers','Bracers',255,295],
  ['leggings','Leggings',270,300], ['belt','Belt',270,300],
  ['helm','Helm',275,300], ['chest','Chest',280,300],
];
const withGroups = (option, ...groups) => ({ ...option, groups });
const midPatterns = [
  ['rapier','Dazzling Mithril Rapier'], ['hammer','Runed Mithril Hammer'],
  ['thorium-bracers','Thorium Bracers'], ['thorium-belt','Thorium Belt'],
].map(([id,recipe])=>p(id,recipe,[240,255,recipe]));
const ironGold = 'Transmute: Iron to Gold', mithrilSilver = 'Transmute: Mithril to Truesilver';
const boots = 'Enchant Boots - Minor Stamina';
const stamina = 'Enchant Shield - Greater Stamina', oil = 'Wizard Oil';
const essence = [[70,109,'Enchant Chest - Minor Absorption'],[110,125,'Greater Magic Wand']];
const hideFree = [[130,150,"Hillman's Leather Gloves"],[150,165,'Barbaric Leggings'],[165,175,'Barbaric Harness']];
const cloth = 'Runecloth Shoulders', turban = 'Wizardweave Turban';
const potion = (id,name,...rows) => ({...p(id,name,...rows),potion:true});

module.exports = {
  Alchemy: [
    simple('alchemy-70','Elixir of Minor Fortitude or Rage Potion',70,90,'Elixir of Minor Fortitude','Rage Potion'),
    g('alchemy-130','Fire Oil or Lesser Mana Potion',130,150,p('oil','Fire Oil'),
      p('mana','Lesser Mana Potion → Fire Oil',[130,145,'Lesser Mana Potion',15])),
    g('alchemy-225','Potions and Elixirs or Transmutation',225,250,
      withGroups(p('potions','Nature Protection and Greater Intellect'),simple('alchemy-stone',"Nature Protection Potion or Philosopher's Stone",225,226,'Nature Protection Potion',"Philosopher's Stone")),
      withGroups(p('transmutes','Philosopher’s Stone and transmutes',[225,226,"Philosopher's Stone"],[226,240,ironGold]),
        simple('alchemy-transmute','Iron to Gold or Mithril to Truesilver',226,240,ironGold,mithrilSilver))),
    g('alchemy-250','Stonescale Oil or Superior Mana Potion',250,300,p('defense','Stonescale Oil → Greater Defense'),
      {...p('mana','Greater Intellect → Superior Mana',[250,265,'Elixir of Greater Intellect',21],[265,300,'Superior Mana Potion']),iconRecipe:'Superior Mana Potion'}),
  ],
  Blacksmithing: [
    {...simple('smith-80','Coarse Grinding Stone or Rough Bronze Leggings',80,84,'Coarse Grinding Stone','Rough Bronze Leggings'),fallbackOnly:true},
    g('smith-126','Silvered Bronze Armor or Bronze Warhammer',126,140,p('armor','Silvered Bronze boots and gauntlets'),
      p('warhammer','Bronze Warhammers',[126,140,'Bronze Warhammer'])),
    g('smith-180','Solid Sharpening Stone or Solid Grinding Stone',180,185,p('solid-sharpening-stone','Solid Sharpening Stone'),
      {...p('solid-grinding-stone','Solid Grinding Stone',[180,185,'Solid Grinding Stone']),requiresRecipe:'Mithril Spurs'}),
    g('smith-210','Heavy Mithril Equipment or Mithril Spurs',210,245,
      withGroups({...p('heavy-mithril','Heavy Mithril Axe & Coif'),to:240},
        simple('smith-mithril-235','Big Black Mace or Heavy Mithril Boots',235,240,'Big Black Mace','Heavy Mithril Boots')),
      p('mithril-spurs','Mithril Spurs',[210,225,spurs],[235,245,spurs])),
    g('smith-240','Imperial Plate or World Drop Plans',240,270,
      withGroups(p('imperial','Imperial Plate'),
        g('smith-officer',"Imperial Plate Bracers or Officer's Gloves",250,255,
          p('imperial-plate-bracers',bracers),{...p('officer-s-gloves',"Officer's Gloves",[250,255,"Officer's Gloves"]),knownOnly:true})),
      withGroups(p('world-drop','World drop plans',[240,255,'Dazzling Mithril Rapier']),
        g('smith-world-drop','World Drop Blacksmithing Plans',240,255,...midPatterns))),
    g('smith-270','Artisan Blacksmithing Plans',270,300,
      p('radiant','Radiant Boots & Leggings'),
      {...p('thorium','Imperial Bracers → Thorium Leggings',[270,275,bracers],[275,300,'Thorium Leggings']),iconRecipe:'Thorium Leggings'},
      p('imperial','Imperial Plate Boots & Leggings',[270,290,'Imperial Plate Boots'],[290,300,'Imperial Plate Leggings'])),
  ],
  Enchanting: [
    simple('enchant-21','Strange Dust or Lesser Magic Essence',21,70,'Enchant Chest - Inferior Stamina','Enchant Bracer - Minor Deflect'),
    g('enchant-70','Strange Dust or Lesser Magic Essence',70,150,
      withGroups(p('dust','Strange Dust'),simple('enchant-dust-130','Boot Stamina or Bracer Stamina',130,150,boots,'Enchant Bracer - Lesser Stamina')),
      withGroups(p('essence','Lesser Magic Essence',...essence,[125,150,'Enchant 2H Weapon - Lesser Intellect']),
        simple('enchant-essence-125','Lesser Intellect or Minor Stamina',125,150,'Enchant 2H Weapon - Lesser Intellect',boots))),
    simple('enchant-185','Soul Dust or Vision Dust',185,200,'Enchant Boots - Lesser Agility','Enchant Bracer - Strength'),
    simple('enchant-250','Lesser Mana Oil or Bracer Enchants',250,270,'Lesser Mana Oil','Enchant Bracer - Greater Strength'),
    {...g('enchant-finish','Artisan Enchanting Recipes',270,299,
      {...p('oil-then-shields','Wizard Oil → shields at 295'),iconRecipe:oil},
      p('shields','Greater Stamina throughout',[275,295,stamina,23]),
      p('oil','Wizard Oil through 299',[295,299,oil,15]),
      {...p('shields-then-oil','Shields → Wizard Oil at 295',[275,295,stamina,23],[295,299,oil,15]),savedOnly:true}),visibleLimit:4,recipeSwitchAt:295},
    g('enchant-299','Runed Arcanite Rod or Greater Stamina',299,300,
      p('runed-arcanite-rod','Craft Runed Arcanite Rod'),
      p('enchant-shield-greater-stamina','Greater Stamina · defer rod',[299,300,stamina])),
  ],
  Engineering: [
    {...simple('eng-90','Coarse Blasting Powder or Coarse Dynamite',90,95,'Coarse Blasting Powder','Coarse Dynamite'),fallbackOnly:true},
    {...simple('eng-97','Coarse Dynamite or Silver Contact',97,100,'Coarse Dynamite','Silver Contact'),fallbackOnly:true},
    simple('eng-100','Silver Contact or Flying Tiger Goggles',100,105,'Silver Contact','Flying Tiger Goggles'),
    simple('eng-125','Standard Scope or Heavy Blasting Powder',125,135,'Standard Scope','Heavy Blasting Powder'),
    g('eng-260','Thorium Widget or Thorium Grenade',260,280,p('widgets','Thorium Widgets'),
      p('grenades','Thorium Widgets & Grenades',[270,280,'Thorium Grenade',10])),
    // The guide suggests a second batch only after the PvP grenade route and only if the first batch sells.
    {...g('eng-280-grenades','Thorium Components or Thorium Grenade',280,290,
      {...p('widgets','Widgets → tubes or shells',[280,286,'Thorium Widget',8]),to:286},
      {...p('more-grenades','Widgets → more grenades',[280,286,'Thorium Widget',8],[286,290,'Thorium Grenade',8]),iconRecipe:'Thorium Grenade'}),
      requiresPath:{group:'eng-260',option:'grenades'}},
    simple('eng-286','Thorium Tube or Thorium Shells',286,300,'Thorium Tube','Thorium Shells'),
  ],
  Leatherworking: [
    simple('leather-30','Cured Light Hide or Light Armor Kit',30,40,'Cured Light Hide','Light Armor Kit'),
    simple('leather-70','Embossed Leather Pants or Embossed Leather Gloves',70,80,'Embossed Leather Pants','Embossed Leather Gloves'),
    g('leather-80','Medium Hide or Medium Leather',80,125,p('hides','Cured hides → Dark Leather Belts'),
      {...p('leather','Dark Leather Pants → Hillman’s Gloves',[80,95,'Fine Leather Belt'],[105,120,'Dark Leather Pants'],[120,125,"Hillman's Leather Gloves"]),iconRecipe:'Dark Leather Pants'}),
    g('leather-130','Heavy Hide or Heavy Leather',130,185,
      withGroups(p('hides','Cured hides and Guardian Gloves'),
        simple('leather-hides-175','Barbaric Harness, Guardian Gloves or Thick Armor Kit',175,185,'Barbaric Harness','Guardian Gloves','Thick Armor Kit')),
      withGroups(p('leather','Barbaric Leggings and Harnesses',...hideFree),
        simple('leather-plain-175','Barbaric Harness or Thick Armor Kit',175,185,'Barbaric Harness','Thick Armor Kit'))),
    g('leather-235','Artisan Leather Armor Patterns',235,265,
      p('gauntlets','Wicked Leather Gauntlets'),p('boots','Gauntlets → Tooled Leather Boots',[240,265,'Tooled Leather Boots']),
      p('shoes','Blue Suede Shoes',[235,265,'Blue Suede Shoes']),
      p('headband','Gauntlets → Wicked Headband',[255,265,'Wicked Leather Headband'])),
    g('leather-265','Artisan Leatherworking Patterns',265,300,p('runic','Runic Leather Headband'),
      p('blue-bracers','Runic Headband → Blue Suede Bracers',[275,300,'Blue Suede Bracers']),
      p('tooled-bracers','Runic Headband → Tooled Bracers',[270,300,'Tooled Leather Bracers']),
      p('shoulders','Blue Suede Shoulders → Runic Headband',[265,290,'Blue Suede Shoulders']),
      p('belt','Runic Headband → Wicked Belt',[295,300,'Wicked Leather Belt']),
      p('headband','Wicked Headband → Runic Headband',[265,275,'Wicked Leather Headband'])),
  ],
  Tailoring: [
    simple('tailor-215','Red Mageweave Bag or Runecloth Belt',215,225,'Red Mageweave Bag','Runecloth Belt'),
    simple('tailor-240','Runecloth Gloves or Brightcloth Cloak',240,250,'Runecloth Gloves','Brightcloth Cloak'),
    g('tailor-250','Runecloth Cuffs or Runecloth Shoulders',250,280,p('cuffs','Runecloth Cuffs'),
      p('shoulders','Runecloth Gloves → Shoulders',[250,260,'Runecloth Gloves'],[260,280,cloth])),
    g('tailor-280','Runecloth Shoulders or Wizardweave Turban',280,300,p('shoulders','Runecloth Shoulders'),
      p('turban','Wizardweave Turban',[280,300,turban])),
  ],
  Cooking: [
    simple('cook-1','Raw Brilliant Smallfish or Raw Slitherskin Mackerel',1,50,'Brilliant Smallfish','Slitherskin Mackerel'),
    simple('cook-50','Raw Longjaw Mud Snapper or Raw Rainbow Fin Albacore',50,100,'Longjaw Mud Snapper','Rainbow Fin Albacore'),
    simple('cook-175','Raptor Flesh or Raw Mithril Head Trout',175,225,'Roast Raptor','Mithril Headed Trout'),
    simple('cook-225','Raw Spotted Yellowtail or Raw Redgill',225,285,'Spotted Yellowtail','Filet of Redgill'),
    simple('cook-285','Raw Nightfin Snapper or Raw Redgill',285,300,'Nightfin Soup','Filet of Redgill'),
  ],
  'First Aid': [
    g('aid-1','Linen Bandages or Minor Healing Potion',1,75,p('bandages','Linen bandages'),potion('potions','Minor Healing Potion',[1,75,'Minor Healing Potion'])),
    g('aid-90','Wool Bandages or Poultices and Healing Potions',90,150,p('bandages','Wool bandages'),
      potion('potions','Simple Poultice and Healing Potion',[90,125,'Simple Poultice'],[125,150,'Healing Potion'])),
    g('aid-260','Runecloth Bandages or Major Healing Potion',260,300,p('bandages','Runecloth bandages'),
      potion('potions','Runecloth Bandage → Major Healing Potion',[275,300,'Major Healing Potion'])),
  ],
};

module.exports.optional = {
  Blacksmithing: [{...g('smith-blessed','Blessed Plate Plans',240,300,
    ...blessed.map(([id,slot,from,to]) => ({...p('blessed-'+id,'Blessed Plate '+slot,[from,to,'Blessed Plate '+slot]),from,to}))),
    optional:true, knownOnly:true}],
  Leatherworking: [{...g('leather-heavy-kits','Heavy Armor Kits',143,155,
    p('mystic','Mystic Heavy Armor Kit',[143,155,'Mystic Heavy Armor Kit',12]),
    p('forceful','Forceful Heavy Armor Kit',[143,155,'Forceful Heavy Armor Kit',12])),optional:true},
    {...g('leather-sewing-machine','Camp Sewing Machine Patterns',280,300,
    p('hat','Blue Suede Hat',[280,300,'Blue Suede Hat',20])), optional:true,knownOnly:true}],
  Tailoring: ['Gloves','Cord','Footpads'].map((slot,index) => {
    const start = 285+index*5;
    return {...simple('tailor-loom-'+start,'Camp Loom Patterns · '+slot,start,start+5,"Swarmtender's "+slot,'Venomspew '+slot),
      optional:true,knownOnly:true};
  }),
};
