# Brotato Mods by Ethinil

Mods for [Brotato](https://store.steampowered.com/app/1942280/Brotato/), made with Godot 3 and the Brotato Mod Loader.

All mods require the **Abyssal Terrors** and **Primal Dread** DLCs, and all characters are playable in local co-op.

## Mods

| Mod | What it is | Requires | Steam Workshop |
|---|---|---|---|
| [Brotato Tweak Suite](mods-unpacked/Ethinil-BrotatoTweakSuite) | Interface tweaks: weapons with 4+ classes no longer crash the game, richer description lines (colors, italics, quotes) | — | *coming soon* |
| [Quests](mods-unpacked/Ethinil-Quests) | Pick a quest after your character: an objective and a reward. A framework other mods can add quests to | BTS | *coming soon* |
| [Transformations](mods-unpacked/Ethinil-Transformations) | Library for modders: lets any character transform during a wave | BTS | *coming soon* |
| [Werewolf](mods-unpacked/Ethinil-LoupGarou) | A character who turns into a werewolf at each full moon | Transformations, BTS | *coming soon* |
| [Super Warrior](mods-unpacked/Ethinil-SuperGuerrier) | A bare-handed fighter who powers up by standing still | Transformations, BTS | *coming soon* |

### Work in progress

| Mod | What it is |
|---|---|
| [Journey to the Center of the Earth](mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre) | A content mod: the Miner, 8R0-DR1LL, the Pickaxe and more to come |
| [Magical Girl](mods-unpacked/Ethinil-MagicalGirl) | An elemental character who transforms mid-wave |
| [Berserker](mods-unpacked/Ethinil-Berserker) | A character fueled by rage and a soul-eating axe |

## For players

Subscribe to the mods on the Steam Workshop: Steam installs the required mods for you.

## For modders

- **Quests**: add your own quests without code. See the [Quests guide](mods-unpacked/Ethinil-Quests/README.md).
- **Transformations** and **Brotato Tweak Suite**: guides in French for now (`LISEZMOI.md` in each folder). English guides are coming.

To work with these mods, copy the `Ethinil-*` folders you need into the `mods-unpacked/` folder of your own decompiled Brotato project, and add them to the `dependencies` of your `manifest.json`.

This repository only contains the mods. It does **not** contain any code or asset from Brotato itself.

## Credits

Made by **Ethinil**.
Font *Anybody Medium Italic* (in Brotato Tweak Suite): © The Anybody Project Authors, SIL Open Font License 1.1.
