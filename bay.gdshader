shader_type sky;

uniform sampler2D puffs : repeat_enable, filter_linear_mipmap;
uniform vec3 zenith : source_color;
uniform vec3 horizon : source_color;
uniform vec3 sun_color : source_color;
uniform vec3 sun_direction;
uniform float coverage;
uniform float daylight;
uniform float dusk;
uniform float storm;
uniform float travel;
uniform float flash;
float hash(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float fluff(vec2 p){
    return .64*texture(puffs,p).r+.245*texture(puffs,p*2.33).r+.115*texture(puffs,p*5.61).r;
}
void sky(){
    vec3 rd=EYEDIR;
    float y=max(.0,rd.y);
    float sun=max(dot(rd,sun_direction),0.);
    vec3 skycolor=mix(horizon,zenith,1.-exp(-y*3.9));
    skycolor+=sun_color*(.125+.48*dusk)*pow(sun,9.);
    skycolor+=sun_color*(.31*pow(sun,95.)+smoothstep(.99972,.99992,sun)*3.2);
    float moon=dot(rd,-sun_direction);
    skycolor+=vec3(.80,.87,1.)*smoothstep(.99964,.9998,moon)*smoothstep(.0,.08,y);
    vec2 stars=rd.xz/(max(.001,y)+.32)*322.;
    skycolor+=smoothstep(.996,.9995,hash(floor(stars)))*(1.-smoothstep(.04,.25,length(fract(stars)-.5)))*(1.-daylight)*smoothstep(.08,.4,y);
    vec2 uv=rd.xz/(y+.043)*.075+vec2(travel,.13);
    float n=fluff(uv);
    float vapor=smoothstep(.795-.56*coverage,.932-.49*coverage,n);
    float shade=fluff(uv+sun_direction.xz*.003);
    float edge=clamp(.45+8.*(n-shade)+.19*sun+.29*y,.0,1.);
    vec3 lit=mix(horizon,vec3(1.),.59)*(.105+.895*daylight);
    lit+=vec3(1.,.47,.23)*dusk*.47+sun_color*pow(sun,9.)*.27;
    vec3 low=mix(zenith,horizon,.55)*.80;
    vec3 cloud=mix(low,lit,edge)*(1.-storm*.54);
    skycolor=mix(skycolor,cloud,vapor*smoothstep(.0,.123,y));
    vec2 cuv=rd.xz/(y+.085)*.155+vec2(travel*.63,1.27);
    float cbase=fluff(cuv);
    float cum=smoothstep(.87-.36*coverage,.96-.32*coverage,cbase)*smoothstep(.0,.075,y);
    float cshadow=fluff(cuv+sun_direction.xz*.011);
    float cedge=clamp(.36+11.*(cbase-cshadow)+.30*sun+.26*y,.0,1.);
    vec3 cumlit=vec3(1.)*(.12+.88*daylight)+vec3(1.,.52,.28)*dusk*.42;
    vec3 cumdark=mix(zenith,horizon,.62)*(.34+.62*daylight);
    vec3 cumcol=mix(cumdark,cumlit,cedge)*(1.-storm*.5);
    skycolor=mix(skycolor,cumcol,cum);
    skycolor=mix(skycolor,horizon,1.-smoothstep(-.20,0.,rd.y));
    COLOR=skycolor+vec3(.56,.73,1.)*flash*(vapor+.32);
}
