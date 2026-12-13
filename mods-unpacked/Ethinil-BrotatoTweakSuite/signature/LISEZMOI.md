# Signature — module de Brotato Tweak Suite

(Ancien mod Ethinil-Signature, fusionné dans **Ethinil-BrotatoTweakSuite**. Les balises et le préfixe n'ont pas changé.)

Bibliothèque de mise en forme des **lignes de description** (effets des persos, armes et objets). N'ajoute aucun contenu au jeu.

## Ce que ça apporte

| Dans le texte (fichier de traduction) | Résultat |
|---|---|
| `[c=nom]texte[/c]` | texte dans la couleur « nom » d'une palette |
| `[i]texte[/i]` | vrai italique, avec la police du jeu (Anybody Medium Italic) |
| `[quote]texte[/quote]` | citation : couleur « quote » (parchemin) + italique, un espace au-dessus et sans puce |
| `[quote=nom]texte[/quote]` | citation dans la couleur « nom » |
| `[tr=CLE]` | le texte du jeu pour la clé de traduction CLE, dans la langue du joueur : `[tr=STAT_MAX_HP]` → « PV Max », `[tr=STAT_CRIT_CHANCE]` → « % Chance Critique », `[tr=TIER_LEGENDARY]` → « Légendaire ». À utiliser pour tout nom de stat ou de rang : si le jeu le renomme, le texte suit. Les clés sont dans `resources/translations/translations.csv` du jeu. |
| `[br]` | retour à la ligne à l'intérieur d'une même ligne de description (pas de nouvelle puce) |
| `[tremble]texte[/tremble]` | texte animé qui tremble (effet `[shake]` de Godot, réglé une fois pour tous les mods) |
| `[ondule]texte[/ondule]` | texte animé qui ondule (effet `[wave]` de Godot) |
| `[tornade]texte[/tornade]` | lettres qui tournent en petits cercles (effet `[tornado]` de Godot) |

Les deux se combinent : `[tornade][tremble]texte[/tremble][/tornade]`. Godot 3 a aussi ses propres effets animés, utilisables tels quels avec leurs réglages : `[shake rate=20 level=6]`, `[wave amp=25 freq=4]`, `[tornado radius=5 freq=2]` (radius en px), `[fade start=4 length=14]`, `[rainbow freq=0.2 sat=10 val=20]`. Les réglages de `[tremble]`, `[ondule]` et `[tornade]` sont les constantes `ETHSIG_TREMBLE` / `ETHSIG_ONDULE` / `ETHSIG_TORNADE` de `extensions/effect_line.gd`. Attention aux unités : Godot divise `level` (shake) et `amp` (wave) par 10 (`level=10` = 1 px), mais **pas** `radius` (tornado), qui est déjà en pixels (`radius=5` = cercles de 5 px).

Les balises du jeu (`[color=#...]`, etc.) continuent de marcher normalement. Les guillemets d'une citation s'écrivent dans le texte (ils changent selon la langue : « … » / “…”).

## Ajouter ses couleurs (sans code)

1. Dans le dossier de son mod, créer une ressource **`signature_palette.tres`** avec le script `res://mods-unpacked/Ethinil-BrotatoTweakSuite/signature/ethsig_palette.gd`.
2. Dans l'Inspecteur, remplir **Colors** : un nom → une couleur.
3. Ajouter `"Ethinil-BrotatoTweakSuite"` aux `dependencies` du `manifest.json`.

La palette doit être **à la racine** du dossier du mod (à côté de `manifest.json`).

Brotato Tweak Suite trouve les palettes tout seul au démarrage (une ligne par palette dans le journal). La palette de base (`signature_palette.tres` à la racine de BTS) est lue en premier : un mod peut redéfinir une couleur de base. Nom inconnu → blanc + avertissement.

## Palette de base

| Nom | Couleur | Usage |
|---|---|---|
| `quote` | `#e3cdb8` parchemin | couleur par défaut des citations |
| `parchment` | `#e3cdb8` | parchemin |
| `character` | `#ff8ac4` rose | ce qui ne marche QUE pour un perso précis (convention des mods d'Ethinil) |
| `curse` | `#ca61ff` violet | la couleur de la malédiction du jeu (`Utils.CURSE_COLOR`) |

## Ligne de texte seul (astuce, sans Signature)

Un effet du jeu (`res://items/global/effect.gd`) avec **`key` vide** n'applique rien (`apply` sort tout de suite) et affiche juste la traduction de son `text_key`. Pratique pour une description ou une citation.

## Fonctionnement

Une seule extension : `signature/extensions/effect_line.gd` (`_display_effect` et `_display_special_text`). Le jeu affiche la ligne, puis le module convertit les balises et, s'il y a de l'italique, donne au `RichTextLabel` une police italique copiée de sa police normale (même taille, même contour, mêmes polices de secours CJK).

Préfixe `ethsig_`.

## Police

`signature/fonts/Anybody-MediumItalic.ttf` — © 2020 The Anybody Project Authors, licence SIL Open Font License 1.1 (`signature/fonts/OFL.txt`).
