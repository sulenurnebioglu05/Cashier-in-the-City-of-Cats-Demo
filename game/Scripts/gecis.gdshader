shader_type canvas_item;

// Genel opaklık çarpanı
uniform float overall_opacity : hint_range(0.0, 1.0) = 1.0;

// Her kenardan ne kadar içeri doğru şeffaflaşma olacağı (0.0 = kapalı, 0.5 = ortaya kadar erir, 1.0 = tamamen erir)
uniform float fade_right : hint_range(0.0, 1.0) = 0.4;
uniform float fade_top : hint_range(0.0, 1.0) = 0.4;
uniform float fade_left : hint_range(0.0, 1.0) = 0.0;
uniform float fade_bottom : hint_range(0.0, 1.0) = 0.0;

// Geçişin yumuşaklık eğrisi (1.0 = doğrusal, 2.0+ = daha yumuşak organik geçiş)
uniform float softness : hint_range(0.5, 4.0) = 1.5;

void fragment() {
	vec4 tex_color = texture(TEXTURE, UV);
	
	// Sağ kenar (UV.x -> 1.0 yaklaştıkça 0'a düşer)
	float alpha_right = (fade_right > 0.001) ? smoothstep(1.0, 1.0 - fade_right, UV.x) : 1.0;
	
	// Üst kenar (UV.y -> 0.0 yaklaştıkça 0'a düşer)
	float alpha_top = (fade_top > 0.001) ? smoothstep(0.0, fade_top, UV.y) : 1.0;
	
	// Sol kenar (UV.x -> 0.0 yaklaştıkça 0'a düşer)
	float alpha_left = (fade_left > 0.001) ? smoothstep(0.0, fade_left, UV.x) : 1.0;
	
	// Alt kenar (UV.y -> 1.0 yaklaştıkça 0'a düşer)
	float alpha_bottom = (fade_bottom > 0.001) ? smoothstep(1.0, 1.0 - fade_bottom, UV.y) : 1.0;
	
	// Tüm yönlerin opaklık etkisini birleştir ve yumuşaklık eğrisi uygula
	float combined_alpha = pow(alpha_right * alpha_top * alpha_left * alpha_bottom, softness);
	
	COLOR = vec4(tex_color.rgb, tex_color.a * combined_alpha * overall_opacity);
}