shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 pos;
varying vec3 wn;
varying vec3 axis;
uniform vec3 local_origin=vec3(0.);
uniform int scheme=0;
uniform float fin_h=8.;
uniform vec4 accent:source_color;
uniform vec4 flag_color:source_color;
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
    pos=VERTEX+local_origin;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    axis=NORMAL;
}
float seam(float x,float size){
    float w=max(fwidth(x),.0001);
    return (1.-smoothstep(size,size+w,abs(fract(x+.5)-.5)))*min(1.,size*3./w);
}
float band(float x,float lo,float hi){
    float w=max(.001,fwidth(x)*.6);
    return smoothstep(lo-w,lo+w,x)*(1.-smoothstep(hi-w,hi+w,x));
}
vec3 tail(vec3 base,vec2 uv){
    float u=uv.x;
    float h=uv.y;
    vec3 detail=OUTPUT_IS_SRGB?accent.rgb:pow(max(accent.rgb,vec3(.0)),vec3(1./2.2));
    vec3 gold=vec3(.96,.66,.24);
    vec3 ivory=vec3(.935,.952,.96);
    vec3 wine=vec3(.304,.028,.14);
    vec3 col=base;
    float sweep=h-u*.29+u*u*.24;
    if(scheme==0 || scheme==1){
        float arc=u+.55*h+.089*cos(3.6*h);
        col=mix(wine,vec3(.823,.055,.115),smoothstep(.12,.435,arc));
        col=mix(col,gold,band(arc,.405,.462));
        float wave=h-.262*u+.343*u*u;
        col=mix(col,vec3(.98,.235,.108),band(wave,.18,.45));
        col=mix(col,wine,band(wave,.067,.189));
        col=mix(col,gold,band(wave,.426,.457));
    }else if(scheme==16){
        float uae=u-.365*h+.22*h*h;
        col=mix(vec3(.797,.045,.106),ivory,smoothstep(.171,.191,uae));
        col=mix(col,vec3(.023,.45,.274),band(uae,.19,.426));
        col=mix(col,vec3(.041,.053,.07),band(uae,.669,.928));
    }else if(scheme==14){
        float drift=h-.47*u+.268*u*u;
        col=mix(vec3(.049,.097,.175),gold,band(drift,.162,.294));
        col=mix(col,ivory,band(drift,.312,.34));
        col=mix(col,vec3(.66,.108,.127),band(drift,.346,.374));
    }else if(scheme==15){
        col=mix(vec3(.025,.227,.578),vec3(.073,.684,.848),band(u+.82*h,.541,.739));
    }else if(scheme==3 || scheme==5 || scheme==11){
        float ribbon=sweep+.27*cos(3.*u+1.);
        col=mix(base,ivory,smoothstep(.25,.29,ribbon));
        col=mix(col,vec3(.108,.19,.40),band(ribbon,.41,.633));
        col=mix(col,vec3(.78,.05,.139),band(ribbon,.31,.469));
        if(scheme==11) col=mix(col,ivory,band(fract(9.*sweep),.01,.39));
    }else if(scheme==8){
        vec2 p=(uv-vec2(.9,.25))*vec2(1.,1.26);
        float line=abs(fract(7.*length(p))-.5);
        float meridian=abs(fract(atan(p.y,p.x)*4.8)-.5);
        col=mix(vec3(.069,.182,.431),detail,smoothstep(.3,.84,u+h));
        col=mix(col,ivory,band(length(p),.13,.72)*smoothstep(.43,.48,max(line,meridian))*.77);
    }else{
        float c=h-.29*sin(u*2.5-.27);
        col=mix(col,detail,band(c,.19,.312));
        col=mix(col,ivory,band(c,.33,.363));
        col=mix(col,ivory,band(c,.4,.46)*.67);
    }
    return col;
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
    float z=pos.z/length_m;
    float y=pos.y/radius;
    float x=abs(pos.x)/radius;
    float fin=clamp((pos.y-.55*radius)/(fin_h-.55*radius),0.,1.);
    vec2 uv=vec2((z-mix(.206,.388,fin))/mix(.259,.067,fin),fin);
    bool blade=fin>.025 && x<.185 && z>.205 && uv.x>-.01 && uv.x<1.11;
    bool glazing=paint.b<.30 && paint.b>paint.r*1.29 && paint.g<.235 && x<1.04;
    bool deck=glazing && z<-.393;
    if(blade) paint=tail(paint,uv);
    if((scheme==0 || scheme==1) && !blade && x>.08 && x<1.055 && z>.189 && y<1.045 && !glazing){
        float path=z+.057*y+.018*y*y;
        paint=mix(paint,vec3(.77,.046,.135),smoothstep(.299,.305,path));
        paint=mix(paint,vec3(.933,.302,.127),band(path,.29,.304));
        paint=mix(paint,vec3(.97,.738,.341),band(path,.28,.286));
    }
    if(glazing) paint=vec3(.045,.091,.132);
    bool dark=glazing;
    float metallic=dark?.35:.075;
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
    if(blade){
        lines=.21*seam(uv.x-.749,.0024)+.089*seam(fin*5.,.002);
    }
    if(x<1.04 && !blade && !glazing){
        float frame=seam(pos.z*1.732,.002);
        lines+=.055*frame+.138*frame*seam(pos.y*17.,.048);
    }
    if(!OUTPUT_IS_SRGB){paint=pow(paint,vec3(2.2));}
    float wingroot=exp(-pow(abs(pos.y/radius+.396)*3.12,2.)-pow(abs(pos.z/length_m)*7.4,2.));
    float underside=smoothstep(.11,.94,-n.y);
    float lower=1.-smoothstep(-.75,.43,pos.y/radius);
    float dirt=clamp(.087*lower+.27*wingroot+.111*underside,.0,.44);
    if(wing){
        float chord=pos.z-abs(pos.x)*.45;
        float rivets=seam(abs(pos.x)*8.3,.035)*seam(chord*.59,.015);
        lines+=.13*rivets+.105*seam(chord*.59,.003);
        dirt+=.189*underside;
    }else if(abs(pos.x)<radius*1.02){
        float radome=seam((pos.z/length_m+.456)*.88,.00056);
        lines+=radome*.35+.12*seam(pos.y/radius*.633,.0017);
    }
    float shadow=1.-smoothstep(-.66,.36,n.y);
    paint*=mix(vec3(1.),vec3(.71,.777,.838),shadow);
    float up=smoothstep(-.09,.93,n.y);
    paint*=mix(vec3(.849,.882,.904),vec3(.993,.983,.957),up);
    // Keep detail in pearl white finishes as the specular lobe crosses the sun.
    float pearl=smoothstep(.74,.98,min(paint.r,min(paint.g,paint.b)));
    ALBEDO=paint*(1.-min(lines,.38))*(1.-dirt)*(1.-pearl*.127);
    AO=1.-min(.83,dirt);
    METALLIC=metallic;
    ROUGHNESS=(dark?.142:(wing?.36:.254))-.077*wet;
    SPECULAR=dark?.74:.55;
    // Analytic lacquer reflections keep the frame cost independent of the number of jets.
    EMISSION=(env*(.023+.221*fres+(dark?.234:.0))+sun_tint*(.67*glint+.079*pow(max(dot(r,sun_dir),0.),13.)))*(.08+.92*day);
    // Tinted sky and ground bands follow the observer over the curved paint.
    float strip=pow(1.-abs(clamp(r.y-.072,-1.,1.)),13.);
    float horizon=pow(1.-abs(clamp(r.y+.281,-1.,1.)),22.);
    float arc=pow(max(0.,dot(r,normalize(vec3(.16,.48,.86)))),24.);
    float coat=(.022+.055*strip+arc*.05+.031*horizon)*(.1+.9*day);
    EMISSION+=sky_rim*coat*(.83+.63*wet);
    EMISSION+=paint*sky_rim*(.035+.053*fres)*(1.-up)*day;
    if(glazing){
        ALBEDO=paint*.58;
        EMISSION=env*(.067+.33*fres+.092*strip)*(.05+.95*day)+sun_tint*.85*glint;
        if(deck) EMISSION+=vec3(.042,.077,.094)*day;
        METALLIC=.51;
        ROUGHNESS=.124;
    }
    if(dark && abs(pos.x)<1.03*radius && abs(pos.z)<.39*length_m && pos.y>-.18*radius){
        EMISSION+=vec3(1.,.67,.34)*night*(.41+.21*sin(floor(pos.z*1.234)*43.));
    }
}
