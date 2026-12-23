shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D ripples: repeat_enable,filter_linear_mipmap;
uniform vec3 sun_direction;
uniform vec3 tint : source_color;
uniform vec3 glint : source_color;
uniform float time_w;
uniform float light;
varying vec3 p;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 v=normalize(CAMERA_POSITION_WORLD-p);
    vec2 uv=p.xz*vec2(.003,.012);
    vec2 n=texture(ripples,uv+vec2(.013,.03)*time_w).rr;
    vec2 m=texture(ripples,uv*2.37+time_w*vec2(.012,-.025)).rr;
    float f=pow(1.-max(v.y,0.),3.);
    vec2 small=texture(ripples,uv*8.33+time_w*vec2(.049,.087)).rr-.5;
    float side=texture(ripples,uv*vec2(.45,3.1)-time_w*.024).r-.5;
    vec3 N=normalize(vec3((n.x-.5)*.26+.21*small.x,1.,(m.y-.5)*.19+.14*small.y+.071*side));
    float s=max(0.,dot(reflect(-v,N),sun_direction));
    float depth=texture(ripples,p.xz*.00028).r;
    vec3 sea=mix(vec3(.002,.025,.06),vec3(.016,.173,.184),smoothstep(.21,.95,depth))*light;
    if(OUTPUT_IS_SRGB){sea=pow(sea,vec3(.4545));}
    float gusts=texture(ripples,p.xz*.00094+time_w*.003).r;
    vec3 horizon=mix(tint,vec3(.24,.46,.65)*light,smoothstep(.01,.5,v.y));
    float crest=pow(max(.0,n.x-.09),3.)*smoothstep(.009,.19,v.y);
    sea+=light*crest*vec3(.059,.093,.12);
    ALBEDO=mix(sea*(.79+.19*n.x+.085*m.x+.156*gusts),horizon,.84*f)+glint*(.057*pow(s,10.)+.29*pow(s,102.)+2.7*pow(s,614.));
}
