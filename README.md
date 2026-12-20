# Brotato Mods by Ethinil

Mods for [Brotato](https://store.steampowered.com/app/1942280/Brotato/), made with Godot 3 and the Brotato Mod Loader.

All mods require the **Abyssal Terrors** and **Primal Dread** DLCs, and all characters are playable in local co-op.

## Mods

| Mod | What it is | Requires | Steam Workshop |
|---|---|---|---|
| [Brotato Tweak Suite](mods-unpacked/Ethinil-BrotatoTweakSuite) | Interface tweaks: weapons with 4+ classes no longer crash the game, richer description lines (colors, italics, quotes), a tidier character screen (Vanilla button, hide greyed characters, frames colored by extension) | — | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3855826933) |
| [Quests](mods-unpacked/Ethinil-Quests) | Pick a quest after your character: an objective and a reward. A framework other mods can add quests to | BTS | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3855845924) |
| [Transformations](mods-unpacked/Ethinil-Transformations) | Library for modders: lets any character transform during a wave | BTS | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3855870817) |
| [Interlude](mods-unpacked/Ethinil-Interlude) | Library for modders: special moments before a wave (cutscenes, dialogues, camera moves, screen filters, small puzzles, bosses, bonus waves) | — | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3859725506) |
| [Werewolf](mods-unpacked/Ethinil-LoupGarou) | A character who turns into a werewolf at each full moon | Transformations, BTS | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3855885425) |
| [Super Warrior](mods-unpacked/Ethinil-SuperGuerrier) | A bare-handed fighter who powers up by standing still | Transformations, BTS | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3855875452) |
| [Magical Girl](mods-unpacked/Ethinil-MagicalGirl) | An elemental character who transforms mid-wave, with her partner the Scarlet Rose | Transformations, BTS | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3855917541) |
| [Journey to the Center of the Earth](mods-unpacked/Ethinil-VoyageAuCentreDeLaTerre) | Early preview of an underground expansion: the Miner, the Pilot and his drones, the epic quest 8R0-DR1LL (a mining mecha to repair), the Pickaxe and more | Quests, BTS | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3843802839) |
| [Berserker](mods-unpacked/Ethinil-Berserker) | A melee character who flies into rage, and the epic quest Demon Axe: a cursed axe that feeds on souls | Transformations, Quests, Interlude, BTS | [Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3859730334) |

## For players

Subscribe to the mods on the Steam Workshop: Steam installs the required mods for you.

## For modders

- **Quests**: add your own quests without code. See the [Quests guide](mods-unpacked/Ethinil-Quests/README.md).
- **Transformations**, **Interlude** and **Brotato Tweak Suite**: guides in French for now (`LISEZMOI.md` in each folder). English guides are coming.

To work with these mods, copy the `Ethinil-*` folders you need into the `mods-unpacked/` folder of your own decompiled Brotato project, and add them to the `dependencies` of your `manifest.json`.

This repository only contains the mods. It does **not** contain any code or asset from Brotato itself.

## Credits

Made by **Ethinil**.
Font *Anybody Medium Italic* (in Brotato Tweak Suite): © The Anybody Project Authors, SIL Open Font License 1.1.
