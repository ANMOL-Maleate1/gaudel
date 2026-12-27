
extends Node2D 
enum State {WALK, IDLE, SLEEP,CHASE , DRAG, FALL}
const WALK_SPEED := 120.0
const CHASE_SPEED := 260.0
const GRAVITY := 1800.0
const BOUNCE := 0.5

var state: State = State.WALK
var direction := Vector2.RIGHT
var window_position := Vector2.ZERO
var velocity := Vector2.ZERO
var drag_offset := Vector2.ZERO
var state_timer := 3.0
var bubble_timer := 0.00
var hop_time := 0.0 
var energy := 100.0
var hunger := 0.0 
var love := 50.0
var bubble: Label
var sprite_home := Vector2.ZERO
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D 
@onready var area: Area2D = $Area2D


func _ready() -> void:
	randomize()
	var win := get_window()
	win.borderless = true 
	win.always_on_top = true 
	win.transparent = true 
	get_viewport().transparent_bg = true 
	window_position = Vector2(DisplayServer.window_get_position())
	sprite_home = animated_sprite.position
	_make_bubble()
	start_walk()
	say("HIEE!! :D")
	get_window().mouse_entered.connect(_on_mouse_hover)
	
func _physics_process(delta: float) -> void:
		update_needs(delta)
		update_effects(delta)
		match state:
			State.DRAG:
				drag(delta)
			State.FALL:
				fall(delta)
			State.SLEEP:
				energy += 8.0 *  delta
				if energy >= 100.0:
					start_walk()
			State.IDLE:
				state_timer -= delta
				if state_timer <= 0.0: 
					decide()
			State.WALK: 
				state_timer -= delta
				move(direction * WALK_SPEED * delta)
				if state_timer <= 0.0:
					decide()
			State.CHASE: 
				CHASE(delta)
		var view := get_viewport_rect().size
		var pos := animated_sprite.get_global_transform_with_canvas().origin + Vector2(-100, -90)
		bubble.size = Vector2(200, 40)
		bubble.global_position = pos.clamp(Vector2.ZERO, (view - bubble.size).max(Vector2.ZERO))
		
		
				
func  decide() -> void:
		var roll := randf()
		if hunger > 70.0 and roll < 0.4:
			say("feed me... (middle click)")
			start_idle()
		elif roll < 0.25:
			start_idle()
		elif roll < 0.40: 
			say("I am gonna get that cursor!")
			state = State.CHASE 
			state_timer = 5.0
			play("Walk_Right")
		elif roll < 0.50:
			say(["Whatcchu doin?", "Drink some water!", "Strech break?", "boop"].pick_random())
			start_idle()
		else:
			start_walk()
			
func start_walk() -> void:
		state = State.WALK
		state_timer = randf_range(2.0, 6.0)
		direction = Vector2.from_angle(randf_range(0.0, TAU))
		face(direction.x)
		play("Walk_Right")
		
func start_idle() -> void:
		state = State.IDLE
		state_timer = randf_range(1.0, 3.0)
		play("Idle")
func start_sleep() -> void:
		state = State.SLEEP
		play("sleep", "Idle")
		say("Zzzz...", 3.0)
func update_needs(delta: float) -> void:
		hunger = min(hunger + 0.8 * delta, 100.0)
		love = max(love - 0.3 * delta, 0.0)
		if state != State.SLEEP:
			energy -= 1.0 * delta
		if energy <= 0.0 and state != State.DRAG and state != State.FALL:
			start_sleep()
				
func bounds() -> Rect2:
		var screen := DisplayServer.screen_get_usable_rect(get_window().current_screen)
		return Rect2(screen.position, screen.size - get_window().size)
func move(step: Vector2) -> void:
		var b := bounds()
		window_position += step
		if window_position.x <= b.position.x or window_position.x >= b.end.x:
			direction.y = -direction.y
		apply_position()
func apply_position() -> void:
		var b := bounds()
		window_position = window_position.clamp(b.position, b.end)
		DisplayServer.window_set_position(Vector2i(window_position))
func CHASE(delta: float) -> void:
		state_timer -= delta
		var target := Vector2(DisplayServer.mouse_get_position()) - Vector2(get_window().size) / 2.0
		var to_target := target - window_position
		if to_target.length() < 30.0:
			say("GOTCHU!")
			love = min(love + 5.0, 100.0)
			hop()
			start_idle()
			return
		face(to_target.x)
		window_position += to_target.normalized() * CHASE_SPEED * delta
		apply_position()
		if state_timer <= 0.0:
			say("Too fast for meee")
			start_idle()
func drag(delta: float) -> void:
		var new_pos := Vector2(DisplayServer.mouse_get_position()) - drag_offset
		var mouse_velocity := (new_pos - window_position) / delta 
		velocity = velocity.lerp(mouse_velocity, 0.4)
		window_position = new_pos
		DisplayServer.window_set_position(Vector2i(window_position))
		
func fall(delta: float) -> void:
		var b := bounds()
		velocity.y += GRAVITY * delta
		window_position += velocity * delta
		if window_position.x <= b.position.x or window_position.x >= b.end.x:
			velocity.x *= -BOUNCE
		if window_position.y <= b.position.y:
			velocity.y *= -BOUNCE
		if window_position.y >= b.end.y:
			window_position.y = b.end.y 
			if abs(velocity.y) < 200.0:
				say("Again, Againnnnn" if love > 40.0 else "oww..")
				start_idle()
			else:
				velocity.y *= -BOUNCE
				velocity.x *= 0.7 
		apply_position()
		
func _on_area_input(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
		if not (event is InputEventMouseButton and event.pressed):
			return
			
		if state == State.SLEEP:
			energy = max(energy, 40.0)
			say('HUH? i am up')
			start_idle()
			
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				state = State.DRAG
				velocity = Vector2.ZERO 
				window_position = Vector2(DisplayServer.window_get_position())
				drag_offset = Vector2(DisplayServer.mouse_get_position()) - window_position
				say("wheeeee")
				play("Idle")
			MOUSE_BUTTON_RIGHT:
				love = min(love + 15.0, 100.0)
				say('<3 <3 <3 <3' if love > 10.0 else "<3")
				hop()
			MOUSE_BUTTON_MIDDLE:
				if hunger < 15.0:
					say("iam fulll")
				else: 
					hunger = max(hunger - 40.0, 0.0)
					energy = min(energy + 15.0, 100.0)
					say("NOM NOM NOM")
					hop()
func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.pressed:
		_on_area_input(null, event, 0)
	elif event.button_index == MOUSE_BUTTON_LEFT and state == State.DRAG:
		state = State.FALL 
		velocity = velocity.limit_length(2000.0)
func play(anim: String, fallback := "Walk_right") -> void:
		if animated_sprite.sprite_frames.has_animation(anim):
			animated_sprite.play(anim)
		elif animated_sprite.sprite_frames.has_animation(fallback):
			animated_sprite.play(fallback)
			
func face(x: float) -> void:
		animated_sprite.flip_h = x < 0.0 
func hop() -> void:
		hop_time = 0.6
func _make_bubble() -> void:
		bubble = Label.new()
		bubble.position = Vector2(0, 8)
		bubble.size = Vector2(get_window().size.x, 40)
		bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bubble.autowrap_mode = TextServer.AUTOWRAP_WORD
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.add_theme_color_override("font_outline_color", Color.BLACK)
		bubble.add_theme_constant_override("outline_size", 6)
		add_child(bubble)
func say(text: String, seconds := 2.0) -> void:
		bubble.text = text
		bubble_timer = seconds
func update_effects(delta: float) -> void:
		bubble_timer -= delta 
		if bubble_timer <= 0.0: 
			bubble.text = "Zzz.." if state == State.SLEEP else ""
		hop_time = max(hop_time - delta, 0.0)
		var hop_height: float = abs(sin(hop_time * TAU / 0.6)) * 25.0
		animated_sprite.position = sprite_home - Vector2(0, hop_height)
				
func _on_mouse_hover() -> void:
	if state == State.DRAG or state == State.SLEEP:
		return
	say("hieee!!")
	
	

	
	


	
	
