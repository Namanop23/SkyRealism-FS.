shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform float daylight=1.;
uniform float power=1.;
uniform bool cabin=false;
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
        float shroud=exp(-abs(p.y+.24)*22.)+exp(-abs(p.y+.57)*18.);
        bounce*=1.-.22*shroud;
        light+=vec3(.34,.166,.07)*(1.-daylight)*power;
        light*=.83+.18*smoothstep(-.63,-.16,p.y);
        float panel=1.-smoothstep(.48,.8,abs(p.x));
        light+=vec3(.06,.17,.22)*panel*power*exp(-abs(p.y+.40)*4.);
    }
    ALBEDO=base*light*bounce;
}
