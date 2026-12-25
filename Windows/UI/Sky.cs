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
        void Bird(double x,double y,double f) {
            double flap=Math.Sin(9*motion)*3;
            p.Path(new[]{new Point(x-8*f,y-(3+flap)*f),new Point(x-3*f,y-2*f),new Point(x,y),
                new Point(x+3*f,y-(3+flap*.4)*f),new Point(x+9*f,y-(5+flap)*f),
                new Point(x+4*f,y-f),new Point(x,y+1.5*f),new Point(x-4*f,y-f)},ink);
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
            for(int i=0;i<4;i++)Bird(cx-r*(.62+.216*i)+wave*5,h*(.207+i*.073),(.39+.07*i)*k);
            break;
        }
        case "moon":
        case "planet": {
            double r=h*.32;
            p.Halo(cx,cy,r*1.48,"#75FEEDB4");
            if(l.Mark=="moon") {
                var shape=new CombinedGeometry(GeometryCombineMode.Exclude,
                    new EllipseGeometry(new Point(cx,cy),r,r),new EllipseGeometry(new Point(cx+r*.43,cy-r*.26),r*.91,r*.91));
                d.DrawGeometry(Paint.Fade("#FFFFF3","#FFD497"),null,shape);
                Star(cx+r*.50,cy+r*.08,r*.13,ink);
            }else {
                p.Dot(cx,cy,r,Paint.Fade("#FFEDD2","#A6858D",69));
                d.PushTransform(new RotateTransform(-18-wave*4,cx,cy));
                p.Ring(cx,cy,r*1.64,r*.31,ink,1.6*k);
                p.Ring(cx,cy,r*1.84,r*.39,glow,.65*k);
                d.Pop();Star(cx+r*1.42,cy-r*.72,5*k,ink);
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
            for(int i=0;i<4;i++) {d.PushOpacity(1-i*.19);p.Ring(cx,cy+h*.05,k*(18+i*19+wave*6),k*(6+i*7+wave*2),ink,1.4*k);d.Pop();}
            p.Dot(cx,cy-k*12-wave*8,6*k,ink);break;
        case "flight":
            for(int i=0;i<8;i++)Bird(cx+(i-3)*w*.102+wave*k*8,cy+(Math.Abs(i-3)*.065+Math.Sin(i*22)*.083)*h,k*(i==3?1.62:.91-(i%3)*.12));
            break;
        case "sail":
            p.Path(new[]{new Point(cx-k,cy-h*.36),new Point(cx-38*k,cy+10*k),new Point(cx-k,cy+9*k)},"#FFF5D8");
            p.Path(new[]{new Point(cx+3*k,cy-h*.22),new Point(cx+28*k,cy+7*k),new Point(cx+3*k,cy+9*k)},glow);
            p.Path(new[]{new Point(cx-48*k,cy+15*k),new Point(cx+38*k,cy+15*k),new Point(cx+25*k,cy+25*k),new Point(cx-32*k,cy+25*k)},ink);
            for(int i=0;i<4;i++)p.Line(cx-(52-i*9)*k+wave*4,cy+(33+i*6)*k,cx+(38+i%2*23)*k,cy+(33+i*6)*k,ink,1.1*k);
            break;
        case "petals":
        case "sprig":
            bool sprig=l.Mark=="sprig";
            if(sprig)p.Path(Enumerable.Range(0,60).Select(i=>new Point(cx+(i-30)*k*3.2,cy-h*.23*Math.Sin((i-30)*.044))),null,ink,2*k);
            for(int i=0;i<14;i++) {
                double x=cx+(sprig?(i-7)*k*12.6:w*.33*Math.Sin((i-7)*71.9))+wave*(sprig?1:10);
                double y=cy+(sprig?-h*.23*Math.Sin((i-7)*.176)+(i%2==0?8:-8)*k:h*.28*Math.Cos(i*1.88)+wave*9);
                d.PushTransform(new RotateTransform(sprig?(i%2==0?52:-27):i*19+motion*21,x,y));
                d.DrawEllipse(Paint.Fade(sprig?"#E0E8A8":"#FFF5E8",sprig?"#4B8568":"#E99794"),null,new Point(x,y),6*k,13*k);d.Pop();
            }
            break;
        case "arc":case "mistbow": {
            var colors=l.Mark=="arc"?new[]{ink}:new[]{"#FFF3BB","#A8FFF9","#FFA28A","#BDC3FF"};
            for(int i=0;i<colors.Length;i++) {
                d.PushOpacity(l.Mark=="arc"?.66:.42);
                p.Path(Enumerable.Range(0,91).Select(j=>new Point(cx+w*(j-45)/120,cy+h*(.26-.47*Math.Sin(Math.PI*j/90)) +i*k*4)),null,colors[i],l.Mark=="arc"?1.4*k:5*k);
                d.Pop();
            }
            Star(cx,cy-h*.186,7*k,glow);break;
        }
        case "constellation":
        case "trace":
        case "ink": {
            var paths=plan.HasArt?plan.Lines.Select(a=>a.Select(t=>new Point(w*(.06+.0088*(double)t[0]),h*(.08+.0084*(double)t[1]))).ToArray()).ToArray():
               new[]{new[]{new Point(.13*w,.58*h),new Point(.32*w,.31*h),new Point(cx,cy),new Point(.62*w,.22*h),new Point(.81*w,.43*h)}};
            int j=0;
            foreach(var path in paths) {
                bool closed=path.Length>2&&path[0]==path[path.Length-1] && l.Mark=="ink";
                if(closed)d.DrawGeometry(Paint.Fade(j%2==0?"#FFFBE6":"#D9A567",j%2==0?"#ECC18B":"#94633B",55+j*17),
                    Paint.Stroke(l.BrightArt?"#E7CE93":"#805C45",k*.7),Paint.Curve(path,true));
                else {
                    p.Path(path,null,ink,k*1.16);
                    if(l.Mark!="ink")foreach(var x in path)Star(x.X,x.Y,k*(j==0?4:2)+wave,glow);
                }
                j++;
            }
            break;
        }
        }
        d.Pop();
    }
}
