class_name ResourceBar
extends PanelContainer
## Bar at the top of the screen showing wood, stone and food.
## Updates only when the stock sends its `changed` signal.

var _stock: ResourceStock

@onready var _label: Label = $Margin/Label


func setup(stock: ResourceStock) -> void:
	_stock = stock
	_stock.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_label.text = "Wood %d   ·   Stone %d   ·   Food %d" % [
		_stock.get_amount(ResourceStock.Kind.WOOD),
		_stock.get_amount(ResourceStock.Kind.STONE),
		_stock.get_amount(ResourceStock.Kind.FOOD)]
