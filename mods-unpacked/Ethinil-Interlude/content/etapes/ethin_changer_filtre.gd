extends "res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_etape.gd"

# =============================================================================
#  ÉTAPE « CHANGER DE FILTRE » : met un filtre et des effets sur l'image (voir
#  content/ethin_filtre.gd), en douceur. Souvent avec « Play With Next » : le
#  filtre arrive pendant la phrase ou le dialogue suivant.
# =============================================================================

const NOEUD = preload("res://mods-unpacked/Ethinil-Interlude/content/etapes/ethin_changer_filtre_noeud.gd")

# Le filtre et ses effets (une ressource ethin_filtre.gd). Vide = tout retirer.
export(Resource) var filter = null
# Le temps pour passer de ce qu'il y avait à celui-ci (0 = d'un coup)
export(float, 0.0, 10.0) var seconds = 1.0
# Décoché : à la fin de l'interlude, on revient à ce qu'il y avait avant.
# Coché : il reste pendant les vagues, jusqu'à ce qu'un autre interlude ou un
# mod le change.
export(bool) var keep_after_interlude = false


# Passée (appui long) : directement le résultat
func sauter(lecteur) -> void:
	lecteur.changer_filtre(filter, 0.0, keep_after_interlude)


func creer_noeud() -> Node:
	return NOEUD.new()
