shader_type spatial;
render_mode cull_disabled;
// Airport apron and taxiway concrete. CC0 concrete photo texture (Poly Haven)
// multiplied with the vertex colours so slabs and markings keep their colour.
uniform sampler2D slab:repeat_enable,filter_linear_mipmap;
uniform sampler2D slab_arm:repeat_enable,filter_linear_mipmap;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float night;
varying vec3 p;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    vec3 c=pow(COLOR.rgb,vec3(2.2));
    vec2 uv=p.xz*.11;
    vec3 t=texture(slab,uv).rgb;
    float arm=texture(slab_arm,uv).g;
    float broad=texture(grain,p.xz*.004).r;
    vec3 photo=c*t*5.1;
    vec3 col=mix(c,photo,.86)*(.9+.2*broad);
    ALBEDO=col;
    ROUGHNESS=clamp(.72+arm*.22,.35,1.);
}
