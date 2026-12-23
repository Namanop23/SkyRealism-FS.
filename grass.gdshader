shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform sampler2D turf:repeat_enable,filter_linear_mipmap;
uniform sampler2D turf_arm:repeat_enable,filter_linear_mipmap;
uniform float snow;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    float broad=texture(grain,p.xz*.001).r;
    float detail=texture(grain,p.xz*vec2(.05,.019)).r;
    float lines=sin(p.x*.153)*.018;
    vec3 lawn=mix(vec3(.075,.128,.052),vec3(.245,.305,.125),broad*.84+detail*.16);
    // CC0 aerial_grass_rock photo texture (Poly Haven) over the procedural turf.
    vec3 photo=texture(turf,p.xz*.023).rgb;
    lawn=mix(lawn,photo*vec3(.98,1.22,.86),.68);
    vec3 col=lawn*(.87+detail*.27+lines);
    if(OUTPUT_IS_SRGB){col=pow(col,vec3(.4545));}
    ALBEDO=mix(col,vec3(.84,.9,.96),snow*(.81+.16*detail));
    ROUGHNESS=1.;
}
