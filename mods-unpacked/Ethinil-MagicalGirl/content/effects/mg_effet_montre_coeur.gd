extends NullEffect

# =============================================================================
#  Effet « Montre-cœur » (porte les réglages, modifiables dans l'Inspecteur).
#
#  Le travail est fait par le comportement de joueur
#  content/items/montre_coeur/mg_montre_behavior.gd (déclenchement sous X % PV)
#  et par mg_sauveteur.gd (le partenaire qui vient aider).
# =============================================================================

const ID = "ethmg_montre_coeur"

# --- Pour tout le monde -------------------------------------------------------
export(int) var seuil_pv = 30            # se déclenche sous X % des PV max
export(int) var ralentissement = 50      # les ennemis vont X % moins vite...
export(float) var duree_ralenti = 3.0    # ... pendant Y secondes

# Position de l'image de l'arme par rapport à la main du sauveteur (comme
# « Sprite > Position » dans rose.tscn et sceptre_4.tscn) : la main dessinée
# doit tomber sur le point d'accroche, comme les armes du jeu.
export(float) var decalage_rose = 15.0
export(float) var decalage_sceptre = 32.0

# TEST : la touche T déclenche la montre à volonté. À DÉCOCHER avant de publier.
export(bool) var touche_test = false

# --- Le sauvetage, seulement pour le « couple » --------------------------------
export(float) var duree_sauvetage = 5.0  # le partenaire combat pendant X secondes

# Si on joue la Magical Girl, la Rose Écarlate vient la sauver (et inversement).
# Chaque sauveteur : sa fiche de perso (pour ses calques), son arme T4 (stats +
# image tenue en main), son jingle d'arrivée, et son bonus de perçage.
export(String) var id_magical_girl = "character_ethmg_magical_girl"
export(String) var id_rose_ecarlate = "character_ethmg_rose_ecarlate"

export(Resource) var fiche_rose_ecarlate = null
export(Resource) var stats_rose = null          # Rose T4
export(Texture) var image_rose = null
export(AudioStream) var jingle_rose_ecarlate = null
export(int) var percage_rose = 1                # bonus « de couple » de la Rose

export(Resource) var fiche_magical_girl = null
export(Resource) var stats_sceptre = null       # Sceptre T4
export(Texture) var image_sceptre = null
export(PackedScene) var scene_frisbee = null    # elle arrive transformée : frisbee !
export(int) var percage_frisbee = 3
export(Color) var couleur_frisbee = Color(1, 0.35, 0.7, 1)
export(AudioStream) var jingle_magical_girl = null


static func get_id() -> String:
	return ID


# Le texte prend ses chiffres dans les réglages : {0} = seuil, {1} =
# ralentissement, {2} = durée (voir la ligne EFFECT_ETHMG_MONTRE_TEMPS du CSV).
# Si tu changes un réglage dans l'Inspecteur, la fiche suit toute seule.
func get_text(_player_index: int, _colored: bool = true) -> String:
	return Text.text(text_key.to_upper(), [str(seuil_pv), str(ralentissement), str(duree_ralenti)], [])


func get_args(_player_index: int) -> Array:
	return []


func get_args_tool() -> Array:
	return []
