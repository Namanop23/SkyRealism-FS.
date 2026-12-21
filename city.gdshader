shader_type spatial;
render_mode cull_disabled;
uniform float night;
varying vec3 p;
varying vec3 n;
float hash(vec2 p0) {
    vec3 q=fract(vec3(p0.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n=NORMAL;
}
void fragment(){
    vec2 side=vec2(abs(n.x)>.65?p.z:p.x,p.y);
    vec2 tile=side/vec2(3.61,3.42);
    vec2 u=fract(tile);
    float glass=step(.16,u.x)*step(.31,u.y)*step(u.y,.93)*step(abs(n.y),.2);
    float seed=hash(floor(tile)+floor(p.xz/11.));
    vec3 pane=mix(vec3(.042,.077,.103),vec3(.23,.355,.44),seed*.47+.18);
    vec3 rgb=COLOR.rgb;
    if(OUTPUT_IS_SRGB){rgb=pow(rgb,vec3(.625));}
    ALBEDO=mix(rgb,pane,glass);
    ROUGHNESS=mix(.78,.35,glass);
    EMISSION=glass*night*step(.48,seed)*mix(vec3(1.,.68,.31),vec3(.76,.885,1.),step(.81,seed))*seed;
}
