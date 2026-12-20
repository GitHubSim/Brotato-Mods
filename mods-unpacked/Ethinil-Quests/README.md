# Ethinil-Quests

A framework that adds **quests** to Brotato, and lets other mods add their own.

After choosing their character, each player picks **No quest**, **?** (a random quest) or a quest. A quest is a special item in the inventory: hover it to read its objective, its reward and its status. When the objective is reached, the reward is granted and the quest icon, checked, pops up in the bottom-left corner like an in-game achievement. Once taken, the quest can also be hovered in the character panel (weapon and Danger selection).

The mod comes with 3 example quests: **Headhunter**, **Wild Harvest** and **Untouchable**.

**Requires:** **Ethinil-BrotatoTweakSuite** (text colors) and the **Abyssal Terrors** and **Primal Dread** DLCs. Works in local co-op: each player picks their own quest.

---

## Create your own quest (no code, all in the Inspector)

A quest is a `.tres` resource whose script is
`res://mods-unpacked/Ethinil-Quests/content/ethq_quete.gd`.
This script extends the game's `ItemData`: a quest is an item with a few extra settings.

**Before you start**, copy the `Ethinil-Quests` and `Ethinil-BrotatoTweakSuite` folders into the `mods-unpacked/` folder of your decompiled project, so that Godot knows the scripts.

### 1. The quest sheet

| Field | What to set |
|---|---|
| My Id | a unique id, e.g. `item_mymod_my_quest` |
| Name | the translation key of the name |
| Icon | the icon, 96 × 96, transparent background |
| Unlocked By Default | checked |
| **Can Be Looted** | **unchecked**: never in the shop or in crates |
| Max Nb | 1 |
| Excluded Characters | `my_id`s of the characters who can NOT take it (empty = everyone). The card stays visible but greyed out: players can read it but not pick it, and "This quest is not available for this character" is shown under its name |
| Owner Characters | `my_id`s of the characters the quest is DESIGNED for (often just one): their icon on the card, the card placed right after "No quest" and "?", and the sheet ends with "Quest designed for:" followed by their faces. These characters can always take it, even if excluded elsewhere |
| Required Weapon | `None`, `Melee weapon`, `Ranged weapon` or `Any weapon`. Characters who cannot carry that kind of weapon (game effects "no melee weapons", "no ranged weapons", "no weapons") are excluded automatically, including modded ones. A custom rule from another mod (e.g. "unarmed weapons only") is not detected: add that character to Excluded Characters |
| Skip Weapon Selection | checked if the quest imposes its own weapon (the player doesn't pick one) |
| Epic | checked for a quest that really changes how the character plays: animated golden frame on the selection screen, and the line "! This quest greatly changes the way your character plays." at the top of its description (added automatically) |
| Completed Icon | optional: the icon once completed. Empty = the icon with a green check mark, drawn automatically |
| Effects | the DISPLAYED lines of the sheet (see below): keep them short, they set the tone |
| Conditions | regular game effects applied as soon as the quest is taken, but HIDDEN (e.g. a cursed starting weapon, a malus) |

**Quest that imposes its weapon:** also add to *Conditions* a new Resource whose script is `content/ethq_effet_arme_imposee.gd` (nothing to set). It puts to sleep the character rules that would break the imposed weapon: extra starting weapons (Brawler, Crazy, Cyborg…), weapon class bonuses (Crazy, Ghost, Wildling, Diver…), set bonuses (One-Armed), rank-based bonuses and penalties (King), slots gained instead of stats (Baby), crates that give weapons (Survivor). Items bought during the run keep their effects. When a character has been adapted this way, their sheet automatically starts, in grey, with "The character has been adapted so that they can still follow this quest."

### 2. Effects (sheet lines, in display order)

All scripts are in `res://mods-unpacked/Ethinil-Quests/content/`.

- **Text** (`ethq_effet_texte.gd`): a line of text, e.g. a quote. Field *Text Key*.
  - *Hidden Until Taken*: the line only appears once the quest is taken (the "long version", e.g. the rules), so the card stays short on the selection screen.
  - *Shown Effect*: a game effect whose line displays the text without being applied (handy to show a hidden Condition, e.g. "-100% HP Regeneration gains", in the long version).
- **Objective** (`ethq_effet_objectif.gd`), one per quest:
  - *Objective*: `KILL_ENEMIES`, `DESTROY_TREES`, `WAVE_WITHOUT_DAMAGE` (dodges don't count as damage), `KILL_MECA_ENEMIES` (Primal Dread meca enemies; "mutant only" characters such as the Variant are excluded automatically, since they never spawn meca enemies) or `CUSTOM` (tracked by your mod, see below);
  - *Count*: how many;
  - *Text Key*: the sentence, with `{0}` for the number (e.g. "Kill {0} enemies.").
- **Reward** (`ethq_effet_recompense.gd`): the *Rewards* list holds regular game effects (e.g. key `stat_percent_damage`, value 5). They are granted **once**, when the objective is reached. The sheet lists them ("Reward: +5% Damage"), unless *Text Key* is filled: then that sentence is shown instead (more mysterious).
- **Status** (`ethq_effet_statut.gd`): the "Not completed yet" (red) / "Completed!" (green) line, hidden on the selection screen. Put it last.
- A regular game effect (with a *Key*) placed in *Effects* is applied as soon as the quest is taken AND displayed. To apply it without displaying it, put it in *Conditions* instead.

Texts use translation keys: add a `.csv` to your mod (`keys,en,fr,…`), open the project once so Godot generates the `.translation` files, and load them in your `mod_main.gd` with `ModLoaderMod.add_translation(...)`.

### 3. Register it from your mod

In your mod's `manifest.json`:

```json
"dependencies": ["Ethinil-Quests"]
```

In your `mod_main.gd`:

```gdscript
const ETHQ = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")

var dir := ""

func _init() -> void:
	dir = ModLoaderMod.get_unpacked_dir() + "MyName-MyMod/"

func _ready() -> void:
	ETHQ.ajouter_quete(dir + "quests/my_quest.tres")
```

That's it: the quest selection screen will find it. On the Steam Workshop page of your mod, add **Ethinil-Quests** to the *Required items*, so that Steam subscribes your players to it automatically.

### 4. "Custom" objective

When the player succeeds, call:

```gdscript
ETHQ.accomplir(player_index, any_node_in_the_scene)
```

## API reference (`content/ethq.gd`, all static)

The function names are in French (the author is French-speaking):

| Function | What it does |
|---|---|
| `ajouter_quete(quest)` ("add quest") | Adds a quest to the game: a path to its `.tres`, or the loaded resource. Returns the quest, or `null` if not found. |
| `accomplir(player_index, node)` ("complete") | Completes the player's current quest (for `CUSTOM` objectives). |
| `a_la_quete(player_index, my_id)` ("has the quest") | `true` if this player took the quest with this `my_id`. |
| `est_accomplie(player_index)` ("is completed") | `true` if this player's quest is completed. |

---

## Good to know

- One quest per player and per run; in co-op, each player picks their own.
- "Restart" gives the quest back, with its progress reset.
- Quests are **untouchable**: Primal Dread's mutation and Abyssal Terrors' curse never change them.
- A regular game effect (with a *Key*) placed in *Effects* could be copied by Primal Dread's Tumor, like any item's. Effects placed in *Conditions* are never copied: prefer them.
- **Known limitation:** a run that is quit and resumed keeps the quest (the item) but loses its progress.

## Credits

Made by **Ethinil**. A French version of this guide is in `LISEZMOI.md`.
