using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Newtonsoft.Json.Linq;

namespace FangDesk;

internal sealed class Palette {
    internal string Paper,Wash,Ink,Accent,Sun,Back,Mid,Fore,Pattern="ridges";
    public Palette(string paper,string wash,string ink,string accent,string sun,string back,string mid,string fore) {
        Paper=paper;Wash=wash;Ink=ink;Accent=accent;Sun=sun;Back=back;Mid=mid;Fore=fore;
    }
    public static Palette Make(string tone,JToken style=null) {
        var p=tone switch {
            "night"=>new Palette("#243652","#141F33","#FFF6DB","#F2BD85","#DBEAFF","#587895","#345270","#142842"),
            "coast"=>new Palette("#FBFFFE","#CBE7EC","#173D54","#21748A","#FFE39B","#8DC1C8","#4A98A6","#1E5379"),
            "grove"=>new Palette("#FFFDF0","#DDE9D1","#193F39","#366F58","#FFE299","#9EBA92","#528C7B","#284A43"),
            _=>new Palette("#FFFCF5","#FAE7CD","#392526","#9E4B24","#FFF0BE","#F2A764","#DB6F51","#68334E")
        };
        if(style!=null) {
            p.Paper=(string)style["paper"]?[0]??p.Paper;p.Wash=(string)style["paper"]?[1]??p.Wash;
            p.Ink=(string)style["ink"]??p.Ink;p.Accent=(string)style["accent"]??p.Accent;
            p.Pattern=(string)style["pattern"]??p.Pattern;
        }
        return p;
    }
}

// All desktop elements draw at logical dimensions. WPF handles display scaling.
internal sealed class Paint {
    public DrawingContext D;
    public Paint(DrawingContext context) {D=context;}
    static readonly Dictionary<string,SolidColorBrush> BrushesByColor=new Dictionary<string,SolidColorBrush>();
    public static Color ColorOf(string hex)=>(Color)ColorConverter.ConvertFromString(hex);
    internal static SolidColorBrush B(string hex) {
        if(!BrushesByColor.TryGetValue(hex,out var brush)) {
            brush=new SolidColorBrush(ColorOf(hex));brush.Freeze();
            if(BrushesByColor.Count<512)BrushesByColor[hex]=brush;
        }
        return brush;
    }
    public static LinearGradientBrush Fade(string a,string b,double angle=90)=>new LinearGradientBrush(ColorOf(a),ColorOf(b),angle);
    public static string Mix(string a,string b,double t) {
        var c=ColorOf(a);var d=ColorOf(b);
        return $"#{(byte)(c.R+(d.R-c.R)*t):X2}{(byte)(c.G+(d.G-c.G)*t):X2}{(byte)(c.B+(d.B-c.B)*t):X2}";
    }
    public void R(double x,double y,double w,double h,Brush fill,double r=0)=>D.DrawRoundedRectangle(fill,null,new Rect(x,y,Math.Max(0,w),Math.Max(0,h)),r,r);
    public void R(double x,double y,double w,double h,string fill,double r=0)=>R(x,y,w,h,B(fill),r);
    public void Dot(double x,double y,double r,Brush fill)=>D.DrawEllipse(fill,null,new Point(x,y),r,r);
    public void Dot(double x,double y,double r,string fill)=>Dot(x,y,r,B(fill));
    public void Ring(double x,double y,double a,double b,string color,double weight=1)=>D.DrawEllipse(null,Stroke(color,weight),new Point(x,y),a,b);
    public void Halo(double x,double y,double r,string center) => Dot(x,y,r,new RadialGradientBrush(ColorOf(center),Color.FromArgb(0,255,242,173)));
    public static Pen Stroke(string color,double size=1)=>new Pen(B(color),size){StartLineCap=PenLineCap.Round,EndLineCap=PenLineCap.Round,LineJoin=PenLineJoin.Round};
    public void Line(double x,double y,double x2,double y2,string color,double size=1)=>D.DrawLine(Stroke(color,size),new Point(x,y),new Point(x2,y2));
    public static StreamGeometry Curve(IEnumerable<Point> pts,bool closed) {
        var g=new StreamGeometry();
        using(var ctx=g.Open()) {
            bool start=true;
            foreach(var pt in pts) {
                if(start)ctx.BeginFigure(pt,closed,closed);else ctx.LineTo(pt,true,true);
                start=false;
            }
        }
        g.Freeze();return g;
    }
    public void Path(IEnumerable<Point> pts,string fill=null,string stroke=null,double size=1) =>
        D.DrawGeometry(fill==null?null:B(fill),stroke==null?null:Stroke(stroke,size),Curve(pts,fill!=null));
    public void Text(string value,double x,double y,double w,double font,string color,bool strong=false,int align=0,
                     double height=0,string family="Segoe UI, Microsoft YaHei UI, Microsoft YaHei",bool shadow=false) {
        if(string.IsNullOrEmpty(value)||w<=0)return;
        var ft=new FormattedText(value,CultureInfo.CurrentUICulture,FlowDirection.LeftToRight,
            new Typeface(new FontFamily(family),FontStyles.Normal,strong?FontWeights.SemiBold:FontWeights.Normal,FontStretches.Normal),
            font,B(color),1) {
                MaxTextWidth=w,MaxLineCount=height>0?Math.Max(1,(int)(height/(font*1.22))):1,
                Trimming=TextTrimming.CharacterEllipsis,TextAlignment=align==0?TextAlignment.Left:align==1?TextAlignment.Center:TextAlignment.Right
            };
        if(shadow) {
            ft.SetForegroundBrush(B(color=="#FFFDF4"?"#730B1726":"#66FFFFFF"));D.DrawText(ft,new Point(x,y+1.25));ft.SetForegroundBrush(B(color));
        }
        D.DrawText(ft,new Point(x,y));
    }
    public void Mountains(double x,double y,double w,double h,Palette theme,bool sun=true,int seed=3) {
        if(theme.Pattern=="plain")return;
        D.PushClip(new RectangleGeometry(new Rect(x,y,w,h)));
        if(theme.Pattern=="orbit") {
            Halo(x+w*.74,y+h*.66,h*.52,"#28FFF4D8");
            for(int i=0;i<4;i++) {
                D.PushOpacity(.28-i*.05);
                Ring(x+w*.73,y+h*.78,h*(.32+i*.14),h*(.18+i*.08),theme.Back,.9);
                D.Pop();
            }
        }else if(theme.Pattern=="dots") {
            for(int i=0;i<36;i++){
                D.PushOpacity(i%7==0?.34:.18);
                Dot(x+((i*37)%24)*w/24,y+((i*13)%6+1)*h/7,i%7==0?1.8:.9,theme.Back);
                D.Pop();
            }
        }else{
            if(sun) {
                Halo(x+w*.694,y+h*.43,h*.52,"#B6FFF6C6");
                Dot(x+w*.694,y+h*.43,Math.Min(w*.21,h*.245),Fade("#FFFFEE",theme.Sun));
            }
            var cols=new[]{theme.Back,Mix(theme.Back,theme.Mid,.49),theme.Mid,Mix(theme.Mid,theme.Fore,.54),theme.Fore};
            for(int row=0;row<5;row++) {
                var pts=new List<Point>{new Point(x,y+h+1)};
                int N=(int)(w/3)+1;
                for(int i=0;i<=N;i++) {
                    var u=i/(double)N;
                    var n=theme.Pattern=="waves"?.054*Math.Sin(13*u+row*2):.088*Math.Sin(7*u+row*.7+seed)+.042*Math.Sin(26*u-row*2)+.023*Math.Cos(86*u-row)+.012*Math.Sin(346*u);
                    pts.Add(new Point(x+u*w,y+h*(.46+.106*row+n)));
                }
                pts.Add(new Point(x+w,y+h+1));Path(pts,cols[row]);
            }
        }
        D.Pop();
    }
    public void Folder(double x,double y,double size,int index,string tone) {
        string[] colors=tone=="night"?new[]{"#5D75C7","#CC805F","#628DA1","#539989","#996BA7"}:
            new[]{"#F2A44B","#E17D62","#66A7CF","#68A98B","#A186C1"};
        var c=colors[index%colors.Length];
        D.PushTransform(new TranslateTransform(x,y));D.PushTransform(new ScaleTransform(size/100,size/100));
        R(2,11,44,30,Mix(c,"#FFFFFF",.28),7);R(2,18,96,69,c,8);
        R(8,22,84,58,"#EEFFFFFF",6);
        R(1,27,98,62,Fade(Mix(c,"#FFFFFF",.46),c),9);
        D.PushClip(new RectangleGeometry(new Rect(1,27,98,62),9,9));
        Mountains(0,40,100,54,new Palette(c,c,c,c,c,Mix(c,"#FFFFFF",.28),c,Mix(c,"#332B50",.23)),false,index+2);
        D.Pop();
        string glyph=new[]{"✧","◇","△","○","✦"}[index%5];
        Text(glyph,25,35,50,27,"#FFFFFFFF",true,1);D.Pop();D.Pop();
    }
    internal static void Decorate(OwnedDirectory record,string folder,int index,string tone) {
        // Use relative icon references, only inside newly created folders. Cleanup requires
        // matching content in the recovery ledger. No shell registry or icon cache edits.
        try {
            var drawing=new DrawingVisual();
            using(var ctx=drawing.RenderOpen())new Paint(ctx).Folder(0,0,256,index,tone);
            var image=new RenderTargetBitmap(256,256,96,96,PixelFormats.Pbgra32);
            image.Render(drawing);
            var png=new PngBitmapEncoder();png.Frames.Add(BitmapFrame.Create(image));
            using var payload=new MemoryStream();png.Save(payload);
            using var ico=new MemoryStream();
            using(var writer=new BinaryWriter(ico,System.Text.Encoding.UTF8,true)) {
                writer.Write((short)0);writer.Write((short)1);writer.Write((short)1);
                writer.Write(0);writer.Write((short)1);writer.Write((short)32);
                writer.Write((int)payload.Length);writer.Write(22);writer.Write(payload.ToArray());
            }
            void Write(string name,byte[] data) {
                var path=System.IO.Path.Combine(folder,name);
                using(var file=new FileStream(path,FileMode.CreateNew,FileAccess.Write))file.Write(data,0,data.Length);
                record.Decorations[name]=Identity.Hash(path);
                File.SetAttributes(path,FileAttributes.Hidden|FileAttributes.System);
            }
            Write("FangDesk.ico",ico.ToArray());
            var utf16=System.Text.Encoding.Unicode;
            Write("desktop.ini",utf16.GetPreamble().Concat(utf16.GetBytes("[.ShellClassInfo]\r\nIconResource=FangDesk.ico,0\r\n")).ToArray());
            File.SetAttributes(folder,File.GetAttributes(folder)|FileAttributes.ReadOnly);
        }catch { /* An unavailable folder icon never prevents a normal Explorer folder. */ }
    }
}
