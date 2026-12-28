class_name AudioDirector
extends Node
## Áudio do jogo (autoload): canais separados Música/Efeitos/UI,
## volumes e mudo das configurações, sons originais sintetizados
## (game/audio/generate_audio.py; docs/ASSET_LICENSES.md).
## Na Web o navegador só libera áudio após a primeira interação:
## unlock() é chamado no primeiro clique/toque/tecla e só então a
## música começa. No servidor headless nada toca.

static var current: AudioDirector

const BUS_MUSIC: String = "Musica"
const BUS_SFX: String = "Efeitos"
const BUS_UI: String = "UI"
const SOUND_DIR: String = "res://audio/sound/"
const SFX_POOL_SIZE: int = 10

var _streams: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _unlocked: bool = false
var _music_wanted: bool = true


func _init() -> void:
	current = self


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for sound_name: String in ["ui_click", "drop", "impact", "magic_fogo",
			"magic_gelo", "magic_natureza", "magic_arcano", "puzzle_ok",
			"puzzle_erro", "vitoria", "derrota", "musica_loop"]:
		_streams[sound_name] = load(SOUND_DIR + sound_name + ".ogg")
	var music_stream: AudioStreamOggVorbis = _streams.get("musica_loop")
	if music_stream != null:
		music_stream.loop = true
	for i: int in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_SFX
		add_child(player)
		_sfx_players.append(player)
	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = BUS_UI
	add_child(_ui_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = BUS_MUSIC
	_music_player.stream = music_stream
	add_child(_music_player)
	apply_settings()


func _ensure_buses() -> void:
	for bus_name: String in [BUS_MUSIC, BUS_SFX, BUS_UI]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)


## Volumes/mudo das configurações nos três canais.
static func apply_settings() -> void:
	if current == null:
		return
	GameSettings.load_settings()
	_set_bus(BUS_MUSIC, GameSettings.music_volume)
	_set_bus(BUS_SFX, GameSettings.sfx_volume)
	_set_bus(BUS_UI, GameSettings.ui_volume)


static func _set_bus(bus_name: String, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, GameSettings.muted or volume <= 0.001)
	AudioServer.set_bus_volume_db(index,
		linear_to_db(maxf(volume, 0.001)))


## Primeira interação do usuário: libera o áudio (Web) e começa a música.
static func unlock() -> void:
	if current == null or current._unlocked:
		return
	current._unlocked = true
	current._refresh_music()


static func _is_server() -> bool:
	return NetSession.current != null \
		and NetSession.current.mode == NetSession.Mode.SERVER


func _refresh_music() -> void:
	if _music_player == null:
		return
	if _unlocked and _music_wanted and not _is_server():
		if not _music_player.playing:
			_music_player.play()
	elif _music_player.playing:
		_music_player.stop()


static func play_sfx(sound_name: String, volume_scale: float = 1.0) -> void:
	if current == null or _is_server():
		return
	var stream: AudioStream = current._streams.get(sound_name)
	if stream == null:
		return
	for player: AudioStreamPlayer in current._sfx_players:
		if not player.playing:
			player.stream = stream
			player.volume_db = linear_to_db(clampf(volume_scale, 0.05, 1.0))
			player.play()
			return


static func play_ui_click() -> void:
	unlock()
	if current == null or current._ui_player == null:
		return
	current._ui_player.stream = current._streams.get("ui_click")
	current._ui_player.play()


## Para testes/diagnóstico: canais existem e sons carregaram.
static func debug_state() -> Dictionary:
	if current == null:
		return {}
	return {
		"buses": [AudioServer.get_bus_index(BUS_MUSIC),
			AudioServer.get_bus_index(BUS_SFX),
			AudioServer.get_bus_index(BUS_UI)],
		"sounds_loaded": current._streams.size(),
		"unlocked": current._unlocked,
		"music_playing": current._music_player != null
			and current._music_player.playing,
	}
