shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 paint:source_color;
uniform vec3 rim:source_color;
uniform vec3 top:source_color;
uniform vec3 sun_tint:source_color;
uniform vec3 sun_dir;
uniform float day=1.;
varying vec3 p;
varying vec3 world_n;
void vertex(){
    p=VERTEX;
    world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float stripe(float z,float w){
    return 1.-smoothstep(w,w+max(.0003,fwidth(z)),abs(z));
}
void fragment(){
    vec3 n=normalize(world_n);
    vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
    vec3 reflected=reflect(-v,n);
    float ang=atan(p.y,p.x+.00001);
    float part=COLOR.r;
    float fres=pow(1.-abs(dot(n,v)),3.);
    float bright=pow(max(0.,dot(reflected,sun_dir)),124.);
    float zenith=max(0.,reflected.y);
    vec3 sky=mix(rim,top,smoothstep(.0,.89,zenith));
    vec3 ground=mix(vec3(.155,.158,.172),vec3(.43,.406,.365),smoothstep(-.55,.0,reflected.y));
    if(!OUTPUT_IS_SRGB) ground=pow(ground,vec3(2.2));
    float horizon=smoothstep(-.093,.086,reflected.y);
    vec3 environment=mix(ground,sky,horizon)+sun_tint*bright*.9;
    float direct=max(0.,dot(n,sun_dir));
    float seams=stripe(p.z+1.355,.002)+stripe(p.z+.23,.002)+stripe(p.z-.384,.002);
    float band=ang*2.546479;
    float join=abs(fract(band)-.5);
    float seamfade=1.-smoothstep(.003,.036,fwidth(band));
    float y=clamp(.5+.5*n.y,0.,1.);
    vec3 rgb;
    if(part<.092){
        vec3 diffuse=mix(vec3(.35,.32,.3),vec3(.74,.8,.9),y);
        rgb=paint*(diffuse+sun_tint*direct*.58)*(1.-seams*.39);
        rgb+=environment*(.062+.38*fres)+sun_tint*bright*.31;
        float hatch=stripe(join,.004)*seamfade;
        rgb*=1.-.23*hatch;
        rgb*=1.-.45*smoothstep(.8,1.,n.y)*smoothstep(-1.2,-.45,p.z);
    }else if(part<.29){
        // Brushed aluminium wrapped around the compound curvature of the inlet.
        float brushing=(.013*sin(p.z*737.)+.009*cos(p.z*1289.))*(1.-smoothstep(.001,.007,fwidth(p.z)));
        rgb=environment*.71+vec3(.23,.254,.284)*(.51+.62*y)+sun_tint*direct*.14+brushing;
        float join_line=stripe(join,.0022)*seamfade;
        float screw=length(vec2((fract(ang*18.46)-.5)*.052,p.z+1.381));
        rgb*=1.-.27*join_line-.46*stripe(screw,.0026)*seamfade;
        rgb*=.73+.27*smoothstep(-1.0,-.18,n.z);
    }else if(part<.5){
        float lumen=1.-smoothstep(-1.36,-1.11,p.z);
        float grille=sin(ang*367.)*sin(p.z*422.)*(1.-smoothstep(.001,.01,fwidth(p.z)));
        rgb=vec3(.183,.206,.226)*(.45+.44*lumen+.122*n.y+.067*grille);
        rgb*=1.-.39*stripe(p.z+1.113,.003)-.24*stripe(join,.005);
    }else if(part<.72){
        rgb=(environment*.39+vec3(.164,.156,.148)+sun_tint*direct*.178);
        rgb*=.8+.2*smoothstep(.6,1.32,p.z);
    }else{
        float fins=.115+.052*cos(ang*96.)+.02*sin(p.z*88.);
        rgb=vec3(.81,.85,.93)*fins;
    }
    rgb*=.23+.77*day;
    ALBEDO=max(vec3(.0),rgb);
}
