shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float snow;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    float broad=texture(grain,p.xz*.0016).r;
    float tufts=texture(grain,p.xz*.073).r;
    float fine=texture(grain,p.xz*.91).r;
    float swept=texture(grain,p.xz*vec2(.042,.0047)).r;
    float strips=sin(p.x*.73)*.027;
    vec3 turf=mix(vec3(.119,.174,.109),vec3(.373,.358,.207),broad*.65+tufts*.35);
    float edge=smoothstep(36.,49.,abs(p.x));
    turf=mix(vec3(.262,.237,.165),turf,edge);
    float shade=smoothstep(193.,228.,p.x)*(1.-smoothstep(528.,597.,p.x));
    vec3 col=turf*(.51+fine*.31+tufts*.34+swept*.35+strips-shade*.29);
    col=mix(col,vec3(.84,.9,.96),snow*(.81+.16*tufts));
    ALBEDO=OUTPUT_IS_SRGB?col:pow(col,vec3(2.2));
    ROUGHNESS=1.;
}
