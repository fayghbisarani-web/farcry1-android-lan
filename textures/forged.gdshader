shader_type spatial;
render_mode cull_disabled;
uniform sampler2D enamel : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(!FRONT_FACING){n=-n;}
	vec3 paint=COLOR.rgb;
	float filigree=step(0.0001,UV.x);
	vec3 art=texture(enamel,UV).rgb;
	float hot=smoothstep(.36,.96,art.r)*smoothstep(.025,.18,art.g)*(1.0-smoothstep(.2,.65,art.b))*filigree;
	float glint=pow(1.0-clamp(dot(n,VIEW),0.,1.),3.0);
	vec3 base=mix(paint,art*1.13,filigree);
	vec3 accent=vec3(.32,.19,.085);
	float grain=fract(sin(dot(floor((p.xy+vec2(.51,.22)*p.z)*1080.),vec2(11.5,54.1)))*2083.3);
	ALBEDO=base*(0.95+grain*0.08);
	ROUGHNESS=mix(0.41,0.28,filigree)+0.08*grain;
	METALLIC=0.42-0.18*filigree;
	EMISSION=base*(.08+.31*filigree)+accent*glint*.37+hot*vec3(1.,.29,.014)*(.42+.19*sin(TIME*3.0+p.z*18.0));
	NORMAL=n;
}
