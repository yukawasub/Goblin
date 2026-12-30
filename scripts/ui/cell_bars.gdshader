shader_type canvas_item;
// Prison-cell bars overlay. The bars texture (vertical bars only, alpha
// from luminance) is drawn at full strength everywhere except inside
// fade_rect (the character's rect, in 0..1 UV of the cell), where the
// alpha drops to fade_alpha so the captive stays readable through the
// grille -- exactly the treatment approved in the nest mock (nest_v7.py).
uniform vec4 fade_rect = vec4(0.3, 0.0, 0.7, 1.0);
uniform float fade_alpha : hint_range(0.0, 1.0) = 0.38;
uniform float feather : hint_range(0.0, 0.3) = 0.08;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float fx = smoothstep(fade_rect.x - feather, fade_rect.x + feather, UV.x)
		* (1.0 - smoothstep(fade_rect.z - feather, fade_rect.z + feather, UV.x));
	float fy = smoothstep(fade_rect.y - feather, fade_rect.y + feather, UV.y)
		* (1.0 - smoothstep(fade_rect.w - feather, fade_rect.w + feather, UV.y));
	float f = fx * fy;
	COLOR = vec4(tex.rgb, tex.a * mix(1.0, fade_alpha, f));
}
