class_name Merchant
extends Interactable
## The travelling merchant, standing on the shore by the dock with the canoe in the water behind.
## Comes on merchant days (Events) and trades through the merchant panel.

func _ready() -> void:
	super()
	reach = 24.0
	id = "merchant"
	var canoe := PixelArt.ground_sprite("canoe.png", 4)
	canoe.position = Vector2(2, -20)
	add_child(canoe)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = PixelArt.strip_frames("merchant.png", 2, 1.3)
	spr.offset = Vector2(0, -11)
	spr.play()
	add_child(spr)


func prompt(_camper: Camper) -> String:
	return "Trade with the traveller"


func interact(camper: Camper) -> void:
	AudioService.play("merchant_bell", -10.0)
	camper.panel_requested.emit("merchant", self)
