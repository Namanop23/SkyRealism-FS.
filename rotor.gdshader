shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float blur;
uniform float angle;
uniform float exposure;
uniform float day=1.;
varying vec3 pos;
void vertex(){
    pos=VERTEX;
}
void fragment(){
    vec2 q=pos.xy;
    float radius=length(q);
    float az=atan(q.y,q.x+.000001);
    float light=cos(az+angle-1.93);
    float x=radius/.817;
    vec3 graphite=vec3(.81,.9,1.);
    vec3 rgb;
    if(COLOR.r<.17){
        // Integrate a tapered white safety spiral over one shutter interval.
        float r=radius/.183;
        float width=mix(.21,.042,r);
        float d=az+r*6.17-.8;
        float aa=max(.013,fwidth(radius)*26.);
        float smear=exposure*3.14159;
        float strip=0.;
        for(int i=-1;i<=1;i++){
            float delta=abs(mod(d+3.14159,6.28318)-3.14159+float(i)*6.28318);
            float span=max(aa,smear);
            strip+=max(0.,min(delta+span,width)-max(delta-span,-width))/(span*2.);
        }
        strip=max(strip,1.-smoothstep(.051,.086,r))*(1.-smoothstep(.9,.947,r));
        float gloss=pow(max(.0,light),5.)*smoothstep(.1,.43,r);
        rgb=graphite*(.078+.086*(1.-r)+.165*gloss);
        rgb+=vec3(.748,.75,.73)*strip;
        rgb*=1.-.42*smoothstep(.925,.99,r);
    }else{
        float c=COLOR.g;
        float edge=1.-smoothstep(.0,.087,c);
        float metal=(.103+.158*pow(1.-c,1.62)+.325*edge)*(.84+.37*light);
        if(COLOR.r>.63) metal=.046;
        // Rotational average replaces aliasing at high blade-passing rates.
        float silk=.179+.05*light+.034*cos(x*8.2)+.009*cos(x*72.)+.004*sin(x*161.);
        silk+=.024*exp(-abs(x-.69)*70.)+.028*exp(-abs(x-.91)*92.);
        silk+=.055*pow(max(0.,cos(az+angle-2.26)),6.)*x;
        float shade=(.52+.48*smoothstep(.20,.49,x))*(1.-.54*smoothstep(.80,1.,x));
        rgb=graphite*mix(metal,silk,blur)*shade;
        rgb+=vec3(.023,.021,.018)*smoothstep(.95,.97,x);
    }
    rgb*=.32+.68*day;
    ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
}
