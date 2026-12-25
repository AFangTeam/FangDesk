using System;
using System.Linq;
using System.Collections.Generic;
using System.Windows;
using System.Windows.Media;
using static FangDesk.L;

namespace FangDesk;

internal sealed class Moments {
    public DateTime Now=DateTime.Now;
    public DateTime? Until,PausedAt,Afterglow,RestUntil;
    public int LookingMonth,PhotoSlot,Word,CustomFocus;
    public string Toast;
    public DateTime ToastUntil;
    public bool Focus=>Until.HasValue;
    public bool Finish=>Afterglow.HasValue && Now<Afterglow;
    public int Remaining=>Math.Max(0,(int)Math.Ceiling(((Until??Now)-(PausedAt??Now)).TotalSeconds));
    public int Breath=>Math.Max(0,(int)Math.Ceiling(((RestUntil??Now)-Now).TotalSeconds));
    public bool Tick(DateTime now) {
        Now=now;
        if(Focus && Remaining==0) {
            Until=PausedAt=null;Afterglow=now.AddSeconds(35);return true;
        }
        if(Afterglow.HasValue && !Finish){Afterglow=null;return true;}
        if(RestUntil.HasValue && Breath==0){RestUntil=null;return true;}
        if(Toast!=null && ToastUntil<Now){Toast=null;return true;}
        return false;
    }
    public void Flash(string text,int seconds=6) {Toast=text;ToastUntil=Now.AddSeconds(seconds);}
    public void Start(int minutes) {Until=Now.AddMinutes(minutes);PausedAt=null;Afterglow=null;CustomFocus=minutes;Toast=null;}
    public void Toggle() {
        if(!Focus)return;
        if(PausedAt.HasValue){Until=Until+(Now-PausedAt.Value);PausedAt=null;}else PausedAt=Now;
    }
    public void Stop() {Until=PausedAt=Afterglow=null;}
    public string Timer=>Remaining/60+":"+(Remaining%60).ToString("00");
}

internal static class Sky {
    internal static void Clock(Paint p,Plan plan,Moments state,bool light) {
        string ink=light?"#FFFDF4":"#392732";
        string day=Chinese ? state.Now.ToString("M 月 d 日    ")+new[]{"星期日","星期一","星期二","星期三","星期四","星期五","星期六"}[(int)state.Now.DayOfWeek]
            :state.Now.ToString("dddd, MMM d",System.Globalization.CultureInfo.InvariantCulture);
        string heading=state.Focus?(state.PausedAt!=null?T("已暂停 · 点一下继续","Paused · tap to resume"):T("专注中 · 点一下暂停","Focus · tap to pause")):
            state.Finish?T("留给自己的时间","Time for yourself"):day;
        p.Text(heading,0,1,280,14,ink,true,1,0,"Segoe UI, Microsoft YaHei UI",true);
        string line=state.Finish?"2027":state.Focus?state.Timer:state.Breath>0?"0:"+state.Breath.ToString("00"):state.Now.ToString("HH:mm");
        p.Text(line,0,state.Finish?7:9,280,state.Finish?72:line.Length>5?68:81,ink,false,1,0,"Segoe UI Light, Segoe UI",true);
        if(state.Finish) {
            var words=string.Join("   ",plan.Words);
            if(words.Length>37) {
                p.Text(plan.Words[0]+"   "+plan.Words[1],0,81,280,12,ink,true,1,0,"Segoe UI, Microsoft YaHei UI",true);
                p.Text(plan.Words[2]+"   "+plan.Words[3],0,98,280,12,ink,true,1,0,"Segoe UI, Microsoft YaHei UI",true);
            }else p.Text(words,0,94,280,14,ink,true,1,0,"Segoe UI, Microsoft YaHei UI",true);
        }
    }

    internal static void Draw(Paint p,Layout l,WallpaperSample sample,Plan plan,Moments state,double motion) {
        double w=l.Art.W,h=l.Art.H,cx=w/2,cy=h/2,k=h/150;
        string ink=l.BrightArt?"#FFFDF4":"#48303B";
        string glow=l.BrightArt?"#FDE8AC":"#914E39";
        double wave=Math.Sin(motion*Math.PI);
        var d=p.D;
        void Star(double x,double y,double r,string c) {
            p.Halo(x,y,r*4,"#96FFF2AD");
            p.Path(new[]{new Point(x-r,y),new Point(x-r*.16,y-r*.16),new Point(x,y-r*1.48),
                new Point(x+r*.16,y-r*.16),new Point(x+r,y),new Point(x+r*.14,y+r*.18),
                new Point(x,y+r*1.48),new Point(x-r*.14,y+r*.18)},c);
        }
        void Bird(double x,double y,double f,double alpha=0.65) {
            double flap=Math.Sin(8*motion)*2.2;
            d.PushOpacity(alpha);
            p.Path(new[]{new Point(x-9*f,y-(2.5+flap)*f),new Point(x-3.5*f,y-1.6*f),new Point(x,y),
                new Point(x+3.5*f,y-(2.5+flap*.4)*f),new Point(x+10*f,y-(4.5+flap)*f),
                new Point(x+4.2*f,y-.8*f),new Point(x,y+1.1*f),new Point(x-4.2*f,y-.8*f)},ink);
            d.Pop();
        }
        void FadeSegment(Point a,Point b,string col,double width,double maxAlpha) {
            const int segs=10;
            for(int s=0;s<segs;s++){
                double u0=s/(double)segs,u1=(s+1)/(double)segs;
                var p0=new Point(a.X+(b.X-a.X)*u0,a.Y+(b.Y-a.Y)*u0);
                var p1=new Point(a.X+(b.X-a.X)*u1,a.Y+(b.Y-a.Y)*u1);
                d.PushOpacity(maxAlpha*Math.Sin(Math.PI*(u0+u1)*0.5));
                p.Line(p0.X,p0.Y,p1.X,p1.Y,col,width);
                d.Pop();
            }
        }
        void Specks(int count,Func<int,Point> get,string color,double radius) {
            for(int i=count-1;i>=0;i--){
                var pt=i==0?new Point(cx,cy):get(i);
                double r=radius*(i==0?2.4:.38+(i*21%16)/19d);
                p.Halo(pt.X,pt.Y,7*r,"#86FFF3AA");p.Dot(pt.X,pt.Y,r,color);
            }
        }
        d.PushClip(new RectangleGeometry(new Rect(0,0,w,h)));
        switch(l.Mark) {
        case "sun": {
            double r=h*.385;
            double sink=state.Focus?1-state.Remaining/Math.Max(1d,state.CustomFocus*60d):state.Finish?1:0;
            cy+=sink*h*.58;
            if(sample.Mountain && sample.Bgra!=null) {
                var ridge=new List<Point>{new Point(0,0)};
                for(int x=0;x<=128;x++) {
                    double u=w*x/128d,cut=h;
                    for(int y=(int)(h*.47);y<=h;y++) {
                        double sx=(l.Art.X+u)/l.W,sy=(l.Art.Y+y)/l.H;
                        if(sample.Light(sx,sy)<.685) {cut=y;break;}
                    }
                    ridge.Add(new Point(u,cut));
                }
                ridge.Add(new Point(w,0));d.PushClip(Paint.Curve(ridge,true));
            }
            p.Halo(cx,cy,r*1.31,"#CCFFF4BF");
            p.Dot(cx,cy,r*(1+wave*.025),Paint.Fade("#FFFFEA",Paint.Mix("#FFF0AB","#FFA36C",sink)));
            if(sample.Mountain && sample.Bgra!=null)d.Pop();
            for(int i=0;i<4;i++)Bird(cx-r*(.62+.216*i)+wave*5,h*(.207+i*.073),(.36+.06*i)*k,.24+.10*i);
            break;
        }
        case "moon":
        case "planet": {
            double r=h*.30;
            p.Halo(cx,cy,r*1.75,"#58DCEAFF");
            p.Halo(cx,cy,r*1.25,"#68FFF5DC");
            if(l.Mark=="moon") {
                var shape=new CombinedGeometry(GeometryCombineMode.Exclude,
                    new EllipseGeometry(new Point(cx,cy),r,r),new EllipseGeometry(new Point(cx+r*.43,cy-r*.26),r*.91,r*.91));
                d.DrawGeometry(Paint.Fade("#FFFFF4","#F4DFBE"),null,shape);
                Star(cx+r*.50,cy+r*.08,r*.12,ink);
            }else {
                d.PushTransform(new RotateTransform(-18-wave*3,cx,cy));
                d.PushOpacity(.32);p.Ring(cx,cy,r*1.68,r*.31,"#FFF8E8",.85*k);d.Pop();
                d.DrawEllipse(Paint.Fade("#F2FFFAF0","#667C92B0",55),Paint.Stroke("#66FFFFFF",.65*k),new Point(cx,cy),r,r);
                for(int s=0;s<20;s++){
                    double a0=s*Math.PI/20,a1=(s+1)*Math.PI/20;
                    double fade=Math.Sin((a0+a1)*0.5);
                    d.PushOpacity(.18+.62*fade);
                    p.Line(cx-Math.Cos(a0)*r*1.68,cy+Math.Sin(a0)*r*.31,cx-Math.Cos(a1)*r*1.68,cy+Math.Sin(a1)*r*.31,"#FFF8EA",(.9+1.0*fade)*k);
                    d.Pop();
                }
                d.Pop();
                p.Halo(cx+r*1.32,cy-r*.62,10*k,"#75FFF4D2");
                Star(cx+r*1.32,cy-r*.62,3.8*k,"#FFF9E8");
            }
            break;
        }
        case "glint":Star(cx,cy,(12+wave*3)*k,glow);Star(cx+w*.18,cy-h*.2,5*k,ink);break;
        case "aurora": {
            var top=new List<Point>{new Point(0,0)};
            for(int i=0;i<=120;i++) {
                double x=w*i/120d,y=h;
                for(double v=h*.31;v<h;v+=2) {
                    if(sample.Light((x+l.Art.X)/l.W,(v+l.Art.Y)/l.H)<.092) {y=v;break;}
                }
                top.Add(new Point(x,y));
            }
            top.Add(new Point(w,0));d.PushClip(Paint.Curve(top,true));
            for(int i=0;i<172;i++) {
                double t=i/171d;double a=Math.Sin(t*Math.PI);
                double y=h*(.64+.09*Math.Sin(t*11+wave*.43)+.04*Math.Sin(t*24));
                var color=Paint.Mix("#A9A5FF","#71FFD3",.5+.5*Math.Sin(t*9.42-2.8));
                var grad=new LinearGradientBrush();
                grad.StartPoint=new Point(.5,0);grad.EndPoint=new Point(.5,1);
                grad.GradientStops.Add(new GradientStop(Colors.Transparent,0));
                grad.GradientStops.Add(new GradientStop(Paint.ColorOf(color),.79));grad.GradientStops.Add(new GradientStop(Colors.Transparent,1));
                d.PushOpacity(.54*a);p.R(t*w,y-h*(.34+.19*a+.042*Math.Sin(i*7)),w/168,h*.56,grad);d.Pop();
            }
            d.Pop();Star(cx,cy,4.3*k,"#FFFADE");break;
        }
        case "fireflies":
            Specks(32,i=>new Point(cx+w*Math.Sin(i*27.856)*.384+wave*k*(i%9),cy+h*(.21*Math.Sin(i*.41)+.08*Math.Cos(i*34.56)) +wave*5),"#FFE994",1.94*k);
            break;
        case "meteor": {
            for(int j=0;j<3;j++){
                double x=cx+j*w*.11-wave*12, y=cy+(j==1?-.19:j==2?.18:0)*h+wave*5;
                for(int i=0;i<60;i++){
                    d.PushOpacity((1-i/60d)*.69);p.Line(x+w*i*.0044,y-i*h*.0045,x+w*(i+1)*.0044,y-(i+1)*h*.0045,ink,(1-i/62d)*2.8*k);d.Pop();
                }
                Star(x,y,(j==0?5:2)*k,ink);
            }
            break;
        }
        case "tide":
            for(int i=0;i<48;i++){
                double t=i/48d,x=cx+Math.Sin(i*92.6)*w*(.04+t*.203),y=cy+h*(t-.5)*.68;
                double a=.32+.62*Math.Abs(Math.Sin(i*7+6*motion));
                d.PushOpacity(a);p.Line(x-k*3,y,x+(i%9+2)*k,y,"#FFF4C8",k*(.5+.71*a));d.Pop();
            }
            Star(cx,cy,6*k,"#FFFFE7");break;
        case "ripple":
            for(int i=0;i<3;i++) {d.PushOpacity(.56-i*.16);p.Ring(cx,cy+h*.06,k*(18+i*20+wave*5),k*(5.5+i*6.2+wave*1.6),ink,(1.15-i*.2)*k);d.Pop();}
            p.Halo(cx,cy-k*11-wave*6,12*k,"#55FFF6DC");
            d.PushOpacity(.84);p.Dot(cx,cy-k*11-wave*6,4.2*k,ink);d.Pop();break;
        case "flight":
            for(int i=0;i<8;i++){
                double sc=i==3?1.32:.78-(i%3)*.12;
                Bird(cx+(i-3)*w*.102+wave*k*7,cy+(Math.Abs(i-3)*.065+Math.Sin(i*22)*.083)*h,k*sc,.22+.36*sc);
            }
            break;
        case "sail":
            p.Halo(cx-2*k,cy-8*k,44*k,"#48FFF4D8");
            d.PushOpacity(.76);
            d.DrawGeometry(Paint.Fade("#E8FFFBF0","#66F0D2A6",-15),null,Paint.Curve(new[]{new Point(cx-k,cy-h*.33),new Point(cx-30*k,cy+8*k),new Point(cx-k,cy+6*k)},true));
            d.DrawGeometry(Paint.Fade("#CCFFFDF5","#44E6D3BC",15),null,Paint.Curve(new[]{new Point(cx+2.5*k,cy-h*.22),new Point(cx+22*k,cy+7*k),new Point(cx+2.5*k,cy+6*k)},true));
            d.Pop();
            d.PushOpacity(.32);p.Line(cx+.5*k,cy-h*.35,cx+.5*k,cy+10*k,ink,.85*k);d.Pop();
            d.PushOpacity(.48);p.Line(cx-32*k,cy+11*k,cx+28*k,cy+11*k,ink,1.6*k);d.Pop();
            for(int i=0;i<6;i++){
                d.PushOpacity(.32*(1-i/6.5));
                p.Line(cx-(28-i*4)*k+wave*3,cy+(17+i*4.6)*k,cx+(24-i*3)*k,cy+(17+i*4.6)*k,"#FFF1CF",.95*k);
                d.Pop();
            }
            Star(cx,cy+11*k,3.2*k,"#FFF6DC");
            break;
        case "petals":
        case "sprig":
            bool sprig=l.Mark=="sprig";
            if(sprig){
                p.Halo(cx,cy,44*k,"#36EEF5E6");
                for(int i=0;i<44;i++){
                    double u=i/44d,fade=Math.Sin(Math.PI*Math.Max(.08,u));
                    d.PushOpacity(.42*fade);
                    p.Line(cx+(i-22)*k*3.0,cy-h*.18*Math.Sin((i-22)*.055),cx+(i-21)*k*3.0,cy-h*.18*Math.Sin((i-21)*.055),ink,(1.35-.45*u)*k);
                    d.Pop();
                }
            }
            for(int i=0;i<(sprig?7:12);i++) {
                double x=cx+(sprig?(i-3)*k*15.5:w*.33*Math.Sin((i-6)*71.9))+wave*(sprig?1:8);
                double y=cy+(sprig?-h*.18*Math.Sin((i-3)*.22)+(i%2==0?8:-8)*k:h*.26*Math.Cos(i*1.88)+wave*7);
                p.Halo(x,y,(sprig?11:13)*k,sprig?"#2CEAF4E2":"#34FFDCD4");
                d.PushTransform(new RotateTransform(sprig?(i%2==0?48:-28):i*21+motion*18,x,y));
                d.PushOpacity(sprig?.44:.52);
                d.DrawEllipse(Paint.Fade(sprig?"#EEFAF5E8":"#F4FFF9F2",sprig?"#6684A894":"#88E8ACA6"),null,new Point(x,y),(sprig?4.8:4.5)*k,(sprig?10.5:9.2)*k);
                d.Pop();d.Pop();
            }
            if(!sprig)Star(cx,cy,3.4*k,"#FFF6E5");
            break;
        case "arc":case "mistbow": {
            var colors=l.Mark=="arc"?new[]{ink}:new[]{"#FFF3BB","#A8FFF9","#FFA28A","#BDC3FF"};
            for(int i=0;i<colors.Length;i++) {
                d.PushOpacity(l.Mark=="arc"?.52:.36);
                p.Path(Enumerable.Range(0,91).Select(j=>new Point(cx+w*(j-45)/120,cy+h*(.26-.47*Math.Sin(Math.PI*j/90)) +i*k*4)),null,colors[i],l.Mark=="arc"?1.2*k:4.5*k);
                d.Pop();
            }
            Star(cx,cy-h*.186,6*k,glow);break;
        }
        case "constellation":
        case "trace":
        case "ink": {
            var paths=plan.HasArt?plan.Lines.Select(a=>a.Select(t=>new Point(w*(.06+.0088*(double)t[0]),h*(.08+.0084*(double)t[1]))).ToArray()).ToArray():
               new[]{new[]{new Point(.13*w,.58*h),new Point(.32*w,.31*h),new Point(cx,cy),new Point(.62*w,.22*h),new Point(.81*w,.43*h)}};
            if(l.Mark=="ink") p.Halo(cx,cy,52*k,l.BrightArt?"#48FFF5DC":"#40FFFFFF");
            int j=0;
            foreach(var path in paths) {
                bool closed=path.Length>2&&path[0]==path[path.Length-1] && l.Mark=="ink";
                if(closed){
                    double op=Math.Max(.34,(l.BrightArt?.72:.66)-j*.14);
                    d.PushOpacity(op);
                    var fill=Paint.Fade(j==0?"#FFFFFCF6":"#F2F5E9D6",j==0?"#B8EFE0C8":"#88C8BCA8",62+j*18);
                    d.DrawGeometry(fill,Paint.Stroke(l.BrightArt?"#94FFFFFF":"#AEFFFFFF",k*.75),Paint.Curve(path,true));
                    d.Pop();
                }else if(l.Mark=="ink" && path.Length>=2){
                    var dense=new List<Point>();
                    for(int s=0;s<path.Length-1;s++){
                        var p0=path[Math.Max(0,s-1)];var p1=path[s];var p2=path[s+1];var p3=path[Math.Min(path.Length-1,s+2)];
                        for(int st=0;st<12;st++){
                            double u=st/12d,u2=u*u,u3=u2*u;
                            double x=.5*((2*p1.X)+(-p0.X+p2.X)*u+(2*p0.X-5*p1.X+4*p2.X-p3.X)*u2+(-p0.X+3*p1.X-3*p2.X+p3.X)*u3);
                            double y=.5*((2*p1.Y)+(-p0.Y+p2.Y)*u+(2*p0.Y-5*p1.Y+4*p2.Y-p3.Y)*u2+(-p0.Y+3*p1.Y-3*p2.Y+p3.Y)*u3);
                            dense.Add(new Point(x,y));
                        }
                    }
                    dense.Add(path[path.Length-1]);
                    string trailCol=l.BrightArt?"#FFF7E4":"#FFFFFF";
                    for(int s=0;s<dense.Count-1;s++){
                        double u=s/(double)Math.Max(1,dense.Count-1);
                        double fade=Math.Pow(Math.Sin(Math.PI*Math.Min(1,Math.Max(0,u))),.85)*(.35+.65*u);
                        d.PushOpacity(.46*fade);
                        p.Line(dense[s].X,dense[s].Y,dense[s+1].X,dense[s+1].Y,trailCol,(.55+1.1*fade)*k);
                        d.Pop();
                    }
                }else {
                    for(int s=0;s<path.Length-1;s++) FadeSegment(path[s],path[s+1],l.BrightArt?"#FFF3D4":ink,.9*k,.38);
                    foreach(var x in path) Star(x.X,x.Y,k*(j==0?3.6:2.2)+wave*.6,l.BrightArt?"#FFF4D6":glow);
                }
                j++;
            }
            if(l.Mark=="ink") Star(cx,cy,3.6*k,"#FFF6DC");
            break;
        }
        }
        d.Pop();
    }
}
