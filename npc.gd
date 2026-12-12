extends Area3D
class_name NPC

func _ready() -> void:
	area_entered.connect(func (area: Area3D):
		var maybe_player = area.get_parent_node_3d()
		if maybe_player is Player:
			maybe_player.register_nearby_npc(self)
			_on_near_player(maybe_player)
	)
	area_exited.connect(func (area: Area3D):
		var maybe_player = area.get_parent_node_3d()
		if maybe_player is Player:
			maybe_player.deregister_nearby_npc(self)
			_off_near_player(maybe_player)
	)

func interact(_player: Player): # used to provide dialogue, attack this enemy, or whatever
	pass

func _on_near_player(_player: Player):
	pass

func _off_near_player(_player: Player):
	pass
