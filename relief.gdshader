shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float snow=0.;
varying vec3 p;
varying vec3 n;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n=NORMAL;
}
void fragment(){
    vec2 uv=p.xz+vec2(.42,.66)*p.y;
    float rock=texture(grain,uv*.00273).r;
    float macro=texture(grain,uv*.00037).r;
    float tree=texture(grain,uv*.021).r;
    float h=p.y+(macro-.53)*147.;
    float slope=1.-abs(normalize(n).y);
    float crag=smoothstep(.06,.42,slope+(rock-.47)*.26);
    vec3 pine=mix(vec3(.059,.165,.116),vec3(.26,.345,.173),.72*macro+.28*rock);
    vec3 grass=mix(vec3(.24,.30,.135),vec3(.56,.507,.293),macro);
    vec3 terrain=mix(grass,pine,smoothstep(-3.,95.,h+rock*33.));
    terrain=mix(terrain,mix(vec3(.19,.192,.20),vec3(.57,.51,.44),rock),max(crag,smoothstep(354.,660.,h)));
    terrain=mix(terrain,vec3(.874,.895,.985),smoothstep(537.-snow*640.,650.-snow*640.,h+rock*88.-slope*260.));
    terrain=mix(vec3(.7,.634,.48),terrain,smoothstep(-4.7,-1.3,p.y));
    terrain*=.69+tree*.22+macro*.39;
    ALBEDO=OUTPUT_IS_SRGB?terrain:pow(terrain,vec3(2.2));
    ROUGHNESS=.91;
}
