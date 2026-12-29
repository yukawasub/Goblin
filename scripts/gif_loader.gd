class_name GifLoader
extends RefCounted


static func load_first_frame(data: PackedByteArray) -> Image:
	if data.size() < 13:
		return null
	var signature := data.slice(0, 6).get_string_from_ascii()
	if signature != "GIF87a" and signature != "GIF89a":
		return null
	var canvas_width := _u16(data, 6)
	var canvas_height := _u16(data, 8)
	var packed := int(data[10])
	var position := 13
	var global_palette: Array[Color] = []
	if packed & 0x80:
		var color_count := 1 << ((packed & 0x07) + 1)
		global_palette = _read_palette(data, position, color_count)
		position += color_count * 3
	var transparent_index := -1
	while position < data.size():
		var marker := int(data[position])
		position += 1
		if marker == 0x3b:
			break
		if marker == 0x21:
			if position >= data.size():
				break
			var extension_label := int(data[position])
			position += 1
			if extension_label == 0xf9 and position + 5 < data.size():
				var block_size := int(data[position])
				position += 1
				if block_size >= 4 and position + block_size <= data.size():
					var control_packed := int(data[position])
					if control_packed & 0x01:
						transparent_index = int(data[position + 3])
				position += block_size
				if position < data.size() and data[position] == 0:
					position += 1
			else:
				position = _skip_sub_blocks(data, position)
			continue
		if marker != 0x2c or position + 9 > data.size():
			return null
		var left := _u16(data, position)
		var top := _u16(data, position + 2)
		var frame_width := _u16(data, position + 4)
		var frame_height := _u16(data, position + 6)
		var image_packed := int(data[position + 8])
		position += 9
		var palette := global_palette
		if image_packed & 0x80:
			var local_count := 1 << ((image_packed & 0x07) + 1)
			palette = _read_palette(data, position, local_count)
			position += local_count * 3
		if position >= data.size() or palette.is_empty():
			return null
		var minimum_code_size := int(data[position])
		position += 1
		var compressed := PackedByteArray()
		while position < data.size():
			var block_length := int(data[position])
			position += 1
			if block_length == 0:
				break
			if position + block_length > data.size():
				return null
			compressed.append_array(data.slice(position, position + block_length))
			position += block_length
		var indices := _decode_lzw(compressed, minimum_code_size, frame_width * frame_height)
		if indices.size() < frame_width * frame_height:
			return null
		if image_packed & 0x40:
			indices = _deinterlace(indices, frame_width, frame_height)
		var image := Image.create(canvas_width, canvas_height, false, Image.FORMAT_RGBA8)
		image.fill(Color(0, 0, 0, 0))
		for y in frame_height:
			for x in frame_width:
				var palette_index := int(indices[y * frame_width + x])
				if palette_index == transparent_index:
					continue
				if palette_index >= 0 and palette_index < palette.size() and left + x < canvas_width and top + y < canvas_height:
					image.set_pixel(left + x, top + y, palette[palette_index])
		return image
	return null


static func _u16(data: PackedByteArray, offset: int) -> int:
	return int(data[offset]) | (int(data[offset + 1]) << 8)


static func _read_palette(data: PackedByteArray, offset: int, count: int) -> Array[Color]:
	var palette: Array[Color] = []
	for index in count:
		var base := offset + index * 3
		if base + 2 >= data.size():
			return []
		palette.append(Color8(data[base], data[base + 1], data[base + 2], 255))
	return palette


static func _skip_sub_blocks(data: PackedByteArray, position: int) -> int:
	while position < data.size():
		var block_length := int(data[position])
		position += 1
		if block_length == 0:
			break
		position += block_length
	return position


static func _decode_lzw(data: PackedByteArray, minimum_code_size: int, expected_size: int) -> PackedByteArray:
	var clear_code := 1 << minimum_code_size
	var end_code := clear_code + 1
	var dictionary := _reset_dictionary(clear_code, end_code)
	var code_size := minimum_code_size + 1
	var bit_position := 0
	var previous := PackedByteArray()
	var output := PackedByteArray()
	while bit_position + code_size <= data.size() * 8 and output.size() < expected_size:
		var code := _read_code(data, bit_position, code_size)
		bit_position += code_size
		if code == clear_code:
			dictionary = _reset_dictionary(clear_code, end_code)
			code_size = minimum_code_size + 1
			previous = PackedByteArray()
			continue
		if code == end_code:
			break
		var entry := PackedByteArray()
		if code >= 0 and code < dictionary.size() and not dictionary[code].is_empty():
			entry = dictionary[code].duplicate()
		elif code == dictionary.size() and not previous.is_empty():
			entry = previous.duplicate()
			entry.append(previous[0])
		else:
			break
		output.append_array(entry)
		if not previous.is_empty() and dictionary.size() < 4096:
			var next_entry := previous.duplicate()
			next_entry.append(entry[0])
			dictionary.append(next_entry)
			if dictionary.size() == (1 << code_size) and code_size < 12:
				code_size += 1
		previous = entry
	if output.size() > expected_size:
		output.resize(expected_size)
	return output


static func _reset_dictionary(clear_code: int, end_code: int) -> Array[PackedByteArray]:
	var dictionary: Array[PackedByteArray] = []
	for index in clear_code:
		dictionary.append(PackedByteArray([index]))
	dictionary.append(PackedByteArray())
	dictionary.append(PackedByteArray())
	assert(dictionary.size() == end_code + 1)
	return dictionary


static func _read_code(data: PackedByteArray, bit_position: int, code_size: int) -> int:
	var value := 0
	for bit_offset in code_size:
		var absolute_bit := bit_position + bit_offset
		var byte_index := absolute_bit >> 3
		if byte_index >= data.size():
			break
		if int(data[byte_index]) & (1 << (absolute_bit & 7)):
			value |= 1 << bit_offset
	return value


static func _deinterlace(indices: PackedByteArray, width: int, height: int) -> PackedByteArray:
	var ordered := PackedByteArray()
	ordered.resize(width * height)
	var source_row := 0
	for pass_info in [[0, 8], [4, 8], [2, 4], [1, 2]]:
		var row := int(pass_info[0])
		while row < height:
			for x in width:
				ordered[row * width + x] = indices[source_row * width + x]
			source_row += 1
			row += int(pass_info[1])
	return ordered
