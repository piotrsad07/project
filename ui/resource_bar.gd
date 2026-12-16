class_name ResourceBar
extends PanelContainer
## Bar at the top of the screen showing the amount of every resource in the catalog.
## Updates only when the stock sends its `changed` signal.

var _stock: ResourceStock
var _resources: Array[ResourceDef] = []

@onready var _label: Label = $Margin/Label


## Shows the resources listed in the catalog, in catalog order.
func setup(stock: ResourceStock, catalog: ResourceCatalog) -> void:
	_stock = stock
	_resources = catalog.resources
	_stock.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var parts: PackedStringArray = []
	for resource in _resources:
		parts.append("%s %d" % [resource.display_name, _stock.get_amount(resource)])
	_label.text = "   ·   ".join(parts)
