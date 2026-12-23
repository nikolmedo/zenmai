extends TestCase

const FOLDER := "user://test_saves"


func _repo() -> SaveRepository:
	var repo := SaveRepository.new(FOLDER)
	for file in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + file)
	return repo


func test_round_trip() -> void:
	var repo := _repo()
	var game := session("kamado", "vendaval")
	game.state.ryo = 777
	game.state.position = [1.5, 0.0, -3.25]
	game.state.wins["calle_01"] = 2
	equal(repo.save("1", game.state), OK)
	var loaded := repo.load_state("1")
	equal(loaded.to_dict(), game.state.to_dict())
	equal(repo.summary("1").name, "Noa")
	equal(repo.summary("2"), {})


func test_damaged_file_uses_backup() -> void:
	var repo := _repo()
	var game := session()
	repo.save("1", game.state)
	game.state.ryo = 999
	repo.save("1", game.state)
	var file := FileAccess.open(FOLDER + "/partida_1.json", FileAccess.WRITE)
	file.store_string("{roto")
	file.close()
	equal(repo.load_state("1").ryo, 300)


func test_rejects_foreign_data() -> void:
	check(GameState.from_dict({}) == null, "acepta vacío")
	check(GameState.from_dict({"version": 99}) == null, "acepta versión futura")


func test_readable_ignores_the_backup() -> void:
	var saves := SaveRepository.new("user://test_saves_readable")
	check(not saves.is_readable("3"), "una ranura vacía no está guardada")
