shader_type spatial;
render_mode cull_disabled;
uniform vec3 paint : source_color;
uniform vec3 belly : source_color;
uniform vec3 tail : source_color;
uniform vec3 accent : source_color;
uniform bool fin;
uniform bool aft;
uniform bool trim;
varying vec3 p;
void vertex(){p=VERTEX;}
float surround(vec2 pt, vec2 hw,float r){
    vec2 q=abs(pt)-hw+vec2(r);
    return length(max(q,vec2(0)))+min(max(q.x,q.y),0.)-r;
}
float stroke(float dist,float w,float aa){return 1.0-smoothstep(w-aa,w+aa,abs(dist));}
void fragment(){
    vec3 base=paint;
    float gloss=0.0;
    float aa=clamp(fwidth(p.y)*0.48+fwidth(p.z)*0.29,.002,.06);
    if(fin){
        float m=p.y-.405*(p.z-9.6);
        base=tail;
        if(abs(p.x)<2.0){
            float arc=length(vec2(p.z-19.35,(p.y-2.07)*.84));
            float band=stroke(arc-6.14,.20,aa)+stroke(arc-4.98,.058,aa);
            base=mix(base,accent,clamp(band,0.,1.));
            base=mix(base,mix(tail,accent,.35),stroke(arc-5.57,.24,aa));
            base*=1.-.13*stroke(p.y-7.48,.012,aa);
        }else{
            base=mix(base,accent,stroke(p.y-.48*p.z+.63,.087,aa));
        }
    }else{
        float h=p.y+.92-.07*max(p.z-9.75,0.);
        base=mix(belly,paint,smoothstep(-aa,aa,h));
        if(trim)base=mix(base,accent,stroke(h-.073,.063,aa));
        if(aft){
            float curve=p.z-14.61-.59*p.y-.14*p.y*p.y;
            base=mix(base,tail,smoothstep(-aa,aa,curve));
            base=mix(base,accent,stroke(curve+.04,.038,aa));
        }
        float seam=stroke(fract(p.z/2.244+.16)-.5,.002,aa*.35);
        base*=1.-.075*seam;
        vec3 frame=vec3(.27,.31,.35);
        vec3 pane=mix(vec3(.034,.059,.093),vec3(.14,.238,.316),smoothstep(-.1,.24,p.y-.222));
        if(abs(p.x)>1.34 && p.z>-15.14 && p.z<13.33){
            float door=min(abs(p.z+14.24),abs(p.z-12.17));
            float dd=surround(vec2(door,p.y+.06),vec2(.484,.988),.172);
            base=mix(base,frame,stroke(dd,.017,aa));
            base=mix(base,frame,stroke(max(abs(door-.16)-.108,abs(p.y+.095)-.038),.016,aa));
            float exit_d=abs(abs(p.z-.08)-.417);
            float ed=surround(vec2(exit_d,p.y-.09),vec2(.35,.657),.094);
            base=mix(base,frame,stroke(ed,.011,aa));
            float local_x=(fract((p.z-.076)/.824)-.5)*.824;
            bool end_door=door<.52;
            float d=surround(vec2(end_door?door:local_x,p.y-.213),end_door?vec2(.084,.122):vec2(.139,.204),end_door?.064:.117);
            if(end_door || (p.z>-13.51 && p.z<11.333)){
                base=mix(base,vec3(.39,.434,.46),stroke(d-.017,.023,aa));
                gloss=1.-smoothstep(-aa,aa,d);
                base=mix(base,pane,gloss);
            }
            if(p.x>0. && p.y<-.21){
                float hatch=surround(vec2(min(abs(p.z+9.8),abs(p.z-8.61)),p.y+1.076),vec2(.92,.526),.093);
                base=mix(base,frame,stroke(hatch,.013,aa));
            }
        }
        if(p.z<-15.0 && p.y>.12){
            float u=p.z+17.831-(p.y-.29)*.72;
            float width=abs(p.x);
            float low=.305+.04*width;
            float high=.967-.042*width;
            float d1=max(max(.047-width,width-.89),max(low-p.y,p.y-high));
            float d2=max(max(.976-width,u-1.14),max(low+.014-p.y,p.y-high+.035));
            float d3=max(max(1.225-u,u-1.818),max(.425-p.y,p.y-.868));
            float d=min(d1,min(d2,d3));
            d=max(d,p.z+15.411);
            base=mix(base,frame,stroke(d-.022,.027,aa));
            gloss=1.-smoothstep(-aa,aa,d);
            base=mix(base,mix(vec3(.032,.059,.089),vec3(.17,.233,.286),smoothstep(.31,.943,p.y)),gloss);
        }
        base*=1.-.16*stroke(p.z+17.816+.284*p.y,.013,aa)*(1.-smoothstep(.14,.54,p.y));
    }
    ALBEDO=base;
    ROUGHNESS=mix(.295,.119,gloss);
    METALLIC=.13+.227*gloss;
    SPECULAR=.42;
}
