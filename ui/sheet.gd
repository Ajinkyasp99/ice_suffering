class_name Sheet
extends PanelContainer
## A screen with a title and a way out. It fills a phone and stands beside the rider on a laptop. Scrolls if it has to.

signal closed

var all: VBoxContainer
var top: HBoxContainer

var _style: StyleBoxFlat


func _init(title: String) -> void:
	_style = UiKit.box(UiKit.ICE, 26, 0)
	add_theme_stylebox_override("panel", _style)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	all = UiKit.column(11)
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(all)
	top = UiKit.row(10)
	all.add_child(top)
	top.add_child(UiKit.wide(title, 36, UiKit.INK, 700))
	var close: Button = UiKit.icon_button(&"close", "Close")
	close.pressed.connect(func() -> void: closed.emit())
	top.add_child(close)


## On a phone the colour reaches the edges of the screen, also beside a camera hole.
func fill_screen(whole: bool) -> void:
	_style.set_expand_margin_all(UiKit.px(160) if whole else 0)
	_style.set_content_margin_all(0 if whole else UiKit.px(16))
	_style.set_corner_radius_all(0 if whole else UiKit.px(26))


func heading(text: String) -> void:
	var made: Label = UiKit.label(text, 22, UiKit.INK, 700)
	made.custom_minimum_size.y = UiKit.px(34)
	made.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	all.add_child(made)
