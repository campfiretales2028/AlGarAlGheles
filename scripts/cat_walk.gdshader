shader_type canvas_item;

uniform float start_x;
uniform vec2 body_limits;

void fragment() {
	// Adjacent cats share columns, but the tail is above the whiskers and paws.
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	float x = p.x - start_x;
	if (p.y < 90.0) {
		if (x > 373.0) discard;
	} else {
		if (x < body_limits.x || x > body_limits.y) discard;
	}
	// The old atlas has a white matte in the gaps between the legs.
	if (p.y > 190.0 && min(COLOR.r, min(COLOR.g, COLOR.b)) > 0.94) discard;
}
