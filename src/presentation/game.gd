extends Node
## Autoload. Owns the session and saves, and announces changes to the presentation.

signal changed ## anything visible in the HUD may have changed
signal notice(text: String) ## short toast
signal autosaved(ok: bool) ## an automatic save has just been written, or could not be

var catalog: Catalog
var session: GameSession
var saves: SaveRepository


func _ready() -> void:
	I18n.setup()
	catalog = ContentLoader.load_catalog()
	saves = SaveRepository.new()
	get_tree().root.size_changed.connect(UiSettings.fit_detail)
	UiSettings.fit_detail()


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


## Saves by itself in its own slot, only if the player agreed. Reads the file back before saying it went well.
func autosave() -> void:
	if session == null or session.state.autosave != GameState.Autosave.ON:
		return
	var ok := saves.save("auto", session.state) == OK
	autosaved.emit(ok and saves.is_readable("auto"))
