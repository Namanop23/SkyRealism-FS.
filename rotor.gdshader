shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float blur;
uniform float angle;
uniform float exposure;
uniform float paint_average;
uniform float speed;
uniform float blades;
uniform float glide;
uniform float day=1.;
varying vec3 pos;
void vertex(){
    pos=VERTEX;
}
void fragment(){
    float r=length(pos.xy);
    float phi=atan(pos.y,pos.x+.000001);
    float theta=phi+angle;
    float light=cos(theta-1.86);
    float x=r/.817;
    vec3 graphite=vec3(.835,.91,1.);
    vec3 rgb;
    if(COLOR.r<.17){
        // Integrate the actual angular coverage of a painted stripe, including
        // the seam. A long exposure converges to the painted area at each radius.
        float t=clamp(r/.183,0.,1.);
        float width=mix(.44,.088,t);
        float d=phi+t*6.6-1.;
        float aa=clamp(fwidth(r)*21.,.019,.69);
        float span=max(aa,exposure*3.14159);
        float strip=0.;
        for(int i=-1;i<=1;i++){
            float q=abs(mod(d+3.14159,6.28318)-3.14159+float(i)*6.28318);
            strip+=max(0.,min(q+span,width)-max(q-span,-width))/(span*2.);
        }
        strip=mix(strip,width*.3183099,paint_average);
        strip=max(strip,1.-smoothstep(.045,.105,t))*(1.-smoothstep(.89,.927,t));
        float spec=.153*pow(max(0.,light),8.)*smoothstep(.12,.6,t);
        rgb=graphite*(.067+.083*(1.-t)+spec+.02*light);
        rgb+=vec3(.83,.816,.774)*strip;
        rgb*=1.-.52*smoothstep(.924,.99,t);
    }else{
        float c=COLOR.g;
        float edge=1.-smoothstep(.0,.062,c);
        float metal=(.071+.195*pow(1.-c,1.76)+.338*edge)*(.85+.34*light);
        if(COLOR.r>.63) metal=.043;
        float t=clamp((r-.154)/.659,0.,1.);
        float sweep=.424*t-.28*t*t-.19*pow(t,5.);
        // Reconstruct the brushed blur from the same swept chord as the mesh.
        // The moving highlight is band limited separately from the rotor geometry.
        float a=theta-sweep-glide;
        float edge_phase=a*blades+2.55;
        float rays=cos(edge_phase)+.33*cos(2.*edge_phase);
        float contrast=.067*(1.-smoothstep(.011,.265,speed));
        float hand=.016*cos(3.*a+1.4*x)+.009*cos(7.*a-.4)+.005*cos(13.*a+7.*x);
        float smear=.165+.046*light+.034*smoothstep(.07,.68,x);
        smear+=contrast*rays+hand*(1.-.62*speed);
        smear+=pow(max(0.,cos(theta-1.35-.64*x)),6.)*(.057+.038*speed);
        smear+=.008*sin(x*123.+.7*cos(x*28.))+.007*cos(x*211.+.3);
        smear+=.023*exp(-abs(x-.87)*80.);
        float shade=(.34+.66*smoothstep(.20,.51,x))*(1.-.64*smoothstep(.78,1.,x));
        rgb=graphite*mix(metal,smear,blur)*shade;
        rgb+=vec3(.027,.025,.021)*smoothstep(.962,.98,x);
    }
    rgb*=.32+.68*day;
    ALBEDO=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.0)),vec3(2.2));
}
