shader_type spatial;
render_mode cull_disabled;
uniform float night;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
    vec2 uv=p.zy/vec2(2.84,3.72);
    vec2 q=abs(fract(uv)-.5);
    vec2 aa=min(fwidth(uv)*.6,vec2(.041));
    float frame=max(smoothstep(.478-aa.x,.488+aa.x,q.x),smoothstep(.476-aa.y,.489+aa.y,q.y));
    float rng=fract(sin(dot(floor(uv),vec2(13.83,23.46)))*1786.271);
    float ceiling=step(.87,fract(uv.y))*step(q.x,.37);
    vec3 glazing=mix(vec3(.063,.148,.209),vec3(.199,.299,.359),rng*.67+sin(uv.x*.062)*.147);
    if(!OUTPUT_IS_SRGB)glazing=pow(glazing,vec3(2.2));
    ALBEDO=mix(glazing,vec3(.34,.395,.41),frame);
    ROUGHNESS=mix(.122,.552,frame);
    METALLIC=.43;
    EMISSION=(1.-frame)*(.021+.61*night)*vec3(1.,.784,.54)*(.22+.38*rng+ceiling)*step(.25,rng);
}
