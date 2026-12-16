shader_type spatial;
render_mode cull_disabled;
uniform sampler2D shade : filter_linear, repeat_disable;
uniform float detail=1.;
uniform float dusk=0.;
float hash(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float noise(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
    vec2 p=(UV-.5)*84.;
    vec2 q=p+vec2(0.,2.);
    float d=length(q);
    float lane=min(abs(p.x)-mix(4.86,2.78,smoothstep(10.,21.,-p.y)),abs(p.y-2.)-2.45);
    lane=min(lane,min(abs(p.y+18.)-1.89,abs(p.y-16.)-1.85));
    lane=min(lane,min(abs(p.x+19.),abs(p.x-17.))-1.64);
    lane=min(lane,d-9.13);
    // Warm cobblestone apron under the Fruit Bazaar stalls (x: 4.5..10.8, z: 0.6..12.6)
    vec2 baz=abs(p-vec2(7.6,6.6))-vec2(3.15,6.0);
    float baz_d=length(max(baz,0.))+min(max(baz.x,baz.y),0.);
    lane=min(lane,baz_d);
    // Cozy stone path skirting the east & south bank of Lotus Pond (-18, 10)
    float pond_ring=length(p-vec2(-16.0,11.6))-4.35;
    lane=min(lane,pond_ring);
    // Round the paved approach into the borders of the two new lawns.
    float lawn=length((p-vec2(14.,8.))*vec2(.83,1.));
    float bower=length((p-vec2(-9.,11.))*vec2(.79,1.));
    lane=max(lane,3.46-lawn);
    lane=max(lane,2.31-bower);
    if (lane>.45 || length(p)>36.) discard;
    vec2 t=p/vec2(.586,.364);
    float n=noise(p*1.87);
    float fleck=detail>.5?noise(p*39.):.5;
    vec3 tint=vec3(.801,.671,.61);
    if(d<8.52) {
        float r=floor(d*2.59);
        t=vec2((atan(q.y,q.x)/6.283185+.5)*floor(2.+r*4.41),d*2.59);
        tint=mod(r+1.,5.)<1.?vec3(.799,.423,.326):vec3(.952,.776,.623);
        if(r==8. || r==18. || r==21.) tint=vec3(1.,.902,.69);
    } else if(lane>-.17) {
        t=vec2((abs(p.x)>4. && abs(p.x)<5.)?p.y:p.x,lane)/vec2(.76,.316);
        tint=vec3(.985,.831,.663);
    } else {
        t+=vec2(n*.162,.082*sin(t.x*.82)+n*.051);
    }
    t.x+=mod(floor(t.y),2.)*.5;
    vec2 cell=floor(t);
    vec2 local=fract(t)-.5;
    float block=hash(cell);
    vec2 jitter=vec2(block-.5,hash(cell+41.)-.5);
    local+=jitter*.035;
    vec2 a=abs(local)-vec2(.336,.261);
    float edge=length(max(a,0.)*vec2(1.32,1.))+.017*(n-.5)+.012*(fleck-.5);
    float aa=min(.112,max(.009,fwidth(edge)));
    float seam=smoothstep(.209-aa,.235+aa,edge);
    vec3 col=mix(tint,vec3(.565,.527,.628),block*(d>8.52?.61:.31));
    col+=.12*jitter.y+.056*(n-.5)+.069*(fleck-.5);
    col+=.087*smoothstep(.122,.202,edge)-.083*local.y;
    vec3 mortar=mix(vec3(.429,.314,.291),vec3(.437,.529,.255),smoothstep(.55,.86,n)*smoothstep(-.89,-.19,lane));
    col=mix(col,mortar,seam*.91);
    float occ=texture(shade,UV).r;
    col*=mix(vec3(.49,.44,.55),vec3(1.),occ);
    col*=.865+.102*noise(p*.389);
    NORMAL=normalize(NORMAL+vec3(local.x,-local.y,0.)*smoothstep(.105,.196,edge)*(.19-seam*.16));
    // Two engraved brass rails and diamond studs lead from the gate to the fountain.
    float band=abs(abs(p.x)-3.49);
    float near_gate=smoothstep(6.9,7.6,p.y)*(1.-smoothstep(24.5,25.,p.y));
    float rail=1.-smoothstep(.026,.058,abs(band-.105));
    float jewel=1.-smoothstep(.149,.192,band+abs(mod(p.y,1.96)-.98));
    float ribbon=near_gate*max(rail*.67,jewel);
    float rim=1.-smoothstep(.032,.075,abs(d-5.69));
    float brass=max(ribbon,rim);
    col=mix(col,vec3(.99,.601,.185),brass*.78);
    EMISSION=vec3(1.,.52,.105)*brass*dusk*(.28+.22*sin(TIME*1.4-p.y*.42));
    ALBEDO=col;
    ROUGHNESS=.859;
}
