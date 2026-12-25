using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using Newtonsoft.Json.Linq;

namespace FangDesk;
internal static class CoreCheck {
    internal static int Passed;
    internal static void Assert(bool ok,string label) {
        if(!ok)throw new ApplicationException(label);
        Passed++;
    }
    internal static void Reject(Action act,string label) {
        try {act();}catch(Exception e) when(e is InvalidDataException||e is Newtonsoft.Json.JsonException||e is OverflowException||e is IOException){Passed++;return;}
        throw new ApplicationException(label);
    }
    static void Recipes(string repo) {
        string ex=Path.Combine(repo,"Example");
        foreach(var name in "Classic Adaptive Writer Photographer Tailored Creative Surprise PaperPlane CallHome".Split(' ')) {
            var p=Plan.Read(Disk.Json(Path.Combine(ex,name+".json")));
            foreach(var card in p.Cards) {
                var html=HtmlCard.Document(card.Load(ex,ex));
                Assert(html.Contains("default-src 'none'") && html.Contains("window.chrome.webview"),"card policy");
                if(name=="PaperPlane")Assert(html.Contains("留几分钟给自己") && p.HasArt && p.Target==card.File,"paper plane");
            }
            Assert(p.Folders==(name!="CallHome"),"folder scope "+name);
        }
        var a=Plan.Initial("create");a["theme"]=Disk.Json(Path.Combine(ex,"Theme.json"));
        Assert(Plan.Read(a).Styles.Count==5,"shared theme");
        var c=Disk.Parse(@"{""template"":""Letter"",""data"":{""title"":""Fold"",""lines"":[""</script>$&""]}}");
        Assert(HtmlCard.Read(c).Load(ex,ex).Contains(@"\u003c/script\u003e$\u0026"),"literal recipe data");
        foreach(var s in new[]{@"{""mode"":""none""}",@"{""motif"":""lantern""}",@"{""wallpaper"":""../""}",
            @"{""mode"":""gift"",""cards"":[{""file"":""../file.html""}]}",
            @"{""action"":""card"",""target"":""X.html""}",@"{""minutes"":0}",@"{""mode"":""gift"",""mode"":""classic""}",
            @"{""motif"":""ink"",""skyLines"":[[[0,0],[1,101]]]}",@"{""folders"":[{""name"":""a""},{""name"":""b""},{""name"":""A""}]}",
            @"{""layout"":{""basis"":[90,90],""reserved"":[[20,20,90,90]]}}", @"{""target"":""cmd.exe"",""action"":""shell""}"})
            Reject(()=>Plan.Read(Disk.Parse(s)),"invalid input accepted");
        foreach(var leaf in new[]{"../file","a/b","a\\b","NUL","COM2.lnk","x:stream","folder.","PRN","A?","lpt9","x ",".hidden","desktop.ini","foo\u202eexe"})
            Assert(!Check.Leaf(leaf),"forbidden leaf");
        var p0=Plan.Read(Plan.Initial("classic"));
        var groups=Categories.Groups.Split(' ');
        for(int mask=0;mask<512;mask++) {
            var items=groups.Where((_,i)=>(mask&(1<<i))!=0).Select(t=>new Entry{Name="Item",Group=t}).ToList();
            var bins=Categories.Choose(p0,items,new[]{"Projects","个人项目"});
            Categories.Match(items,bins);
            Assert(bins.Length>=3 && bins.Length<=5 && bins.All(x=>Check.Leaf(x.Name)) && bins.Select(b=>b.Name).Distinct().Count()==bins.Length &&
               items.All(f=>bins.Count(x=>x.Name==f.Destination)==1),"family routing");
            if(items.Count>=3 && items.Count<=5 && items.All(v=>v.Group!="other"))
                Assert(items.Select(v=>v.Destination).Distinct().Count()==items.Count,"distinct useful category labels");
        }
    }
    static void Geometry(string repo) {
        string ex=Path.Combine(repo,"Example");
        foreach(string choice in "Classic Writer PaperPlane Photographer Creative Surprise".Split(' ')) {
            var p=Plan.Read(Disk.Json(Path.Combine(ex,choice+".json")));
            foreach(var d in new[]{(1024,640),(1280,720),(1366,768),(1536,864),(1920,1080),(2560,1440),(3440,1440),(1080,1920)}) {
                int w=d.Item1,h=d.Item2;
                foreach(int offset in new[]{0,56,-56})foreach(bool left in new[]{false,true}) {
                    var available=new Box(Math.Max(0,offset),0,w-Math.Abs(offset),h-48);
                    var used=left?new[]{new Box(0,0,98,h-48),new Box(w-220,25,220,182)}:Array.Empty<Box>();
                    var r=Layout.Make(p,new WallpaperSample{Mountain=p.Wall=="mountain"},w,h,available,used,false);
                    Assert(r.Clock.Shown && r.Clock.CX==w*.5,"center at "+w);
                    var frames=r.Frames().ToArray();
                    Assert(frames.All(b=>b.Inside(available) && !used.Any(a=>a.Hits(b))),"work area and occupied positions");
                    Assert(frames.Select((f,i)=>!frames.Skip(i+1).Any(a=>a.Hits(f))).All(b=>b),"no overlap");
                    if(!left && offset==0 && w>=1280 && w<3000) {
                        Assert(r.Art.Shown,choice+" independent mark");
                        Assert(r.Tiles.Any(t=>t.Side=="left") && r.Tiles.Any(t=>t.Side=="right"),choice+" side balance");
                        if(p.Target!=null)Assert(r.Tiles.Any(t=>t.Key==p.Target),"kept action target");
                    }
                    for(int n=3;n<=5;n++) {
                        var boxes=Layout.FolderRow(n,available,82,96,used);
                        Assert(boxes.Length==n && boxes.All(b=>b.Inside(available) && !used.Any(u=>u.Hits(b))),"folder row");
                    }
                }
            }
        }
        var all=Plan.Read(Plan.Initial("classic"));
        var full=Layout.Make(all,new WallpaperSample(),1366,768,new Box(0,0,1366,726),new[]{new Box(0,0,1366,726)},false);
        Assert(!full.Frames().Any(),"do not cover a full desktop");
    }
    static void Shortcuts(string root) {
        var desktop=Path.Combine(root,"shortcut-offer","Desk");
        var store=Path.Combine(root,"shortcut-offer","Local");
        Directory.CreateDirectory(desktop);
        foreach(var name in new[]{"mail.lnk","guide.url","app.exe","work.txt"})
            File.WriteAllText(Path.Combine(desktop,name),"synthetic "+name);
        var rows=Categories.Scan(desktop,Array.Empty<string>(),offerShortcuts:true);
        Assert(rows.Count(f=>f.Selected)==1 && rows.Where(f=>f.Shortcut).All(f=>f.Eligible&&!f.Selected),"personal shortcuts opt in");
        Assert(!rows.Single(f=>f.Name=="app.exe").Eligible,"applications stay protected");
        var bins=Categories.Choose(Plan.Read(Plan.Initial("classic")),rows,rows.Select(f=>f.Name));
        Categories.Match(rows,bins);
        var selected=rows.Single(f=>f.Name=="mail.lnk");
        selected.Selected=true;
        var engine=new Organizer(desktop,store);
        Assert(engine.Apply(bins,rows).Moved==2,"only the chosen shortcut moves");
        Assert(File.Exists(Path.Combine(desktop,"guide.url")) && File.ReadAllText(Path.Combine(desktop,selected.Destination,"mail.lnk"))=="synthetic mail.lnk","shortcut contents preserved");
        Assert(new Organizer(desktop,store).Restore().Returned==2 && File.Exists(Path.Combine(desktop,"mail.lnk")),"shortcut undo");
    }
    static void Scratch(string root) {
        var plan=Plan.Read(Plan.Initial("classic"));
        foreach(var scenario in new[]{"ordinary","planned","moved","restored","collision","edited","added","replaced","changed","rescan","declined","locked"}) {
            var desktop=Path.Combine(root,scenario,"Desk");var state=Path.Combine(root,scenario,"state");
            Directory.CreateDirectory(desktop);
            string file=Path.Combine(desktop,"提案 & note.docx"), folder=Path.Combine(desktop,"Spring photos");
            File.WriteAllText(file,"abcd");Directory.CreateDirectory(folder);
            File.WriteAllText(Path.Combine(folder,"image.jpg"),"art");
            foreach(var leaf in new[]{"app.exe","keep.lnk","link.url",".hidden","partial.part","desktop.ini"})
                File.WriteAllText(Path.Combine(desktop,leaf),"still here");
            var arr=Categories.Scan(desktop,Array.Empty<string>());
            var bins=Categories.Choose(plan,arr,arr.Select(a=>a.Name)); Categories.Match(arr,bins);
            Assert(arr.Count(i=>i.Selected)==2,"eligible");
            var sheet=arr.Single(i=>i.Name==Path.GetFileName(file));
            var dir=arr.Single(i=>i.Name==Path.GetFileName(folder));
            string movedFile=Path.Combine(desktop,sheet.Destination,sheet.Name);
            string movedDir=Path.Combine(desktop,dir.Destination,dir.Name);
            var engine=new Organizer(desktop,state);
            engine.Diagnosis=m=>Console.WriteLine("Fixture "+scenario+" "+m);
            engine.RememberPoints(new Dictionary<string,int[]>{{sheet.Name,new[]{36,15}},{dir.Name,new[]{36,114}}});
            Action<string> terminate=point=>{if(point==scenario)throw new OperationCanceledException("test");};
            engine.Checkpoint=terminate;
            if(scenario=="changed") File.AppendAllText(file,"more");
            if(scenario=="declined") sheet.Selected=false;
            FileStream hold=null;
            if(scenario=="locked")hold=File.Open(file,FileMode.Open,FileAccess.ReadWrite,FileShare.None);
            try {
                var init=engine.Apply(bins,arr);
                int expected=(scenario=="locked"||scenario=="declined"||scenario=="changed")?1:2;
                Assert(init.Moved==expected,"first cleanup "+scenario+" moved "+init.Moved+", skipped "+init.Skipped+", identity issue "+init.Problem);
            }catch(OperationCanceledException){} finally{hold?.Dispose();}
            engine=new Organizer(desktop,state);
            Assert(engine.ValidSet(),"stable roots "+scenario);
            if(scenario=="ordinary") {
                Assert(File.Exists(movedFile) && File.Exists(Path.Combine(movedDir,"image.jpg")) && !File.Exists(file) && !Directory.Exists(folder),"real moves");
                File.WriteAllText(Path.Combine(movedDir,"extra.txt"),"new");
            }
            if(scenario=="collision") File.WriteAllText(file,"new");
            if(scenario=="edited") {
                var stamp=File.GetLastWriteTimeUtc(movedFile);
                File.WriteAllText(movedFile,"1234");File.SetLastWriteTimeUtc(movedFile,stamp);
            }
            if(scenario=="added")File.WriteAllText(Path.Combine(desktop,bins[0].Name,"extra.txt"),"owned by user");
            if(scenario=="replaced") {
                string path=Path.GetDirectoryName(movedFile);
                Directory.Move(path,path+".old");Directory.CreateDirectory(path);
                File.WriteAllText(movedFile,"do not touch");Assert(!engine.ValidSet(),"substituted folder");
            }
            if(scenario=="changed" || scenario=="declined" || scenario=="locked") Assert(File.Exists(file),"changed/declined/unavailable preserved");
            if(scenario=="rescan") {
                File.WriteAllText(Path.Combine(desktop,"Two.txt"),"two");
                var extra=Categories.Scan(desktop,Array.Empty<string>(),engine.Log.Categories);Categories.Match(extra,engine.Log.Categories);
                engine.Diagnosis=m=>Console.WriteLine("Fixture second pass "+m);
                var second=engine.Apply(bins,extra);
                Assert(second.Moved==1 && second.Skipped==0,"repeated cleanup, candidates "+extra.Count(a=>a.Selected)+", moved "+second.Moved+", skipped "+second.Skipped+", identity issue "+second.Problem);
            }
            engine.Checkpoint=terminate;
            try {
                var undo=engine.Restore();
                if(scenario=="collision"||scenario=="changed"||scenario=="edited"||scenario=="replaced"||scenario=="declined"||scenario=="locked")
                    Assert(!undo.Positions.ContainsKey(sheet.Name),"do not move unrelated icons");
                if(scenario=="ordinary")Assert(undo.Positions.Count==2 && undo.Positions[sheet.Name][1]==15,"return positions for owned items only");
            }catch(OperationCanceledException) {}
            engine=new Organizer(desktop,state);var again=engine.Restore();
            Assert(arr.Where(a=>!a.Eligible).All(a=>File.ReadAllText(Path.Combine(desktop,a.Name))=="still here"),"protected items");
            if(scenario=="collision")Assert(File.ReadAllText(file)=="new" && File.ReadAllText(movedFile)=="abcd","no overwrite");
            else if(scenario=="edited")Assert(File.ReadAllText(movedFile)=="1234" && !File.Exists(file),"same-length edit retained");
            else if(scenario=="replaced")Assert(File.ReadAllText(movedFile)=="do not touch","replacement preserved");
            else {
                Assert(Directory.Exists(folder) && File.Exists(file) && File.ReadAllText(file).StartsWith("abcd"),"restored "+scenario);
                if(scenario=="added")Assert(File.Exists(Path.Combine(desktop,bins[0].Name,"extra.txt")),"new item preserved");
                else Assert(!engine.Log.HasPending && !bins.Any(b=>Directory.Exists(Path.Combine(desktop,b.Name))),"clean rollback "+scenario);
                if(scenario=="ordinary")Assert(File.Exists(Path.Combine(folder,"extra.txt")),"folder carries new work");
                if(scenario=="rescan")Assert(File.Exists(Path.Combine(desktop,"Two.txt")),"second pass restored");
            }
        }
    }
    public static int Main(string[] args) {
        var root=Path.Combine(Path.GetTempPath(),"FangDesk-"+Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(root);
        try {
            string repo=Path.GetFullPath(args.Length==0?".":args[0]);
            Recipes(repo);Geometry(repo);Scratch(root);Shortcuts(root);
            Console.WriteLine("PASS "+Passed+" portable checks with isolated files");
            return 0;
        } finally { Directory.Delete(root,true); }
    }
}
