extends Resource

# =============================================================================
#  Une bande de la traînée de sang du Soulreaver (voir ethbk_trainee_sang.gd).
#
#  Le tranchant de la hache va de 0 (bout du haut) à 1 (bout du bas). Une
#  bande occupe une partie de ce tranchant : « Center » ± « Half Width ».
#  Elle gonfle et se resserre en vagues le long de la traînée (« Wave … »),
#  comme du liquide renversé, et s'effile jusqu'à une pointe.
#
#  Unity : un petit ScriptableObject de réglages, rangé dans une liste.
# =============================================================================

# Position de la bande sur le tranchant (0 = bout du haut, 1 = bout du bas)
export(float, 0.0, 1.0) var center = 0.5
# Demi-largeur au départ, en part du tranchant (0,22 = 44 % du tranchant)
export(float, 0.0, 0.5) var half_width = 0.1
# Durée de vie par rapport à « Lifetime » de la traînée (0,5 = moitié moins)
export(float, 0.05, 1.0) var life = 1.0
# Vagues : force (0,55 = la bande grossit ou maigrit de 55 %), rythme, décalage
export(float, 0.0, 1.0) var wave_amplitude = 0.55
export(float) var wave_frequency = 7.0
export(float) var wave_phase = 0.0
