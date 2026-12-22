shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float blur;
uniform float angle;
uniform float hub_angle;
uniform float grain_angle;
uniform float passes;
uniform float exposure;
uniform float count_blades=36.;
uniform float sweep_gain=1.;
uniform float day=1.;
uniform vec3 sun_dir;
varying vec3 pos;
varying vec3 axis_light;
void vertex(){
    pos=VERTEX;
    // Object-space azimuth to the sun, relative to the rotating mesh.
    axis_light=normalize(transpose(mat3(MODEL_MATRIX))*sun_dir+vec3(.00001));
}
float lobe(float x,float w) {
    return exp(-x*x*w);
}
float spiral_coverage(float d,float width,float span){
    float t=mod(d+PI,TAU)-PI;
    float a=max(0.,min(t+span,width)-max(t-span,-width));
    float b=max(0.,abs(t)+span+width-TAU);
    return min(1.,(a+b)/(2.*span));
}
void fragment(){
    vec2 q=pos.xy;
    float radius=max(length(q),.00001);
    float az=atan(q.y,q.x+.000001);
    bool cone=COLOR.r<.17;
    float phi=az+(cone?hub_angle:angle);
    float light=.5+.5*cos(phi-1.99);
    float sun=max(0.,dot(axis_light.xy,q/radius));
    float radial_dx=fwidth(radius);
    vec3 metal=vec3(.88,.938,1.);
    vec3 rgb;
    if(cone){
        float r=radius/.183;
        float width=mix(.31,.064,clamp(r,0.,1.));
        float d=az+r*6.43-.85;
        float aa=max(.015,radial_dx*19.);
        float smear=max(aa,exposure*PI);
        float strip=spiral_coverage(d,width,smear);
        strip=max(strip,1.-smoothstep(.056,.123,r))*(1.-smoothstep(.876,.938,r));
        float highlight=pow(light,9.)*lobe(r-.58,9.);
        float shaft=.052+.055*(1.-r)+.15*highlight+.07*pow(sun,6.)*smoothstep(.08,.49,r);
        shaft+=.042*lobe(r-.915,1500.)+.016*lobe(r-.315,700.);
        rgb=metal*shaft+vec3(.905,.896,.836)*strip;
        rgb*=1.-.49*smoothstep(.939,1.,r);
    }else{
        float x=radius/.817;
        float t=clamp((radius-.154)/.659,0.,1.);
        float sweep=sweep_gain*(.335*t-.12*t*t-.31*t*t*t*t);
        float scale=mix(1.25,.972,t);
        float blade=(az-sweep)*count_blades/TAU+.44*scale;
        float edge_d=abs(fract(blade+.5)-.5);
        float sharp=1.-smoothstep(.035,.108,COLOR.g);
        float cutoff=1.-smoothstep(.0024,.034,radial_dx);
        float reflection=.64+.45*light+.24*sun;
        float face=.048+.286*pow(max(0.,1.-COLOR.g),2.25)+.309*sharp*cutoff;
        face+=.063*lobe(COLOR.g-.64,23.)*(1.-t);
        if(COLOR.r>.63) face=.032;
        // The leading edges of the swept blades broaden into arcs, then
        // fade into a moving metallic sheen. Width depends on blade passages.
        float broad=.13+.19*min(1.,passes);
        float ridge=lobe(edge_d/broad,1.7);
        float wave=cos(blade*TAU-.63);
        float detail=(.13*ridge+.053*wave)*cutoff/(1.+.56*passes+.019*passes*passes);
        float streak=phi-grain_angle-.86*t-.86*t*t;
        float sheen=.028*cos(3.*streak)+.014*sin(2.*streak+9.*t)+.011*cos(streak+19.*t);
        float coat=.184+.046*t+.021*cos(t*8.6)+.025*lobe(t-.33,130.);
        coat+=.077*pow(light,7.)*lobe(t-.72,4.)+.048*pow(sun,8.)*t;
        coat+=sheen/(1.+1.6*exposure)+detail;
        // Root occlusion, rub strip, blade tips and the dark clearance gap.
        float mask=(.32+.68*smoothstep(.203,.465,x))*(1.-.64*smoothstep(.806,.998,x));
        rgb=metal*mix(face,coat,blur)*mask*reflection;
        rgb+=vec3(.092,.079,.064)*lobe(x-.968,12500.)*cutoff;
        rgb*=1.-.66*smoothstep(.986,.999,x);
    }
    rgb=max(vec3(.0),rgb*(.33+.67*day));
    ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
}
