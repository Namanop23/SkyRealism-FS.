shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float snow;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    float broad=texture(grain,p.xz*.001).r;
    float detail=texture(grain,p.xz*vec2(.05,.019)).r;
    float lines=sin(p.x*.153)*.018;
    vec3 turf=mix(vec3(.101,.146,.067),vec3(.345,.325,.147),broad*.84+detail*.16);
    vec3 col=turf*(.87+detail*.27+lines);
    if(OUTPUT_IS_SRGB){col=pow(col,vec3(.4545));}
    ALBEDO=mix(col,vec3(.84,.9,.96),snow*(.81+.16*detail));
    ROUGHNESS=1.;
}
