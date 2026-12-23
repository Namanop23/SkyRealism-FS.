shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float shift;
uniform float distance_m;
uniform float night;
uniform float snow;
varying vec3 p;
varying float coast;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    p.z-=shift;
    float inner=min(-p.z,distance_m+p.z);
    coast=smoothstep(6600.,12200.,inner);
    float wave=(sin(p.x*.00026)+cos(p.z*.0004))*21.+cos(dot(p.xz,vec2(.000533,.000821)))*9.;
    VERTEX.y=-48.+(74.+wave)*coast;
}
float random_lot(vec2 xy){
    vec3 v=fract(xy.xyx*vec3(.1031,.1030,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
void fragment(){
    vec2 a=mat2(vec2(.92,.392),vec2(-.392,.92))*p.xz;
    vec2 uv=a*.00044;
    float n=texture(grain,uv).r;
    float t=texture(grain,uv*.291).r;
    float wood=texture(grain,uv*13.).r;
    vec2 cell=a/vec2(422.,336.);
    vec2 edge=abs(fract(cell)-.5);
    float field=texture(grain,floor(cell)*.133).r;
    float line=1.-smoothstep(.006,.017,.5-max(edge.x,edge.y));
    vec3 green=mix(vec3(.103,.203,.155),vec3(.409,.465,.266),n);
    vec3 farm=mix(vec3(.192,.271,.14),vec3(.701,.621,.369),field);
    vec3 color=mix(farm,green,smoothstep(.27,.57,t+.35*(n-.42)));
    color*=.74+.29*wood+.181*field;
    float urban=smoothstep(.433,.647,n*.57+(1.-t)*.513);
    // Neighbourhoods with different street grids and roof pitches.
    vec2 streets=a+49.*sin(a.yx*.0019)+143.*cos(a.yx*.00066);
    vec2 block=streets/vec2(112.,154.);
    vec2 yard=fract(block);
    vec2 tol=clamp(fwidth(block)*.5,vec2(.002),vec2(.26));
    vec2 inward=min(yard,1.-yard);
    vec2 road=1.-smoothstep(vec2(.047,.032)-tol,vec2(.047,.032)+tol,inward);
    float local=max(road.x,road.y);
    vec2 lot=block*vec2(4.,6.);
    float roof=random_lot(floor(lot));
    float ward=random_lot(floor(block));
    vec2 inset=abs(fract(lot)-.5);
    float house=(1.-smoothstep(.235,.42,max(inset.x,inset.y)))*smoothstep(.06,.21,roof);
    float shade=1.-smoothstep(.29,.42,length(fract(lot+.083)-.5));
    vec3 tile=mix(vec3(.334,.312,.288),vec3(.72,.69,.678),roof);
    vec3 suburb=mix(green*(.712+.46*ward),tile,house);
    suburb*=1.-.422*shade*(1.-house);
    suburb=mix(suburb,vec3(.402,.407,.408)*(.76+.42*wood),local);
    color=mix(color,suburb*(.847+.35*wood),urban);
    float motorway=abs(p.x-1280.*sin(.000147*p.z)-2370.+196.*cos(.000937*p.z));
    float blur=clamp(fwidth(motorway),2.,27.);
    float cars=1.-smoothstep(11.,19.+blur,abs(motorway-19.));
    color=mix(color,vec3(.35,.369,.373),cars*.88);
    color=mix(color,vec3(.81,.84,.828),snow*.88);
    color=mix(color,vec3(.4,.396,.39),line*.8);
    float river=abs(p.x-3900.*sin(p.z*.000249)-1800.*cos(p.z*.000361)+171.*sin(p.z*.00173));
    vec3 estuary=mix(vec3(.063,.143,.209),vec3(.23,.361,.406),wood*.25+n*.43+t*.32);
    color=mix(estuary,color,max(cars,smoothstep(267.,321.,river)));
    float cloud=texture(grain,p.xz*.000032+vec2(.014,.028)).r;
    color*=.79+.21*smoothstep(.36,.545,cloud);
    ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
    ROUGHNESS=river<264.?.2:.94;
    EMISSION=vec3(1.,.544,.255)*night*((line*.52+local*.45+.32*step(.594,roof)*house)*urban*smoothstep(278.,304.,river)+.52*cars);
}
