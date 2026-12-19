shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 at;
void vertex(){
    at = VERTEX;
}
void fragment(){
    float seed = UV2.x;
    float distance_m = length(at);
    vec3 neon = seed < .29 ? vec3(.09,.86,1.) : seed < .58 ? vec3(1.,.075,.52) : vec3(.61,.21,1.);
    vec2 grid = UV/vec2(2.35,3.85);
    vec2 pane = abs(fract(grid)-.5);
    float room = fract(sin(dot(floor(grid),vec2(47.3,71.2))+seed*95.)*1742.3);
    vec3 base = mix(vec3(.042,.028,.115),vec3(.15,.095,.24),seed);
    vec3 light = mix(vec3(.33,.54,.89),vec3(1.,.62,.37),step(.73,room));
    float window = (1.-smoothstep(.31,.37,pane.x))*(1.-smoothstep(.25,.3,pane.y));
    base += window*(light*pow(room,5.)*.85-vec3(.022));
    float edge = min(UV.x,UV2.y-UV.x);
    float rail = abs(edge-.68);
    float pitch = 12.+floor(5.*seed)*4.;
    float deck = abs(mod(UV.y-1.1+pitch*.5,pitch)-pitch*.5);
    float d = min(rail,deck);
    float pulse = pow(max(0.,cos(.116*at.y-TIME*1.28+seed*31.)),12.);
    base += neon*(.38*exp(-d*1.2)+1.15*(1.-smoothstep(.065,.155+min(.28,fwidth(d)),d)))*(.72+.38*pulse);
    if(UV2.y < 0.) base = vec3(.065,.055,.14);
    ALBEDO = mix(base,vec3(.18,.115,.28),1.-exp(-distance_m*.0027));
}
