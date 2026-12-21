shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float shift;
uniform float distance_m;
uniform float night;
uniform float snow;
varying vec3 p;
varying float coast;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    p.z-=shift;
    float inner=min(-p.z,distance_m+p.z);
    coast=smoothstep(6600.,12200.,inner);
    float wave=(sin(p.x*.00026)+cos(p.z*.0004))*21.+cos(dot(p.xz,vec2(.000533,.000821)))*9.;
    VERTEX.y=-48.+(74.+wave)*coast;
}
void fragment(){
    vec2 a=mat2(vec2(.92,.392),vec2(-.392,.92))*p.xz;
    vec2 uv=a*.00044;
    float n=texture(grain,uv).r;
    float t=texture(grain,uv*.291).r;
    float wood=texture(grain,uv*13.).r;
    vec2 cell=a/vec2(422.,336.);
    vec2 edge=abs(fract(cell)-.5);
    float field=texture(grain,floor(cell)*.133).r;
    float line=1.-smoothstep(.006,.017,.5-max(edge.x,edge.y));
    vec3 green=mix(vec3(.103,.203,.155),vec3(.409,.465,.266),n);
    vec3 farm=mix(vec3(.192,.271,.14),vec3(.701,.621,.369),field);
    vec3 color=mix(farm,green,smoothstep(.27,.57,t+.35*(n-.42)));
    color*=.74+.29*wood+.181*field;
    float urban=smoothstep(.49,.79,n*.68+(1.-t)*.42);
    color=mix(color,vec3(.415,.424,.396)*(.33+.89*wood+.42*field),urban);
    color=mix(color,vec3(.81,.84,.828),snow*.88);
    color=mix(color,vec3(.4,.396,.39),line*.8);
    float river=abs(p.x-3900.*sin(p.z*.000249)-1800.*cos(p.z*.000361)+171.*sin(p.z*.00173));
    color=mix(vec3(.1,.239,.303),color,smoothstep(267.,321.,river));
    ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
    ROUGHNESS=river<264.?.2:.94;
    EMISSION=vec3(1.,.544,.255)*night*(line*.65+.25*step(.63,wood))*urban;
}
