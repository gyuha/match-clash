class_name UiUtil
extends RefCounted
## 코드로 UI를 만드는 헬퍼 (ColorRect·Label·Button, 기본 테마만).


static func rect(parent: Node, pos: Vector2, size: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	parent.add_child(r)
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func label(parent: Node, text: String, pos: Vector2, size: Vector2, font_size := 24,
		color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	parent.add_child(l)
	l.text = text
	l.position = pos
	l.size = size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(parent: Node, text: String, pos: Vector2, size: Vector2, font_size := 26) -> Button:
	var b := Button.new()
	parent.add_child(b)
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", font_size)
	return b


static func hex(h: String) -> Color:
	return Color.html(h)


## 세로 ScrollContainer와 그 안의 VBoxContainer(name=list_name)를 만들고 VBox를 돌려준다.
## 항목은 VBox의 직계 자식으로 넣는다. 자식의 mouse_filter를 PASS로 두면 터치 드래그로 스크롤된다.
static func scroll_list(parent: Node, list_name: String, pos: Vector2, size: Vector2,
		separation := 20) -> VBoxContainer:
	var sc := ScrollContainer.new()
	parent.add_child(sc)
	sc.position = pos
	sc.size = size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var vb := VBoxContainer.new()
	sc.add_child(vb)
	vb.name = list_name
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", separation)
	return vb
