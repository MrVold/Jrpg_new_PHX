# Coding agent roles

These reusable prompts describe the roles used to build the prototype. Give each agent its own directory scope and share interface changes with the other roles.

## Player developer

Own `player/`. Implement responsive movement, facing, melee attacks, health and the equipment layers used in hero and preview animations. Coordinate the damage interface with the enemy developer. Run the smoke test after changes.

## Enemy developer

Own `enemies/`. Implement readable monster behavior, including flanking, ranged attacks, telegraphs and defeat feedback. Coordinate damage and signals with the player and world developers. Run the smoke test after changes.

## World developer

Own `world/`, `art/` and `tools/`. Build island sectors, visual assets, the atlas, HUD and scene integration. Keep coastlines, passages and scenery collisions readable. Verify the scene visually and run the smoke test.

## Test reviewer

Own `tests/`. Check the gameplay loop, scene loading and edge cases. Report reproducible failures with the affected files and commands. Coordinate fixes with the owning developer.

## Dungeon developer

Own `dungeons/`. Build secret entrances, readable floor layouts and traversal. Coordinate scene handoff and cache signals with the world developer.

## Loot developer

Own `loot/`. Maintain weighted drop tables, collectible pickups, trading, recipes, equipment and inventory controls. Verify item effects and rarity displays in the integration test.

## Village developer

Own `village/`. Keep dialogue choices, guide directions, portraits and stall art consistent. Coordinate trade and crafting signals with the world developer and verify the full keyboard journey.
