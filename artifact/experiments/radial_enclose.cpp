// Interval samples for T2-GRID. All reported numbers are upper bounds.
// Compile with the supplied driver, in particular no fast-math/contraction.
// No assumed error for exp, log, cos, pow or other special functions.
#include <algorithm>
#include <array>
#include <cassert>
#include <cfloat>
#include <cfenv>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <iostream>
#include <limits>
#include <vector>
#if defined(NDEBUG) || defined(__FAST_MATH__)
#error "Assertions and strict arithmetic required"
#endif
namespace {
using std::min;
using std::max;
using std::abs;
using std::array;
using std::vector;
using i64=std::int64_t;
using u64=std::uint64_t;
static_assert(sizeof(double)==8 && std::numeric_limits<double>::is_iec559 &&
              DBL_MANT_DIG==53 && FLT_EVAL_METHOD==0, "need binary64");
static_assert(sizeof(u64)==8, "need uint64_t");

double above(double x){
    assert(std::isfinite(x));
    if(x==0.)return 0x1p-800;
    u64 i;
    std::memcpy(&i,&x,8);
    i+=1-2*(i>>63);
    std::memcpy(&x,&i,8);
    return x;
}
double below(double x){return -above(-x);}
struct I {
    double l=0,h=0;
    I()=default;
    I(double a):l(a),h(a){}
    I(double a,double b):l(a),h(b){assert(a<=b);}
    double mag()const{return max(abs(l),abs(h));}
};
I operator-(I a){return {-a.h,-a.l};}
I operator+(I a,I b){return {below(a.l+b.l),above(a.h+b.h)};}
I operator-(I a,I b){return {below(a.l-b.h),above(a.h-b.l)};}
I operator*(I a,I b){
    double u=a.l*b.l,v=a.l*b.h,w=a.h*b.l,z=a.h*b.h;
    return {below(min(min(u,v),min(w,z))),above(max(max(u,v),max(w,z)))};
}
I inv(I a){
    assert(a.l>0);
    return {below(1./a.h),above(1./a.l)};
}
I operator/(I a,I b){return a*inv(b);}
I sq(I a){
    double m=a.mag();
    double t=max(0.,max(-a.h,a.l));
    return {max(0.,below(t*t)),above(m*m)};
}
I root(I a){
    assert(a.h>=0);
    return {max(0.,below(std::sqrt(max(0.,a.l)))),above(std::sqrt(a.h))};
}
I dec(i64 num,i64 den=1000000){
    assert(num>-(1LL<<53)&&num<(1LL<<53)&&den>0&&den<(1LL<<53));
    return I(double(num))/I(double(den));
}
I exp_point(double a){
    // a in [-640,8], divide by 1024, Taylor through 20.
    assert(a>=-640. && a<=8.);
    I r=a*0x1p-10;
    // Include a possible underflow of the exact exponent shift.
    r={below(r.l),above(r.h)};
    I p=1.;
    for(int i=20;i>=1;--i)p=1.+r*p/I(i);
    p=p+I(-0x1p-74,0x1p-74);
    for(int i=0;i<10;++i)p=sq(p);
    return p;
}
I dex(I a){
    if(a.h<-640.)return {0.,0x1p-900};
    return {a.l<-640.?0.:exp_point(a.l).l,exp_point(a.h).h};
}
i64 upper(I a){
    double t=above(a.h*1.e10);
    assert(abs(t)<9.e18);
    return i64(std::ceil(t));
}
// T2-PANELS. Shared parameter t in [-1,1]. a+b*t+c(t)*t^2.
// The coefficient interval c may vary from one t to another.
#ifdef PANELS
constexpr size_t ncontrol=3;
struct W {
    I a,b,c;
    W()=default;
    W(I t):a(t){}
    W(double t):a(t){}
    W(I x,I y,I z):a(x),b(y),c(z){}
    friend W operator*(I v,W w){return {v*w.a,v*w.b,v*w.c};}
    friend W operator*(W w,I v){return v*w;}
    friend W operator*(double v,W w){return I(v)*w;}
};
I ctr(W v,size_t i){
    if(i==1)return v.a-v.c;
    return i==0 ? v.a-v.b+v.c : v.a+v.b+v.c;
}
I pm(I a){return {-a.mag(),a.mag()};}
I unit(I a){return {min(0.,a.l),max(0.,a.h)};}
W operator-(W v){return {-v.a,-v.b,-v.c};}
W operator+(W v,W w){return {v.a+w.a,v.b+w.b,v.c+w.c};}
W operator*(W v,W w){
    I z=v.b*w.b+v.a*w.c+v.c*w.a+pm(v.b*w.c+v.c*w.b)+unit(v.c*w.c);
    return {v.a*w.a,v.a*w.b+v.b*w.a,z};
}
W sq(W v){
    return {sq(v.a),2.*v.a*v.b,sq(v.b)+2.*v.a*v.c+pm(2.*v.b*v.c)+unit(sq(v.c))};
}
W root_w(W x){
    // The input x is affine with a positive range.
    I r=root(x.a),s=root(x.a+pm(x.b));
    return {r,x.b/(2.*r),-sq(x.b)/(2.*r*sq(r+s))};
}
W resolvent(W x,I y){
    I r=inv(x.a+y);
    return {r,-x.b*sq(r),sq(x.b*r)*inv(x.a+y+pm(x.b))};
}
W decay(W x,I y,I h){
    // exp(-h/(x+y)), h>0.
    I v=inv(x.a+y),u=inv(x.a+y+pm(x.b)),z=dex(-h*v);
    return {z,(x.b*h)*sq(v)*z,.5*sq(x.b)*h*sq(u)*u*(h*u-2.)*dex(-h*u)};
}
#else
using W=I;
I root_w(I x){return root(x);}
#endif
struct J {
    // Unscaled derivatives in y through second order.
    W v,d,dd;
    J()=default;
    J(I a):v(a){}
    J(double x):v(x){}
#ifdef PANELS
    J(W u):v(u){}
#endif
    J(W a,W b,W c):v(a),d(b),dd(c){}
};
J operator-(J a){return {-a.v,-a.d,-a.dd};}
J operator+(J a,J b){return {a.v+b.v,a.d+b.d,a.dd+b.dd};}
J operator-(J a,J b){return a+(-b);}
J operator*(J a,J b){
    return {a.v*b.v,a.v*b.d+a.d*b.v,a.v*b.dd+2.*a.d*b.d+a.dd*b.v};
}
J square(J a){return {sq(a.v),2.*a.v*a.d,2.*(sq(a.d)+a.v*a.dd)};}

using Terms=array<J,14>;
using Val=array<I,14>;
using K=array<I,9>;
using M=array<I,5>;
struct Cell {
    W x;
    I b,kappa,g,L,R,lam,k;
};
struct Node {
    I y,w,w3,w4;
    vector<I> fac;
};
struct Rule {
    vector<Node> nodes;
    vector<I> rates;
    explicit Rule(vector<I> a):rates(a){
        // First entry represents the entire lower tail t < -18.
        nodes.push_back(node({0.,dex(-18.).h}));
        for(int i=-18*64;i<8*64;++i) nodes.push_back(node(I(i)/64.,true));
    }
    Node node(I x,bool log=false)const{
        I y=log?dex(x):x;
        I w=root(y);
        Node r={y,w,w*y,sq(y),{}};
        for(I a:rates)r.fac.push_back(dex(-a*y));
        return r;
    }
};
Terms formula(const Cell& c,I y,W v,W v2,W v3,int part=-1){
    // v is 1/(x+y). T=tr+i*gscale*ti with 0<=gscale<=1.
    J Y0(y,1.,0.),s(v,-v2,2.*v3);
    J S=square(s),C=S*s;
    J tr=c.b*S-c.kappa/2.,ti=c.g*(S-c.R);
    J U=s-c.L,V=U-2.*Y0*S;
    W d=4.*c.lam*c.x;
    if(part==0)return {1.,1.,1.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.,0.};
    J A=(part<0?1.:0.)-d*(tr+Y0*(square(tr)-2.*c.b*C));
    J B=d*Y0*square(ti);
    J H=-d*(ti+Y0*(2.*tr*ti-2.*c.g*C));
    W t=c.lam*c.k*root_w(c.x);
    J Z=t*(8.*c.x*C-4.*tr*V);
    J D=-4.*t*ti*V;
    J Y=c.lam*sq(c.k)*square(U);
    J X=-4.*c.lam*sq(c.k)*S*(U-Y0*S);
    // A + B*q + i*H*gscale, (-D*gscale+i*Z)*w, Y+X*w^2.
    // Bernstein controls in q=gscale^2, removing gscale in odd degrees.
    J M=A+B;
    if(part==1)return {2.*A,A+M,2.*M,-2.*D,-2.*D,
        2.*Y,2.*X,2.*Y,2.*X,0.,0.,0.,0.,0.};
    return {
        square(A), A*M+.5*square(H),square(M)+square(H),
        2.*(H*Z-A*D),2.*(H*Z-M*D),
        2.*A*Y,2.*A*X+square(Z),
        2.*M*Y,2.*M*X+square(Z)+square(D),
        -2.*D*Y,-2.*D*X,
        square(Y),2.*Y*X,square(X)
    };
}
array<W,5> mass(const Terms& a,const Node& e,W f){
    return {f*a[0].v, f*a[2].v,
            f*(a[5].v+.5*e.y*a[6].v),
            f*(a[7].v+.5*e.y*a[8].v),
            f*(a[11].v+.5*e.y*a[12].v+.375*e.w4*a[13].v)};
}
#ifdef PANELS
// Rates enter through a quadratic with a real exponential factor.
// Convert common x-controls after cancellations within each coefficient.
using Gains=array<array<Val,3>,ncontrol>;
Gains separate(const Terms& a,const Node& e,W f,W d0,W dd0){
    const int power[]={0,0,0,1,1,0,2,0,2,1,3,0,2,4};
    W l=1.+2.*e.y*d0;
    W u=d0+e.y*(sq(d0)+dd0);
    array<W,14> h;
    for(int i=0;i<14;++i){
        I j=power[i];
        h[i]=4.*(e.y*a[i].dd+(l+j)*a[i].d+(u+j*d0)*a[i].v);
    }
    h[5]=h[5]+2.*a[6].v;
    h[7]=h[7]+2.*a[8].v;
    h[9]=h[9]+6.*a[10].v;
    h[11]=h[11]+2.*a[12].v;
    h[12]=h[12]+12.*a[13].v;
    W scal[]={f,f*e.w,f*e.y,f*e.w3,f*e.w4};
    Gains g;
    for(int i=0;i<14;++i){
        I j=power[i];
        W w=scal[power[i]];
        W U=w*h[i],D=(-4.*w)*((l+j)*a[i].v+2.*e.y*a[i].d),T=(4.*e.y*w)*a[i].v;
        for(size_t m=0;m<ncontrol;++m){
            g[m][0][i]=ctr(U,m);
            g[m][1][i]=ctr(D,m);
            g[m][2][i]=ctr(T,m);
        }
    }
    return g;
}
#else
Val lap(const Terms& a,const Node& e,I f,I rate,I d0,I dd0){
    const int power[]={0,0,0,1,1,0,2,0,2,1,3,0,2,4};
    I D=d0-rate;
    I l=1.+2.*e.y*D;
    I u=D+e.y*(sq(D)+dd0);
    Val h;
    for(int i=0;i<14;++i){
        I j=power[i];
        h[i]=4.*(e.y*a[i].dd+(l+j)*a[i].d+(u+j*D)*a[i].v);
    }
    h[5]=h[5]+2.*a[6].v;
    h[7]=h[7]+2.*a[8].v;
    h[9]=h[9]+6.*a[10].v;
    h[11]=h[11]+2.*a[12].v;
    h[12]=h[12]+12.*a[13].v;
    I scal[]={f,f*e.w,f*e.y,f*e.w3,f*e.w4};
    for(int i=0;i<14;++i)h[i]=h[i]*scal[power[i]];
    return h;
}
#endif
K angular(const Val& a){
    auto two=[](I u,I w){return root(sq(u+.5*w)+.125*sq(w));};
    I m3=root(.5*sq(a[9]+.75*a[10])+sq(a[10])/32.);
    I m4=root(sq(a[11]+.5*a[12]+.375*a[13])+
             .125*sq(a[12]+a[13])+sq(a[13])/128.);
    return {a[0].mag(),a[1].mag(),a[2].mag(),I(a[3].mag())*dec(64,100),
            I(a[4].mag())*dec(64,100),two(a[5],a[6]),two(a[7],a[8]),m3,m4};
}
struct Acc {
    M m{};
    K k{};
    Val last{},pen{};
    void point(const Val& v){
        Val dif;
        for(int i=0;i<14;++i)dif[i]=v[i]-2.*last[i]+pen[i];
        auto x=angular(v),y=angular(dif);
        for(int i=0;i<9;++i)k[i]=k[i]+(x[i]+dec(45,100)*y[i])/64.;
        pen=last;
        last=v;
    }
    void signed_point(const M& a){
        for(int i=0;i<5;++i)m[i]=m[i]+a[i]/16.;
    }
    void lower(const M& t,const Val& b){
        // Bound the omitted list by its geometric sum, also in second differences.
        for(int i=0;i<5;++i)m[i]=m[i]+t[i].mag();
        const int first[]={0,1,2,3,4,5,7,9,11};
        const int len[]={1,1,1,1,1,2,2,2,3};
        for(int i=0;i<9;++i)
            for(int j=0;j<len[i];++j)k[i]=k[i]+3.*I(b[first[i]+j].mag());
    }
    void output(){
        point(Val{});
        point(Val{});
        for(I v:m)std::cout<<' '<<upper(v+dec(1,10000000000LL));
        for(I v:k)std::cout<<' '<<upper(v+dec(1,10000000000LL));
        std::cout<<'\n';
    }
};
#ifdef PANELS
void compute(const Cell& c,const Rule& r,int part=-1){
    vector<array<Acc,ncontrol>> a(r.rates.size());
    int j=-1;
    for(auto& e:r.nodes){
        W v=resolvent(c.x,e.y);
        W v2=sq(v),v3=v*v2;
        W d0=2.*c.b*v2,dd0=-4.*c.b*v3;
        W f=decay(c.x,e.y,2.*c.b)*(j<0?I(e.y.h):e.y);
        auto h=formula(c,e.y,v,v2,v3,part);
        auto terms=separate(h,e,f,d0,dd0);
        array<W,5> m{};
        if(j<0 || j%4==0)m=mass(h,e,f);
        for(size_t i=0;i<a.size();++i){
            I u=r.rates[i],w=e.fac[i];
            for(size_t z=0;z<ncontrol;++z){
                auto& g=terms[z];
                Val b;
                for(int k=0;k<14;++k)b[k]=w*(g[0][k]+u*(g[1][k]+u*g[2][k]));
                M t;
                if(j<0 || j%4==0)for(int k=0;k<5;++k)t[k]=w*ctr(m[k],z);
                if(j<0)a[i][z].lower(t,b);
                else{
                    if(j%4==0)a[i][z].signed_point(t);
                    a[i][z].point(b);
                }
            }
        }
        ++j;
    }
    for(auto& row:a)for(auto& z:row)z.output();
}
#endif
#ifndef PANELS
void compute(const Cell& c,const Rule& r){
    vector<Acc> a(r.rates.size());
    int j=-1;
    for(auto& e:r.nodes){
        I v=inv(c.x+e.y);
        I v2=sq(v),v3=v*v2;
        I d0=2.*c.b*v2,dd0=-4.*c.b*v3;
        I f=dex(-2.*c.b*v);
        auto h=formula(c,e.y,v,v2,v3);
        for(size_t i=0;i<a.size();++i){
            I t=f*e.fac[i]*(j<0?I(e.y.h):e.y);
            Val b=lap(h,e,t,r.rates[i],d0,dd0);
            if(j<0)a[i].lower(mass(h,e,t),b);
            else{
                if(j%4==0)a[i].signed_point(mass(h,e,t));
                a[i].point(b);
            }
        }
        ++j;
    }
    for(auto& z:a)z.output();
}

#endif
void verify(){
    using std::numeric_limits;
    assert(std::fegetround()==FE_TONEAREST && DBL_MIN*0.5>0.);
    assert(above(1.)==1.+0x1p-52 && above(-1.)==-1.+0x1p-53);
    assert(below(2.)==2.-0x1p-52 && below(-2.)==-2.-0x1p-51);
    assert(above(numeric_limits<double>::denorm_min())==2.*numeric_limits<double>::denorm_min());
    volatile double x=DBL_MIN;
    assert(x*.5>0. && x*.5<x && numeric_limits<double>::is_iec559);
}
void input(){
    int n,m,b,k,g;
    std::cin>>n>>m>>b>>k>>g;
    assert(std::cin && 1<=n && n<=1000000 && 1<=m && m<=100);
    assert(150000<=b && b<=400000 && 800000<=k && k<=1500000 && 0<=g && g<=2200000);
    vector<I> rates;
    for(int i=0;i<m;++i){
        int h;
        std::cin>>h;
        assert(std::cin && -2000000<=h && h<=2000000);
        assert(350000<=k-h && k-h<=2500000);
        rates.push_back(dec(k-h));
    }
    Rule rule(rates);
    const I pi(dec(3141592653589793LL,1000000000000000LL).l,
               dec(3141592653589794LL,1000000000000000LL).h);
    I var=dec(134569,8192);
    I scale=2.*pi*12289./(512.*var*256.);
    for(int i=0;i<n;++i){
        i64 l,h,p,L,R,t;
        std::cin>>l>>h>>p>>L>>R>>t;
        assert(std::cin && 1<=l && l<=h && h<=513LL*(1LL<<40));
        assert(1<=p && p<=64LL*(1LL<<30) &&
               -4LL*(1LL<<30)<=L && L<=4LL*(1LL<<30) &&
               -4LL*(1LL<<30)<=R && R<=4LL*(1LL<<30));
        assert(40000<=t && t<=1000000000);
        I x=I(double(l),double(h))*0x1p-40;
        I phi=I(double(p))*0x1p-30;
        assert((x*phi).h<=8.);
        I K=scale*root(128./dec(t,1000000000));
#ifdef PANELS
        W t0{I(double(l+h)*0x1p-41),I(double(h-l)*0x1p-41),I(0.)};
#else
        W t0=x;
#endif
        Cell cell{t0,dec(b),dec(k),dec(g),I(double(L))*0x1p-30,I(double(R))*0x1p-30,
                  phi/(4.*var),K};
#ifdef WIDTH_PARTS
        for(int part=0;part<3;++part) compute(cell,rule,part);
#else
        compute(cell,rule);
#endif
    }
    std::cout.flush();
}
} // namespace
int main(){
    verify();
    int sets;
    std::cin>>sets;
    assert(std::cin && sets>=1 && sets<=10000);
    for(int i=0;i<sets;++i)input();
    std::cout.flush();
    assert(std::cout);
}
