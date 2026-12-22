shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform float daylight=1.;
uniform float power=1.;
uniform bool cabin=false;
uniform float azimuth=0.;
varying vec3 p;
varying vec3 n;
void vertex(){
    p=VERTEX;
    n=NORMAL;
}
void fragment(){
    vec3 normal=normalize(n);
    vec3 base=COLOR.rgb;
    if(!OUTPUT_IS_SRGB) base=pow(base,vec3(2.2));
    vec3 light=vec3(.16,.20,.27)+vec3(.76,.78,.79)*daylight;
    float bounce=.74+max(0.,dot(normal,normalize(vec3(-.36,.71,.63))))*.37;
    if(cabin){
        // Area light approximation for the ceiling rails and window rows.
        float window=pow(.5+.5*cos(p.z*7.52477),3.)*smoothstep(.65,1.57,abs(p.x));
        float rail=smoothstep(1.2,2.11,p.y);
        light=mix(vec3(.045,.06,.09),vec3(.65,.66,.66),power)+vec3(.24,.28,.34)*daylight;
        light+=vec3(.25,.18,.11)*rail*power+vec3(.14,.19,.22)*window*daylight;
        bounce*=.67+.31*smoothstep(.07,1.36,p.y);
        bounce+=.035*cos(p.z*7.52477);
    }else{
        // Direct spill across the console and the shadow under the glare shield.
        float front=smoothstep(.38,.9,normal.z);
        float panel=1.-smoothstep(.51,.98,abs(p.x));
        float sunward=clamp(.52+.52*sin(azimuth),0.,1.);
        float shadow=smoothstep(-.33,.024,p.x*mix(-.4,.4,sunward)+p.y+.38+.08*cos(azimuth));
        float hood=1.-smoothstep(.0,.108,abs(p.y+.221));
        float recess=1.-smoothstep(.0,.062,abs(p.y+.571));
        float face=.54+.27*front+.54*max(normal.y,0.)-.13*max(-normal.y,0.);
        float edge=.5+.5*normal.x*sin(azimuth);
        float sunlit=.06+.27*shadow+.21*edge;
        float blocked=smoothstep(.0,.15,abs(p.x)-.67);
        vec3 sky=vec3(.52,.63,.765)*(.67+.33*blocked);
        vec3 direct=vec3(1.,.86,.695)*sunlit;
        light=daylight*(sky+direct)+vec3(.058,.079,.136);
        vec2 deck=vec2(p.x*.80,p.y+.18);
        float bulbs=.59+.41*cos(deck.x*21.)*cos(deck.y*8.);
        float pools=.59*exp(-abs(p.y+.188)*7.)+.47*exp(-abs(p.y+.77)*8.);
        light+=vec3(.93,.53,.26)*bulbs*pools*(1.-daylight)*power;
        light+=vec3(.085,.24,.29)*panel*power*exp(-abs(p.y+.40)*7.);
        bounce=face*(1.-(.42*hood+.23*recess)*front);
        float surface=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.005838))));
        bounce*=.957+.086*surface;
        float glint=pow(max(0.,normal.y),8.)*smoothstep(-1.,-.826,p.z);
        base+=vec3(.046,.055,.065)*glint*daylight;
    }
    ALBEDO=base*light*bounce;
}
