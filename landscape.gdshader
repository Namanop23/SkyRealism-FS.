shader_type spatial;
render_mode cull_disabled;
uniform sampler2D floor_tex:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D crag_tex:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float snow;
varying vec3 p;
varying float up;
void vertex(){
    p=VERTEX;
    up=abs(NORMAL.y);
}
void fragment(){
    vec2 uv=p.xz;
    float zone=texture(grain,uv*.00036).r;
    float detail=texture(grain,uv*.00199).r;
    vec3 meadow=texture(floor_tex,uv*.0026).rgb;
    vec3 rock=texture(crag_tex,uv*.00126+vec2(.00045*p.y)).rgb;
    float shade=.73+.31*zone+.14*detail;
    vec3 land=meadow*mix(vec3(.21,.355,.28),vec3(.64,.61,.524),smoothstep(.25,.74,zone));
    land=mix(land,rock*.66,smoothstep(.09,.38,1.-up+zone*.09+p.y*.00014));
    land=mix(land,vec3(.534,.469,.345),1.-smoothstep(-4.8,-1.8,p.y));
    float frost=smoothstep(1020.,1400.,p.y+410.*(detail-.41)+330.*(zone-.44)-(1.-up)*825.);
    land=mix(land,vec3(.85,.9,.953),max(snow*.75,frost));
    ALBEDO=land*shade;
    ROUGHNESS=.97;
}
