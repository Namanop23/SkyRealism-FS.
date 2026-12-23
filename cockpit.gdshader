shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled;
uniform float daylight=1.;
uniform float power=1.;
uniform float dusk=0.;
uniform float side=0.;
uniform float flood=0.;
varying vec3 n;
varying vec3 position;
void vertex(){
    // Work in camera space so panel details survive long route shifts.
    vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
    position=eye.xyz;
    n=normalize(mat3(MODELVIEW_MATRIX)*NORMAL);
    POSITION=PROJECTION_MATRIX*eye;
}
float grain(vec2 p){
    return fract(52.982*fract(dot(p,vec2(.06711,.0058388))));
}
void fragment(){
    vec3 nn=normalize(n);
    vec3 v=normalize(-position);
    vec3 light=normalize(vec3(-.61+side*.56,.84,.52));
    vec3 half_v=normalize(light+v);
    float slope=clamp(dot(nn,light),0.,1.);
    float spec=pow(max(dot(half_v,nn),0.),32.);
    float fres=pow(1.-abs(dot(nn,v)),3.);
    float noise=grain(FRAGCOORD.xy);
    vec3 base=COLOR.rgb*(.964+.072*noise);
    float highlight=clamp(nn.y,0.,1.);
    vec3 sky=mix(vec3(.76,.87,1.),vec3(1.,.817,.652),dusk);
    float lateral=smoothstep(-.9,.66,position.x);
    float shadow=.68+.32*smoothstep(-.98,-.44,position.z);
    float sun=daylight*(.44+.53*slope+.2*highlight);
    vec3 fill=vec3(.123,.158,.23)+daylight*mix(vec3(.217,.24,.315),vec3(.095,.11,.14),lateral);
    vec3 light_strip=vec3(.98,.55,.238)*(.36*power+.56*flood)*(1.-daylight*.91);
    vec3 material=base*(fill+sun*sky*shadow+light_strip);
    material+=sky*(.21*spec+.058*fres+.036*highlight)*(.18+.82*daylight);
    material+=vec3(.002,.009,.012)*power;
    ALBEDO=OUTPUT_IS_SRGB?material:pow(max(vec3(0.),material),vec3(2.2));
}
