shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float night;
void vertex(){
    vec3 offset=vec3(UV.x,UV2.x,UV.y);
    float d=length(CAMERA_POSITION_WORLD-VERTEX);
    VERTEX+=offset*(min(10.,1.+d*.0031)*(.86+night*.66)-1.);
}
void fragment(){
    ALBEDO=COLOR.rgb*(.98+night*1.35);
}
