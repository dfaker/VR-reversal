//!PARAM VIEW
//!TYPE DYNAMIC int
//!MINIMUM 0
//!MAXIMUM 1296072000
648054000
//!PARAM ROLL
//!TYPE float
//!MINIMUM -180.0
//!MAXIMUM 180.0
0.0
//!PARAM FOV
//!TYPE float
//!MINIMUM 30.0
//!MAXIMUM 150.0
110.0
//!PARAM EYE
//!TYPE int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM STEREO_TB
//!TYPE int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM INPUT_FOV
//!TYPE int
//!MINIMUM 90
//!MAXIMUM 360
180
//!PARAM INPUT_PROJ
//!TYPE int
//!MINIMUM 0
//!MAXIMUM 5
0
//!PARAM OUTPUT_PROJ
//!TYPE int
//!MINIMUM 0
//!MAXIMUM 1
0
//!PARAM OUTPUT_MODE
//!TYPE int
//!MINIMUM 0
//!MAXIMUM 5
0
//!PARAM QUALITY
//!TYPE int
//!MINIMUM 1
//!MAXIMUM 20
1
//!HOOK MAIN
//!BIND HOOKED
//!WIDTH QUALITY 192 *
//!HEIGHT QUALITY 108 *
//!DESC VR-Reversal GPU projection
const float PI = 3.14159265358979323846;
vec3 make_ray(vec2 p) {
    float aspect=target_size.x/target_size.y;
    if (OUTPUT_PROJ==1) {
        vec2 q=(p-.5)*2.0; q.x*=aspect;
        float r=length(q); float theta=2.0*atan(r);
        return normalize(vec3(r<0.00001?0.0:q.x/r*sin(theta), r<0.00001?0.0:q.y/r*sin(theta), cos(theta)));
    }
    float th=tan(radians(FOV)*.5);
    return normalize(vec3((2.0*p.x-1.0)*th,(1.0-2.0*p.y)*th/aspect,1.0));
}
vec2 source_uv(vec3 ray,int eye) {
    float lon=atan(ray.x,ray.z); float lat=asin(clamp(ray.y,-1.0,1.0));
    float hf=radians(float(INPUT_FOV))*.5;
    if (INPUT_PROJ==0) { // half/full equirectangular, selected by INPUT_FOV
        if(abs(lon)>hf || abs(lat)>PI*.5) return vec2(-1.0);
        lon=lon/hf; lat=lat/(PI*.5);
    } else if(INPUT_PROJ==1) { // equirectangular
        lon=lon/PI; lat=lat/(PI*.5);
    } else if(INPUT_PROJ==2) { // equidistant fisheye
        float a=acos(clamp(ray.z,-1.0,1.0)); float rr=a/PI;
        float xy=max(length(ray.xy),0.00001); return vec2(.5+ray.x/xy*rr,.5-ray.y/xy*rr);
    } else if(INPUT_PROJ==3) { // Pannini-like cylindrical mapping
        float d=1.0; float den=d+cos(lon); lon=atan(sin(lon),den); lat=atan(tan(lat),den);
    } else if(INPUT_PROJ==4) { // cylindrical
        lat=tan(lat);
    } else { // stereographic
        float a=acos(clamp(ray.z,-1.0,1.0)); float rr=tan(a*.5); float xy=max(length(ray.xy),.00001);
        return vec2(.5+ray.x/xy*rr,.5-ray.y/xy*rr);
    }
    if(abs(lat)>1.0 || abs(lon)>1.0) return vec2(-1.0);
    if(STEREO_TB==0) return vec2(float(eye)*.5+.25+lon*.25,.5-lat*.5);
    return vec2(.5+lon*.5,float(eye)*.5+.25-lat*.25);
}
vec4 sample_eye(vec3 ray,int eye) {
    vec2 uv=source_uv(ray,eye);
    if(uv.x<0.0 || uv.x>1.0 || uv.y<0.0 || uv.y>1.0) return vec4(0.0,0.0,0.0,1.0);
    return HOOKED_tex(uv);
}
vec4 hook() {
    // Decode the atomically-updated yaw/pitch pair (0.01 degree precision).
    int yaw_i = VIEW / 36001;
    int pitch_i = VIEW - yaw_i * 36001;
    float YAW = float(yaw_i) * 0.01 - 180.0;
    float PITCH = float(pitch_i) * 0.01 - 180.0;
    vec2 p=HOOKED_pos;
    vec3 ray=make_ray(p);
    float cr=cos(radians(ROLL)),sr=sin(radians(ROLL)); ray.xy=mat2(cr,-sr,sr,cr)*ray.xy;
    float cp=cos(radians(PITCH)),sp=sin(radians(PITCH)); ray.yz=mat2(cp,-sp,sp,cp)*ray.yz;
    float cy=cos(radians(YAW)),sy=sin(radians(YAW)); ray.xz=mat2(cy,sy,-sy,cy)*ray.xz;
    if(OUTPUT_MODE==1 || OUTPUT_MODE==2) {
        vec2 ep=p; ep.x=fract(p.x*2.0);
        vec4 c=sample_eye(ray,p.x<.5?0:1);
        if(OUTPUT_MODE==2) c=sample_eye(ray,p.x<.5?0:1);
        return c;
    }
    vec4 left=sample_eye(ray,0); if(OUTPUT_MODE==0) return sample_eye(ray,EYE);
    vec4 right=sample_eye(ray,1);
    float l=dot(left.rgb,vec3(.299,.587,.114)); float r=dot(right.rgb,vec3(.299,.587,.114));
    if(OUTPUT_MODE==3) return vec4(l, r, r, 1.0);
    if(OUTPUT_MODE==4) return vec4(l, 0.0, r, 1.0);
    // Dubois-style red/cyan approximation (full matrix version is a future refinement).
    return vec4(left.r*.7+left.g*.3, right.g*.8+right.r*.2, right.b*.8+right.g*.2, 1.0);
}
