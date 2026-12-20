shader_type sky;
#include "res://world/lighting/jvari_horizon.gdshaderinc"
uniform bool show_jvari_horizon = false;

uniform sampler2D cloud_panorama : source_color, filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 daylight = textureLod(cloud_panorama, SKY_COORDS, 0.0).rgb;
	if (LIGHT0_ENABLED) {
		float alignment = dot(EYEDIR, LIGHT0_DIRECTION);
		float disc = smoothstep(0.99990, 0.999965, alignment);
		float halo = pow(max(alignment, 0.0), 180.0) * 0.18;
		daylight += LIGHT0_COLOR * (disc * 2.75 + halo);
	}
	COLOR = show_jvari_horizon ? jvari_horizon(daylight, EYEDIR, SKY_COORDS.y) : daylight;
}
