extends Resource

# UN OBJET à toucher, pour l'étape ethin_toucher.gd

# (0, 0) = coin haut gauche de la carte, (1, 1) = bas droite
export(Vector2) var map_point = Vector2(0.5, 0.5)
export(Texture) var image = null
# Taille à l'écran, en pixels (repère : un personnage ≈ 100)
export(float, 10.0, 600.0) var height = 100.0
# À quelle distance il réagit, en pixels
export(float, 20.0, 600.0) var radius = 90.0
# Une arme du jeu (son weapon_id, ex. "weapon_ethbk_soulreaver"), ou vide.
# Si le joueur qui ramasse l'objet a cette arme : l'objet disparaît et l'arme
# apparaît dans ses mains, comme en jeu (sans viser ni frapper). Ses autres
# armes restent rangées.
export(String) var weapon_id = ""
# Coché : les particules violettes des armes maudites du jeu
export(bool) var cursed = false
# Où elles sortent, sur l'image : (0, 0) = coin haut gauche, (1, 1) = bas droite
export(Vector2) var curse_point = Vector2(0.5, 0.5)
# Un contour coloré, comme celui des armes en jeu (transparent = aucun)
export(Color) var outline_color = Color(1, 1, 1, 0)
# Plus de 0 : l'objet pulse (contour et éclat) toutes les X secondes, pour
# attirer l'œil
export(float, 0.0, 5.0) var pulse_seconds = 0.0
# La couleur de l'éclat quand il pulse (blanc = juste plus clair)
export(Color) var pulse_color = Color(1, 1, 1)
