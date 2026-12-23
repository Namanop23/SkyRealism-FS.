shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform vec3 sun_dir;
uniform float day;
uniform float snow;
varying vec3 p;
varying vec3 centre;
varying float variation;
void vertex(){
    p=VERTEX;
    centre=MODEL_MATRIX[3].xyz;
    variation=fract(sin(dot(centre.xz,vec2(.13,.153)))*109.73);
}
void fragment(){
    vec2 uv=(p.xz+centre.xz)*.087+vec2(p.y*.064,p.y*.035);
    float n=texture(grain,uv).r;
    float m=texture(grain,uv*.249).r;
    float h=(p.y-6.47)*.2;
    float w=length(p.xz)*.219;
    float edge=length(vec2(w*(.87+variation*.38),h))+n*.41+m*.34;
    bool trunk=w<.043 && p.y<5.6;
    float tufts=texture(grain,uv*3.7).r;
    edge+=.136*tufts+.054*sin(p.y*5.4+variation*41.);
    if(!trunk && edge>1.296) discard;
    vec3 color=mix(vec3(.092,.151,.126),vec3(.289,.341,.172),variation);
    float sun=.5+.5*dot(normalize(vec3(p.x,p.y-5.,p.z)+.01),sun_dir);
    color*=.33+.27*n+.34*m+.56*sun+.19*h+.35*tufts;
    color+=vec3(.2,.202,.079)*smoothstep(.61,.82,n)*sun;
    if(trunk) color=vec3(.133,.094,.065);
    color=mix(color,vec3(.706,.728,.735),snow*max(0.,h));
    color*=.157+.843*day;
    ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
}
