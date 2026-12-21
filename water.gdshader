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
    vec2 n=texture(ripples,uv+vec2(.013,.03)*time_w).xy;
    vec2 m=texture(ripples,uv*2.37+time_w*vec2(.012,-.025)).xy;
    float f=pow(1.-max(v.y,0.),3.);
    vec3 N=normalize(vec3((n.x-.5)*.32,1.,(m.y-.5)*.208));
    float s=max(0.,dot(reflect(-v,N),sun_direction));
    float depth=texture(ripples,p.xz*.00028).r;
    vec3 sea=mix(vec3(.003,.053,.099),vec3(.014,.24,.236),smoothstep(.21,.95,depth))*light;
    if(OUTPUT_IS_SRGB){sea=pow(sea,vec3(.4545));}
    ALBEDO=mix(sea*(.89+.21*n.x+.072*m.x),tint,.72*f)+glint*(.19*pow(s,15.)+1.28*pow(s,288.));
}
