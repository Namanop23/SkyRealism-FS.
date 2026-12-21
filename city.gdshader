shader_type spatial;
render_mode cull_disabled;
uniform float night;
uniform vec3 haze:source_color=vec3(.63,.81,.93);
uniform vec3 blue:source_color=vec3(.16,.36,.57);
varying vec3 p;
varying vec3 n;
float hash(vec2 p0) {
    vec3 q=fract(vec3(p0.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
void vertex(){p=VERTEX;n=NORMAL;}
void fragment(){
    vec2 side=vec2(abs(n.x)>.65?p.z:p.x,p.y);
    float seed=hash(floor(p.xz/133.+.5));
    vec2 tile=side/vec2(2.3+1.8*seed,3.36);
    vec2 uv=fract(tile);
    vec2 aa=clamp(fwidth(tile)*.62,vec2(.01),vec2(.48));
    vec2 margin=min(uv,1.-uv);
    vec2 edge=smoothstep(vec2(.05,.123)-aa,vec2(.05,.123)+aa,margin);
    float glass=edge.x*edge.y;
    float farfade=smoothstep(550.,2450.,length(CAMERA_POSITION_WORLD-p));
    float wall=1.-step(.5,abs(n.y));
    float tint=hash(floor(tile)+floor(p.xz/100.));
    vec3 rgb=COLOR.rgb;
    if(!OUTPUT_IS_SRGB){rgb=pow(rgb,vec3(2.2));}
    vec3 r=reflect(normalize(p-CAMERA_POSITION_WORLD),n);
    vec3 sky=mix(haze,blue,smoothstep(-.03,.65,r.y));
    vec3 pane=mix(vec3(.06,.13,.18),vec3(.21,.34,.42),.5*seed+tint*.5);
    if(!OUTPUT_IS_SRGB){pane=pow(pane,vec3(2.2));}
    float amount=mix(glass,.71,farfade)*wall;
    float ao=.74+.26*smoothstep(.0,29.,p.y);
    ALBEDO=mix(rgb*.85,pane,amount)*ao;
    ROUGHNESS=mix(.77,.207,amount);
    METALLIC=amount*.21;
    EMISSION=sky*amount*(.14+.18*seed)*(.6+.4*smoothstep(-.16,.066,r.y))+
        night*wall*mix(glass*step(.59,tint)*tint,.11,farfade)*mix(vec3(1.,.68,.31),vec3(.76,.885,1.),step(.83,tint));
}
