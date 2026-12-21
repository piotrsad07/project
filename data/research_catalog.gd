class_name ResearchCatalog
extends Resource
## Every research, in the order the Research scroll lists them.
## To add one: create a ResearchDef file in data/research/, then add it to this list.

@export var researches: Array[ResearchDef] = []


## Finds a research by its id, or null if there is none.
func find(research_id: StringName) -> ResearchDef:
	for research in researches:
		if research.id == research_id:
			return research
	return null
