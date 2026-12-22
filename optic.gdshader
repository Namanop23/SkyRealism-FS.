shader_type spatial;
render_mode unshaded,shadows_disabled,cull_disabled,fog_disabled;
uniform sampler2D feed : source_color,filter_linear,repeat_disable;
uniform float daylight=1.;
varying vec2 uv0;
void vertex(){uv0=UV2;}
void fragment(){
    vec3 rgb=texture(feed,UV).rgb;
    float reflection=.5+.5*cos(uv0.x*3.+uv0.y*2.2+1.09);
    float edge=min(min(uv0.x,uv0.y),min(1.-uv0.x,1.-uv0.y));
    float shadow=.66+.34*smoothstep(0.,.034,edge);
    float shine=daylight*(.022+.076*reflection)*(.18+.82*(1.-uv0.y));
    vec3 glare=vec3(.52,.741,.95)*shine;
    if(!OUTPUT_IS_SRGB) glare=pow(glare,vec3(2.2));
    ALBEDO=rgb*shadow+glare;
}
