// Pano solto: onda que desce, mais forte na ponta. O contorno usa a mesma conta para não descolar.
vec3 balanca(vec3 v, float solta, vec3 onde, float t) {
	float f = t * 4.2 + onde.x * 3.0 + onde.z * 2.0;
	if (solta < 0.0) {
		// Bandeira presa num mastro: bate de lado, mais na ponta solta
		v.z += -solta * 0.075 * sin(t * 6.5 + solta * 5.0 + onde.x * 2.0);
		return v;
	}
	float baixo = clamp(0.95 - v.y, 0.0, 1.0);
	v.z -= solta * baixo * (0.05 + 0.05 * sin(f + v.y * 5.0 + v.x * 3.0));
	v.x += solta * baixo * 0.025 * sin(f * 0.8 + v.y * 6.0);
	return v;
}
