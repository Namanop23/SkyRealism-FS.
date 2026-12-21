shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D puffs : repeat_enable, filter_linear_mipmap;
uniform float coverage;
uniform float daylight;
uniform float dusk;
uniform float storm;
uniform float travel;
uniform float shift;
uniform vec3 sun_direction;
varying vec3 p;
float density(vec2 uv){
    return texture(puffs,uv).r*.61+texture(puffs,uv*2.65+.16).r*.25+texture(puffs,uv*7.7).r*.14;
}
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    // Look back down through the same drifting density field as the sky.
    vec3 ray=p-CAMERA_POSITION_WORLD;
    vec2 uv=vec2(p.x,p.z-shift)*.000039+vec2(travel*.47,.0165);
    float d=density(uv);
    float height=smoothstep(.615-.283*coverage,.727-.276*coverage,d);
    float s=density(uv+sun_direction.xz*.012);
    float rim=clamp(.39+height*.44+1.64*(d-s),.0,1.);
    vec3 tint=mix(vec3(.545,.614,.738),vec3(1.,.993,.932),rim);
    tint=mix(tint,tint*vec3(1.,.742,.618),dusk);
    ALBEDO=tint*(.061+.961*daylight)*(1.-storm*.46);
    ALPHA=height*.903*smoothstep(8.,193.,-ray.y)*(1.-smoothstep(9300.,19200.,length(ray.xz)));
}
