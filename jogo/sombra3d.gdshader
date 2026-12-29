shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Sombra de contato: escurece o chão embaixo dos pés e da base das torres.
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.012, 0.008, 0.02);
	ALPHA = COLOR.a * smoothstep(1.0, 0.25, d);
}
