// Geometry-only diagnostic renderer for Linux without a display. No HUD,
// post-processing or dynamic shadows. Input: tests/geometry.gd (local fixture).
// tools/project_frames.sh supplies the six game atlases as binary RGB.
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <fstream>
#include <iostream>
#include <stdexcept>
#include <vector>

using namespace std;
namespace {
constexpr int W=1200, H=800, SS=2;
using V2=array<float,2>;
struct V {
    float x=0,y=0,z=0;
    V operator+(V a) const { return {x+a.x,y+a.y,z+a.z}; }
    V operator-(V a) const { return {x-a.x,y-a.y,z-a.z}; }
    V operator*(float s) const { return {x*s,y*s,z*s}; }
    V operator*(V s) const { return {x*s.x,y*s.y,z*s.z}; }
    float dot(V b) const { return x*b.x+y*b.y+z*b.z; }
    float len() const { return sqrt(dot(*this)); }
    V normalized() const { return *this*(1.f/max(.00001f,len())); }
};
struct Basis {
    V a,b,c,p;
    V apply(V u) const {return p+a*u.x+b*u.y+c*u.z;}
    V normal(V u) const {
        return (a*(u.x/max(.00001f,a.dot(a)))+b*(u.y/max(.00001f,b.dot(b)))+c*(u.z/max(.00001f,c.dot(c)))).normalized();
    }
    V local(V u) const {return {a.dot(u-p),b.dot(u-p),-c.dot(u-p)};}
};
float smooth(float l,float h,float x){
    x=clamp((x-l)/(h-l),0.f,1.f);
    return x*x*(3-2*x);
}
template<class T> T read(ifstream& in){
    T a{};
    if(!in.read(reinterpret_cast<char*>(&a),sizeof(T))) throw runtime_error("truncated stream");
    return a;
}
template<class T> vector<T> block(ifstream& in) {
    auto n=read<uint32_t>(in);
    if(n%sizeof(T)||n>100000000) throw runtime_error("invalid array");
    vector<T> a(n/sizeof(T));
    if(n && !in.read(reinterpret_cast<char*>(a.data()),n)) throw runtime_error("truncated array");
    return a;
}
struct Atlas {
    vector<unsigned char> data;
    int side;
    explicit Atlas(const string &name) {
        ifstream file(name+".rgb",ios::binary|ios::ate);
        if(!file) throw runtime_error("missing atlas: "+name);
        data.resize(file.tellg());
        file.seekg(0);
        file.read(reinterpret_cast<char*>(data.data()),data.size());
        side=round(sqrt(data.size()/3.0));
        if(data.size()!=size_t(side*side*3)) throw runtime_error("expected a square atlas");
    }
    V sample(float u,float v) const {
        auto i=3*(clamp(int(u*side),0,side-1)+side*clamp(int(v*side),0,side-1));
        return V{float(data[i]),float(data[i+1]),float(data[i+2])}*(1.f/255.f);
    }
};
struct Vertex {
    V screen,color;
    float u=0,v=0;
};
struct Target {
    array<Atlas,6> maps={Atlas("shops"),Atlas("signs"),Atlas("surfaces"),Atlas("crew"),Atlas("lot"),Atlas("neko")};
    vector<V> frame;
    vector<float> depth;
    Target():frame(SS*SS*W*H),depth(frame.size(),0) {
        for(int y=0;y<H*SS;y++){
            float t=float(y)/(H*SS);
            for(int x=0;x<W*SS;x++) frame[y*W*SS+x]=V{.44,.52,.71}*(1-t)+V{1,.81,.62}*t;
        }
    }
    void draw(Vertex a,Vertex b,Vertex c,int type) {
        const auto A=a.screen,B=b.screen,C=c.screen;
        if(min({A.z,B.z,C.z})<=0)return;
        int x0=max(0,int(floor(min({A.x,B.x,C.x}))));
        int y0=max(0,int(floor(min({A.y,B.y,C.y}))));
        int x1=min(W*SS-1,int(ceil(max({A.x,B.x,C.x}))));
        int y1=min(H*SS-1,int(ceil(max({A.y,B.y,C.y}))));
        if(x1<x0||y1<y0) return;
        float area=(B.y-C.y)*(A.x-C.x)+(C.x-B.x)*(A.y-C.y);
        if(abs(area)<1e-6) return;
        for(int y=y0;y<=y1;++y) for(int x=x0;x<=x1;++x) {
            float u=((B.y-C.y)*(x+.5f-C.x)+(C.x-B.x)*(y+.5f-C.y))/area;
            float v=((C.y-A.y)*(x+.5f-C.x)+(A.x-C.x)*(y+.5f-C.y))/area;
            float w=1-u-v;
            if(min({u,v,w})<-.00001f) continue;
            const auto idx=size_t(y*W*SS+x);
            float k=u*A.z+v*B.z+w*C.z;
            if(k<depth[idx])continue;
            u*=A.z/k;v*=B.z/k;w*=C.z/k;
            auto col=a.color*u+b.color*v+c.color*w;
            float tx=a.u*u+b.u*v+c.u*w, ty=a.v*u+b.v*v+c.v*w;
            if(type==5) {
                float amount=.55f*(1-smooth(.12f,.5f,hypot(tx-.5f,ty-.5f)));
                frame[idx]=frame[idx]*(1-amount);
                continue;
            }
            if(type==1 && tx>.001f) col=maps[3].sample(tx,ty)*1.1f;
            else if(type!=1 && type!=4 && tx>=0) {
                int band=clamp(int(tx+.0001f),0,5);
                if(band!=3) col=col*maps[band].sample(tx-floor(tx),ty);
            }
            float fog=clamp((1.f/k-14.f)/100.f,0.f,.67f);
            frame[idx]=col*(1-fog)+V{.92,.74,.64}*fog;
            depth[idx]=k;
        }
    }
    void save(const string &name){
        ofstream out(name,ios::binary);
        out<<"P6\n"<<W<<" "<<H<<"\n255\n";
        for(int y=0;y<H;y++) for(int x=0;x<W;x++){
            V col;
            for(int r=0;r<SS;r++)for(int s=0;s<SS;s++) col=col+frame[(SS*y+r)*W*SS+x*SS+s];
            for(float q:{col.x,col.y,col.z}) out.put(char(clamp(q*255.f/(SS*SS),0.f,255.f)));
        }
    }
};
void project(const string &path) {
    ifstream in(path+".scene",ios::binary);
    auto fov=read<float>(in);
    auto camera=read<Basis>(in);
    auto focus=read<V2>(in);
    auto n=read<unsigned>(in);
    Target target;
    float scale=.5f*H*SS/tan(fov*3.14159265f/360.f);
    V sun=V{.32f,.83f,.46f}.normalized();
    V delta={camera.p.x-focus[0],0,camera.p.z-focus[1]};
    auto toward=delta.normalized();
    const float distance=hypot(camera.p.y,delta.len());
    unsigned long count=0;
    for(unsigned node=0;node<n;node++){
        auto type=read<unsigned>(in);
        auto tint=read<V>(in);
        auto transform=read<Basis>(in);
        auto surfaces=read<unsigned>(in);
        while(surfaces--) {
            auto pos=block<V>(in);
            auto normals=block<V>(in);
            auto colors=block<array<float,4>>(in);
            auto uv=block<V2>(in);
            auto uv2=block<V2>(in);
            auto indices=block<uint32_t>(in);
            vector<Vertex> vertices(pos.size());
            for(size_t i=0;i<pos.size();i++) {
                V p=transform.apply(pos[i]);
                if(type==2 && !uv2.empty() && uv2.at(i)[0]>0) {
                    V d={uv2[i][0]-focus[0],0,uv2[i][1]-focus[1]};
                    float width=2.24f+(6.6f-2.24f)*smooth(8,41,distance);
                    float cut=smooth(1.05f,3.8f,d.dot(toward))*(1-smooth(width,width+3,abs(d.x*toward.z-d.z*toward.x)))*(1-.68f*smooth(41,67,distance));
                    float terrain=.32f*clamp(14.5f-abs(uv2[i][1]-41.f),0.f,9.f);
                    p.y=p.y*(1-cut)+(terrain+.076f*p.y)*cut;
                }
                V view=camera.local(p);
                auto &v=vertices[i];
                if(view.z<=.13f) continue;
                v.screen={W*SS*.5f+scale*view.x/view.z,H*SS*.5f-scale*view.y/view.z,1.f/view.z};
                if(!uv.empty()) {v.u=uv.at(i)[0];v.v=uv[i][1];}
                if(!colors.empty()){
                    auto col=colors.at(i);
                    tint={sqrt(max(0.f,col[0])),sqrt(max(0.f,col[1])),sqrt(max(0.f,col[2]))};
                }
                auto norm=normals.empty()?V{0,1,0}:transform.normal(normals.at(i));
                auto diffuse=max(0.f,norm.dot(sun));
                auto light=V{.70f,.70f,.82f}+V{.53f,.45f,.34f}*diffuse;
                v.color=type==4?tint:tint*light;
            }
            auto size=indices.empty()?vertices.size():indices.size();
            auto at=[&](size_t i){return vertices.at(indices.empty()?i:indices.at(i));};
            for(size_t i=2;i<size;i+=3) target.draw(at(i-2),at(i-1),at(i),type);
            count+=size/3;
        }
    }
    target.save(path+".ppm");
    cout<<path<<" "<<count<<" source triangles\n";
}
}
int main(int argc,char **argv){
    try { for(int i=1;i<argc;i++) project(argv[i]); }
    catch (const exception &e) { cerr<<e.what()<<'\n'; return 1; }
}
