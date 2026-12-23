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
    float broad=texture(puffs,uv).r;
    vec2 bend=(texture(puffs,uv*2.3+.38).rr-.5)*vec2(.033,-.019);
    return broad*.53+texture(puffs,uv*3.71+.16+bend).r*.27+texture(puffs,uv*10.2+bend).r*.14+texture(puffs,uv*24.6).r*.06;
}
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 ray=p-CAMERA_POSITION_WORLD;
    vec2 uv=vec2(p.x,p.z-shift)*.000032+vec2(travel*.29,.0175);
    float d=density(uv);
    vec2 parallax=normalize(ray).xz*(d-.54)*.069;
    d=.75*density(uv-parallax)+.25*d;
    float base=.655-.317*coverage;
    float height=smoothstep(base,base+.087,d);
    float s=density(uv-parallax+sun_direction.xz*.009);
    float lit=clamp(.48+4.33*(d-s)+.283*height,.0,1.);
    vec3 shade=mix(vec3(.332,.431,.593),vec3(.332,.291,.424),dusk);
    vec3 bright=mix(vec3(1.,.999,.995),vec3(1.,.785,.598),dusk);
    vec3 tint=mix(shade,bright,lit);
    float silver=pow(max(0.,dot(normalize(ray),sun_direction)),8.);
    tint+=vec3(.32,.237,.142)*silver*(1.-.55*height);
    ALBEDO=tint*(.061+.961*daylight)*(1.-storm*.46);
    ALPHA=height*.97*smoothstep(8.,145.,-ray.y)*(1.-smoothstep(8300.,19500.,length(ray.xz)));
}
