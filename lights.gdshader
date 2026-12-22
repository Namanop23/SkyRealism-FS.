shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float night;
varying float intensity;
void vertex(){
    // UV holds a centered quad, all corners share the lamp's world anchor.
    vec3 ref=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float dist=length(CAMERA_POSITION_WORLD-ref);
    float radius=(.24+min(dist*.0028,14.))*(.55+night*1.16);
    vec3 vpos=(VIEW_MATRIX*vec4(ref,1.)).xyz;
    vpos.xy+=UV*radius;
    POSITION=PROJECTION_MATRIX*vec4(vpos,1.);
    intensity=(.62+night*1.15)*(1.-smoothstep(6800.,12600.,dist));
}
void fragment(){
    float d=dot(UV,UV);
    float core=exp(-d*25.)+.32*exp(-d*5.);
    vec3 lamp=COLOR.rgb;
    ALBEDO=(lamp+vec3(.52)*exp(-d*56.))*intensity;
    ALPHA=clamp(core*(1.-smoothstep(.65,1.,d)),0.,1.);
}
