shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;
uniform float daylight=1.;
uniform float power=1.;
uniform float dusk=0.;
uniform float side=0.;
uniform mat4 shell_from_view;
uniform vec3 sunlight;
uniform float cloud;
varying vec3 shell;
uniform float flood=0.;
varying vec3 n;
varying vec3 position;
void vertex(){
    // Work in camera space so panel details survive long route shifts.
    vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
    position=eye.xyz;
    shell=(shell_from_view*eye).xyz;
    n=normalize(mat3(MODELVIEW_MATRIX)*NORMAL);
    POSITION=PROJECTION_MATRIX*eye;
}
float grain(vec2 p){
    return fract(52.982*fract(dot(p,vec2(.06711,.0058388))));
}
void fragment(){
    vec3 nn=normalize(mat3(shell_from_view)*n);
    vec3 v=normalize(mat3(shell_from_view)*(-position));
    vec3 light=normalize(vec3(-.61+side*.56,.84,.52));
    vec3 half_v=normalize(light+v);
    float slope=clamp(dot(nn,light),0.,1.);
    float spec=pow(max(dot(half_v,nn),0.),32.);
    float fres=pow(1.-clamp(abs(dot(nn,v)),0.,1.),3.);
    float noise=mix(grain(floor((shell.xy+shell.z*vec2(1.2,.91))*1197.)),grain(FRAGCOORD.xy),.28);
    vec3 base=COLOR.rgb*(.964+.072*noise);
    float highlight=clamp(nn.y,0.,1.);
    vec3 sky=mix(vec3(.76,.87,1.),vec3(1.,.817,.652),dusk);
    float lateral=smoothstep(-.9,.66,shell.x);
    float lip=exp(-abs(shell.y+.171)*23.)*smoothstep(.7,.9,-shell.z);
    float shadow=(.69+.31*smoothstep(-.98,-.44,shell.z))*(1.-.60*lip);
    float height=smoothstep(-.82,.135,shell.y);
    vec3 aperture=shell+sunlight*max(0.,.244-shell.y)/max(.102,sunlight.y);
    float shade=smoothstep(.058,.105,abs(aperture.x-.514))*smoothstep(.048,.118,abs(abs(aperture.x-.514)-1.08));
    float glazing=max(1.-smoothstep(-1.14,-.74,aperture.z),smoothstep(1.21,1.62,abs(aperture.x-.514)));
    float exposure=shade*glazing*(1.-cloud)*daylight*smoothstep(-.04,.166,sunlight.y);
    float beam=max(0.,dot(nn,sunlight))*exposure;
    vec3 gold=mix(vec3(1.06,.968,.787),vec3(1.22,.671,.298),dusk);
    float sun=daylight*(.44+.53*slope+.2*highlight);
    vec3 fill=vec3(.123,.158,.23)+daylight*mix(vec3(.217,.24,.315),vec3(.095,.11,.14),lateral);
    vec3 light_strip=vec3(.98,.55,.238)*(.36*power+.56*flood)*(1.-daylight*.91);
    vec3 material=base*(fill+sun*sky*shadow+light_strip);
    material+=sky*(.21*spec+.058*fres+.036*highlight)*(.18+.82*daylight);
    material*=.73+.34*height;
    material+=gold*(beam*base*.874+exposure*pow(max(0.,dot(reflect(-sunlight,nn),v)),39.)*.205);
    float spill=exp(-abs(shell.y+.355)*10.-abs(shell.z+.89)*13.);
    material+=vec3(.022,.073,.092)*spill*power+vec3(.005,.008,.014)*power;
    material+=vec3(1.,.577,.24)*lip*.099*power*(1.-daylight);
    ALBEDO=OUTPUT_IS_SRGB?material:pow(max(vec3(0.),material),vec3(2.2));
}
