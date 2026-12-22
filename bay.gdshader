shader_type sky;
uniform sampler2D puffs : repeat_enable,filter_linear_mipmap;
uniform vec3 zenith:source_color;
uniform vec3 horizon:source_color;
uniform vec3 sun_color:source_color;
uniform vec3 sun_direction;
uniform float coverage;
uniform float daylight;
uniform float dusk;
uniform float storm;
uniform float travel;
uniform float flash;
uniform vec3 observer;
float hash(vec2 p) {
    vec3 q=fract(vec3(p.xyx)*.1031);
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float density(vec2 uv){
    float broad=texture(puffs,uv).r;
    vec2 bend=(texture(puffs,uv*2.3+.38).rr-.5)*vec2(.033,-.019);
    return broad*.53+texture(puffs,uv*3.71+.16+bend).r*.27+texture(puffs,uv*10.2+bend).r*.14+texture(puffs,uv*24.6).r*.06;
}
void sky(){
    vec3 rd=EYEDIR;
    float y=max(.0,rd.y);
    float sun=max(dot(rd,sun_direction),0.);
    float trans=1.-exp(-y*4.4);
    vec3 c=mix(horizon,zenith,trans);
    float haze=exp(-y*13.);
    c+=dusk*(1.-sun)*vec3(-.068,-.194,-.068)*haze;
    c+=sun_color*(.109+.19*dusk)*pow(sun,31.)*haze;
    c+=sun_color*((.166+.52*dusk)*pow(sun,9.)+.36*pow(sun,160.)+smoothstep(.99980,.99994,sun)*3.4);
    float moon=dot(rd,-sun_direction);
    c+=vec3(.74,.85,1.)*smoothstep(.99979,.99994,moon)*smoothstep(.0,.08,y)*(1.-daylight);
    vec2 stars=rd.xz/(y+.32)*331.;
    c+=smoothstep(.995,.9995,hash(floor(stars)))*(1.-smoothstep(.04,.26,length(fract(stars)-.5)))*(1.-daylight)*smoothstep(.08,.4,y);
    vec2 cirrus=rd.xz/(y+.01)*vec2(.019,.072)+travel*.39;
    c+=vec3(.103,.12,.133)*smoothstep(.47,.745,density(cirrus))*smoothstep(.0,.32,y)*daylight;
    // Trace four heights in a moving density field. Isolated cloud cells
    // shade one another along the solar azimuth and respond to camera altitude.
    float low=1280.-storm*439.;
    float thick=340.+360.*coverage;
    float ray=rd.y>0.?max(.015,rd.y):min(-.015,rd.y);
    float entry=(low-observer.y)/ray;
    float leave=(low+thick-observer.y)/ray;
    float front=max(0.,min(entry,leave));
    float back=min(21000.,max(entry,leave));
    if(back>front){
        vec3 total=vec3(0.);
        float a=0.;
        vec3 bright=mix(vec3(.94,.974,1.),vec3(1.,.66,.39),dusk)*(.055+.96*daylight);
        vec3 shade=mix(zenith,horizon,.47)*(.72-.34*storm);
        for(int i=0;i<4;i++){
            vec3 p=observer+rd*mix(front,back,(float(i)+.5)*.25);
            float z=(p.y-low)/thick;
            vec2 uv=p.xz*.000053+vec2(travel*.47,.01+z*.013);
            float d=density(uv);
            float mass=smoothstep(.626-.301*coverage,.714-.29*coverage,d-.092*abs(z*2.-1.));
            float s=texture(puffs,uv+.01*sun_direction.xz).r;
            float lit=clamp(.126+z*.791+1.77*(d-s)+.21*sun,.02,1.);
            vec3 cloud=mix(shade,bright,lit*(1.-storm*.56))+sun_color*pow(sun,12.)*.24+vec3(.69,.76,1.)*flash;
            float alpha=(1.-a)*mass*.855;
            total+=cloud*alpha;
            a+=alpha;
        }
        c=mix(c,c*(1.-a)+total,1.-smoothstep(5100.,17800.,front));
    }
    vec3 belt=mix(horizon,zenith,.371)*(.65+.213*daylight);
    COLOR=mix(c,belt,1.-smoothstep(-.315,.007,rd.y))+flash*.18;
}
