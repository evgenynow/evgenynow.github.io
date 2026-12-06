shader_type spatial;
uniform vec4 tint : source_color = vec4(0.4,0.4,0.4,1.0);
void fragment(){
vec2 p=UV*vec2(180.0,100.0);
float a=sin(p.x*6.283185);
float b=sin(p.y*6.283185);
float weave=0.5+0.25*a+0.25*b;
ALBEDO=tint.rgb*(0.68+0.42*weave);
ROUGHNESS=0.96;
SPECULAR=0.15;
NORMAL_MAP=vec3(0.5+0.16*a,0.5+0.16*b,1.0);
NORMAL_MAP_DEPTH=0.65;
}