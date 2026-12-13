extends Reference

# Petit objet « changer de visage » d'une liste d'images à une autre (utilisé
# pour passer d'un palier à l'autre). Il a la même fonction que l'effet
# Transformation, pour que le lecteur de cinématique s'en serve pareil.

var de: Array = []
var vers: Array = []


func changer_visage(sprites: Array, _transforme: bool) -> void:
	for sprite in sprites:
		if not is_instance_valid(sprite) or not sprite is Sprite:
			continue
		var rang = de.find(sprite.texture)
		if rang >= 0 and rang < vers.size() and vers[rang] != null:
			sprite.texture = vers[rang]
