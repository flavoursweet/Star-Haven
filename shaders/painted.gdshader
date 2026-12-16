shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float dusk=0.;
uniform float breeze=0.;
uniform float detail=1.;
uniform float tint=0.;
uniform bool houses=false;
uniform bool room_windows=false;
uniform bool lamp=false;
varying vec3 pos;
varying vec3 world;
varying vec3 norm;
varying vec3 dye;
float rand2(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.103,.0973));
    v+=dot(v,v.yzx+33.33);
    return fract((v.x+v.y)*v.z);
}
float grain(vec2 p){
    vec2 i=floor(p),f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(rand2(i),rand2(i+vec2(1,0)),f.x),mix(rand2(i+vec2(0,1)),rand2(i+1.),f.x),f.y);
}
void vertex(){
    pos=VERTEX;
    world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    norm=NORMAL;
    dye=pow(max(COLOR.rgb,vec3(0.)),vec3(.66));
    if (breeze>0.) {
        float amp=breeze*smoothstep(.13,1.3,pos.y)*(.33+.67*smoothstep(1.7,4.,pos.y));
        VERTEX.x+=amp*(sin(TIME*1.73+world.z*.73+world.x*.4)+.27*cos(TIME*3.7+world.y*2.2));
        VERTEX.z+=.41*amp*sin(TIME*1.42+world.x*.8);
    }
}
void fragment(){
    vec3 col=dye;
    vec2 p=abs(norm.x)>.73?pos.zy:(abs(norm.y)>.73?pos.xz:pos.xy);
    float speckle=0.;
    float g=grain(p*2.2)-.5;
    if (detail>.5) speckle=grain(p*39.)-.5;
    bool wood=col.r>col.g*1.23 && col.g>col.b*.91 && col.r<.815;
    bool plaster=col.r>.81 && col.g>.59 && col.b>.37 && col.r>col.b+.10;
    bool gold=col.r>.91 && col.g>.43 && col.b<.37;
    bool glazing=houses || (room_windows && pos.z < -3.86 && abs(abs(pos.x)-2.05)<.8 && pos.y>1.58);
    bool glass=glazing && col.b>col.r*1.61 && col.b>col.g*1.17 && col.g<.4;
    if (wood) {
        vec2 u=vec2(p.x+sin(p.y*4.)*.016,p.y);
        if(abs(norm.y)>.55) u=u.yx;
        col+=.065*(grain(u*vec2(38.,2.1))-.5);
    }
    if (plaster && abs(norm.y)<.3 && breeze==0.) {
        vec2 brick=p*vec2(1.68,3.53);
        brick.x+=.5*mod(floor(brick.y),2.);
        vec2 edge=abs(fract(brick)-.5);
        float mortar=smoothstep(.454,.497,max(edge.x,edge.y))*.126;
        float wash=1.-smoothstep(.45,3.8,pos.y);
        float block=rand2(floor(brick));
        col+=vec3(.91,.68,.53)*((block-.51)*.129-mortar)*(.27+.73*wash);
        col*=1.-.10*wash;
    }
    float rim=pow(1.-abs(dot(NORMAL,VIEW)),3.);
    col*=.927+.11*g+.065*speckle;
    col*=mix(vec3(.75,.67,.72),vec3(1.),smoothstep(-.16,.64,pos.y));
    col=mix(col,col*vec3(.87,.95,1.09),tint*.24);
    if (breeze>0.) {
        float crown=smoothstep(.6,4.8,pos.y);
        col*=.95+.14*crown;
        col=mix(col,col*vec3(1.06,1.03,.97),crown*.32);
    }
    if(gold) col=mix(col,vec3(1.,.79,.34),.28);
    if(glass) {
        float stripe=smoothstep(.66,.72,fract(.81*p.x-.39*p.y));
        col=mix(col,vec3(.35,.67,.83),.22+stripe*.15);
        col=mix(col,vec3(.97,.56,.18),dusk*.64);
    }
    float gray=dot(col,vec3(.27,.56,.17));
    col=mix(vec3(gray),col,.88);
    ALBEDO=max(col,vec3(.01));
    ROUGHNESS=gold?.34:(glass?.26:.86);
    SPECULAR=gold?.89:.27;
    float soft_bounce=breeze>0.?.055*(1.-dusk):0.;
    EMISSION=col*(vec3(.17,.125,.102)*rim+vec3(soft_bounce))+vec3(.022,.019,.027)*(1.-dusk);
    if(lamp && pos.z<-.68 && pos.y>2.12 && pos.y<2.68 && col.r>.75) EMISSION+=vec3(1.,.711,.281)*(.19+2.48*dusk);
    if (glass) EMISSION+=vec3(1.,.583,.195)*dusk*(.63+.22*fract(pos.y*.91));
    if (gold) EMISSION+=vec3(1.,.63,.17)*(.034+dusk*.135);
}
