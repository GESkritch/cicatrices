// Repinta una pieza del personaje con el color elegido, respetando sus sombras y la piel.
shader_type spatial;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec3 tint;          // tal como se ve (sRGB)
uniform float reference;    // claridad media de la pieza sin teñir
uniform float roughness = 0.85;
uniform float metallic = 0.0;

void fragment() {
	vec3 texel = texture(albedo_tex, UV).rgb;
	vec3 seen = OUTPUT_IS_SRGB ? texel : pow(texel, vec3(1.0 / 2.2));
	bool skin = seen.r > 0.93 && seen.g > 0.6 && seen.g < 0.83 && seen.b > 0.45 && seen.b < 0.7;
	float shade = dot(seen, vec3(0.299, 0.587, 0.114)) / reference;
	vec3 painted = skin ? seen : clamp(tint * clamp(shade, 0.5, 1.35), 0.0, 1.0);
	ALBEDO = OUTPUT_IS_SRGB ? painted : pow(painted, vec3(2.2));
	ROUGHNESS = roughness;
	METALLIC = metallic;
}
