# Forever Profession Trainer

<p><img src="branding/icon.png" width="96" height="96" alt="Forever Profession Trainer icon"></p>

Plan Alchemy, Blacksmithing, Cooking, Enchanting, Engineering, First Aid, Leatherworking, and Tailoring from skill 1 to 300 in WoW Forever.

## Getting started

1. Open the planner with `/fpt`, the **FPT** tab in Blizzard’s Professions window, or a command such as `/fpt cooking`.
2. Choose a profession. Gold borders mark professions your character knows. The planner opens its WoW-Professions Forever leveling guide. You can preview an unlearned profession from skill 1.
3. Click **300** to plan through the cap. Selecting a profession initially sets the target to its next milestone. The slider also accepts intermediate targets.

The default window expands to fit the screen up to 1024 × 790. Drag the bottom-right corner to save your own size. Each recipe’s **Estimates** column shows its remaining craft count, total material cost in coins, the time for the remaining casts, and next-craft skill-up chance when applicable. **Shopping** stays visible on the right.

## Choosing a path

FPT compares every applicable guide path and normally shows the two cheapest distinct choices. When a path starts with another choice, its recipe options appear together with the other paths in one selector. For example, Blacksmithing compares the two recommended world-drop plans alongside Imperial Plate. Each price covers what you still need to buy to reach the same skill target, after counting your bags, earlier crafts, and recipe acquisitions. When a path rejoins the guide early, the comparison includes the next guide steps. Fully priced paths come first. Ties and paths with missing prices follow guide order.

By default, **Pick cheapest for me** hides the recipe pickers and selects the cheapest fully priced path, or the first guide path if all prices are incomplete. Uncheck it beside **Recipe** to see the pickers and restore your saved choices. The underlined tab identifies the path used for the recipe rows, estimates and shopping list. Click a different path to switch. Your choice carries across sessions while it qualifies for the pair. Automatic selections follow the cheapest remaining purchase cost as prices or bag contents change, even after a craft. A path already in progress wins a price tie. A range with only one distinct remaining path goes straight to its recipes.

At Blacksmithing 210, the Mithril Spurs path rejoins the guide at 245. The Heavy Mithril path rejoins at 240. At 270, FPT compares three finishes for the two recommended tabs, choosing among the Radiant, Thorium and Imperial Plate finishes. The Thorium Leggings path starts with Imperial Plate Bracers until 275. For Enchanting, choose Greater Stamina, Wizard Oil, or the guide’s switch from oil back to shields at 295 for the stretch to 299. At 299 choose whether to craft the Runed Arcanite Rod for endgame enchants or finish with a shield and defer the tool. Conditional recipes appear at the skills where they can be used. [WoW-Professions Forever guides](https://www.wow-professions.com/forever)

## Crafting and training

Learning rows say **From Trainer** for recipes taught by interchangeable profession trainers. For a recipe with a specific trainer, vendor, quest giver, or targeted drop, click the pin beside the NPC location to mark it on the map. World-drop recipes show their acquisition type and Auction House availability. Hover a shopping-list item's icon or name for its WoW tooltip. Click a craft row to open its profession, search for the recipe, and show its crafting details. FPT gives learning guidance for an unlearned recipe. Opening a profession requires being out of combat.

The Estimates column shows a green recipe’s chance of a skill point on the next craft at your character’s current skill. The planner reads your character’s learned Legacy rank automatically. The remaining craft count accounts for how the odds change at successive skill points. FPT models the base chance between yellow and gray as `(gray − skill) / (gray − yellow)` and adds four percentage points per perk rank, capped at 100%. Gray recipes give no skill gain. The exact server-side perk calculation is unconfirmed. [Community skill-up calculator](https://undying.app/professions/calculator)

Save crafts marked **Keep ×N** for later steps. While crafting, the bar below **Skill target** shows the recipe, its chance to skill up when known, and the time left on the cast. Click a recipe to open it with the remaining cast count filled in, up to what your materials allow. You can edit the quantity before clicking **Create**. The center of a tracked recipe row shows your successful casts against the published WoW Professions count for that skill range. Each successful cast counts once, including casts without a skill gain. At completion, **Lucky** means at least 10% fewer casts and **Unlucky** means at least 10% more, after rounding to the nearest whole percent. Other completed comparisons show **On target**. Tracking starts at login and saves by character, even with the planner closed. Partial ranges, mixed recipes, and earlier untracked completions have no comparison. A check mark identifies a finished step. **Est. crafting** totals the remaining casts, counting each batch once. FPT reads the exact crafting spell from the client, with verified base cast times for all 193 guide recipes from Forever build 1.60.1.71139. Travel, cooldown waits, and delays between casts are outside the estimate. A missing duration is shown as unknown.

At a trainable skill cap, the profession tab shows the rank, character level and directions for your faction. Click the pin beside the trainer’s location to place a waypoint where supported. **View plan** opens the guide and shopping list so you can plan past the cap.

## Shopping and costs

An unfinished craft’s cost covers all its remaining crafts. A free craft shows zero in coins. Completed steps leave the cost blank. **Keep** identifies outputs you will use later. Beneath each unlearned recipe, an indented line shows where to learn it and what it costs. Trainer estimates are marked **Est.** until a fee is observed. Quest recipes show the required turn-in, and auction recipes show the price of one schematic or pattern when your market has a quote. Path tabs show the remaining purchase cost after counting your bags. The plan reserves intermediate outputs for later crafts. **All materials**, **To buy**, **Already owned**, **Vendor sales**, and **Net cost** show the combined budget. Budget separately for trainer fees.

FPT automatically resolves auction prices item by item from available auction addons and completed FPT scans. It uses the newest observation when times can be compared. It marks missing prices. The guide refreshes when you open it and follows changes to your skill, learned recipes, bags, and available prices while you use it.

If FPT finds no usable auction prices, you can dismiss the notice and keep using the guide and shopping quantities. To collect prices, visit an auctioneer and click **Scan AH**. This also works after dismissing the notice. Stay at the auction house until the scan completes. Completed prices are saved for that market and remain available after leaving or reloading. If a scan stops early, FPT keeps the last completed scan. WoW limits how often a full scan can run.

With the auction house open, click **Shop in Auctionator**. Auctionator opens Shopping, refreshes FPT’s temporary list, and searches for the exact quantities still needed for your path after counting your bags. Choose the listings you want to buy.

## Character scripts

Edit `CharacterScripts.lua` in the `ForeverProfessionPlanner` addon folder to add optional Lua callbacks that run on login or UI reload. Use an exact character name, `Name-Realm` with the normalized realm name, or a full BattleTag including its `#` and digits. A realm-specific character entry takes priority over a name-only entry. A BattleTag entry applies to the logged-in character on that account and can run once Battle.net supplies the tag. The addon includes a theme scoped to one BattleTag. Back up any edits to the script before updating.

## Development checks

For the planner’s installed identity, earlier plan behavior, and the regressions behind the current fixtures, see the [development history](docs/development-history.md).

Run from the source worktree with PowerShell 7, Node.js, and pnpm.

```powershell
pwsh -NoProfile -File ./scripts/check-source.ps1
pnpm install --frozen-lockfile
pnpm test
```

The source check prints the branch, revision, and both TOC versions, then compares the preview files with the WoW Forever installation using the `wow-addon-dev` skill's comparator. It is read-only. Exit codes are `0` for a match, `1` for file differences, and `2` for a setup error. Use `-InstalledDirectory` for a different installed `ForeverProfessionPlanner` folder, or `-CompareScript` for a comparator in a different location.

The suite checks Lua 5.1 syntax and the 60-upvalue limit for each function, then loads the runtime files in TOC order with mocked WoW and auction APIs. It exercises path choices, cast durations, acquisition, prices, auction scans, recipe selection, and window layout.

To regenerate the guide data from the recipe book and guide definitions, run `node scripts/build-addon.cjs`. To refresh the verified craft times, run `node scripts/update-craft-times.cjs` first. It accepts a directory of matching DB2 CSV exports for offline use.
