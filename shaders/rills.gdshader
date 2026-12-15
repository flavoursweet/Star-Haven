shader_type spatial;
render_mode cull_disabled;
uniform bool stream=false;
uniform float dusk=0.;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    float wave=.072*sin(p.x*6.41+TIME)+.054*cos(p.z*8.-TIME*.47)+.051*sin(p.x*4.-p.z*14.+TIME);
    float ripple=sin((length(p.xz)+wave)*15.-TIME*2.3)*.62+.38*cos(p.x*14.+p.z*8.+TIME*2.4);
    float flow=sin(UV.y*29.-TIME*6.+sin(UV.x*17.)*.41);
    float glint=pow(.5+.5*(stream?flow:ripple),6.);
    float rim=pow(1.-abs(dot(NORMAL,VIEW)),2.);
    vec3 deep=mix(vec3(.057,.587,.772),vec3(.093,.266,.564),dusk);
    vec3 col=mix(deep,vec3(.617,.968,1.),.18+rim*.57+glint*.25);
    if(stream)col+=.123;
    else col*=.76+.16*length(p.xz)+wave;
    ALBEDO=col;
    EMISSION=col*(stream?.31:.138)+vec3(.07,.169,.213)*glint;
    ROUGHNESS=.24;
    SPECULAR=.72;
}
