class_name ResourceBar
extends PanelContainer
## Bar at the top of the screen showing the amount of every resource in the catalog.
## Reads the stockpile (what the warehouses hold) and updates only when it sends `changed`,
## never every frame.

var _stockpile: StockpileService
var _resources: Array[ResourceDef] = []

@onready var _label: Label = $Margin/Label


## Shows the resources listed in the catalog, in catalog order.
func setup(stockpile: StockpileService, catalog: ResourceCatalog) -> void:
	_stockpile = stockpile
	_resources = catalog.resources
	_stockpile.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var parts: PackedStringArray = []
	for resource in _resources:
		parts.append("%s %d" % [resource.display_name, _stockpile.total(resource)])
	_label.text = "   ·   ".join(parts)
