shader_type spatial;
render_mode diffuse_burley;
uniform vec4 tint : source_color = vec4(0.3,0.3,0.3,1.0);
uniform float wetness = 0.0;
varying vec3 world_pos;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
vec2 p=world_pos.xz+world_pos.xy*0.71;
float grain=noise(p*95.0);
float stains=noise(p*2.7)*0.65+noise(p*12.0)*0.35;
float brush=noise(p*vec2(8.0,45.0));
ALBEDO=tint.rgb*(0.62+0.38*stains+0.18*grain+0.12*brush);
ROUGHNESS=mix(0.94,0.19,wetness*stains);
SPECULAR=0.35+wetness*0.3;
}