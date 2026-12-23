shader_type spatial;
render_mode cull_disabled;
varying vec3 point;
uniform float daytime=1.;
void vertex(){point=VERTEX;}
void fragment(){
    vec3 col=COLOR.rgb;
    float shadow=1.-smoothstep(.016,.19,abs(point.y+.255));
    float corner=1.-smoothstep(.0,.163,abs(abs(point.x)-.899));
    float grain=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.00584))));
    float wear=(grain-.5)*.029;
    float occ=clamp(.938-.203*shadow-.128*corner+wear,.5,1.);
    if(!OUTPUT_IS_SRGB)col=pow(col,vec3(2.2));
    ALBEDO=col*occ*mix(.57,.91,daytime);
    ROUGHNESS=.61+wear;
    METALLIC=.088;
    EMISSION=col*vec3(.34,.211,.142)*(1.-daytime);
}
