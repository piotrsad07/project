class_name GuideScroll
extends ParchmentScroll
## A scroll of headings and lines: What is new and Credits.


func show_sections(scroll_title: String, scroll_subtitle: String, sections: Array[GuideSectionDef]) -> void:
	title = scroll_title
	subtitle = scroll_subtitle
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	for section in sections:
		content().add_child(_label(section.heading, &"ParchmentHeadingLabel"))
		for line in section.lines:
			content().add_child(_label(line, &"ParchmentLabel"))
	open()


func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
