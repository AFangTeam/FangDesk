using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using static FangDesk.CoreCheck;

namespace FangDesk;

// Only the manually requested Windows workflow enables this on a disposable GitHub VM.
// There is no flag in FangDesk.exe or in a normal local build to opt into desktop changes.
internal static class HostedDesktop {
    static string Env(string key)=>Environment.GetEnvironmentVariable(key);
    static async Task<Icons> WaitFor(string desktop,Func<Icons,bool> ready) {
        Icons current=null;
        for(int i=0;i<22;i++) {
            await Task.Delay(245);
            current=Explorer.Read(desktop);
            if(current.Available && ready(current))break;
        }
        return current;
    }
    internal static async Task Run(string root,string mountain) {
        if(Env("FANGDESK_DISPOSABLE_SHELL")!="github-hosted")return;
        Assert(Env("GITHUB_ACTIONS")=="true" && Env("RUNNER_ENVIRONMENT")=="github-hosted" &&
            Env("GITHUB_REPOSITORY")=="AFangTeam/FangDesk2027" && Env("RUNNER_OS")=="Windows" &&
            Env("GITHUB_EVENT_NAME")=="workflow_dispatch","GitHub hosted fixtures only");
        string desktop=Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
        var before=Explorer.Read(desktop);
        Assert(before.Available,"Explorer desktop view available");
        var system=new WindowsWallpaper();
        var seen=system.Current();
        var home=Path.Combine(root,"Fixture recovery");
        Directory.CreateDirectory(home);
        var walls=new WallChanges(system,home);
        var engine=new Organizer(desktop,home);
        var prefix="FD-"+Guid.NewGuid().ToString("N").Substring(0,10);
        var buckets=Enumerable.Range(1,4).Select(i=>new Bucket(prefix+"-"+i)).ToArray();
        string note=prefix+".txt",file=Check.Join(desktop,note);
        string id=null;
        try {
            using(var w=new FileStream(file,FileMode.CreateNew,FileAccess.Write,FileShare.None))w.WriteByte(76);
            id=Identity.Read(file,false);
            var fixture=new Entry {Name=note,Selected=true,Id=id,Length=1,Stamp=File.GetLastWriteTimeUtc(file).Ticks,Destination=buckets[0].Name};
            var result=engine.Apply(buckets,new List<Entry>{fixture},null,(rec,dir,i)=>Paint.Decorate(rec,dir,i,"coast"));
            Assert(result.Moved==1 && engine.ValidSet(),"only the synthetic desktop item moved");
            Explorer.Refresh(desktop);
            var live=await WaitFor(desktop,v=>buckets.All(b=>v.Local.ContainsKey(b.Name)));
            Assert(live.Available && buckets.All(b=>live.Local.ContainsKey(b.Name)),"Explorer sees all four directories");
            var row=Explorer.Place(desktop,buckets,live,ScreenInfo.Work,new List<Box>());
            if(live.Auto) {
                Assert(row==null,"preserve auto arrange");
                Console.WriteLine("PASS Explorer read four real folders, auto-arrange respected");
            }else {
                Assert(row!=null,"Explorer placement requested");
                var read=await WaitFor(desktop,v=>{v.Row=row;return v.Verified(buckets);});
                Assert(read.Verified(buckets),"Explorer acknowledged lower folder row");
                Console.WriteLine("PASS Explorer positioned four real lower folders and read them back");
            }
            if(seen.Static) {
                Assert(walls.Apply(engine,seen,mountain),"real wallpaper receipt");
                Assert(Identity.Hash(system.Current().Path)==Identity.Hash(mountain),"system reads mountain");
                Console.WriteLine("PASS actual primary wallpaper change");
            }else Console.WriteLine("No restorable static wallpaper on the hosted machine, preserved");
        } finally {
            try {
                if(engine.Log.Replacement!=null) {
                    var status=walls.Restore(engine);
                    Assert(status=="restored" && system.Current().Same(seen),"actual Windows wallpaper restore");
                    Console.WriteLine("PASS restored actual primary wallpaper");
                }
            }finally{
                var result=new Organizer(desktop,home).Restore();
                Assert(result.Kept==0 && result.Missing==0 && !buckets.Any(b=>Disk.Exists(Check.Join(desktop,b.Name))),"fixture rollback");
                if(id!=null) {
                    Assert(Identity.Same(file,id,false)&&File.ReadAllBytes(file).SequenceEqual(new byte[]{76}),"fixture returned intact");
                    File.Delete(file);
                }
                Explorer.Refresh(desktop);
                var after=await WaitFor(desktop,v=>v.Local.Keys.All(k=>!k.StartsWith(prefix,StringComparison.Ordinal)));
                Assert(after.Available && !after.Local.Keys.Any(k=>k.StartsWith(prefix,StringComparison.Ordinal)) &&
                    before.Local.Keys.All(n=>after.Local.ContainsKey(n)) && before.Auto==after.Auto,"Explorer clean after test");
                Console.WriteLine("PASS Explorer fixture removed after recovery, pre-existing icons preserved");
            }
        }
    }
}
