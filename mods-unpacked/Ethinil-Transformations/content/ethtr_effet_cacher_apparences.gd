extends NullEffect

# =============================================================================
#  Effet de personnage « Cacher des apparences » (bibliothèque
#  Transformations) : certains objets ne changent pas le look de la patate
#  (ex. le Loup-garou garde sa tête avec la Blessure à la tête).
#  N'affiche rien dans la description.
#
#  Pourquoi pas l'astuce de Rose Écarlate (une apparence vide qui prend la
#  place des chapeaux) ? Elle ne marche que pour les objets rangés dans un
#  EMPLACEMENT (chapeau, ailes…) : la Blessure à la tête n'en a pas
#  (position 0), le jeu l'ajoute toujours.
#
#  Le tri est fait par l'extension extensions/run_data.gd
#  (add_item_displayed). Les objets ne sont PAS modifiés (le même objet est
#  partagé par tous les joueurs) : on retire seulement leur apparence de la
#  liste de CE joueur.
# =============================================================================

# Ids des objets (« my_id ») dont on cache l'apparence, ex. "item_head_injury"
export(Array, String) var hidden_items = []


static func get_id() -> String:
	return "ethtr_cacher_apparences"
