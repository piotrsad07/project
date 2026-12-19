class_name HudBannerCatalog
extends Resource
## The banners of the top-left menu in display order, plus the crest texts.

@export var banners: Array[HudBannerDef] = []
## Settlement name printed under the crest.
@export var crest_title: String = "Thornvale"
## Rank printed under the settlement name.
@export var crest_subtitle: String = "Village"


## The banner with this id, or null.
func find(banner_id: StringName) -> HudBannerDef:
	for banner in banners:
		if banner.id == banner_id:
			return banner
	return null
