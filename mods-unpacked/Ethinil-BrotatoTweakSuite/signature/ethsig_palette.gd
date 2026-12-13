extends Resource

# =============================================================================
#  Une palette Signature : des couleurs NOMMÉES.
#
#  Pour l'utiliser dans un mod : créer dans le dossier du mod une ressource
#  « signature_palette.tres » avec ce script (Inspecteur > New Resource >
#  ce script), puis remplir Colors : nom (texte) -> couleur.
#  Brotato Tweak Suite trouve le fichier tout seul au démarrage : aucun code à écrire.
#
#  Dans les textes (fichiers de traduction) :
#      [c=nom]texte coloré[/c]
#      [quote]citation[/quote]          couleur « quote », en italique
#      [quote=nom]citation[/quote]      même chose avec la couleur « nom »
#
#  Si deux mods donnent la même couleur au même nom, le dernier chargé gagne
#  (Brotato Tweak Suite passe en premier : un mod peut donc redéfinir ses couleurs).
# =============================================================================

# nom (String) -> couleur (Color)
export(Dictionary) var colors = {}
