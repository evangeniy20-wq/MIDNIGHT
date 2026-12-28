shader_type sky;
uniform sampler2D clouds : repeat_enable,filter_linear_mipmap;
uniform vec3 luna = vec3(-0.15,0.31,0.94);
uniform float dawn=0.;
uniform bool aurora = false;
uniform bool clear_sky = false;
uniform bool urban = false;
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void sky(){
	vec3 dir=EYEDIR;
	float y=max(.001,dir.y);
	vec3 sky=mix(vec3(.021,.036,.067),vec3(.0014,.0034,.011),smoothstep(.0,.68,y));
	vec2 uv=dir.xz/(y+.15)*.29;
	float w=texture(clouds,uv).r*.74+texture(clouds,uv*2.53).r*.26;
	float mist=smoothstep(.32,.68,w)*(clear_sky ? .14 : 1.);
	if (aurora) {
		float longitude = atan(dir.x,dir.z);
		float ribbon = y-.25-.063*sin(5.*longitude+.75*sin(9.*longitude));
		float folds = texture(clouds,vec2(longitude*.78,.19+y*.06)).r;
		float glow = exp(-abs(ribbon+.039*folds)*mix(13.,35.,step(ribbon,0.)));
		sky += mix(vec3(.021,.33,.23),vec3(.17,.05,.22),smoothstep(.0,.13,ribbon))*glow*(.21+1.28*folds*folds);
	}
	vec3 moon=normalize(luna);
	float d=length(dir-moon);
	vec2 star=vec2(atan(dir.x,dir.z),asin(clamp(dir.y,-1.,1.)))*128.;
	float s = smoothstep(.984,1.,hash(floor(star)))*(1.-smoothstep(.03,.16,length(fract(star)-.5)));
	sky += vec3(.27,.34,.45)*s*(1.-mist)*smoothstep(.02,.23,y);
	sky += vec3(.022,.035,.057)*mist;
	sky += vec3(.58,.75,1.)*(.018/(.042+d*d*9.)+smoothstep(.0,.003,.020-d)*3.2)*(1.-mist*.77);
	vec3 sunrise = mix(vec3(.57,.231,.105),vec3(.039,.108,.263),smoothstep(.01,.46,y));
	sky=mix(sky,sunrise*(.74+.45*mist)+vec3(.43,.11,.027)*pow(max(0.,dir.x),9.),dawn);
	float m=atan(dir.x,dir.z);
	float peaks=.065+.03*sin(m*12.)+.014*sin(m*25.)+.048*texture(clouds,vec2(m*1.7,.45)).r;
	if(urban){
		// Low forest belt and distant roofs on the Central Russian plain.
		peaks=.012+.014*texture(clouds,vec2(m*2.7,.35)).r+.008*hash(vec2(floor(m*57.),.13));
	}
	sky=mix(vec3(.008,.015,.03),sky,smoothstep(peaks-.002,peaks+.001,dir.y));
	COLOR=sky;
}
