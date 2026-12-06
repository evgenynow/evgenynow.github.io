shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
void fragment(){
vec3 c=texture(screen_tex,SCREEN_UV).rgb;
float l=dot(c,vec3(0.2126,0.7152,0.0722));
c=mix(vec3(l),c,1.12);
c=pow(max(c,vec3(0.0)),vec3(0.94));
float v=1.0-smoothstep(0.35,0.85,length(SCREEN_UV-0.5))*0.16;
COLOR=vec4(c*v,1.0);
}