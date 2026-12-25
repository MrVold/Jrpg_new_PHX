# Moonveil Island

A top-down pixel-art action JRPG for Godot 4.8. Open [project.godot](project.godot) and press **F5**.

![Moonveil Island title screen](docs/title.png)

## Saving and continuing

Select **New Game** and [choose a class](docs/choose-class.png) to begin or **Continue** to return to the last saved position. The title screen shows the saved hero, location, number of explored sectors, gold and local save time. Use the mouse or W/S and Enter. Starting a new journey asks for confirmation if a save exists.

Press **Escape** during play to open the [pause menu](docs/pause.png). Choose **Resume**, **Save Game**, **Save and Return to Title** or **Save and Quit**. Escape closes an open conversation, inventory or map first.

The game saves every 30 seconds during play, shortly after travel, inventory changes and discoveries, and when you close the game window normally. When testing in the editor, use **Save and Quit** before stopping the process. A forced stop can lose changes since the last save.

One local slot alternates between `user://moonveil.sav` and `user://moonveil.bak`. Keep both files together when copying saves. Godot stores them under `%APPDATA%\Godot\app_userdata\Moonveil Island\` on Windows. The newest verified generation loads automatically. If a write fails, the game keeps the current session open and reports the error.

![Moonveil Meadow](docs/preview.png)

[Island atlas](docs/world-map.png) | [Atlas detail](docs/world-map-zoom.png) | [Dialogue](docs/dialogue.png) | [Trading](docs/shop.png) | [Workshop](docs/workshop.png) | [Outfits](docs/outfits.png) | [Secret stairs](docs/entrance.png) | [Dungeon](docs/dungeon.png) | [Floor map](docs/depth-map.png)

## Your first visit

1. Press **E** beside the guide at the starting square. Choose **Hidden paths** to mark the local search area.
2. Walk left to the striped stall. Press **E** to talk, then choose **Trade**. The hero starts with 100 G. Buy three Moss Shards, two Slime Gels and one Briar Seed for 28 G.
3. At the forge on the right, choose **Craft gear**. For a sword class, make the Reed Saber, Moss Mail and Wind Pin. Other classes can skip the saber. Open the bag with **I** and equip each item using **Enter**.
4. Walk east past the smith. Approach the glowing stones just southeast of the square and press **E** at the stairs. Press **M** underground to see the current floor.
5. The western stairs lead back up. The eastern stairs lead down, then out from the third floor. Look for the chest near the last exit and press **E** to collect its contents.
6. On each dungeon floor or mountain stage, look for violet marks on the north or south wall. Press **E** there for a hidden vault. Either stair returns to the same floor with fresh enemies. Amber plates warn of spikes. Each chest pays out once, with supplies, a tonic and gear or a relic. Mountain chests always include class gear.

## Equipment and combat classes

Choose one of seven classes before starting. **V** uses the signature move from level one. The bottom bar adds **F** Cyclone, **R** Dash and **G** Dispel as you learn them. Rings fill clockwise, then the skill icon returns. Press **L** to open [Class Arts](docs/mastery.png). Every class has three paths of three upgrades. You get one mastery point at level one and another each level through level nine.

| Class | Signature move | Mastery paths |
| --- | --- | --- |
| Light Duelist | Riposte counters a hit during a short parry window | Riposte / Fencing / Ripple |
| Medium Guard | Shield Rush charges through enemies with the Oak Shield | Vanguard / Buckler / Outrider |
| Heavy Guard | Bastion absorbs hits and reflects nearby damage | Citadel / Iron Will / Rampart |
| Heavy Slayer | Earthsplitter charges a greatsword slam | Quake / Fury / Warband |
| Light Archer | Featherstep leaps backward and fires a fan of arrows | Skirmish / Marksman / Kite |
| Medium Ranger | Powder Mine sets a proximity trap between repeater bursts | Demolition / Gunner / Ambush |
| Heavy Crossbowman | Siege Bolt pierces a line of enemies | Siege / Hunter / Fortify |

**Changing class** costs one Class Scroll. Buy one for 75 G from a merchant or find one in a final dungeon cache. Press **I**, use the scroll, choose a different class and confirm. Cancelling leaves the scroll in your bag. Gear alone cannot change your class.

Each class retains its own level, XP, attributes, general skills, mastery and cooldowns. Unplayed classes start at level one. Items, money, quests and exploration are shared. Previous saves keep their progress in the class inferred from their equipped gear.

Press **I**, then **Tab** to inspect [equipped items](docs/guard.png). The [bag](docs/archer.png) flags incompatible equipment. Changing class returns old weapons and shields to your bag and equips the strongest compatible items available, supplying basic equipment if needed. Class-specific armor returns to your bag when incompatible. Shared gear stays equipped.

Hold **B** or **Ctrl** to block. Release to regenerate guard. Breaking guard delays recovery for two seconds. Aim by facing your target. Ranged weapons assist aim within 45 degrees and cannot fire through walls.

Use **H** for a healing draught. Might adds 2 damage and Haste adds 30 speed for 30 seconds. Drink tonics from the bag. A new tonic replaces the previous one.

## Quests and the skill tree

Talk to Daya in Moonveil Meadow with **E**, select **Quest**, then accept [Trail Watch](docs/offer.png). Defeat three enemies and return to Daya to collect gold, XP and a healing draught. The starting merchant accepts two Slime Gels and the smith wants a mini-boss defeated. A gold ! marks an offer and a green ? means you can turn it in.

Of 126 residents, 111 offer work. Fishers share local stories without offering quests. In each of the 15 market hamlets, help a baker recover an object by walking up to the well or carry a scribe's letter to a named guide in a nearby sector. Talk to the guide, then return to the scribe. Open the [journal](docs/quests.png) with **Q** to find the giver, location and remaining objective. Only kills after acceptance count. Deliveries use your current inventory and consume the requested items when you claim the reward.

Your first level takes 60 XP. Each following level takes 40 more XP than the last. Earn one [stat](docs/stats.png) point and one [skill](docs/skills.png) point per level until all 19 stat ranks and fifteen skills are funded. Choices are permanent. Power raises attack, Vigor adds health and Haste increases speed. Learn each path from top to bottom.

| Path | First skill | Second skill | Final skill |
| --- | --- | --- | --- |
| Arms | Cyclone hits nearby enemies and restores guard or fires a volley | Long Edge adds melee or ranged reach | Aftershock repeats Cyclone |
| Wind | Slipstream grants a protected dash | Razor Wind damages enemies along the dash | Tailwind resets the dash on a kill |
| Spirit | Siphon heals every third kill | Veil extends protection after damage | Phoenix prevents a fatal blow once per minute |
| Alchemy | Remedy adds 1 HP to draughts | Infusion extends tonics to 45 seconds | Elixir makes tonics heal 3 HP |
| Ward | Dispel removes nearby enemy shots | Shatter damages nearby enemies | Reclaim reduces class cooldown |

A gold crown on the minimap marks a [mini-boss](docs/boss.png). Each newly generated surface sector has one. The Ember Knight drops Ember Fang, the Reef Titan drops Reef Shell and the Veil Queen drops Veil Crown. Ordinary monsters drop materials and draughts. Crafting and dungeon caches still supply gear.

The last floor of each dungeon features a [two-phase boss](docs/lord.png). Sunbreaker drops the Solar Brand greatsword, Abyss Sentinel drops the Abyss Wall shield and Storm Oracle drops the Storm Bolt crossbow. Their attacks change at half health.

Older saves retain inventory, encounters and previously earned progress. Revisit a floor to generate its new boss. Saves now include quest progress, rewards already claimed, XP, upgrades and skill cooldowns.

## Finding upgrades

Each class has a swift weapon, class armor and a heavy weapon. All 21 pieces can be crafted at the forge or collected as an extra drop on B3. Sunbreaker gives the swift weapon, Abyss Sentinel gives armor and Storm Oracle gives the heavy weapon. Select a discovered entrance in the [atlas](docs/atlas-reward.png) to check its boss and reward. At a smith, press **P** to pin a recipe. The bag shows missing quantities. Selling surplus is safe while the pin is active.

Open **Q** then **B** for [Island Milestones](docs/milestones.png). Press **E** to claim a completed goal. Visiting four sectors earns a Class Scroll.

The atlas shows the ordinary monster level range. Moonveil Meadow starts at levels 1-2. Each sector of distance from the center adds three levels, with extra danger on deeper floors and mountain trails. Mini-bosses gain 5-7 levels and final bosses gain 9-11, capped at 36. Leveling up or changing class leaves enemy levels unchanged. Veterans flank, lead moving targets and reposition after attacking. High-level bosses adapt to your distance. Ordinary attacks and bolts gain one damage at level 14. Heavy attacks gain one at levels 12 and 28.

## Settings

Open [Settings](docs/settings.png) from the title or pause menu. Adjust master, music and effect volume with A/D or click a volume bar. Controls are listed there. Tips appear once per journey and can be disabled. Choosing Ukrainian saves the preference. Text remains in English until localization ships. Settings are saved separately in `user://preferences.cfg`.

See the [gameplay review](docs/gameplay-review.md) for design comparisons and outstanding playtest questions.

## Controls

| Key | Action |
| --- | --- |
| WASD or arrows | Move or select a menu option |
| Shift + movement | Run |
| Space or J | Attack or shoot |
| B or Ctrl | Hold to block with a shield |
| H | Quick heal |
| G | Dispel nearby hostile bolts after learning Ward / Dispel |
| P | Pin a recipe in the workshop or unpin it in the bag |
| Q | Open or close the journal. Tab switches active and completed quests |
| V | Use your class ability |
| C / K / L | Open stats, skills or class arts. Use WASD and Enter to upgrade |
| F / R | Cast Cyclone or dash with Slipstream after learning them |
| E | Talk, confirm dialogue, use stairs or open a chest |
| I | Open or close your bag |
| A / D, Left / Right or Tab | Switch Buy / Sell or Bag / Gear tabs |
| Enter or Space | Buy, sell, craft, use, equip or remove the selected item |
| Escape | Pause, resume or close the current panel |
| M | Open the island atlas or current dungeon floor map |
| Click, drag, scroll or + / - | Select a sector, pan or zoom the atlas |
| Home | Reset the atlas |
| T | Travel to a different market sector you have already visited |

## World and progression

The island has 51 connected sectors, 15 market towns, 126 NPCs, 24 hidden dungeons and 8 hidden mountain ascents. Each sector has a guide by its main landmark. Orange roofs on the atlas mark markets with merchants and smiths. Discovered stairs are purple. On the minimap, gold marks the hero, turquoise marks NPCs and pink marks monsters.

Weapons increase attack damage. Armor raises maximum health. Use a draught to fill the extra capacity. Accessories increase movement speed. The workshop previews each outfit and lists required ingredients. Select an incomplete recipe and press Enter to find the source of a missing material.

Monsters return and a fallen hero recovers in the current area. Dialogue, menus and maps pause combat. Saves include health, items, equipment, gold, visited locations, clues, revealed entrances and claimed caches. Continuing underground restores the current floor and the return point on the surface. Remaining monsters and loose loot in these areas are restored. Changing floors or moving to a new sector still rebuilds encounters.

## Project guide

- `game.tscn` starts the game. `menus/` draws the title and pause screens. `saves/` manages progress, validation and recovery.
- `world/` holds terrain, settlement placement, atlas, HUD and scene coordination.
- `village/` holds villagers, stalls, character art and branching conversations.
- `dungeons/` holds the entrance, separate underground scene, floor layouts and map.
- `loot/` holds pickups, recipes, prices, equipment and inventory panels.
- `player/`, `enemies/` and `effects/` implement combat and animation.
- `art/`, `audio/` and `tools/` contain the original assets and generators.

## Verify

Run from the project directory after Godot imports the assets.

```sh
godot --headless --path . --script res://tests/expansion.gd
godot --headless --path . --script res://tests/arsenal.gd
godot --headless --path . --script res://tests/scaling.gd
godot --headless --path . --script res://tests/talents.gd
godot --headless --path . --script res://tests/class_journey.gd
godot --headless --fixed-fps 60 --path . --script res://tests/class_arts.gd
godot --headless --path . --script res://tests/classes.gd
godot --headless --path . --script res://tests/loadout_combat.gd
godot --headless --path . --script res://tests/progression.gd
godot --headless --path . --script res://tests/abilities.gd
godot --headless --path . --script res://tests/bosses.gd
godot --headless --path . --script res://tests/smoke.gd
godot --headless --path . --script res://tests/combat_smoke.gd
godot --headless --path . --script res://tests/dungeon_smoke.gd
godot --headless --path . --script res://tests/economy_smoke.gd
godot --headless --path . --script res://village/smoke.gd
godot --headless --path . --script res://tests/journey.gd
godot --headless --path . --script res://tests/routes.gd
godot --headless --path . --script res://tests/terrain_streaming.gd
godot --headless --path . --script res://tests/persistence.gd
```

The journey test uses keyboard events for trading, crafting, equipping, dungeon travel and fast travel. The route test checks connectivity using an eight-pixel grid and static collisions.

The persistence test stores isolated files under `.godot/` and intentionally triggers a write warning to verify that failed saves keep the game open. For a test across separate launches, run these two commands in order.

```sh
godot --headless --path . --script res://tests/persistence.gd -- --write
godot --headless --path . --script res://tests/persistence.gd -- --read
```

```sh
godot --path . --script res://tests/capture.gd -- --workshop
```

Previews go in `.godot/`. Other flags include `--skills`, `--stats`, `--offer`, `--quests`, `--boss`, `--map`, `--map-zoom`, `--dialogue`, `--shop`, `--gear`, `--outfit`, `--entrance`, `--dungeon` and `--depth-map`.

## Replacing placeholder art

Keep the item IDs in `loot/loot_catalog.gd` stable for save compatibility. Replace equipment drawing in `player/loadout_art.gd` for the hero, inventory and title screen. Inventory icons live in `loot/item_icon.gd`. Boss drawing lives in `enemies/dungeon_lord.gd` and `enemies/boss_art.gd`. Keep the windup timing and damage areas aligned with the new animations.

## Performance notes

- `world/island_catalog.gd` loads the current terrain and its neighbors. Call `CATALOG.terrain(coord)` for the texture. `CATALOG.sector(coord)` returns shared data, so treat it as read-only.
- `effects/on_screen.gd` skips redraws of animated nodes far from the view. Their simulation keeps running.
- `docs/.gdignore` keeps screenshots out of the import cache. `export_presets.cfg` leaves tests, tools and docs out of the exported game.

## Regenerate assets

Run the generators with Python 3, then reopen Godot to import the results.

```sh
python tools/generate_tree_palettes.py
python tools/generate_island.py
python tools/generate_landmarks.py
python tools/generate_features.py
python tools/generate_font.py
python tools/generate_audio.py
```

To rebuild selected terrain, pass layout names such as `python tools/generate_island.py grove dunes`.

The generators write compact palette PNG files. After adding art from another editor, repack it with a pixel-by-pixel check. Install `zopfli` first for slightly smaller files.

```sh
python tools/pack_png.py art docs
```
