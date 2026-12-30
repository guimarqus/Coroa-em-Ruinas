extends Control
## Menu principal: loop completo do MVP solo (Etapa B) — jogar/continuar,
## mapa da floresta com progressão, seleção funcional dos 4 magos,
## configurações (qualidade/FPS/efeitos/áudio), créditos — e o
## multiplayer cooperativo até 4 (Etapa C, GDD §15): nome/mago/fase,
## entrada rápida e lobby da sala. Mesma linguagem v4 do HUD.
## Com `-- --server --port=8910` este menu vira o servidor headless.

const GAME_VERSION: String = "0.6.0-puzzles-expansao"
const TARGET_GODOT_VERSION: String = "4.7.2-stable"
const ARENA_SCENE: String = "res://stages/forest_arena/forest_arena.tscn"

var _screens: Dictionary = {}
var _backdrop_mage: MageActor
var _continue_label: Label
var _server_field: LineEdit
var _code_field: LineEdit
var _name_field: LineEdit
var _net_status_label: Label
var _create_button: Button
var _join_button: Button
var _quick_button: Button
var _net_mage_id: String = "gelo"
var _net_stage_index: int = 0
var _net_mage_buttons: Dictionary = {}
var _net_stage_buttons: Array[Button] = []
var _lobby_title: Label
var _lobby_players_label: Label
var _lobby_hint_label: Label
var _lobby_mage_buttons: Dictionary = {}
var _lobby_stage_buttons: Array[Button] = []
var _lobby_start_button: Button
var _going_to_arena: bool = false
var _lobby_refresh_key: String = ""
var _quality_button: Button
var _fps_button: Button
var _effects_button: Button
var _mute_button: Button
var _volume_labels: Dictionary = {}
var _mage_cards: Dictionary = {}
var _map_cards: Dictionary = {}
var _fps_counter: FpsCounter


func _ready() -> void:
	if NetSession.current.server_requested:
		# Servidor headless: as salas criam suas arenas isoladas no
		# NetSession; o menu não é exibido nem simulado.
		if not NetSession.current.start_server(NetSession.current.server_port):
			get_tree().quit(1)
		return
	# A cena .tscn antiga só traz o esqueleto; o menu monta as telas aqui.
	$CenterContainer.visible = false
	_build_backdrop()
	_build_screens()
	_build_version_label()
	_fps_counter = FpsCounter.new()
	add_child(_fps_counter)
	_net_mage_id = SaveGame.selected_mage()
	NetSession.current.status_changed.connect(_on_net_status_changed)
	NetSession.current.room_ready.connect(_on_room_ready)
	NetSession.current.connection_failed.connect(_on_connection_failed)
	NetSession.current.snapshot_received.connect(_on_net_snapshot)
	NetSession.current.intent_rejected.connect(_on_net_rejected)
	var requested: String = GameSession.requested_menu_screen
	GameSession.requested_menu_screen = ""
	match requested:
		"map":
			show_map()
		"mages":
			show_mage_selection()
		"settings":
			show_settings()
		"lobby":
			if NetSession.current.my_slot >= 0:
				show_lobby()
			else:
				show_multiplayer()
		_:
			if NetSession.current.my_slot >= 0 \
					and NetSession.current.room_state == "lobby":
				show_lobby()
			else:
				show_main()
	print("[Coroa em Ruínas] Menu carregado. Versão ", GAME_VERSION)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		AudioDirector.unlock()
		if (event as InputEventKey).keycode == KEY_F3:
			GameSettings.set_show_fps(not GameSettings.show_fps)
			_refresh_settings_labels()
			if _fps_counter != null:
				_fps_counter.refresh_visibility()
	elif event is InputEventMouseButton and event.pressed:
		AudioDirector.unlock()
	elif event is InputEventScreenTouch and event.pressed:
		AudioDirector.unlock()


# ------------------------------------------------------------------ telas

func show_main() -> void:
	_refresh_continue_label()
	_show_screen("main")


func show_mage_selection() -> void:
	_refresh_mage_cards()
	_show_screen("mages")


func show_map() -> void:
	_refresh_map_cards()
	_show_screen("map")


func show_settings() -> void:
	_refresh_settings_labels()
	_show_screen("settings")


func show_credits() -> void:
	_show_screen("credits")


func show_multiplayer() -> void:
	_refresh_net_choices()
	_show_screen("multiplayer")


func show_lobby() -> void:
	_refresh_lobby()
	_show_screen("lobby")


func _show_screen(screen_name: String) -> void:
	for key: String in _screens.keys():
		(_screens[key] as Control).visible = key == screen_name


func _build_screens() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", MedievalUI.parchment_panel(0.97))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -512
	panel.offset_right = 512
	panel.offset_top = -334
	panel.offset_bottom = 334
	add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	panel.add_child(stack)
	_screens["main"] = _build_main_screen()
	_screens["mages"] = _build_mages_screen()
	_screens["map"] = _build_map_screen()
	_screens["settings"] = _build_settings_screen()
	_screens["credits"] = _build_credits_screen()
	_screens["multiplayer"] = _build_multiplayer_screen()
	_screens["lobby"] = _build_lobby_screen()
	for key: String in _screens.keys():
		stack.add_child(_screens[key])


func _screen_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return box


func _build_main_screen() -> VBoxContainer:
	var box := _screen_box()
	box.add_theme_constant_override("separation", 5)
	var crown: Control = load(
		"res://ui/main_menu/crown_icon.gd").new()
	crown.custom_minimum_size = Vector2(220, 50)
	crown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(crown)
	var title := Label.new()
	title.text = "COROA EM RUÍNAS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_title(title, 52)
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Construa com física · Resolva puzzles · Recupere a Coroa Rúnica"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(subtitle, 22, Color(0.36, 0.20, 0.38))
	box.add_child(subtitle)
	_continue_label = Label.new()
	_continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(_continue_label, 20, MedievalUI.INK)
	box.add_child(_continue_label)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	var play := _make_button("▶ Jogar", MedievalUI.NATURE, 30)
	play.pressed.connect(_on_play_pressed)
	grid.add_child(play)
	var map_button := _make_button("Mapa da floresta", MedievalUI.WOOD, 26)
	map_button.pressed.connect(show_map)
	grid.add_child(map_button)
	var mages := _make_button("✦ Escolher mago", MedievalUI.WOOD, 26)
	mages.pressed.connect(show_mage_selection)
	grid.add_child(mages)
	var multiplayer := _make_button("Multiplayer (até 4)", MedievalUI.ICE, 26)
	multiplayer.pressed.connect(show_multiplayer)
	grid.add_child(multiplayer)
	var settings := _make_button("⚙ Configurações", MedievalUI.WOOD, 26)
	settings.pressed.connect(show_settings)
	grid.add_child(settings)
	var credits := _make_button("Créditos", MedievalUI.WOOD, 26)
	credits.pressed.connect(show_credits)
	grid.add_child(credits)
	var help := Label.new()
	help.text = "Arraste para mover · SOLTAR posiciona · GIRAR ou Q/E roda · HABILIDADE ou F · RUNAS ou P"
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(help, 16, MedievalUI.INK.lightened(0.15))
	box.add_child(help)
	return box


func _continue_stage_index() -> int:
	for i: int in StageCatalog.count():
		if SaveGame.is_unlocked(i) and not SafeConvert.as_bool(
				SaveGame.stage_record(str(StageCatalog.get_stage(i).id))
				.get("completed", false), false):
			return i
	return SaveGame.unlocked_stage()


func _refresh_continue_label() -> void:
	if _continue_label == null:
		return
	var mage: MageDefinition = MageCatalog.get_mage(SaveGame.selected_mage())
	var stage: StageDefinition = StageCatalog.get_stage(_continue_stage_index())
	_continue_label.text = "%s %s (%s) · próxima: %s" % [
		mage.ability_icon, mage.display_name, mage.ability_name,
		stage.display_name]


func _on_play_pressed() -> void:
	NetSession.current.leave_room()
	NetSession.current.mode = NetSession.Mode.SOLO
	GameSession.request_stage(_continue_stage_index(), SaveGame.selected_mage())
	get_tree().change_scene_to_file(ARENA_SCENE)


func _play_stage(stage_index: int) -> void:
	NetSession.current.leave_room()
	NetSession.current.mode = NetSession.Mode.SOLO
	GameSession.request_stage(stage_index, SaveGame.selected_mage())
	get_tree().change_scene_to_file(ARENA_SCENE)


func _build_mages_screen() -> VBoxContainer:
	var box := _screen_box()
	box.add_child(_screen_title("Escolha seu mago"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for mage: MageDefinition in MageCatalog.all():
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(232, 0)
		row.add_child(card)
		var card_box := VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 4)
		card.add_child(card_box)
		var portrait := TextureRect.new()
		portrait.texture = load(mage.texture_path)
		portrait.custom_minimum_size = Vector2(200, 206)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_box.add_child(portrait)
		var name_label := Label.new()
		name_label.text = mage.display_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MedievalUI.style_label(name_label, 23, MedievalUI.INK)
		card_box.add_child(name_label)
		var ability := Label.new()
		ability.text = "%s %s" % [mage.ability_icon, mage.ability_name]
		ability.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MedievalUI.style_label(ability, 19, mage.color.darkened(0.15))
		card_box.add_child(ability)
		var desc := Label.new()
		desc.text = mage.ability_description + "\n⚠ " + mage.drawback
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(208, 84)
		MedievalUI.style_label(desc, 16, MedievalUI.INK.lightened(0.12))
		card_box.add_child(desc)
		var select := Button.new()
		select.custom_minimum_size = Vector2(200, 52)
		select.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var mage_id: String = str(mage.id)
		select.pressed.connect(func() -> void: _select_mage(mage_id))
		card_box.add_child(select)
		_mage_cards[mage_id] = {"card": card, "button": select,
			"color": mage.color}
	box.add_child(_back_button())
	return box


func _select_mage(mage_id: String) -> void:
	SaveGame.set_selected_mage(mage_id)
	if _backdrop_mage != null:
		_backdrop_mage.setup(MageCatalog.get_mage(mage_id))
	_refresh_mage_cards()
	_refresh_continue_label()


func _refresh_mage_cards() -> void:
	var selected: String = SaveGame.selected_mage()
	for mage_id: String in _mage_cards.keys():
		var entry: Dictionary = _mage_cards[mage_id]
		var card: PanelContainer = entry["card"]
		var button: Button = entry["button"]
		var is_selected: bool = mage_id == selected
		if is_selected:
			var highlight := StyleBoxFlat.new()
			highlight.bg_color = Color(0.99, 0.92, 0.72, 0.95)
			highlight.border_color = MedievalUI.GOLD
			highlight.set_border_width_all(5)
			highlight.set_corner_radius_all(16)
			highlight.content_margin_left = 10.0
			highlight.content_margin_right = 10.0
			highlight.content_margin_top = 8.0
			highlight.content_margin_bottom = 8.0
			card.add_theme_stylebox_override("panel", highlight)
		else:
			card.add_theme_stylebox_override(
				"panel", MedievalUI.parchment_panel(0.55))
		button.text = "★ Selecionado" if is_selected else "Selecionar"
		button.disabled = is_selected
		MedievalUI.style_button(button,
			MedievalUI.NATURE if is_selected else entry["color"], 22)


func _build_map_screen() -> VBoxContainer:
	var box := _screen_box()
	box.add_child(_screen_title("Floresta dos Cogumelos Rebeldes"))
	var subtitle := Label.new()
	subtitle.text = "Vença uma fase para desbloquear a próxima. O puzzle entre fases dá +500 pts de bônus."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(subtitle, 19, Color(0.36, 0.20, 0.38))
	box.add_child(subtitle)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	for i: int in StageCatalog.count():
		var stage: StageDefinition = StageCatalog.get_stage(i)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(300, 0)
		card.add_theme_stylebox_override(
			"panel", MedievalUI.parchment_panel(0.55))
		row.add_child(card)
		var card_box := VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 6)
		card.add_child(card_box)
		var mushroom := Label.new()
		mushroom.text = "✦"
		mushroom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MedievalUI.style_label(mushroom, 54, MedievalUI.GOLD)
		card_box.add_child(mushroom)
		var name_label := Label.new()
		name_label.text = stage.display_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MedievalUI.style_label(name_label, 24, MedievalUI.INK)
		card_box.add_child(name_label)
		var desc := Label.new()
		desc.text = stage.description
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(268, 118)
		MedievalUI.style_label(desc, 17, MedievalUI.INK.lightened(0.12))
		card_box.add_child(desc)
		var record := Label.new()
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MedievalUI.style_label(record, 19, Color(0.55, 0.38, 0.08))
		card_box.add_child(record)
		var play := Button.new()
		play.custom_minimum_size = Vector2(240, 56)
		play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var stage_index: int = i
		play.pressed.connect(func() -> void: _play_stage(stage_index))
		card_box.add_child(play)
		_map_cards[i] = {"record": record, "button": play}
	box.add_child(_back_button())
	return box


func _refresh_map_cards() -> void:
	for i: int in StageCatalog.count():
		var stage: StageDefinition = StageCatalog.get_stage(i)
		var entry: Dictionary = _map_cards[i]
		var record_label: Label = entry["record"]
		var button: Button = entry["button"]
		var unlocked: bool = SaveGame.is_unlocked(i)
		var record: Dictionary = SaveGame.stage_record(str(stage.id))
		var stars: int = clampi(
			SafeConvert.as_int(record.get("stars", 0), 0), 0, 3)
		if unlocked:
			record_label.text = "%s · recorde: %d pts" % [
				"★".repeat(stars) + "☆".repeat(3 - stars),
				SafeConvert.as_int(record.get("best_score", 0), 0)]
			button.text = "▶ Jogar"
			button.disabled = false
			MedievalUI.style_button(button, MedievalUI.NATURE, 24)
		else:
			record_label.text = "Vença a fase anterior"
			button.text = "Bloqueada"
			button.disabled = true
			MedievalUI.style_button(button, MedievalUI.WOOD, 24)


func _build_settings_screen() -> VBoxContainer:
	var box := _screen_box()
	box.add_child(_screen_title("Configurações"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(grid)
	_quality_button = _make_button("", MedievalUI.ICE, 24)
	_quality_button.pressed.connect(func() -> void:
		GameSettings.set_quality(GameSettings.Quality.LOW
			if GameSettings.is_high() else GameSettings.Quality.HIGH)
		_refresh_settings_labels())
	grid.add_child(_quality_button)
	_fps_button = _make_button("", MedievalUI.WOOD, 24)
	_fps_button.pressed.connect(func() -> void:
		GameSettings.set_show_fps(not GameSettings.show_fps)
		_refresh_settings_labels()
		if _fps_counter != null:
			_fps_counter.refresh_visibility())
	grid.add_child(_fps_button)
	_effects_button = _make_button("", MedievalUI.WOOD, 24)
	_effects_button.pressed.connect(func() -> void:
		GameSettings.set_reduce_effects(not GameSettings.reduce_effects)
		_refresh_settings_labels())
	grid.add_child(_effects_button)
	_mute_button = _make_button("", MedievalUI.WOOD, 24)
	_mute_button.pressed.connect(func() -> void:
		GameSettings.set_muted(not GameSettings.muted)
		_refresh_settings_labels())
	grid.add_child(_mute_button)
	for entry: Array in [["musica", "Música"], ["efeitos", "Efeitos"],
			["ui", "Interface"]]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 12)
		box.add_child(row)
		var label := Label.new()
		label.custom_minimum_size = Vector2(240, 44)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		MedievalUI.style_label(label, 22, MedievalUI.INK)
		row.add_child(label)
		_volume_labels[entry[0]] = {"label": label, "title": entry[1]}
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.custom_minimum_size = Vector2(420, 44)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var key: String = entry[0]
		slider.value_changed.connect(
			func(value: float) -> void: _on_volume_changed(key, value))
		row.add_child(slider)
		_volume_labels[key]["slider"] = slider
	var note := Label.new()
	note.text = "Qualidade Baixa é o padrão pensado para o iPhone XR/Safari. Ligue o FPS para relatar o desempenho."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MedievalUI.style_label(note, 18, MedievalUI.INK.lightened(0.15))
	box.add_child(note)
	box.add_child(_back_button())
	return box


func _on_volume_changed(key: String, value: float) -> void:
	var music: float = GameSettings.music_volume
	var sfx: float = GameSettings.sfx_volume
	var ui: float = GameSettings.ui_volume
	match key:
		"musica":
			music = value
		"efeitos":
			sfx = value
		"ui":
			ui = value
	GameSettings.set_volumes(music, sfx, ui)
	_refresh_volume_labels()


func _refresh_volume_labels() -> void:
	var values: Dictionary = {
		"musica": GameSettings.music_volume,
		"efeitos": GameSettings.sfx_volume,
		"ui": GameSettings.ui_volume,
	}
	for key: String in values.keys():
		var entry: Dictionary = _volume_labels.get(key, {})
		if entry.is_empty():
			continue
		(entry["label"] as Label).text = "%s: %d%%" % [
			entry["title"], int(round(float(values[key]) * 100.0))]
		var slider: HSlider = entry["slider"]
		if not is_equal_approx(slider.value, float(values[key])):
			slider.set_value_no_signal(float(values[key]))


func _refresh_settings_labels() -> void:
	if _quality_button == null:
		return
	_quality_button.text = "Qualidade: %s" % GameSettings.quality_label()
	_fps_button.text = "FPS: %s (F3)" % (
		"ligado" if GameSettings.show_fps else "desligado")
	_effects_button.text = "Reduzir efeitos: %s" % (
		"sim" if GameSettings.reduce_effects else "não")
	_mute_button.text = "Som: %s" % (
		"mudo" if GameSettings.muted else "ligado")
	_refresh_volume_labels()


func _build_credits_screen() -> VBoxContainer:
	var box := _screen_box()
	box.add_child(_screen_title("Créditos"))
	var text := Label.new()
	text.text = "COROA EM RUÍNAS — puzzle de construção com física e magia.\n\n" \
		+ "Arte v4 original gerada por IA (Muse) a partir do conceito do projeto: floresta, 4 magos, peças e interface.\n\n" \
		+ "Fontes Noto Sans e Noto Symbols (The Noto Project Authors), SIL Open Font License 1.1.\n\n" \
		+ "Áudio original sintetizado por script. Feito com Godot 4.7.2 (MIT).\n\n" \
		+ "Origem e licenças: docs/ASSET_LICENSES.md no repositório."
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(920, 0)
	MedievalUI.style_label(text, 18, MedievalUI.INK)
	box.add_child(text)
	box.add_child(_back_button())
	return box


func _build_multiplayer_screen() -> VBoxContainer:
	var box := _screen_box()
	box.add_child(_screen_title("Multiplayer cooperativo — até 4"))
	var subtitle := Label.new()
	subtitle.text = "Mesma estrutura, turnos em rotação por peça; fora da vez, use a habilidade do seu mago.\nServidor local/LAN (WebSocket). Repetir mago é permitido; o anfitrião escolhe a fase."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(subtitle, 19, Color(0.36, 0.20, 0.38))
	box.add_child(subtitle)
	var fields := HBoxContainer.new()
	fields.alignment = BoxContainer.ALIGNMENT_CENTER
	fields.add_theme_constant_override("separation", 10)
	box.add_child(fields)
	GameSettings.load_settings()
	_name_field = _make_field(
		GameSettings.player_name if not GameSettings.player_name.is_empty()
		else "Jogador", "Seu nome", 240)
	_name_field.max_length = 16
	fields.add_child(_name_field)
	_server_field = _make_field("ws://127.0.0.1:8910", "Endereço do servidor", 330)
	fields.add_child(_server_field)
	_code_field = _make_field("", "Código da sala", 200)
	_code_field.max_length = 8
	fields.add_child(_code_field)
	box.add_child(_choice_label("Seu mago:"))
	box.add_child(_mage_choice_row(_net_mage_buttons, false))
	box.add_child(_choice_label("Fase da sala (vale ao criar; o anfitrião pode trocar no lobby):"))
	box.add_child(_stage_choice_row(_net_stage_buttons, false))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_create_button = _make_button("✦ Criar sala", MedievalUI.ICE, 24)
	_create_button.custom_minimum_size = Vector2(270, 58)
	_create_button.pressed.connect(_on_create_pressed)
	buttons.add_child(_create_button)
	_join_button = _make_button("➜ Entrar com código", MedievalUI.WOOD, 24)
	_join_button.custom_minimum_size = Vector2(320, 58)
	_join_button.pressed.connect(_on_join_pressed)
	buttons.add_child(_join_button)
	_quick_button = _make_button("⚡ Entrada rápida", MedievalUI.NATURE, 24)
	_quick_button.custom_minimum_size = Vector2(290, 58)
	_quick_button.pressed.connect(_on_quick_pressed)
	buttons.add_child(_quick_button)
	_net_status_label = Label.new()
	_net_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_net_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_net_status_label.custom_minimum_size = Vector2(920, 52)
	MedievalUI.style_label(_net_status_label, 19, MedievalUI.INK.lightened(0.1))
	_net_status_label.text = "Na mesma rede: servidor no PC (ws://IP-do-PC:8910) e página por HTTP local. Caiu? Entre de novo com o mesmo código e o mesmo nome."
	box.add_child(_net_status_label)
	box.add_child(_back_button())
	return box


func _choice_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_label(label, 19, MedievalUI.INK)
	return label


func _mage_choice_row(registry: Dictionary, in_lobby: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for mage: MageDefinition in MageCatalog.all():
		var button := Button.new()
		button.text = "%s %s" % [mage.ability_icon, mage.element_label]
		button.custom_minimum_size = Vector2(196, 54)
		var mage_id: String = str(mage.id)
		button.pressed.connect(func() -> void:
			AudioDirector.play_ui_click()
			_net_mage_id = mage_id
			if in_lobby:
				NetSession.current.send_set_mage(mage_id)
			_refresh_net_choices()
			_refresh_lobby())
		row.add_child(button)
		registry[mage_id] = button
	return row


func _stage_choice_row(registry: Array[Button], in_lobby: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	for i: int in StageCatalog.count():
		var stage: StageDefinition = StageCatalog.get_stage(i)
		var button := Button.new()
		button.text = stage.display_name
		button.custom_minimum_size = Vector2(300, 54)
		var stage_index: int = i
		button.pressed.connect(func() -> void:
			AudioDirector.play_ui_click()
			_net_stage_index = stage_index
			if in_lobby:
				NetSession.current.send_intent(
					ForestArena.Intent.SET_STAGE, float(stage_index))
			_refresh_net_choices()
			_refresh_lobby())
		row.add_child(button)
		registry.append(button)
	return row


func _refresh_choice_buttons(mage_buttons: Dictionary,
		stage_buttons: Array[Button], stage_enabled: bool) -> void:
	for mage_id: String in mage_buttons.keys():
		var button: Button = mage_buttons[mage_id]
		var def: MageDefinition = MageCatalog.get_mage(mage_id)
		var selected: bool = mage_id == _net_mage_id
		button.text = "%s %s %s" % ["★" if selected else "·",
			def.ability_icon, def.element_label]
		MedievalUI.style_button(button,
			def.color if selected else MedievalUI.WOOD, 21)
	for i: int in stage_buttons.size():
		var button: Button = stage_buttons[i]
		var selected: bool = i == _net_stage_index
		button.disabled = not stage_enabled
		MedievalUI.style_button(button,
			MedievalUI.NATURE if selected else MedievalUI.WOOD, 19)


func _refresh_net_choices() -> void:
	_refresh_choice_buttons(_net_mage_buttons, _net_stage_buttons, true)


func _build_lobby_screen() -> VBoxContainer:
	var box := _screen_box()
	_lobby_title = _screen_title("Sala")
	box.add_child(_lobby_title)
	_lobby_players_label = Label.new()
	_lobby_players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lobby_players_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_players_label.custom_minimum_size = Vector2(920, 132)
	MedievalUI.style_label(_lobby_players_label, 23, MedievalUI.INK)
	box.add_child(_lobby_players_label)
	box.add_child(_choice_label("Seu mago (pode repetir; cooldown é individual):"))
	box.add_child(_mage_choice_row(_lobby_mage_buttons, true))
	box.add_child(_choice_label("Fase da sala (só o anfitrião troca):"))
	box.add_child(_stage_choice_row(_lobby_stage_buttons, true))
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	_lobby_start_button = _make_button("▶ Começar partida", MedievalUI.NATURE, 26)
	_lobby_start_button.custom_minimum_size = Vector2(360, 60)
	_lobby_start_button.pressed.connect(func() -> void:
		NetSession.current.send_intent(ForestArena.Intent.START_MATCH, 0.0))
	buttons.add_child(_lobby_start_button)
	var leave := _make_button("Sair da sala", MedievalUI.WOOD, 24)
	leave.custom_minimum_size = Vector2(260, 60)
	leave.pressed.connect(_on_leave_room_pressed)
	buttons.add_child(leave)
	_lobby_hint_label = Label.new()
	_lobby_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lobby_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_hint_label.custom_minimum_size = Vector2(920, 48)
	MedievalUI.style_label(_lobby_hint_label, 19, MedievalUI.INK.lightened(0.1))
	box.add_child(_lobby_hint_label)
	return box


func _refresh_lobby() -> void:
	if _lobby_title == null:
		return
	var snap: Dictionary = NetSession.current.last_snapshot
	# Snapshots chegam a 20 Hz; só redesenha o lobby quando algo muda
	# (reestilizar botões a cada snapshot derruba o FPS no mobile).
	var key: String = JSON.stringify([snap.get("players", []),
		snap.get("stage_index", -1), snap.get("host_slot", -1),
		_net_mage_id, NetSession.current.room_code])
	if key == _lobby_refresh_key:
		return
	_lobby_refresh_key = key
	var stage_index: int = clampi(SafeConvert.as_int(
		snap.get("stage_index", _net_stage_index), _net_stage_index),
		0, StageCatalog.count() - 1)
	_net_stage_index = stage_index
	var stage: StageDefinition = StageCatalog.get_stage(stage_index)
	_lobby_title.text = "Sala %s — lobby" % NetSession.current.room_code
	var lines: Array[String] = []
	var connected: int = 0
	for player: Dictionary in SafeConvert.as_dict_array(snap.get("players", [])):
		if not SafeConvert.as_bool(player.get("occupied", false), false):
			lines.append("J%d · — vaga aberta —" % (
				SafeConvert.as_int(player.get("slot", 0), 0) + 1))
			continue
		var def: MageDefinition = MageCatalog.get_mage(
			SafeConvert.as_string(player.get("mage_id", "gelo"), "gelo"))
		var is_connected: bool = SafeConvert.as_bool(
			player.get("connected", false), false)
		if is_connected:
			connected += 1
		lines.append("J%d · %s %s (%s)%s%s%s" % [
			SafeConvert.as_int(player.get("slot", 0), 0) + 1, def.ability_icon,
			SafeConvert.as_string(player.get("name", ""), ""), def.display_name,
			" · anfitrião" if SafeConvert.as_bool(player.get("host", false), false) else "",
			" · você" if SafeConvert.as_int(player.get("slot", -1), -1) == NetSession.current.my_slot else "",
			"" if is_connected else " · ● desconectado (slot reservado)"])
	_lobby_players_label.text = "\n".join(lines)
	var am_host: bool = NetSession.current.is_host()
	_lobby_start_button.disabled = not am_host
	_lobby_start_button.text = "▶ Começar partida (%d/4)" % connected \
		if am_host else "Aguardando o anfitrião começar…"
	_lobby_hint_label.text = "Fase: %s. Passe o código %s para até 3 amigos entrarem (mesmo servidor). %s" % [
		stage.display_name, NetSession.current.room_code,
		"Você é o anfitrião: escolha a fase e comece quando quiser." \
			if am_host else "O anfitrião escolhe a fase e começa a partida."]
	_refresh_choice_buttons(_lobby_mage_buttons, _lobby_stage_buttons, am_host)


func _on_leave_room_pressed() -> void:
	NetSession.current.leave_room()
	NetSession.current.mode = NetSession.Mode.SOLO
	_set_net_buttons_enabled(true)
	show_multiplayer()


func _make_field(text: String, placeholder: String, width: float) -> LineEdit:
	var field := LineEdit.new()
	field.text = text
	field.placeholder_text = placeholder
	field.custom_minimum_size = Vector2(width, 54)
	field.add_theme_font_size_override("font_size", 21)
	field.add_theme_color_override("font_color", MedievalUI.INK)
	field.add_theme_color_override("font_placeholder_color", Color(0.45, 0.35, 0.25))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.97, 0.88)
	style.border_color = MedievalUI.WOOD
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	field.add_theme_stylebox_override("normal", style)
	var focus: StyleBoxFlat = style.duplicate() as StyleBoxFlat
	focus.border_color = MedievalUI.GOLD
	focus.set_border_width_all(4)
	field.add_theme_stylebox_override("focus", focus)
	return field


func _set_net_buttons_enabled(enabled: bool) -> void:
	_create_button.disabled = not enabled
	_join_button.disabled = not enabled
	_quick_button.disabled = not enabled


func _net_player_name() -> String:
	var player_name: String = _name_field.text.strip_edges()
	GameSettings.set_player_name(player_name)
	return player_name


func _on_create_pressed() -> void:
	_set_net_buttons_enabled(false)
	NetSession.current.connect_client(_server_field.text, "create", "",
		_net_player_name(), _net_mage_id, _net_stage_index)


func _on_join_pressed() -> void:
	var code: String = _code_field.text.strip_edges().to_upper()
	if code.is_empty():
		_net_status_label.text = "Digite o código da sala que o anfitrião criou."
		return
	_set_net_buttons_enabled(false)
	NetSession.current.connect_client(_server_field.text, "join", code,
		_net_player_name(), _net_mage_id, _net_stage_index)


func _on_quick_pressed() -> void:
	_set_net_buttons_enabled(false)
	NetSession.current.connect_client(_server_field.text, "quick", "",
		_net_player_name(), _net_mage_id, _net_stage_index)


func _on_net_status_changed(text: String) -> void:
	if is_instance_valid(_net_status_label):
		_net_status_label.text = text


func _on_room_ready() -> void:
	_net_mage_id = NetSession.current.my_mage_id
	if NetSession.current.room_state == "playing":
		_go_to_arena()
	else:
		show_lobby()


func _on_net_snapshot(snapshot: Dictionary) -> void:
	if SafeConvert.as_string(snapshot.get("room_state", ""), "") == "playing" \
			and NetSession.current.my_slot >= 0:
		_go_to_arena()
	elif _screens.has("lobby") and (_screens["lobby"] as Control).visible:
		_refresh_lobby()


func _go_to_arena() -> void:
	if _going_to_arena:
		return
	_going_to_arena = true
	get_tree().change_scene_to_file(ARENA_SCENE)


func _on_net_rejected(intent_name: String, reason: String) -> void:
	if _screens.has("lobby") and (_screens["lobby"] as Control).visible:
		_lobby_hint_label.text = "⚠ " + reason
	elif is_instance_valid(_net_status_label):
		_net_status_label.text = "⚠ " + reason


func _on_connection_failed(message: String) -> void:
	_net_status_label.text = "⚠ " + message
	_set_net_buttons_enabled(true)
	if _screens.has("lobby") and (_screens["lobby"] as Control).visible:
		show_multiplayer()


# -------------------------------------------------------------- utilidades

func _screen_title(text: String) -> Label:
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalUI.style_title(title, 38)
	return title


func _make_button(text: String, base: Color, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(420, 58)
	MedievalUI.style_button(button, base, font_size)
	button.pressed.connect(func() -> void: AudioDirector.play_ui_click())
	return button


func _back_button() -> Button:
	var button := _make_button("← Voltar", MedievalUI.WOOD, 24)
	button.custom_minimum_size = Vector2(280, 54)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(show_main)
	return button


func _build_backdrop() -> void:
	var view: Vector2 = get_viewport_rect().size
	var background := ForestBackground.new()
	background.view_size = view
	add_child(background)
	move_child(background, 0)
	# Mago selecionado guardando o menu, à esquerda do painel.
	_backdrop_mage = MageActor.new()
	_backdrop_mage.setup(MageCatalog.get_mage(SaveGame.selected_mage()))
	_backdrop_mage.position = Vector2(view.x * 0.085, view.y - 36.0)
	_backdrop_mage.scale = Vector2.ONE * 1.18
	add_child(_backdrop_mage)
	move_child(_backdrop_mage, 1)


func _build_version_label() -> void:
	var label := Label.new()
	var engine_version: String = str(
		Engine.get_version_info().get("string", "desconhecida"))
	label.text = "Versão %s · Godot %s (alvo %s) · arte v4 original gerada por IA" % [
		GAME_VERSION, engine_version, TARGET_GODOT_VERSION]
	label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	label.position = Vector2(16, -34)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86, 0.85))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(label)
