extends "res://scripts/fighter.gd"
## Turns input into actions. Presses are remembered briefly so the controls feel responsive.

const RoninModel = preload("res://scripts/ronin_model.gd")
const Armory = preload("res://scripts/armory.gd")
const Outfit = preload("res://scripts/ronin_outfit.gd")
const BUFFER := 0.2

var use_input := true   # tests switch this off and drive the fighter directly
var attack_buffer := 0.0
var dodge_buffer := 0.0

func _ready() -> void:
	max_hp = S.PLAYER_HP
	walk_speed = S.WALK_SPEED
	model = RoninModel.new()
	model.setup(self, Color("5f7f96"), Color("c9c2b0"), Color("37536b"), false)
	add_child(model)
	_take_numbers()

## Puts on an armor from armory.gd, with its numbers.
func wear(id: String, style := 0) -> void:
	Armory.worn = id
	Armory.style = style
	Outfit.wear(model, Armory.ALL[id], style)
	_take_numbers()

func _take_numbers() -> void:
	gear = Armory.ALL[Armory.worn]
	pace = Armory.pace_of(gear.weight)
	model.heft = clampf((gear.weight - Armory.NEUTRAL) / 27.0, 0.0, 1.0)

func reset(start: Vector3) -> void:
	potions = S.POTIONS
	attack_buffer = 0.0
	dodge_buffer = 0.0
	super(start)

func think(dt: float) -> void:
	attack_buffer = maxf(attack_buffer - dt, 0.0)
	dodge_buffer = maxf(dodge_buffer - dt, 0.0)
	if use_input:
		_read_input()
	if running_queue:
		return
	if dodge_buffer > 0.0 and (can_defend() or state == State.GUARD):
		dodge_buffer = 0.0
		start_dodge(move_dir)
	elif (guard_held or press_age < 0.05) and can_defend():
		start_guard()
	elif attack_buffer > 0.0:
		if state == State.IDLE or (state == State.GUARD and not guard_held):
			attack_buffer = 0.0
			start_move("light1")
		elif in_recovery() and move.has("next"):
			attack_buffer = 0.0
			start_move(move.next)

func _read_input() -> void:
	move_dir = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_back", "move_forward"))
	if Input.is_action_just_pressed("attack"):
		attack_buffer = BUFFER
	if Input.is_action_just_pressed("dodge"):
		dodge_buffer = BUFFER
	if Input.is_action_just_pressed("guard"):
		press_guard()
	guard_held = Input.is_action_pressed("guard")
