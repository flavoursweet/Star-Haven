shader_type spatial;
render_mode cull_disabled;
uniform bool stream=false;
uniform float dusk=0.;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    float rad=length(p.xz);
    float wave=.055*sin(p.x*5.2+TIME*1.1)+.048*cos(p.z*6.8-TIME*.65)+.038*sin(p.x*3.4-p.z*11.+TIME*.9);
    float ripple=sin((rad+wave)*12.-TIME*1.9)*.6+.4*cos(p.x*11.+p.z*7.+TIME*2.0);
    float flow=sin(UV.y*29.-TIME*6.+sin(UV.x*17.)*.41);
    float glint=pow(.5+.5*(stream?flow:ripple),7.);
    float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.2);
    vec3 deep_day=vec3(.085,.49,.69);
    vec3 shallow_day=vec3(.24,.79,.76);
    vec3 deep_night=vec3(.07,.22,.48);
    vec3 shallow_night=vec3(.14,.42,.58);
    float shore=smoothstep(1.3,3.35,rad);
    vec3 base_col=mix(mix(deep_day,shallow_day,shore),mix(deep_night,shallow_night,shore),dusk);
    vec3 col=mix(base_col,vec3(.78,.97,1.),.12+rim*.42+glint*.28);
    if(stream) {
        col+=.12;
    } else {
        float shore_foam=smoothstep(3.05,3.45,rad+wave*1.4);
        col=mix(col,vec3(.88,.98,.96),shore_foam*.42);
    }
    ALBEDO=col;
    EMISSION=col*(stream?.30:.11)+vec3(.12,.22,.26)*glint+vec3(.22,.16,.05)*dusk*glint*.55;
    ROUGHNESS=.20;
    SPECULAR=.76;
}
