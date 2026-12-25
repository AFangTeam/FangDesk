using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Microsoft.Web.WebView2.Core;
using Newtonsoft.Json.Linq;
using static FangDesk.CoreCheck;

namespace FangDesk;

// All ordinary invocations use synthetic files under TEMP. HostedDesktop has separate VM-only guards.
internal static class WindowsCheck {
    static string root,output,repo,mountain,app;
    static Profile Draft(string name) => Profile.Draft(Plan.Read(Disk.Json(Path.Combine(repo,"Example",name+".json"))),Path.Combine(repo,"Example"),Path.Combine(app,"Cards"));
    static void Save(BitmapSource data,string name) {
        var enc=new PngBitmapEncoder();enc.Frames.Add(BitmapFrame.Create(data));
        using(var stream=File.Create(Path.Combine(output,name+".png")))enc.Save(stream);
        Assert(data.PixelHeight>0 && data.PixelWidth>0,name);
    }
    static void Screen(Window w,string name) {
        w.Show();w.UpdateLayout();
        var b=new RenderTargetBitmap((int)w.ActualWidth,(int)w.ActualHeight,96,96,PixelFormats.Pbgra32);
        var backdrop=new DrawingVisual();
        using(var dc=backdrop.RenderOpen())dc.DrawRectangle(w.Background,null,new Rect(0,0,w.ActualWidth,w.ActualHeight));
        b.Render(backdrop);b.Render((Visual)w.Content);Save(b,name);w.Close();
    }
    sealed class Fake:IWallpaper {
        internal Picture Value;
        public Picture Current()=>Value;
        public bool Set(string monitor,string file) {
            if(Value.Monitor!=monitor||!Photos.Valid(file))return false;
            Value=new Picture{Path=file,Monitor=monitor,Static=true};return true;
        }
    }
    static void RealFiles() {
        var path=Path.Combine(root,"Only Synthetic");
        var home=Path.Combine(root,"App Data");
        Directory.CreateDirectory(path);Directory.CreateDirectory(home);
        var p=Draft("Classic");var bins=Categories.Choose(p.Plan,new List<Entry>(),Array.Empty<string>());
        var plan=new Organizer(path,home);
        plan.Apply(bins,new List<Entry>(),null,(item,dir,i)=>Paint.Decorate(item,dir,i,"sunrise"));
        Assert(plan.Log.Dirs.All(d=>d.Decorations.Count==2),"native icons on real folders");
        string test=Path.Combine(path,bins[0].Name,"FangDesk.ico");
        using(var icon=new System.Drawing.Icon(test))Assert(icon.Width>0,"ICO");
        var reverse=new Organizer(path,home);var recovered=reverse.Restore();
        Assert(!Directory.EnumerateFileSystemEntries(path).Any()&&recovered.Kept==0,"only own icon files removed");
        var wallpaper=new Fake {Value=new Picture{Path=mountain,Static=true,Monitor="test"}};
        var op=new WallChanges(wallpaper,home);string other=Path.Combine(repo,"Resources","album1.jpg");
        Assert(File.Exists(mountain)&&File.Exists(other),"checked-in wallpaper assets");
        Assert(Photos.Valid(mountain)&&Photos.Valid(other),"fixed-drive JPEG inputs");
        Assert(Photos.Decode(mountain,160)?.PixelWidth==160,"WIC mountain decode");
        Assert(Photos.Decode(other,160)?.PixelWidth==160,"WIC alternate decode");
        Assert(op.Apply(reverse,wallpaper.Current(),other),"wallpaper receipt");
        Assert(op.Restore(reverse)=="restored"&&wallpaper.Current().Path==mountain,"wallpaper undo");
        Assert(op.Apply(reverse,wallpaper.Current(),other),"wallpaper repeat");
        wallpaper.Value.Path=other;
        Assert(op.Restore(reverse)=="preserved" && wallpaper.Current().Path==other,"later manual change preserved");
        wallpaper.Value.Static=false;
        Assert(!op.Apply(reverse,wallpaper.Current(),mountain),"slideshow preserved");
        var store=new Profiles(home,app);
        var first=Draft("Classic");store.Put(first);
        first.State.Goals[0]=2;first.State.Note="fixture";Assert(first.Save(),"saved");
        var second=Draft("Classic");store.Put(second,first);
        Assert(second.State.Goals[0]==2 && second.State.Note=="fixture","carry state");
        store.Switch(store.Previous);
        Assert(store.Read(store.Current).State.Goals[0]==2,"profile rollback");
        var temp=Path.Combine(root,"temporary.png");
        File.Copy(other,temp);var image=AlbumEntry.From(temp);Assert(image.Valid(),"selected image");
        File.AppendAllText(temp,"changed");Assert(!image.Valid(),"changed image hidden");
        Console.WriteLine("PASS Windows IDs, isolated folder decoration, profiles, changed album, simulated wallpaper and recovery");
    }
    static void Samples() {
        var p=Profile.Draft(Plan.Read(Plan.Initial("classic")),null,Path.Combine(app,"Cards"));var wall=new Picture{Static=true,Monitor="sample",Path=mountain};
        var tick=new Moments{Now=new DateTime(2026,12,25,16,48,0)};
        var names=new[]{"Photos","Projects","Reference","Notes"};
        var sample=Photos.Inspect(mountain,4,true,1920,1080);
        Assert(sample.Mountain && sample.Bgra?.Length>0 && sample.Pick(p.Plan)=="sun","mountain actually rendered");
        Save(Preview.Image(1920,1080,p,wall,names,tick),"classic");
        Save(Preview.Image(1280,720,p,wall,names,tick,new[]{new Box(0,0,93,330),new Box(850,0,400,100)}),"laptop");
        tick.Start(25);tick.Tick(tick.Now.AddMinutes(19));Save(Preview.Image(1440,900,p,wall,names,tick),"focus");
        tick.Toggle();var n=tick.Remaining;tick.Tick(tick.Now.AddMinutes(12));Assert(n==tick.Remaining,"pause");
        tick.Toggle();tick.Tick(tick.Now.AddMinutes(7));Assert(tick.Finish,"finish");
        Save(Preview.Image(1440,900,p,wall,names,tick),"finale");
        var forest=new Picture{Static=true,Monitor="sample",Path=Path.Combine(repo,"Resources","album3.jpg")};
        Save(Preview.Image(1600,900,Draft("Writer"),forest,new[]{"Reference","Writing","Archive"},new Moments{Now=new DateTime(2026,12,25,10,14,0)}),"writer");
        var grid=new DrawingVisual();
        using(var dc=grid.RenderOpen()) {
            var paint=new Paint(dc);paint.R(0,0,1440,1080,"#1F3446");
            int i=0;
            foreach(string mark in Plan.Marks.Split(' ').Skip(1)) {
                var copy=Draft("PaperPlane");
                copy.Plan.Motif=mark;
                var sky=new Layout{W=480,H=180,Art=new Box(0,0,480,180),BrightArt=true,Mark=mark};
                dc.PushTransform(new TranslateTransform(i%3*480,i/3*180));
                paint.Text(mark,15,8,170,13,"#B5D4D6");
                Sky.Draw(paint,sky,new WallpaperSample(),copy.Plan,tick,0);
                dc.Pop();i++;
            }
        }
        var atlas=new RenderTargetBitmap(1440,1080,96,96,PixelFormats.Pbgra32);atlas.Render(grid);Save(atlas,"shapes");
        var ui=UI.Choices(false,v=>{});Screen(ui,"start");
        L.Chinese=true;
        Screen(UI.Choices(false,v=>{}),"start-zh");
        Screen(UI.Choices(true,v=>{}),"wallpaper-zh");
        Save(Preview.Image(1920,1080,Draft("Classic"),wall,new[]{"影像作品","造物工坊","灵感收藏","工作手记"},
            new Moments{Now=new DateTime(2026,12,25,16,48,0)}),"classic-zh");
        L.Chinese=false;
        var entries=new[]{new Entry {Name="Landscape.jpg",Selected=true,Group="images"},new Entry{Name="New demo",Folder=true,Group="projects",Selected=true},new Entry{Name="Interview.docx",Group="documents",Selected=true},new Entry{Name="Personal shortcut.lnk",Group="other"}}.ToList();
        var bins=Categories.Choose(p.Plan,entries,Array.Empty<string>());Categories.Match(entries,bins);
        var review=new Review(p,forest,wall,entries,bins,false,false,true);
        Screen(review.Window,"review");
        Assert(review.ClearNames,"move list shows the names");
        var sweep=new Review(p,wall,wall,entries,bins,false,false,true,null,true,new Icons(),true,true);
        Screen(sweep.Window,"sweep");
        Assert(sweep.Sort&&!sweep.Replace&&!sweep.Icons&&sweep.ClearNames,"sort-only review with no wallpaper or icon edits");
        L.Chinese=true;
        var cn=Draft("Classic");var rows=new[]{new Entry {Name="旅行照片.jpg",Selected=true,Group="images"},
            new Entry{Name="我的项目",Selected=true,Group="projects",Folder=true},new Entry{Name="手记与草稿.docx",Selected=true,Group="documents"},
            new Entry{Name="个人快捷方式.lnk",Group="other"}}.ToList();
        var dest=Categories.Choose(cn.Plan,rows,Array.Empty<string>());Categories.Match(rows,dest);
        var zh=new Review(cn,forest,wall,rows,dest,false,false,true);
        Screen(zh.Window,"review-zh");
        Assert(zh.ClearNames,"Chinese review keeps file paths visible");
        L.Chinese=false;
        Console.WriteLine("PASS real WPF rendering for setup, move list, laptop, 18 marks, focus and finale");
    }
    static async Task Cards() {
        var engine=CoreWebView2Environment.GetAvailableBrowserVersionString();
        if(string.IsNullOrWhiteSpace(engine))throw new InvalidOperationException("Missing test runtime");
        Console.WriteLine("WebView2 runtime "+engine);
        var plan=Draft("PaperPlane");
        var g=Layout.Make(plan.Plan,new WallpaperSample(),1600,900,new Box(0,0,1600,852),Array.Empty<Box>(),false);
        var art=new Island("art",g.Art,new Surface(g.Art.W,g.Art.H,p=>Sky.Draw(p,g,new WallpaperSample(),plan.Plan,new Moments(),0)),true);
        var anchor=new Island("action",Host.HitBox(g),null);
        art.Reveal();anchor.Reveal();
        Assert(art.PassesClicks && !anchor.PassesClicks && art.VisibleNow && anchor.VisibleNow,"pointer window styles");
        Assert(Host.HitBox(g).Inside(g.Art) && !g.Art.Hits(g.Clock),"independent action");
        art.Close();anchor.Close();
        foreach(string file in new[]{"Letter","Pack","NextTrain","CallHome","Reading","Rest"}) {
            var size=file=="Letter"||file=="CallHome"?"4x4":file=="Rest"?"1x1":"2x1";
            var f=file+".html";
            var data=Plan.Initial("gift");data["wallpaper"]="keep";data["cards"]=new JArray(new JObject{["file"]=f,["size"]=size});
            Profile subject=file=="Letter"?plan:Profile.Draft(Plan.Read(data),null,Path.Combine(app,"Cards"));
            subject.Folder=root;
            Tiles.Size(size,out double w,out double h);
            var shell=new Island(f,new Box(20,20,w,h),new Surface(w,h,p=>p.R(0,0,w,h,"#F1F3F3")));
            var view=new HtmlView(shell,subject,f);shell.Html=view;shell.Reveal();
            await view.Load(Path.Combine(root,"Web"),size);
            for(int t=0;t<160&&!view.Ready&&view.Failure==null;t++)await Task.Delay(100);
            Assert(view.Ready,"web view "+file+" "+view.Failure);
            var browser=view.BrowserForTest;
            await Task.Delay(450);
            Assert(await browser.ExecuteScriptAsync("!!(window.FangDesk && document.querySelector('button'))")=="true","interactive "+file);
            if(file=="Letter"){
                using(var cover=File.Create(Path.Combine(output,"Cover.png")))
                    await browser.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png,cover);
                Assert(await view.Activate(),"paper plane triggers letter");
                Assert(await browser.ExecuteScriptAsync("document.querySelector('button').getAttribute('aria-expanded')==='true'")=="true","letter open");
            }
            if(file=="Pack") {
                await browser.ExecuteScriptAsync("document.querySelector('#items button').click()");
                for(int i=0;i<30&&!subject.State.CardValues.ContainsKey(f);i++)await Task.Delay(100);
                Assert(subject.State.CardValues.TryGetValue(f,out var stored)&&stored.Contains("\"packed\":[0]"),"storage bridge");
            }
            if(file=="Reading") {
                await browser.ExecuteScriptAsync("document.querySelector('#step').click()");
                await Task.Delay(350);
                Assert(subject.State.CardValues.ContainsKey(f),"agent card saves");
            }
            using(var screenshot=File.Create(Path.Combine(output,file+".png")))
                await browser.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png,screenshot);
            if(file=="Letter"){
                L.Chinese=true;
                var forest=new Picture{Static=true,Monitor="sample",Path=Path.Combine(repo,"Resources","album3.jpg")};
                var style=Draft("PaperPlane");
                var names=new[]{"影像作品","造物工坊","灵感收藏","工作手记"};
                var tick=new Moments{Now=new DateTime(2026,12,25,16,48,0)};
                foreach(var state in new[]{"Cover","Letter"}){
                    var cap=Photos.Decode(Path.Combine(output,state+".png"),344);
                    Assert(cap!=null && cap.PixelWidth>180,"HTML image source "+state);
                    Save(Preview.Image(1920,1080,style,forest,names,tick,exampleCard:cap),"paper-plane-"+state);
                }
                L.Chinese=false;
                Assert(await view.Activate(),"letter folds");
                Assert(await browser.ExecuteScriptAsync("document.querySelector('button').getAttribute('aria-expanded')==='false'")=="true","closed");
            }
            shell.Close();
            Console.WriteLine("PASS offline "+file+" in the native Windows viewer");
        }
    }
    [STAThread]
    public static int Main(string[] args) {
        repo=Path.GetFullPath(args[0]);output=Path.GetFullPath(args[1]);app=Path.GetFullPath(args[2]);
        root=Path.Combine(Path.GetTempPath(),"FangDesk-Windows-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(output);Directory.CreateDirectory(root);
        mountain=Path.Combine(app,"Assets","Mountain.jpg");
        var gui=new Application{ShutdownMode=ShutdownMode.OnExplicitShutdown};
        gui.Startup+=async(_,__)=> {
            try{
                bool failed=false;
                void Stage(string name,Action run) {
                    try {run();}catch(Exception error) {failed=true;Console.WriteLine("FAILED "+name+" "+error);}
                }
                Stage("filesystem",()=>CoreCheck.Main(new[]{repo}));
                Stage("shell and recovery",RealFiles);
                L.Chinese=false;
                Stage("WPF",Samples);
                var picture=new WindowsWallpaper().Current();
                var icons=Explorer.Read(Path.Combine(root,"Only Synthetic"));
                Console.WriteLine($"Read-only shell probe: Explorer={icons.Available}, primary monitor={picture.Monitor!=null}, still={picture.Static}");
                if(!failed)try {await HostedDesktop.Run(root,mountain,app);}
                catch(Exception error){failed=true;Console.WriteLine("FAILED Explorer "+error);}
                try {await Cards();}catch(Exception error){failed=true;Console.WriteLine("FAILED HTML "+error);}
                if(failed){gui.Shutdown(1);return;}
                Console.WriteLine($"WINDOWS PASS {Passed} checks");
                gui.Shutdown(0);
            }catch(Exception ex){Console.WriteLine(ex.ToString());gui.Shutdown(1);}
        };
        return gui.Run();
    }
}
