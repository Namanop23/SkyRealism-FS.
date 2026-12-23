shader_type canvas_item;
render_mode unshaded;
uniform sampler2D surface:source_color,repeat_enable,filter_linear;
uniform sampler2D lights:source_color,repeat_enable,filter_linear;
uniform sampler2D shores:repeat_disable,filter_linear;
uniform vec2 screen_size;
uniform vec2 centre;
uniform vec2 axis;
uniform vec2 sun;
uniform float radius;
uniform float clock;
uniform float kilometres;
uniform bool chart;
uniform int layer;
float hash(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
vec3 geo(vec2 ll){
    return vec3(sin(ll.x)*cos(ll.y),sin(ll.y),cos(ll.x)*cos(ll.y));
}
float stars(vec2 p,float spacing,float fraction){
    vec2 u=p/spacing;
    vec2 cell=floor(u);
    float intensity=hash(cell);
    vec2 place=vec2(hash(cell-.211),hash(cell+7.441))*.8+.1;
    return smoothstep(fraction,1.,intensity)*(1.-smoothstep(.023,.154,length(fract(u)-place)*spacing*.066));
}
void fragment(){
    vec2 pixel=UV*screen_size;
    vec2 q=(pixel-centre)/radius;
    float r=length(q);
    float glow=exp(-6.7*max(0.,r-.98));
    vec3 col=vec3(.013,.033,.067)+vec3(.019,.049,.082)*max(0.,1.-r*.37);
    if(!chart){
        col+=vec3(.027,.173,.383)*glow;
        col+=vec3(.56,.74,.95)*(stars(pixel,13.,.85)*.49+stars(pixel,31.,.741)*.71);
        if(r<1.077){
            float edge=abs(1.-r);
            vec3 east=vec3(cos(axis.x),0.,-sin(axis.x));
            vec3 front=geo(axis);
            vec3 north=cross(front,east);
            vec3 pos=normalize(q.x*east-q.y*north+front*sqrt(max(0.,1.-r*r)));
            vec2 coord=vec2(.5+atan(pos.x,pos.z)/6.2831853,.5-asin(clamp(pos.y,-1.,1.))/3.14159265);
            float incidence=dot(geo(sun),pos);
            float day=smoothstep(-.237,.218,incidence);
            if(layer==1){day=1.;incidence=.76;}
            if(layer==2){day=0.;incidence=-.4;}
            vec3 land=texture(surface,coord).rgb;
            vec3 lit=texture(lights,coord).rgb;
            float sea=smoothstep(.021,.161,land.b-land.r);
            float diffuse=.79+.463*max(incidence,0.);
            land*=diffuse*vec3(1.064,1.08,1.095);
            land+=vec3(.012,.066,.146)*sea;
            float shine=pow(max(dot(reflect(-front,pos),geo(sun)),0.),43.);
            land+=vec3(.51,.562,.596)*shine*sea*.56;
            float light=max(max(lit.r,lit.g),lit.b);
            vec3 d=lit*vec3(1.46,1.235,.98)+vec3(.069,.069,.12)*land;
            d+=smoothstep(.153,.56,light)*vec3(.55,.29,.086);
            vec3 color=mix(d,land,day);
            float rim=pow(1.-sqrt(max(0.,1.-r*r)),2.45);
            color+=vec3(.194,.45,.953)*rim*(.35+.65*day);
            color+=vec3(.022,.055,.09)*day;
            float a=1.-smoothstep(1.-1.15/radius,1.+.7/radius,r);
            col=mix(col,color,a);
            col+=vec3(.286,.563,.834)*(.52+.47*day)*exp(-edge*130.);
        }
    }else{
        vec2 km=vec2(q.x,-q.y)*kilometres;
        vec2 loc=degrees(axis)+km/vec2(111.195*cos(axis.y),111.195);
        vec2 uv=vec2((loc.x+76.6)/4.38,(41.95-loc.y)/3.08);
        float land=texture(shores,uv).r;
        vec2 g=vec2(.00051,.00059);
        float border=abs(land-texture(shores,uv-g).r)+abs(land-texture(shores,uv+g).r);
        float city=exp(-length((loc-vec2(-74.04,40.731))*vec2(6.8,8.2)))+exp(-length((loc-vec2(-75.151,39.951))*vec2(8.3,9.7)));
        vec2 part=vec2(loc.x*.757,loc.y)*111.195;
        vec2 street=mat2(vec2(.872,.489),vec2(-.489,.872))*part/vec2(.59,.312);
        vec2 d=abs(fract(street)-.5);
        float roads=(1.-smoothstep(.054,.111,min(d.x,d.y)))*(1.-smoothstep(22.,78.,kilometres));
        vec3 forest=mix(vec3(.076,.176,.189),vec3(.206,.341,.349),min(1.,city*1.88));
        forest+=.049*roads*smoothstep(.08,.5,city);
        vec3 water=vec3(.023,.063,.128)+vec3(.012,.036,.068)*clamp(loc.y-39.44,.0,1.);
        col=mix(water,forest,land);
        col+=vec3(.107,.225,.246)*min(1.,border);
        vec2 grid=abs(fract(loc*(kilometres<26.?10.:2.)+.5)-.5);
        col+=vec3(.019,.032,.043)*(1.-smoothstep(.002,.007,min(grid.x,grid.y)));
        col*=1.-.35*smoothstep(.72,1.92,r);
    }
    COLOR=vec4(col,1.);
}
