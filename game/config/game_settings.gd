class_name GameSettings
extends RefCounted
## Configurações persistidas (user://configuracoes.cfg).
## Qualidade padrão BAIXA, pensada para o iPhone XR/Safari: sem efeitos
## ambientes animados nem pulsos redesenhados por frame. ALTA liga
## vaga-lumes, pulso da runa e partículas de impacto mais ricas.
## O contador de FPS é ligável para o usuário relatar o desempenho no
## aparelho real (tecla F3 ou botão no menu).
## Etapa B: reduzir efeitos/tremor e volumes (música/efeitos/UI) + mudo.

enum Quality { LOW, HIGH }

const DEFAULT_PATH: String = "user://configuracoes.cfg"

static var path_override: String = ""
static var _loaded: bool = false
static var quality: int = Quality.LOW
static var show_fps: bool = false
static var reduce_effects: bool = false
static var muted: bool = false
static var music_volume: float = 0.8
static var sfx_volume: float = 0.9
static var ui_volume: float = 0.7
static var player_name: String = ""


static func settings_path() -> String:
	return path_override if not path_override.is_empty() else DEFAULT_PATH


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(settings_path()) == OK:
		# Config é dado externo: tipo errado (ex.: array no .cfg editado
		# à mão) cai no padrão via SafeConvert, nunca SCRIPT ERROR (P1-1).
		quality = clampi(SafeConvert.as_int(
			cfg.get_value("video", "qualidade", Quality.LOW), Quality.LOW),
			Quality.LOW, Quality.HIGH)
		show_fps = SafeConvert.as_bool(
			cfg.get_value("video", "mostrar_fps", false), false)
		reduce_effects = SafeConvert.as_bool(cfg.get_value(
			"acessibilidade", "reduzir_efeitos", false), false)
		muted = SafeConvert.as_bool(cfg.get_value("audio", "mudo", false), false)
		music_volume = clampf(SafeConvert.as_float(cfg.get_value(
			"audio", "volume_musica", 0.8), 0.8), 0.0, 1.0)
		sfx_volume = clampf(SafeConvert.as_float(cfg.get_value(
			"audio", "volume_efeitos", 0.9), 0.9), 0.0, 1.0)
		ui_volume = clampf(SafeConvert.as_float(cfg.get_value(
			"audio", "volume_ui", 0.7), 0.7), 0.0, 1.0)
		player_name = SafeConvert.as_string(
			cfg.get_value("jogador", "nome", ""), "").substr(0, 16)


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "qualidade", quality)
	cfg.set_value("video", "mostrar_fps", show_fps)
	cfg.set_value("acessibilidade", "reduzir_efeitos", reduce_effects)
	cfg.set_value("audio", "mudo", muted)
	cfg.set_value("audio", "volume_musica", music_volume)
	cfg.set_value("audio", "volume_efeitos", sfx_volume)
	cfg.set_value("audio", "volume_ui", ui_volume)
	cfg.set_value("jogador", "nome", player_name)
	cfg.save(settings_path())


static func is_high() -> bool:
	load_settings()
	return quality == Quality.HIGH


## Efeitos ricos só na Alta e sem "reduzir efeitos" (acessibilidade).
static func rich_effects() -> bool:
	load_settings()
	return quality == Quality.HIGH and not reduce_effects


static func set_quality(value: int) -> void:
	load_settings()
	quality = clampi(value, Quality.LOW, Quality.HIGH)
	save_settings()


static func set_show_fps(value: bool) -> void:
	load_settings()
	show_fps = value
	save_settings()


static func set_reduce_effects(value: bool) -> void:
	load_settings()
	reduce_effects = value
	save_settings()


static func set_muted(value: bool) -> void:
	load_settings()
	muted = value
	save_settings()
	AudioDirector.apply_settings()


static func set_volumes(music: float, sfx: float, ui: float) -> void:
	load_settings()
	music_volume = clampf(music, 0.0, 1.0)
	sfx_volume = clampf(sfx, 0.0, 1.0)
	ui_volume = clampf(ui, 0.0, 1.0)
	save_settings()
	AudioDirector.apply_settings()


static func set_player_name(value: String) -> void:
	load_settings()
	player_name = value.strip_edges().substr(0, 16)
	save_settings()


static func quality_label() -> String:
	load_settings()
	return "Alta" if quality == Quality.HIGH else "Baixa"


## Só para testes: arquivo isolado + recarrega do disco.
static func use_path_for_test(path: String) -> void:
	path_override = path
	_loaded = false
	quality = Quality.LOW
	show_fps = false
	reduce_effects = false
	muted = false
	music_volume = 0.8
	sfx_volume = 0.9
	ui_volume = 0.7
	player_name = ""
	load_settings()
