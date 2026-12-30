class_name PuzzleDefinition
extends Resource
## Definição de um puzzle (GDD §14.4, especificação §12.2).
## Arquitetura modular: novo tipo = novo Resource + sessão pura +
## vista no painel reutilizável. Definições do catálogo são
## imutáveis: a seleção devolve uma cópia ajustada por dificuldade
## (PuzzleRegistry.tuned_definition), nunca muta o Resource
## compartilhado entre partidas/salas do mesmo processo.

## "memoria" = sequência mostrada e reproduzida (durante a fase);
## "ordem" = ordenar pela pista textual (entre fases).
@export var id: StringName = &"durante_fase1"
@export var kind: String = "memoria"
@export var title: String = "Runas da Clareira"
@export var instruction: String = ""
@export var clue: String = ""
## Ids das runas na ordem certa (ver RuneCatalog).
@export var sequence: Array[String] = []
@export var reward_points: int = 300

## Novos tipos mantêm definições imutáveis e estado separado por partida.
@export var configuration_version: int = 1
## Dificuldade aplicada nesta cópia (1 fácil, 2 média, 3 difícil).
## No Resource do catálogo fica 1; a cópia sorteada carrega a da fase.
@export var difficulty: int = 1
## Parâmetros da dificuldade fácil; as sessões leem daqui.
@export var parameters: Dictionary = {}
@export var reward_kind: String = "recharge"
@export var reward_label: String = "Recarga da habilidade +300 pontos"
@export var expected_seconds: int = 20
@export var network_seconds: int = 60
@export var supports_network: bool = true

## --- Catálogo elegível (especificação §3 e §12.2) ---
## Biomas em que o tipo pode ser sorteado. Os 20 tipos atuais são da
## Floresta; biomas futuros declaram os seus sem tocar na seleção.
@export var eligible_biomes: Array[String] = ["floresta"]
@export var supports_solo: bool = true
@export var min_players: int = 1
@export var max_players: int = 4
## Dificuldades que o tipo sabe gerar (parâmetros testados).
@export var supported_difficulties: Array[int] = [1, 2, 3]
## Teto de dificuldade em rede quando a justiça temporal limita
## (MP06/ADR-0009); 3 = sem restrição além de supported_difficulties.
@export var network_max_difficulty: int = 3
## Tipo temporal (julgado pelo relógio): em rede só entra em
## dificuldade superior após revalidar o critério do ADR-0009.
@export var temporal: bool = false
## Acessibilidade: "reduzir efeitos" adapta o tipo no solo (MP06).
@export var reduce_effects_supported: bool = false
## Presets médio/difícil: {"2": {...}, "3": {...}} mesclados sobre
## `parameters` na cópia sorteada. Fonte única dos parâmetros por
## dificuldade — os testes leem daqui, não de cópias soltas.
@export var difficulty_parameters: Dictionary = {}
## Instrução substituta por dificuldade quando o texto do fácil cita
## quantidades que mudam (ex.: "3 cristais" na Fechadura média).
@export var difficulty_instructions: Dictionary = {}


func difficulty_label() -> String:
	match difficulty:
		2:
			return "Média"
		3:
			return "Difícil"
		_:
			return "Fácil"
