extends Node2D
## Bat, ball and bricks: left and right move the bat. Nothing here knows about the tape.

const COLORS: Array[Color] = [Color(.85, .2, .2), Color(.9, .55, .15), Color(.9, .85, .2), Color(.2, .7, .3), Color(.25, .45, .9)]
var bat := 480.0
var ball := Vector2(480, 500)
var speed := Vector2(260, -330)
var bricks: Array[Rect2] = []

func _ready() -> void:
	fill()

func fill() -> void:
	for i in 40:
		bricks.append(Rect2(48 + (i % 8) * 110, 90 + floori(i / 8.0) * 42, 94, 30))

func _process(dt: float) -> void:
	dt = minf(dt, .05)
	bat = clampf(bat + Input.get_axis("ui_left", "ui_right") * 620 * dt, 80, 880)
	ball += speed * dt
	if ball.x < 34:
		speed.x = absf(speed.x)
	if ball.x > 926:
		speed.x = -absf(speed.x)
	if ball.y < 34:
		speed.y = absf(speed.y)
	if speed.y > 0 and ball.y > 630 and ball.y < 660 and absf(ball.x - bat) < 80:
		speed = Vector2((ball.x - bat) * 6, -absf(speed.y))
	if ball.y > 740:
		ball = Vector2(bat, 600)
		speed = Vector2(200, -330)
	for b in bricks:
		if b.grow(8).has_point(ball):
			bricks.erase(b)
			speed.y = -speed.y
			break
	if bricks.is_empty():
		fill()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 720), Color(.07, .09, .22))
	for r: Rect2 in [Rect2(0, 0, 960, 24), Rect2(0, 0, 24, 720), Rect2(936, 0, 24, 720)]:
		draw_rect(r, Color(.75, .77, .8))
	for b in bricks:
		draw_rect(b, COLORS[floori((b.position.y - 90) / 42)])
	draw_rect(Rect2(bat - 70, 645, 140, 18), Color(.95, .95, .95))
	draw_rect(Rect2(ball - Vector2(9, 9), Vector2(18, 18)), Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(48, 74), "SCORE %05d" % ((40 - bricks.size()) * 50), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
