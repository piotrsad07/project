class_name UiPalette
extends RefCounted
## The Thornvale UI colours from docs/ui_spec.md, in one place.
## Theme files use them by value; code that draws its own shapes
## (banner cloth, rope tags, sundial) reads these constants.

const CLOTH := Color("#1f261c")
const CLOTH_BORDER := Color("#3a2a16")
const STITCH := Color(217.0 / 255.0, 180.0 / 255.0, 106.0 / 255.0, 0.6)
const GOLD_TEXT := Color("#f2d68c")
const LIGHT_TEXT := Color("#ebe3d0")
const MUTED_TEXT := Color("#a89f8a")
const GOOD := Color("#8fbf5a")
const BAD := Color("#e8705a")
const PARCHMENT := Color("#f2e2b8")

## Wooden plank of the rope tags (top -> bottom of the gradient).
const PLANK_TOP := Color("#9a6838")
const PLANK_BOTTOM := Color("#6b4320")
const PLANK_EDGE := Color("#2e1c0e")
const PLANK_TEXT := Color("#fff3dc")
const PLANK_CAPTION := Color("#f0d9b0")
const HOMELESS_TEXT := Color("#ffb39a")

## The wooden pole across the top and its gold end knobs.
const POLE_TOP := Color("#8a5a2e")
const POLE_BOTTOM := Color("#4a2c14")
const KNOB_LIGHT := Color("#f6dc8c")
const KNOB_MID := Color("#b8892f")
const KNOB_DARK := Color("#7a5518")

## Banner cloth: the crest, the inner stitch and the text.
const CREST_CLOTH := Color("#2f4a2a")
const BANNER_STITCH := Color(1.0, 236.0 / 255.0, 190.0 / 255.0, 0.55)
const CREST_STITCH := Color(242.0 / 255.0, 214.0 / 255.0, 140.0 / 255.0, 0.75)
const BANNER_TEXT := Color("#fff3dc")
const KEY_BADGE := Color(0.0, 0.0, 0.0, 0.45)

## Sundial and its ribbon.
const SKY_TOP := Color("#7fc0e0")
const SKY_BOTTOM := Color("#f4d08a")
const DIAL_RIM := Color("#c9a24a")
const DIAL_DARK := Color("#4a2c14")
const SUN := Color("#f7d256")
const SUN_EDGE := Color("#fff3c4")
const RIBBON := Color("#2f4a2a")
const RIBBON_PAUSED := Color("#8e2318")

## Small dark buttons (pause, 1x..5x).
const BUTTON_BG := Color("#2a2219")
const BUTTON_BORDER := Color(217.0 / 255.0, 180.0 / 255.0, 106.0 / 255.0, 0.5)

## World dimmer while a parchment scroll is open.
const WORLD_DIM := Color(0.05, 0.04, 0.03, 0.55)

## Parchment scroll: the wooden rods (top -> bottom of the gradient; the caps use KNOB_*),
## the parchment shading, ink, rules and the red wax.
const ROD_TOP := Color("#5a3a1c")
const ROD_MID := Color("#2e1c0e")
const ROD_BOTTOM := Color("#1a0f06")
const ROD_SHADOW := Color(0.0, 0.0, 0.0, 0.35)
const PARCHMENT_LIGHT := Color("#f8ecca")
const PARCHMENT_SHADE := Color("#ecd7a5")
const PARCHMENT_EDGE := Color("#d8b97e")
const PARCHMENT_GRAIN := Color(120.0 / 255.0, 80.0 / 255.0, 30.0 / 255.0, 0.035)
const PARCHMENT_SIDE_SHADOW := Color(120.0 / 255.0, 80.0 / 255.0, 30.0 / 255.0, 0.45)
const INK := Color("#3a2412")
const INK_MUTED := Color("#6b4f30")
const INK_SOFT := Color("#8a6a43")
const PARCHMENT_RULE := Color("#a8833f")
const PARCHMENT_DASH := Color("#c4a46e")
## The lines of the season report's year chart.
const CHART_FOOD := Color("#4f6b1f")
const CHART_WOOD := Color("#8a4b16")
const CHART_PEOPLE := Color("#2f4f7a")
const WAX_LIGHT := Color("#c4472f")
const WAX := Color("#8e2318")
const WAX_DARK := Color("#5e140c")
const WAX_TEXT := Color("#f6e1c0")
## Worker name chips on parchment.
const CHIP := Color("#6b4a24")
const CHIP_TEXT := Color("#f6e8c6")

## Build menu tabs and cards.
const TAB_TEXT := Color("#b8ad95")
const TAB_UNDERLINE := Color("#d9b46a")
const CARD_BG := Color(1.0, 1.0, 1.0, 0.04)
const CARD_BORDER := Color(217.0 / 255.0, 180.0 / 255.0, 106.0 / 255.0, 0.3)
const CARD_SELECTED_BG := Color(217.0 / 255.0, 180.0 / 255.0, 106.0 / 255.0, 0.16)
const CARD_SELECTED_BORDER := Color("#f2d68c")
const CARD_BAD_BG := Color(80.0 / 255.0, 30.0 / 255.0, 20.0 / 255.0, 0.35)
const CARD_BAD_TEXT := Color("#f08a6a")
const CARD_COST := Color("#b8ad95")
const CARD_OK_NOTE := Color("#9fd479")
## Village needs note: diamonds that must read on parchment, the nail and the storage bar.
const NEED_RED := Color("#b8322a")
const NEED_AMBER := Color("#c98a1a")
const NEED_GREEN := Color("#4f8a2e")
const NAIL := Color("#4a4a46")
const NAIL_SHADE := Color("#2a2a26")
const STORAGE_FILL := Color("#b07a42")
## The small house picture on a card (the roof comes from BuildingDef.color).
const HOUSE_WALL := Color("#d8b07a")
const HOUSE_OUTLINE := Color("#4a2c14")
## Settler portrait (oval frame, skin, hair, clothes) and the gender marker.
const PORTRAIT_BACK := Color("#c9a66b")
const PORTRAIT_FRAME := Color("#d9b46a")
const PORTRAIT_SKIN := Color("#f0c9a0")
const PORTRAIT_SKIN_SHADE := Color("#d9a77e")
const PORTRAIT_HAIR_DARK := Color("#5a3a1e")
const PORTRAIT_HAIR_FAIR := Color("#b9803a")
const PORTRAIT_TUNIC := Color("#7a4a26")
const PORTRAIT_DRESS := Color("#4f6b3a")
const PORTRAIT_INK := Color("#2e1c0e")
const PORTRAIT_LIPS := Color("#b5564a")
const GENDER_MALE := Color("#8fb4e0")
const GENDER_FEMALE := Color("#e597b0")
