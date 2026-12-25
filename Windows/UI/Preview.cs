using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using static FangDesk.L;

namespace FangDesk;

internal static class Preview {
    public static void Render(Paint p,double w,double h,Profile profile,Layout layout,WallpaperSample sample,
        BitmapSource wall,int mode,Moments state,string[] folders=null,bool captions=false,BitmapSource photo=null,BitmapSource exampleCard=null) {
        p.R(0,0,w,h,"#243044");
        if(wall!=null)Photos.Draw(p.D,wall,new Rect(0,0,w,h),mode);
        void Frame(Box box,double width,double height,Action body) {
            if(!box.Shown)return;
            p.D.PushTransform(new TranslateTransform(box.X,box.Y));p.D.PushTransform(new ScaleTransform(box.W/width,box.H/height));
            body();p.D.Pop();p.D.Pop();
        }
        if(layout.Art.Shown)Frame(layout.Art,layout.Art.W,layout.Art.H,()=>Sky.Draw(p,layout,sample,profile.Plan,state,0));
        Frame(layout.Clock,280,118,()=>Sky.Clock(p,profile.Plan,state,layout.BrightTime));
        foreach(var tile in layout.Tiles) {
            Tiles.Size(tile.Size,out double tw,out double th);
            Frame(tile.Frame,tw,th,()=>{
                if(!profile.Html.ContainsKey(tile.Key))Tiles.Draw(p,tile,profile,sample,state,photo);
                else if(exampleCard!=null && tile.Key==profile.Plan.Target) {
                    p.D.PushClip(new RectangleGeometry(new Rect(0,0,tw,th),22,22));
                    p.D.DrawImage(exampleCard,new Rect(0,0,tw,th));
                    p.D.Pop();
                }else {
                    var pal=Palette.Make(sample.Tone);
                    p.D.PushClip(new RectangleGeometry(new Rect(0,0,tw,th),22,22));
                    p.R(0,0,tw,th,Tiles.Wash(pal));p.Mountains(0,th*.34,tw,th*.66,pal);
                    p.Text(T("个性卡片","Personal card"),18,18,tw-34,16,pal.Ink,true);
                    p.Text("HTML",18,49,tw-34,13,pal.Accent);p.D.Pop();
                }
            });
        }
        if(folders!=null && folders.Length>0) {
            double step=Math.Min(w*.0935,174);double d=Math.Max(36,step*.43);
            for(int i=0;i<folders.Length;i++){
                double x=w/2+(i-(folders.Length-1)/2d)*step,y=h*.775;
                p.Folder(x-d/2,y,d,i,sample.Tone);
                if(captions)p.Text(folders[i],x-step*.46,y+d,step*.92,Math.Max(10,d*.17),"#FFFDF4",true,1,0,"Segoe UI, Microsoft YaHei UI",true);
            }
        }
    }
    public static BitmapSource Image(int w,int h,Profile profile,Picture wall,string[] folders,Moments state=null,
        IEnumerable<Box> occupied=null,BitmapSource photo=null,Box? work=null,bool? mountain=null,BitmapSource exampleCard=null) {
        var image=Photos.Decode(wall.Path,w);
        var sample=Photos.Inspect(wall.Path,wall.Position,mountain??(profile.Plan.Wall=="mountain"),w,h);
        var layout=Layout.Make(profile.Plan,sample,w,h,work??new Box(0,0,w,h-48),occupied??Array.Empty<Box>(),photo!=null);
        var visual=new DrawingVisual();
        using(var ctx=visual.RenderOpen()) Render(new Paint(ctx),w,h,profile,layout,sample,image,wall.Position,state??new Moments(),folders,true,photo,exampleCard);
        var rendered=new RenderTargetBitmap(w,h,96,96,PixelFormats.Pbgra32);
        rendered.Render(visual);rendered.Freeze();return rendered;
    }
}
