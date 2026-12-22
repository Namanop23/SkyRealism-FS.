shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec3 origin;
uniform vec3 shape=vec3(2.,38.,36.);
uniform vec2 bearing;
uniform float wet;
uniform float night;
uniform float snow;
uniform vec3 haze:source_color;
uniform vec3 blue:source_color;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    vec2 uv=p.xz;
    float n=texture(grain,uv*.067).r;
    float m=texture(grain,uv*vec2(.58,.006)).r;
    float rubber=smoothstep(.23,.65,m)*(1.-smoothstep(.4,3.6,abs(abs(uv.x)-4.1)))*(1.-smoothstep(260.,888.,abs(abs(uv.y)-1150.)));
    float aggregate=texture(grain,uv*.96).r;
    float patches=smoothstep(.33,.7,texture(grain,uv*.012).r);
    vec2 joint=abs(fract(uv/vec2(6.,10.))-.5);
    vec2 lines=smoothstep(vec2(.493)-fwidth(uv)*.016,vec2(.5),joint);
    float seams=max(lines.x,lines.y)*(1.-smoothstep(26.,134.,distance(CAMERA_POSITION_WORLD,p)));
    vec3 pavement=mix(vec3(.237,.244,.253),vec3(.46,.45,.432),smoothstep(34.,50.,abs(p.x)));
    pavement*=.644+n*.245+.13*m-.38*rubber+.214*aggregate+.083*patches-.21*seams;
    float aggregate2=texture(grain,uv*vec2(.32,1.27)).r;
    pavement*=.843+.23*aggregate2+.083*patches;
    float groove=sin(p.z*67.)*(1.-smoothstep(.023,.087,fwidth(p.z)));
    pavement*=1.+.061*groove;
    // A low-frequency contact shade keeps the parked jet grounded without
    // requiring a second shadow map. The directional light casts moving shadows.
    if(origin.y<22. && length(uv-origin.xz)<shape.y){
        vec2 v0=uv-origin.xz;
        vec2 local=vec2(dot(v0,bearing),dot(v0,vec2(-bearing.y,bearing.x)));
        vec2 body=local/vec2(shape.x*1.61,shape.y*.409);
        vec2 engine=(abs(local)-vec2(shape.z*.177,shape.y*.062))/(shape.x*1.23);
        vec2 wing=vec2(local.x,local.y-.35*abs(local.x))/(shape.z*vec2(.355,.116));
        float contact=.55*exp(-dot(body,body))+.42*exp(-dot(engine,engine))+.26*exp(-dot(wing,wing));
        pavement*=1.-clamp(contact,.0,.73)*(1.-smoothstep(6.,21.,origin.y));
    }
    float damp=wet*smoothstep(.12,.76,patches*.55+n*.45);
    vec3 v=normalize(CAMERA_POSITION_WORLD-p);
    float fres=pow(max(0.,1.-v.y),4.);
    ALBEDO=mix(pavement*(1.-.47*damp),vec3(.8,.83,.86),snow*smoothstep(9.,29.,abs(uv.x))*.73);
    if(!OUTPUT_IS_SRGB){ALBEDO=pow(ALBEDO,vec3(2.2));}
    EMISSION=mix(haze,blue,smoothstep(.06,.55,v.y))*fres*(.019+.31*damp);
    if(night>.02 && uv.x< -85.){
        vec2 togate=vec2(uv.x+308.,mod(uv.y+45.5,91.)-45.5);
        vec2 toedge=vec2(uv.x+224.,mod(abs(uv.y)+2.,82.)-41.);
        float pool=exp(-dot(togate,togate)*.0017)*.33+exp(-dot(toedge,toedge)*.0013)*.26;
        EMISSION+=vec3(1.,.783,.546)*night*(pool+pool*damp*.45);
    }
    ROUGHNESS=mix(.88+aggregate*.11,.125+n*.21,damp);
    SPECULAR=.23+damp*.55;
}
