class_name GameSettings
extends RefCounted
## Configurações simples e persistidas (user://configuracoes.cfg).
## Qualidade padrão BAIXA, pensada para o iPhone XR/Safari: sem efeitos
## ambientes animados nem pulsos redesenhados por frame. ALTA liga
## vaga-lumes, pulso da runa e partículas de impacto mais ricas.
## O contador de FPS é ligável para o usuário relatar o desempenho no
## aparelho real (tecla F3 ou botão no menu).

enum Quality { LOW, HIGH }

const PATH: String = "user://configuracoes.cfg"

static var _loaded: bool = false
static var quality: int = Quality.LOW
static var show_fps: bool = false


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		quality = clampi(int(cfg.get_value("video", "qualidade", Quality.LOW)),
			Quality.LOW, Quality.HIGH)
		show_fps = bool(cfg.get_value("video", "mostrar_fps", false))


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "qualidade", quality)
	cfg.set_value("video", "mostrar_fps", show_fps)
	cfg.save(PATH)


static func is_high() -> bool:
	load_settings()
	return quality == Quality.HIGH


static func set_quality(value: int) -> void:
	load_settings()
	quality = clampi(value, Quality.LOW, Quality.HIGH)
	save_settings()


static func set_show_fps(value: bool) -> void:
	load_settings()
	show_fps = value
	save_settings()


static func quality_label() -> String:
	load_settings()
	return "Alta" if quality == Quality.HIGH else "Baixa"
