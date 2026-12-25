using System;
using System.Collections.Generic;
using System.Linq;
using Newtonsoft.Json.Linq;

namespace FangDesk;

internal readonly struct Box {
    public readonly double X,Y,W,H;
    public double Right=>X+W;
    public double Bottom=>Y+H;
    public double CX=>X+W/2;
    public double CY=>Y+H/2;
    public bool Shown=>W>0 && H>0;
    public Box(double x,double y,double w,double h) {X=x;Y=y;W=w;H=h;}
    public double[] Array()=>new[]{X,Y,W,H};
    public bool Inside(Box other)=>X>=other.X && Right<=other.Right && Y>=other.Y && Bottom<=other.Bottom;
    public bool Hits(Box other,double gap=0)=>X<other.Right+gap && Right>other.X-gap && Y<other.Bottom+gap && Bottom>other.Y-gap;
    public Box Inset(double d)=>new Box(X+d,Y+d,W-2*d,H-2*d);
}

internal sealed class WallpaperSample {
    // A thumbnail of the local wallpaper file, never a desktop screenshot.
    public int Width=0,Height=0;
    public byte[] Bgra=null;
    public bool Mountain;
    public string Tone="sunrise";
    public string Scene="plain";
    public double Light(double x,double y) {
        if(Bgra==null)return .28;
        int k=Index(x,y);
        return (.21*Bgra[k+2]+.72*Bgra[k+1]+.07*Bgra[k])/255d;
    }
    int Index(double x,double y)=>4*(Math.Max(0,Math.Min((int)(y*Height),Height-1))*Width+Math.Max(0,Math.Min((int)(x*Width),Width-1)));
    public void Analyze() {
        if(Bgra==null||Mountain)return;
        double light=0,blue=0,green=0,warm=0,waves=0,petals=0,detail=0;
        int n=0;
        for(int y=1;y<26;y++)for(int x=1;x<41;x++) {
            double u=x/41d,v=y/26d;
            var k=Index(u,v);int b=Bgra[k],g=Bgra[k+1],r=Bgra[k+2];
            n++;light+=Light(u,v);detail+=Math.Abs(Light(u,v)-Light(u+.012,v));
            if(b>r+15 && g>r+4) blue++;
            if(g>r+5 && g>b+4)green++;
            if(r>b+22)warm++;
            if(v>.51 && b>r+14 && g>r+10)waves++;
            if(r>g+21 && b>g+3 && r>160)petals++;
        }
        Tone=light/n<.36?"night":green>n*.09?"grove":blue>warm?"coast":"sunrise";
        Scene=detail/n>.126?"busy":green>n*.11?"grove":light/n<.32?"night":
              petals>n*.17?"bloom":waves>n*.23?"water":blue>n*.27?"sky":warm>n*.45?"warm":"plain";
    }
    public double At(Box b,double w,double h,out double texture) {
        double t=0,sum=0;
        for(int i=0;i<16;i++)for(int j=0;j<8;j++) {
            double x=(b.X+b.W*(i+.5)/16)/w,y=(b.Y+b.H*(j+.5)/8)/h;
            double a=Light(x,y);
            sum+=a;t+=Math.Abs(a-Light(x+.009,y))+Math.Abs(a-Light(x,y+.011));
        }
        texture=t/256;return sum/128;
    }
    public string Pick(Plan p) {
        if(p.Motif!="auto")return p.Motif;
        if(Mountain)return "sun";
        return Scene switch {
            "night"=>p.Action=="focus"?"aurora":"meteor","grove"=>"fireflies",
            "bloom"=>"petals","water"=>"tide","sky"=>"flight","warm"=>"sun",
            _=>"glint"
        };
    }
}
internal sealed class Tile {
    public string Key,Size,Side;
    public Box Frame;
}

internal sealed class Layout {
    public List<Tile> Tiles=new List<Tile>();
    public Box Clock,Art,Safe;
    public string Mark;
    public double W,H;
    public bool BrightTime,BrightArt;
    public List<Box> Taken;
    public bool Fits(Box b,double pad=5) => b.Inside(Safe) && !Taken.Any(o=>o.Hits(b,pad));
    public IEnumerable<Box> Frames() {
        if(Clock.Shown)yield return Clock;
        if(Art.Shown)yield return Art;
        foreach(var tile in Tiles)yield return tile.Frame;
    }
    public static List<Box> Reserved(Plan p,double w,double h) {
        var result=new List<Box>();
        var a=p.Raw["layout"]?["reserved"] as JArray;
        if(a==null)return result;
        var basis=p.Raw["layout"]["basis"];
        double sx=w/(double)basis[0],sy=h/(double)basis[1];
        foreach(var r in a)result.Add(new Box((double)r[0]*sx,(double)r[1]*sy,(double)r[2]*sx,(double)r[3]*sy));
        return result;
    }
    public static Layout Make(Plan p,WallpaperSample sky,double w,double h,Box work,IEnumerable<Box> occupied,bool hasPhotos) {
        var scene=new Layout {W=w,H=h,Safe=work.Inset(5),Mark=sky.Pick(p),Taken=occupied.Concat(Reserved(p,w,h)).ToList()};
        double k=Math.Min(1.35,Math.Min(w/1700,work.H/915));
        if(p.Sky)scene.PositionSky(p,sky,Math.Max(.57,k));
        if(p.Widgets)scene.PositionCards(p,Math.Max(.59,k),hasPhotos);
        return scene;
    }
    void PositionSky(Plan p,WallpaperSample sky,double k) {
        var k0=Math.Min(Math.Max(W/1920,H/1080),Math.Min(H/780,W/950));
        var tc=sky.Mountain?H*.5-286*k0:Math.Max(Safe.Y+68*k,H*.159);
        var list=new List<(Box b,double score)>();
        foreach(double scale in new[]{1,.82,.66}) {
            var w=280*k*scale;var h=118*k*scale;
            for(double y=Safe.Y+6;y+h<Math.Min(Safe.Bottom,H*.43);y+=6) {
                var b=new Box(W/2-w/2,y,w,h);
                if(!Fits(b))continue;
                sky.At(b,W,H,out var texture);
                list.Add((b,Math.Abs(b.CY-tc)/H+.23*(1-scale)+texture*.38));
            }
        }
        if(list.Count>0) {
            Clock=list.OrderBy(t=>t.score).First().b;
            BrightTime=sky.At(Clock,W,H,out _)<.54;Taken.Add(Clock);
        }
        if(!Clock.Shown)return;
        var desired=Mark;
        foreach(var mark in new[]{desired,"glint"}.Distinct()) {
            bool small=mark=="glint",orb=mark=="sun"||mark=="moon"||mark=="planet"||mark=="ripple";
            bool wide=mark=="aurora"||mark=="tide"||mark=="fireflies"||mark=="flight";
            double w=(small?108:orb?244:wide?480:366)*k, h=(small?74:orb?207:wide?158:138)*k;
            double tx=W*.5,ty=H*.383;
            if(sky.Mountain && mark=="sun") {
                w=244*k0;h=207*k0;ty=H*.5-114*k0;
            }else if(mark=="tide"||mark=="ripple"||mark=="sail")ty=H*.605;
            else if(mark=="aurora" || mark=="fireflies"|| mark=="flight") {tx=W*.565;ty=H*.362;}
            else if(p.HasArt){tx=W*.372;ty=H*.41;}
            var candidates=new List<(Box b,double score)>();
            for(int x=-5;x<=5;x++)for(int y=-4;y<=5;y++) {
                var box=new Box(tx-w/2+x*W*.04,ty-h/2+y*H*.035,w,h);
                if(box.X<W*.192 || box.Right>W*.808 || box.Bottom>H*.745 || !Fits(box,4))continue;
                sky.At(box,W,H,out double texture);
                if(texture>.15 && !small && !sky.Mountain && p.Motif=="auto")continue;
                double penalty=Math.Abs(x)*.013+Math.Abs(y)*.022+(sky.Mountain?0:.9*texture);
                candidates.Add((box,penalty));
            }
            if(candidates.Count==0)continue;
            Mark=mark; Art=candidates.OrderBy(t=>t.score).First().b;
            BrightArt=sky.At(Art,W,H,out _)<.55;Taken.Add(Art);return;
        }
        Mark="none";
    }
    void PositionCards(Plan plan,double k,bool hasPhotos) {
        var omit=plan.Raw["layout"]?["omit"]?.Values<string>().ToArray()??Array.Empty<string>();
        double edge=Math.Max(12,16*k),gap=Math.Max(9,14*k);
        double full=Math.Min(Math.Round(344*k),Math.Floor(W*.247));
        double half=(full-gap)/2;
        if(half<75)return;
        var keys=plan.ToolOrder();
        if(plan.IsClassic && plan.Cards.Count==0 && plan.Scope=="all" && plan.Raw["tools"]==null)
            keys=new[]{"calendar","hour","wishes", "year",hasPhotos?"photo":"resume"};
        if(!hasPhotos && keys.Contains("photo") && !keys.Contains("resume") && plan.Fill.Length==0)
            keys=keys.Select(s=>s=="photo"?"resume":s).ToArray();
        foreach(var key in keys) {
            if(omit.Contains(key) || key=="photo"&&!hasPhotos || key=="milestone" && plan.Raw["milestone"]==null)continue;
            var style=plan.Styles[key];
            var card=plan.Cards.Find(t=>t.File==key);
            string size=card?.Size??(string)style?["size"]??(key=="year"?"4x4":"2x1");
            if(size=="1x1" && new[]{"calendar","wishes","hour","resume"}.Contains(key))size="2x1";
            string side=card?.Side??(string)style?["side"];
            if(plan.IsClassic && side==null)side=(key=="calendar"||key=="hour"||key=="wishes")?"left":"right";
            var candidates=new List<(Tile tile,double score)>();
            foreach(var s in new[]{"left","right"}) {
                double tw=size=="1x1"?half:full,th=size=="4x4"?full:half;
                var existing=Tiles.Where(t=>t.Side==s).ToList();
                double start=Safe.Y+Math.Max(6,Math.Min(64*k,Safe.H*.059));
                var xs=new List<double>{0};
                if(size=="1x1")xs.Add(half+gap);
                // Reserve space for the left-hand Recycle Bin, app shortcuts or another rail.
                for(int dx=24;dx<=Math.Min(212,W*.142);dx+=24)xs.Add(dx);
                foreach(double shift in xs) {
                    double x=s=="left"?Safe.X+edge+shift:Safe.Right-edge-tw-shift;
                    if(s=="left" ? x+tw>W*.394:x<W*.606)continue;
                    var ys=new List<double>{start};
                    ys.AddRange(existing.Select(t=>t.Frame.Bottom+gap));
                    ys.AddRange(Taken.Where(t=>t.Bottom>=start && t.Bottom<Safe.Bottom).Select(t=>t.Bottom+gap));
                    if(size=="1x1")ys.AddRange(existing.Select(t=>t.Frame.Y));
                    foreach(double y in ys.Distinct().OrderBy(y=>y)) {
                        var b=new Box(x,y,tw,th);
                        if(!Fits(b,gap*.75) || (x<W*.70 && b.Right>W*.30 && b.Bottom>H*.745)) continue;
                        // Prefer a single vertical edge, even when only the upper icons require an inset.
                        double stagger=existing.Count==0?0:existing.Min(t=>Math.Abs(s=="left"?t.Frame.X-b.X:t.Frame.Right-b.Right));
                        double cost=(y-start)+shift*.72+(side!=null && side!=s ? H*.68:0)+stagger*1.45;
                        if(existing.Count==0)cost-=H*.12;
                        candidates.Add((new Tile {Key=key,Size=size,Side=s,Frame=b},cost));
                        break;
                    }
                }
            }
            if(candidates.Count==0)continue;
            var t0=candidates.OrderBy(c=>c.score).First().tile;
            Tiles.Add(t0);Taken.Add(t0.Frame);
        }
    }

    // The shell decides whether to snap to a grid. Never change the viewer's global arrangement setting.
    public static Box[] FolderRow(int n,Box work,double pitchX,double pitchY,IEnumerable<Box> occupied) {
        if(n<3||n>5||pitchX<25||pitchY<25||pitchX>work.W*.25||pitchY>work.H*.32)return Array.Empty<Box>();
        var avoid=occupied.ToArray();
        double dx=pitchX*2*n<work.W*.58?pitchX*2:pitchX;
        foreach(double y in new[]{.825,.735,.90,.645})foreach(double offset in new[]{0d,-.5,.5,-1d,1d}) {
            var frames=Enumerable.Range(0,n).Select(i=>new Box(
                work.CX+(i-(n-1)/2d)*dx+pitchX*offset-pitchX/2,
                work.Y+work.H*y-pitchY/2,pitchX,pitchY)).ToArray();
            if(frames.All(frame=>frame.Inside(work)&&!avoid.Any(b=>frame.Hits(b,6))))return frames;
        }
        return Array.Empty<Box>();
    }
}
