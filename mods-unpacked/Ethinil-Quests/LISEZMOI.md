# Ethinil-Quests

Un cadre pour ajouter des **quêtes** à Brotato. Après le choix du perso, chaque joueur choisit « Aucune quête », « ? » (une quête au hasard) ou une quête. La quête est un objet spécial de l'inventaire : on lit son objectif, sa récompense et son état au survol. Quand l'objectif est atteint, la récompense est donnée et l'icône de la quête, cochée, s'affiche en bas à gauche comme un succès du jeu. Dès qu'elle est prise, la quête se survole aussi dans le panneau du perso (choix de l'arme et du Danger).

Le mod contient 3 quêtes d'exemple : Chasseur de têtes, Cueillette sauvage et Intouchable.

Il nécessite **Ethinil-BrotatoTweakSuite** (couleurs des textes) et les DLC **Abyssal Terrors** et **Primal Dread**.

---

## Créer sa quête (sans code, dans l'Inspecteur)

Une quête est une ressource `.tres` dont le script est `res://mods-unpacked/Ethinil-Quests/content/ethq_quete.gd`. Ce script hérite de `ItemData` : c'est un objet du jeu, avec quelques réglages en plus.

### 1. La fiche de la quête

| Champ | À mettre |
|---|---|
| My Id | un identifiant unique, ex. `item_monmod_ma_quete` |
| Name | la clé de traduction du nom |
| Icon | l'icône, 96 × 96, fond transparent |
| Unlocked By Default | coché |
| **Can Be Looted** | **décoché** : jamais en boutique ni en caisse |
| Max Nb | 1 |
| Excluded Characters | les `my_id` des persos qui ne peuvent PAS la prendre (vide = tout le monde). La carte reste visible pour eux mais grisée : on peut lire la fiche, pas la choisir, et sous le nom s'affiche « Cette quête n'est pas disponible pour ce personnage » |
| Owner Characters | les `my_id` des persos pour qui la quête est PRÉVUE (souvent un seul) : leur icône sur la carte, la carte placée juste après « Aucune quête » et « ? », et la fiche se termine toute seule par « Quête prévue pour : » suivi de leurs têtes. Un de ces persos peut toujours la prendre, même s'il est exclu par ailleurs |
| Required Weapon | l'arme que la quête exige : « Melee weapon » (mêlée), « Ranged weapon » (distance) ou « Any weapon » (une arme, peu importe) ; « None » = aucune exigence. Les persos qui ne peuvent pas en porter (effets du jeu « pas d'armes de mêlée », « pas d'armes à distance », « pas d'armes ») sont exclus tout seuls, ceux des autres mods compris. Une règle maison d'un autre mod (ex. « armes à mains nues uniquement ») n'est pas détectée : mettez ce perso dans Excluded Characters |
| Skip Weapon Selection | coché si la quête impose son arme (le joueur ne choisit pas d'arme) |
| Epic | coché pour une quête qui change vraiment la façon de jouer le perso : cadre doré animé sur l'écran du choix, et la ligne « ! Cette quête modifie fortement la manière de jouer de votre personnage. » en haut de la fiche (ajoutée toute seule) |
| Completed Icon | facultatif : l'icône une fois accomplie. Vide = l'icône avec une coche verte |
| Effects | les lignes AFFICHÉES de la fiche (voir plus bas) : courtes, elles donnent le ton |
| Conditions | des effets ordinaires du jeu appliqués dès que la quête est prise, mais CACHÉS (ex. une arme de départ maudite, un malus) |

**Quête qui impose son arme** : ajoutez aussi dans *Conditions* un effet avec le script `content/ethq_effet_arme_imposee.gd` (rien d'autre à régler). Il met en veille les règles du perso qui fausseraient l'arme imposée : armes de départ en plus (Bagarreur, Cinglé, Cyborg…), bonus de classe d'armes (Cinglé, Fantôme, Sauvageon, Plongeur…), bonus d'ensemble (Manchot), bonus et malus selon le grade (Roi), emplacements gagnés à la place des stats (Bébé), caisses qui donnent des armes (Survivant). Les objets achetés pendant la partie gardent leurs effets. Si le perso du joueur a été adapté ainsi (ex. le Roi, le Manchot), sa fiche commence toute seule, en gris, par « Le personnage a été adapté pour pouvoir tout de même suivre cette quête. » Concrètement : un nouveau `.tres` de type Resource, script `content/ethq_effet_arme_imposee.gd`, glissé dans *Conditions*.

### 2. Les effets (lignes de la fiche, dans l'ordre affiché)

- **Texte** (`content/ethq_effet_texte.gd`) : une ligne de texte, par exemple une citation. Champ *Text Key*. Case *Hidden Until Taken* : la ligne n'apparaît qu'une fois la quête prise (la « version longue », ex. les règles), la fiche reste courte sur l'écran du choix. Champ *Shown Effect* : un effet du jeu dont la ligne affiche le texte, sans l'appliquer (pratique pour montrer une Condition cachée, ex. « -100 % de gains de Régénération », dans la version longue).
- **Objectif** (`content/ethq_effet_objectif.gd`), un seul par quête :
  - *Objective* : `KILL_ENEMIES` (tuer des ennemis), `DESTROY_TREES` (abattre des arbres), `WAVE_WITHOUT_DAMAGE` (une vague sans subir de dégâts, les esquives ne comptent pas), `KILL_MECA_ENEMIES` (tuer des ennemis mécas de Primal Dread ; les persos « mutant uniquement », comme le Variant, sont exclus tout seuls car ils ne font jamais apparaître d'ennemis mécas) ou `CUSTOM` (suivi par votre mod, voir plus bas) ;
  - *Count* : combien ;
  - *Text Key* : la phrase, avec `{0}` pour le nombre (ex. « Éliminez {0} ennemis. »).
- **Récompense** (`content/ethq_effet_recompense.gd`) : la liste *Rewards* contient des effets ordinaires du jeu (ex. `stat_percent_damage`, valeur 5). Ils sont donnés **une seule fois**, quand l'objectif est atteint. La fiche les liste (« Récompense : +5 % Dégâts »), sauf si *Text Key* est rempli : elle montre alors cette phrase à la place (plus mystérieux).
- **État** (`content/ethq_effet_statut.gd`) : la ligne « Pas encore accomplie » (rouge) / « Accomplie ! » (vert), cachée sur l'écran du choix. À mettre en dernier.
- Un effet ordinaire du jeu (avec une *Key*) mis dans *Effects* est appliqué dès que la quête est prise ET affiché. Pour l'appliquer sans l'afficher, mettez-le plutôt dans *Conditions*.

### 3. L'enregistrer depuis son mod

Dans le `manifest.json` de votre mod :

```json
"dependencies": ["Ethinil-Quests"]
```

Dans le `_ready()` de votre `mod_main.gd` :

```gdscript
const ETHQ = preload("res://mods-unpacked/Ethinil-Quests/content/ethq.gd")

func _ready() -> void:
	ETHQ.ajouter_quete(dir + "quetes/ma_quete.tres")
```

C'est tout : l'écran du choix la trouvera.

### 4. Objectif « Custom »

Quand le joueur réussit, appelez :

```gdscript
ETHQ.accomplir(player_index, un_noeud_de_la_scene)
```

Autres fonctions utiles : `ETHQ.a_la_quete(player_index, "item_monmod_ma_quete")` et `ETHQ.est_accomplie(player_index)`.

---

## Bon à savoir

- Une seule quête par joueur et par partie ; en coop, chacun choisit la sienne.
- « Recommencer » redonne la quête, avec un avancement remis à zéro.
- Une quête est **intouchable** : la mutation de Primal Dread et la malédiction d'Abyssal Terrors ne la transforment jamais (`extensions/item_service.gd`).
- Un effet ordinaire du jeu (avec une *Key*) mis dans *Effects* pourrait être copié par la Tumeur de Primal Dread, comme celui de n'importe quel objet. Les effets mis dans *Conditions*, eux, ne sont jamais copiés : préférez-les.
- **Limite connue** : une partie quittée puis reprise garde la quête (l'objet) mais perd son avancement.
