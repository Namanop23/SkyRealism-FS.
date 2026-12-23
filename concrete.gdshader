shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform sampler2D aggregate:source_color,repeat_enable,filter_linear_mipmap;
uniform float wet;
varying vec3 p;
void vertex(){p=VERTEX;}
float rand(vec2 a){return fract(sin(dot(a,vec2(78.233,31.538)))*12593.77);}
void fragment(){
    vec2 uv=p.xz; vec2 id=uv/5.6;
    vec2 seam=abs(fract(id)-.5);
    float aa=min(.065,max(.0005,length(fwidth(id))*.52));
    float joins=smoothstep(.496-aa,.497+aa,max(seam.x,seam.y))*(1.-smoothstep(.027,.064,aa));
    float tone=rand(floor(id))*.103;
    float grit=texture(aggregate,uv*.195).r;
    float noise=texture(grain,uv*.029).r;
    float traffic=texture(grain,uv*vec2(.021,.44)).r;
    float dist=abs(mod(uv.y+45.5,91.)-45.5);
    float marks=(1.-smoothstep(.5,2.8,abs(dist-3.63)))*smoothstep(-332.,-300.,uv.x);
    float shade=.627+tone+.23*grit+.152*noise-.49*joins-.36*marks*traffic;
    vec3 apron=vec3(.508,.511,.513)*shade;
    if(!OUTPUT_IS_SRGB)apron=pow(apron,vec3(2.2));
    ALBEDO=apron*(1.-.31*wet);
    ROUGHNESS=mix(.861,.214+.244*noise,wet);
}
