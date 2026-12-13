# Compact Classes — module de Brotato Tweak Suite

(Ancien mini-mod Ethinil-CompactClasses, fusionné dans **Ethinil-BrotatoTweakSuite**. Le préfixe et la méta `ethcc_armes_compactes` n'ont pas changé.)

**Problème** : dans Brotato, le panneau des classes d'une arme (au survol, dans la boutique et le menu pause) n'a que 3 cases. Une arme de 4 classes ou plus fait planter le jeu (`Invalid get index '3'`).

**Ce que fait ce mod** : pour ces armes-là seulement, les 3 cases sont remplacées par un tableau compact :

    Classes
    Lame (4) : +X % vitesse d'attaque
    Primitif (2) : +Y PV max
    Sans bonus : Outil (1), Précis (1)

Une ligne par classe active, avec seulement le palier de bonus atteint ; les classes sans bonus en gris, 3 par ligne (`ETHCC_SANS_BONUS_PAR_LIGNE`).

Sur la **fiche** de ces armes, la ligne des classes sous le nom (trop longue, coupée par le jeu) devient **« Multiclasse »** (`compact_classes/extensions/item_description.gd`). Les armes de 3 classes ou moins s'affichent exactement comme dans le jeu.

**Pour les moddeurs** : si votre mod crée des armes de plus de 3 classes, ajoutez `"Ethinil-BrotatoTweakSuite"` dans les `dependencies` de votre `manifest.json`.

Préfixe : `ethcc_`. Deux extensions : `compact_classes/extensions/synergy_container.gd` (fonction `set_synergies_text`) et `compact_classes/extensions/item_description.gd` (fonction `set_item`).

**Tableau compact sur demande** : un mod peut aussi le demander pour ses armes de 3 classes ou moins (plus lisible). Dans son `mod_main.gd` :

    var liste = Engine.get_meta("ethcc_armes_compactes") if Engine.has_meta("ethcc_armes_compactes") else []
    liste.append("weapon_mon_arme")
    Engine.set_meta("ethcc_armes_compactes", liste)

(`weapon_id` de l'arme ; tous ses tiers sont concernés.)
