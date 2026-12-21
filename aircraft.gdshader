shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 pos;
varying vec3 wn;
varying vec3 axis;
uniform float radius=2.0;
uniform float length_m=38.0;
uniform float night=0.;
uniform float wet=0.;
uniform float day=1.;
uniform vec3 sky_top : source_color = vec3(.25,.48,.74);
uniform vec3 sky_rim : source_color = vec3(.94,.85,.70);
uniform vec3 sun_dir=vec3(.2,.6,.4);
uniform vec3 sun_tint:source_color=vec3(1.,.95,.83);
void vertex(){
    pos=VERTEX;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    axis=NORMAL;
}
float seam(float x,float size){
    float w=max(fwidth(x),.0001);
    return (1.-smoothstep(size,size+w,abs(fract(x+.5)-.5)))*min(1.,size*3./w);
}
void fragment(){
    vec3 n=normalize(wn);
    vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
    float fres=pow(1.-clamp(dot(n,v),0.,1.),3.);
    vec3 r=reflect(-v,n);
    float upper=smoothstep(-.14,.13,r.y);
    vec3 env=mix(sky_rim*.36,mix(sky_rim,sky_top,smoothstep(0.,.78,r.y)),upper);
    float glint=pow(max(dot(r,sun_dir),0.),148.);
    vec3 paint=COLOR.rgb;
    bool dark=paint.r<.105 && paint.g<.23 && paint.b<.32;
    float metallic=dark?.35:.09;
    bool wing=abs(pos.x)>radius*1.13 && abs(axis.y)>.72;
    float lines=0.;
    if(wing){
        lines=.19*seam(abs(pos.x)*.83,.004)+.10*seam((pos.z-abs(pos.x)*.456)*.87,.005);
        paint*=1.-.17*exp(-abs(pos.x)*1.4/radius);
    }else if(abs(pos.x)<radius*1.02){
        lines=.104*seam(pos.z*.633,.003);
        float ao=(1.-smoothstep(-.64,-.08,pos.y/radius));
        paint*=1.-.20*ao;
    }else{
        lines=.27*seam(pos.z*1.12,.005);
    }
    if(!OUTPUT_IS_SRGB){paint=pow(paint,vec3(2.2));}
    ALBEDO=paint*(1.-min(lines,.38));
    METALLIC=metallic;
    ROUGHNESS=(dark?.142:(wing?.36:.254))-.077*wet;
    SPECULAR=dark?.74:.55;
    // Analytic lacquer reflections keep the frame cost independent of the number of jets.
    EMISSION=(env*(.025+.30*fres+(dark?.31:.0))+sun_tint*glint*.42)*(.08+.92*day);
    if(dark && abs(pos.x)<1.03*radius && abs(pos.z)<.39*length_m && pos.y>-.18*radius){
        EMISSION+=vec3(1.,.67,.34)*night*(.41+.21*sin(floor(pos.z*1.234)*43.));
    }
}
