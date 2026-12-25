using System;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Microsoft.Win32;
using static FangDesk.Check;
using static FangDesk.L;

namespace FangDesk;

internal sealed class Picture {
    public string Path,Monitor;
    public int Position=4;
    public bool Static;
    public bool Same(Picture other) => other!=null && Monitor==other.Monitor && Disk.Names.Equals(Path,other.Path)
        && Position==other.Position && Static==other.Static;
}
internal interface IWallpaper {
    Picture Current();
    bool Set(string monitor,string file);
}
internal sealed class WindowsWallpaper:IWallpaper {
    [StructLayout(LayoutKind.Sequential)]
    struct Bounds {public int L,T,R,B;}
    [ComImport,Guid("B92B56A9-8B55-4E14-9A89-0199BBB6F93B"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IDesktopWallpaper {
        void SetWallpaper([MarshalAs(UnmanagedType.LPWStr)]string monitor,[MarshalAs(UnmanagedType.LPWStr)]string path);
        void GetWallpaper([MarshalAs(UnmanagedType.LPWStr)]string monitor,[MarshalAs(UnmanagedType.LPWStr)]out string path);
        void GetMonitorDevicePathAt(uint index,[MarshalAs(UnmanagedType.LPWStr)]out string monitor);
        void GetMonitorDevicePathCount(out uint count);
        [PreserveSig]int GetMonitorRECT([MarshalAs(UnmanagedType.LPWStr)]string monitor,out Bounds rect);
        void SetBackgroundColor();void GetBackgroundColor();void SetPosition();void GetPosition(out int position);
        void SetSlideshow();void GetSlideshow();void SetSlideshowOptions();void GetSlideshowOptions();void AdvanceSlideshow();
        void GetStatus(out uint status);void Enable();
    }
    IDesktopWallpaper Open()=>(IDesktopWallpaper)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("C2CF3110-460E-4FC1-B9D0-8A1C0C9CC4BD")));
    public Picture Current() {
        IDesktopWallpaper host=null;
        try {
            host=Open();host.GetMonitorDevicePathCount(out uint count);
            host.GetPosition(out int mode);host.GetStatus(out uint status);
            for(uint i=0;i<count;i++) {
                host.GetMonitorDevicePathAt(i,out string id);
                if(host.GetMonitorRECT(id,out Bounds b)!=0||b.L!=0||b.T!=0||b.R<=0||b.B<=0)continue;
                host.GetWallpaper(id,out string file);
                var kind=Registry.GetValue(@"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\Wallpapers","BackgroundType",null);
                bool still=(kind==null||Convert.ToInt32(kind)==0) && (status&6)==0 && (status&1)!=0 && mode!=5 && mode!=1;
                return new Picture {Monitor=id,Path=file,Position=mode,Static=still && Photos.Valid(file)};
            }
        }catch{}finally{if(host!=null)Marshal.ReleaseComObject(host);}
        return new Picture();
    }
    public bool Set(string monitor,string path) {
        IDesktopWallpaper host=null;
        try {
            if(string.IsNullOrWhiteSpace(monitor) || !Photos.Valid(path))return false;
            host=Open();host.SetWallpaper(monitor,path);return true;
        }catch{return false;}finally{if(host!=null)Marshal.ReleaseComObject(host);}
    }
}

internal sealed class WallChanges {
    readonly IWallpaper Host;
    readonly string Home;
    internal WallChanges(IWallpaper host,string home) {Host=host;Home=Path.Combine(home,"Wallpaper");}
    string SaveCopy(string source) {
        That(Photos.Valid(source),"Missing local picture");
        Directory.CreateDirectory(Home);
        That(!Disk.Link(File.GetAttributes(Home)),"Unusable wallpaper folder");
        string copy=Path.Combine(Home,Guid.NewGuid().ToString("N")+Path.GetExtension(source).ToLowerInvariant());
        File.Copy(source,copy,false);
        That(Identity.Hash(copy)==Identity.Hash(source) && Photos.Decode(copy,240)!=null,"Cannot verify wallpaper copy");
        return copy;
    }
    bool Own(string path) => !string.IsNullOrWhiteSpace(path) && Disk.Names.Equals(Path.GetDirectoryName(path),Home) &&
        Guid.TryParseExact(Path.GetFileNameWithoutExtension(path),"N",out _) && Photos.Valid(path);
    internal bool Apply(Organizer organizer, Picture seen, string source) {
        var l=organizer.Log;
        var current=Host.Current();
        if(!current.Static || !seen.Same(current) || Photos.Decode(current.Path,160)==null || !Photos.Valid(source))return false;
        if(l.Replacement!=null && (!Own(l.Replacement)||!Disk.Names.Equals(l.Replacement,current.Path)||l.Monitor!=current.Monitor||
            Identity.Hash(current.Path)!=l.ReplacementHash))return false;
        string prev=l.Replacement,hash=l.ReplacementHash;
        if(prev==null){
            l.Original=current.Path;l.Backup=SaveCopy(current.Path);l.Monitor=current.Monitor;
        }
        var copy=SaveCopy(source);
        l.Replacement=copy;l.ReplacementHash=Identity.Hash(copy);
        organizer.Persist();
        if(!Host.Set(current.Monitor,copy)) {
            l.Replacement=prev;l.ReplacementHash=hash;organizer.Persist();
            return false;
        }
        var read=Host.Current();
        l.ChangedWall=Disk.Names.Equals(read.Path,copy)&&read.Monitor==current.Monitor;
        organizer.Persist();return l.ChangedWall;
    }
    internal string Restore(Organizer organizer) {
        var l=organizer.Log;
        if(l.Replacement==null)return "unchanged";
        var current=Host.Current();
        if(l.Monitor!=current.Monitor || !current.Static)return "unavailable";
        if(!Disk.Names.Equals(l.Replacement,current.Path)) {
            l.Replacement=null;l.ChangedWall=false;organizer.Persist();return "preserved";
        }
        if(!Own(l.Replacement)||Identity.Hash(l.Replacement)!=l.ReplacementHash || !Own(l.Backup))return "unavailable";
        string original=Photos.Valid(l.Original) && Identity.Hash(l.Original)==Identity.Hash(l.Backup)?l.Original:l.Backup;
        if(!Host.Set(l.Monitor,original)||!Disk.Names.Equals(Host.Current().Path,original))return "unavailable";
        l.Replacement=null;l.ChangedWall=false;organizer.Persist();
        return "restored";
    }
}
internal static class Photos {
    internal static bool Valid(string path) {
        try {
            if(string.IsNullOrWhiteSpace(path) || !new[]{"jpg","jpeg","png","bmp"}.Contains(Categories.Ext(path)))return false;
            var info=new FileInfo(Disk.Local(path));
            return info.Exists && info.Length>0 && info.Length<=83886080 && !Disk.Link(info.Attributes);
        }catch{return false;}
    }
    internal static BitmapSource Decode(string file,int width) {
        try {
            if(!Valid(file))return null;
            using var stream=File.OpenRead(file);
            // StreamSource has no URI to invalidate. WIC must finish while the stream is open.
            var flags=BitmapCreateOptions.IgnoreColorProfile;
            var bounds=BitmapDecoder.Create(stream,flags,BitmapCacheOption.None).Frames[0];
            if(bounds.PixelHeight<1||bounds.PixelWidth<1||
                (long)bounds.PixelHeight*bounds.PixelWidth>120000000L)return null;
            var picture=new BitmapImage();
            picture.BeginInit();
            picture.CacheOption=BitmapCacheOption.OnLoad;
            picture.CreateOptions=flags;
            stream.Position=0;
            picture.StreamSource=stream;
            picture.DecodePixelWidth=Math.Min(bounds.PixelWidth,Math.Min(width,
                Math.Max(1,(int)(8192L*bounds.PixelWidth/bounds.PixelHeight))));
            picture.EndInit();
            picture.Freeze();
            return picture;
        }catch{return null;}
    }
    internal static void Draw(DrawingContext dc,ImageSource image,Rect rect,int mode=4,double focusX=.5,double focusY=.5,double centerScale=1) {
        if(image==null)return;
        double w=image.Width,h=image.Height;
        double scale=mode==3?Math.Min(rect.Width/w,rect.Height/h):mode==0?centerScale:Math.Max(rect.Width/w,rect.Height/h);
        w=mode==2?rect.Width:w*scale;h=mode==2?rect.Height:h*scale;
        dc.PushClip(new RectangleGeometry(rect));
        dc.DrawImage(image,new Rect(rect.Left+(rect.Width-w)*focusX,rect.Top+(rect.Height-h)*focusY,w,h));
        dc.Pop();
    }
    internal static WallpaperSample Inspect(string file,int mode,bool mountain,double width,double height) {
        var image=Decode(file,512);
        var map=new WallpaperSample {Mountain=mountain && image!=null};
        if(image==null)return map;
        int w=384,h=(int)Math.Max(64,Math.Min(768,w*height/width));
        var visual=new DrawingVisual();
        using(var dc=visual.RenderOpen()) {
            var rect=new Rect(0,0,w,h);
            dc.DrawRectangle(Brushes.DimGray,null,rect);
            Draw(dc,image,rect,mode);
        }
        var bmp=new RenderTargetBitmap(w,h,96,96,PixelFormats.Pbgra32);bmp.Render(visual);
        map.Width=w;map.Height=h;map.Bgra=new byte[w*h*4];bmp.CopyPixels(map.Bgra,w*4,0);
        map.Analyze();return map;
    }
}
