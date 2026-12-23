shader_type spatial;
render_mode cull_disabled;
uniform sampler2D turf : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float snow;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    float broad=texture(grain,p.xz*.001).r;
    float detail=texture(grain,p.xz*vec2(.05,.019)).r;
    float lines=sin(p.x*.153)*.018;
    vec3 turf_color=mix(vec3(.075,.128,.052),vec3(.245,.305,.125),broad*.84+detail*.16);
    vec3 col=turf_color*(.87+detail*.27+lines);
    if(OUTPUT_IS_SRGB){col=pow(col,vec3(.4545));}
    col=mix(col,texture(turf,p.xz*.072).rgb,.39)*.68;
    ALBEDO=mix(col,vec3(.84,.9,.96),snow*(.81+.16*detail));
    ROUGHNESS=1.;
}
