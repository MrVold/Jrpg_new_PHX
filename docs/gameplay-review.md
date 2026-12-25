# Moonveil Island gameplay review

This review compares published criticism with the game code and the scenarios exercised in Godot. The balance values are design choices. We have no player retention data or timed playtest cohort yet.

## What other games teach us

| Reference | Useful idea and tradeoff | What changed in Moonveil |
| --- | --- | --- |
| [CrossCode, Nintendo Life](https://www.nintendolife.com/reviews/switch-eshop/crosscode) | Character builds offer agency, but many side quests still revolve around killing enemies or fetching things. | NPC requests still exist. Six separate milestones reward exploring sectors, finding hidden stairs, opening caches and helping villagers. The first four sectors earn a Class Scroll without a purchase. |
| [Moonlighter, Nintendo Life](https://www.nintendolife.com/reviews/nintendo-switch/moonlighter) | Managing a shop can slow the return to combat when equipment drives most progression. Its wishlist reduces the need to memorize ingredients. | Pin a recipe at the smith. The bag shows missing ingredients, merchants protect needed quantities, and a specific B3 boss offers the same gear. |
| [Chained Echoes, RPG Site](https://www.rpgsite.net/review/14174-chained-echoes-review) and [Nintendo Life](https://www.nintendolife.com/reviews/switch-eshop/chained-echoes) | Optional objectives reduce pressure to grind, but many simultaneous destinations can feel overwhelming. | Keep the reward list in the journal. Only show a dungeon's boss and class reward after its entrance has been found. Keep key reminders in Settings and show tips once. |

## Main risks in this build

**Late fights could take longer without changing decisions.** Ordinary enemies gain health from both a flat and proportional increase. Boss HP increases by 7.5 percent of base per level. Damage increases at thresholds and scaling stops at level 20. Kill XP rises by 4 percent per scaled level above one. The new class branches reward actions such as following up a parry, using a mine to set up a piercing shot or timing a counter after guard breaks. Ward gives every class an answer to projectile clusters.

**Changing class could make progress feel lost.** Every class keeps its build. Unusable armor returns to the bag. Live enemies retain their remaining health fraction as the active level changes. The first low-level class can still use compatible high-end gear. Test this before introducing level restrictions.

**Dungeons still share a three-floor structure.** Knowing where a desired reward drops removes blind searching but cannot resolve repetition in room layouts. The next playtest should compare the first and fourth dungeon runs. If players consistently bypass rooms, test one optional objective that changes the route before adding more equipment tiers.

## Next balance checks

- Compare clear times, hits taken and consumables used across all seven classes at levels 1, 10 and 20 with equivalent gear. Investigate classes consistently taking twice the median time.
- Ask a new player to find an armor recipe, pin it, sell surplus materials and identify the matching boss without outside help.
- Check whether a player who dismisses early tips can find Controls, begin a different class and recover the original build.

