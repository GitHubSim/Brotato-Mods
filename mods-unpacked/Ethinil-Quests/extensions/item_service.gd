extends "res://singletons/item_service.gd"

# =============================================================================
#  QUÊTES INTOUCHABLES (mod Ethinil-Quests)
#
#  Une quête est rangée comme un OBJET dans l'inventaire du joueur
#  (RunData.add_item dans ethq_suivi.gd). Sans ce fichier, les DLC la
#  traiteraient comme n'importe quel objet :
#    - Primal Dread : la MUTATION choisit un objet au hasard parmi ceux qui
#      ne sont ni maudits ni méca (Variant à chaque fin de vague, Savant
#      fou, fruits de mutation…) et le remplace par une copie mutante ;
#    - Abyssal Terrors : la MALÉDICTION transforme un objet en version
#      maudite.
#  Le jeu demande toujours la permission à ces deux fonctions avant de le
#  faire : on répond « non » pour une quête, et « comme d'habitude » pour
#  tout le reste.
#
#  Fonctions ORDINAIRES (pas static) : on appelle la version du jeu avec le
#  point, comme dans extensions/run_data.gd.
#  Unity : comme surcharger une méthode virtuelle et appeler base.Méthode().
# =============================================================================

const ETHQ_QUETE_IS = preload("res://mods-unpacked/Ethinil-Quests/content/ethq_quete.gd")


func can_item_be_mutated(item: ItemParentData) -> bool:
	if item is ETHQ_QUETE_IS:
		return false
	return .can_item_be_mutated(item)


func can_item_be_cursed(item: ItemParentData) -> bool:
	if item is ETHQ_QUETE_IS:
		return false
	return .can_item_be_cursed(item)
