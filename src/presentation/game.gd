extends Node
## Autoload. Owns the session and saves, and announces changes to the presentation.

signal changed ## anything visible in the HUD may have changed
signal notice(text: String) ## short toast

var catalog: Catalog
var session: GameSession
var saves: SaveRepository


func _ready() -> void:
	I18n.setup()
	catalog = ContentLoader.load_catalog()
	saves = SaveRepository.new()


func start_new(player_name: String, look: Dictionary, kokoro_id: String, starter: String) -> void:
	session = GameSession.start_new(catalog, player_name, look, kokoro_id, starter)


func load_slot(slot: String) -> bool:
	var state := saves.load_state(slot)
	if state == null:
		return false
	session = GameSession.new(catalog, state)
	return true


func save_slot(slot: String) -> bool:
	var ok := session != null and saves.save(slot, session.state) == OK
	notice.emit(tr("Partida guardada") if ok else tr("No se pudo guardar la partida"))
	return ok
