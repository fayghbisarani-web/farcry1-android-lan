shader_type sky;
uniform sampler2D cloud_noise : repeat_enable, filter_linear_mipmap;
void sky(){
	vec3 ray=EYEDIR;
	float elevation=max(0.0,ray.y);
	vec3 blue=mix(vec3(0.76,0.88,0.98),vec3(0.095,0.365,0.723),1.0-exp(-elevation*3.65));
	vec2 uv=ray.xz/(elevation+0.12)*0.081;
	float n=texture(cloud_noise,uv).r*0.68+texture(cloud_noise,uv*2.7).r*0.23+texture(cloud_noise,uv*6.9).r*0.09;
	float clouds=smoothstep(0.50,0.64,n)*smoothstep(0.045,0.14,elevation);
	vec3 white=mix(vec3(0.72,0.80,0.91),vec3(1.0,0.99,0.97),smoothstep(0.46,0.68,n));
	COLOR=mix(blue,white,clouds);
}
