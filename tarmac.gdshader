shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float wet;
uniform float snow;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec2 uv=p.xz;
    float n=texture(grain,uv*.04).r;
    float m=texture(grain,uv*vec2(.51,.013)).r;
    float skid=smoothstep(.28,.47,m)*(1.-smoothstep(.46,4.,abs(abs(uv.x)-4.0)))*(1.-smoothstep(200.,640.,abs(abs(uv.y)-1240.)));
    float seams=step(.993,fract(uv.y/14.));
    vec3 pavement=vec3(.063,.072,.082)*(.66+n*.46+.22*m-.43*skid-.24*seams);
    float aggregate=texture(grain,uv*.83).r;
    float patches=smoothstep(.35,.68,texture(grain,uv*.008).r);
    float joints=step(.996,fract(uv.x/7.));
    pavement*=.91+.16*aggregate+.10*patches-.12*joints;
    if(OUTPUT_IS_SRGB){pavement=pow(pavement,vec3(.4545));}
    ALBEDO=mix(pavement*(1.-.36*wet),vec3(.72,.8,.86),snow*smoothstep(11.,29.,abs(uv.x))*.59);
    ROUGHNESS=mix(.84+aggregate*.12,.19+n*.21,wet);
}
