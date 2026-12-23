shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float power;
void fragment(){
    vec2 v=(UV-.5)*2.;
    float r=length(v);
    float alpha=smoothstep(.218,.254,r)*(1.-smoothstep(.951,.989,r));
    float bands=.035*sin(r*48.)+.014*cos(r*88.);
    float glint=.18*pow(max(0.,dot(normalize(v+.0001),vec2(.67,-.742))),3.);
    vec3 streak=mix(vec3(.028,.038,.051),vec3(.215,.249,.293),r);
    ALBEDO=(streak+bands+glint)*(.85-.23*power);
    ALPHA=alpha*smoothstep(.014,.295,power);
}
