shader_type sky;
uniform float night=0.;
float rnd(vec2 p) {
    vec3 v=fract(p.xyx*vec3(.1331,.1199,.1033));
    v+=dot(v,v.yzx+31.32);
    return fract((v.x+v.y)*v.z);
}
float smooth_noise(vec2 p) {
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(rnd(i),rnd(i+vec2(1.,0.)),f.x),mix(rnd(i+vec2(0.,1.)),rnd(i+1.),f.x),f.y);
}
void sky(){
    float y=max(0.,EYEDIR.y);
    vec2 uv=EYEDIR.xz/(y+.06);
    float a=pow(y,.57);
    vec3 day=mix(vec3(.885,.961,1.),vec3(.123,.46,.988),min(1.,a*1.69));
    vec3 dark=mix(vec3(.48,.36,.687),vec3(.047,.103,.302),min(1.,a*1.83));
    vec2 star_uv=uv*28.;
    float star=1.-smoothstep(.025,.109,length(fract(star_uv)-.5));
    dark+=vec3(.86,.93,1.)*star*step(.963,rnd(floor(star_uv)))*smoothstep(.08,.3,y);
    vec2 p=uv*1.35;
    float cloud=smooth_noise(p)*.52+smooth_noise(p*2.6)*.245+smooth_noise(p*6.)*.165+smooth_noise(p*16.)*.07;
    vec3 cloud_color=mix(vec3(.75,.854,.97),vec3(1.28,1.29,1.31),smoothstep(.534,.691,cloud));
    COLOR=mix(mix(day,dark,night),mix(cloud_color,vec3(.29,.3,.58),night),smoothstep(.552,.64,cloud)*smoothstep(.06,.19,y));
}
