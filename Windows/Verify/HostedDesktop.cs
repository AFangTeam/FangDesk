using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Interop;
using System.Text;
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
    [StructLayout(LayoutKind.Sequential)]
    struct Point { public int X,Y; }
    [DllImport("user32.dll")]static extern IntPtr WindowFromPoint(Point pt);
    [DllImport("user32.dll",CharSet=CharSet.Unicode)]static extern int GetClassNameW(IntPtr hwnd,StringBuilder name,int size);
    static string HitClass(IntPtr hwnd) {
        var b=new StringBuilder(64);GetClassNameW(hwnd,b,64);return b.ToString();
    }
    // Compare the VM's unmodified Show Desktop behavior before testing the live host.
    static async Task<bool> Baseline(bool owner) {
        object shell=Activator.CreateInstance(Type.GetTypeFromProgID("Shell.Application"));
        void Toggle()=>shell.GetType().InvokeMember("ToggleDesktop",System.Reflection.BindingFlags.InvokeMethod,null,shell,null);
        var bounds=ScreenInfo.Work;
        var fixture=new Window {Title="Foreground control",Width=360,Height=240,WindowStartupLocation=WindowStartupLocation.Manual,
            Left=bounds.CX-180,Top=bounds.CY-120};
        Island test=null;
        try {
            if(owner) {
                test=new Island("control",new Box(bounds.CX-54,bounds.CY-54,108,108),null);
                new WindowInteropHelper(test).Owner=Explorer.DesktopRoot;
                test.Reveal();
            }
            fixture.Show();fixture.Activate();
            await Task.Delay(750);
            var c=fixture.PointToScreen(new System.Windows.Point(180,120));
            IntPtr At()=>WindowFromPoint(new Point {X=(int)c.X,Y=(int)c.Y});
            var foreground=new WindowInteropHelper(fixture).Handle;
            bool first=At()==foreground;
            Toggle();await Task.Delay(1600);
            bool minimized=fixture.WindowState==WindowState.Minimized;
            string cls=HitClass(At());
            bool reached=test!=null && At()==new WindowInteropHelper(test).Handle;
            Toggle();await Task.Delay(1900);
            bool returned=At()==foreground&&fixture.WindowState==WindowState.Normal;
            Console.WriteLine("Baseline "+(owner?"owner":"plain")+": front="+first+", minimized="+minimized+
                ", desktop class="+cls+", reaches control="+reached+", restored="+returned);
            return first && minimized && returned;
        }finally{
            if(fixture.WindowState==WindowState.Minimized)fixture.WindowState=WindowState.Normal;
            fixture.Activate();fixture.Close();test?.Close();Marshal.ReleaseComObject(shell);
        }
    }
    static async Task UseDesktop(string home,string bin) {
        bool control=await Baseline(false);
        await Baseline(true);
        var store=new Profiles(home,bin);
        var sample=Plan.Initial("classic");sample["organize"]="later";
        store.Put(Profile.Draft(Plan.Read(sample),null,store.Templates));
        using var host=new Host(store);
        host.Start("",null);
        await Task.Delay(440);
        var receipt=Disk.Json(store.Status);
        Assert((bool)receipt["desktopVisible"] && (bool)receipt["clockCentered"] && (string)receipt["motif"]=="sun" &&
            (bool)receipt["artClickThrough"] && (int)receipt["sideWidgets"]>=2,"main host layout on a real desktop");
        var surfaces=Application.Current.Windows.OfType<Island>().ToArray();
        var clock=surfaces.Single(w=>w.Key=="clock");
        var action=surfaces.Single(w=>w.Key=="action");
        var art=surfaces.Single(w=>w.Key=="art");
        Assert(art.PassesClicks && !action.PassesClicks && !clock.PassesClicks,"desktop interaction styles");
        var target=action.PointToScreen(new System.Windows.Point(action.ActualWidth/2,action.ActualHeight/2));
        IntPtr At()=>WindowFromPoint(new Point{X=(int)target.X,Y=(int)target.Y});
        var handle=new WindowInteropHelper(action).Handle;
        var at=At();
        Console.WriteLine("Native hit test with the runner console open: "+(handle==at)+", window class "+HitClass(at));
        // Test a deterministic foreground window. Runner terminals can be hidden or resized by Actions.
        var normal=new Window {Title="Foreground test fixture",Width=360,Height=240,
            WindowStartupLocation=WindowStartupLocation.Manual,Left=action.Frame.CX-180,Top=action.Frame.CY-120};
        normal.Show();normal.Activate();
        var app=new WindowInteropHelper(normal).Handle;
        await Task.Delay(1250);
        Assert(At()==app && !normal.Topmost,"ordinary app above widgets");
        at=At();
        // The shell action is confined to this disposable runner. A foreground terminal must
        // continue to win hit-testing until we explicitly ask Windows to show the desktop.
        object shell=Activator.CreateInstance(Type.GetTypeFromProgID("Shell.Application"));
        void Toggle()=>shell.GetType().InvokeMember("ToggleDesktop",System.Reflection.BindingFlags.InvokeMethod,null,shell,null);
        bool toggled=false;
        try {
            if(at!=handle || !Island.IsDesktop()){
                Toggle();toggled=true;
                await Task.Delay(1000);
            }
            for(int i=0;i<24 && At()!=handle;i++)await Task.Delay(160);
            at=At();
            Console.WriteLine("After Show Desktop, native sun target: "+(at==handle)+", class="+HitClass(at)+", shell="+HitClass(Explorer.DesktopRoot)+
                ", visible="+action.VisibleNow+", desktopForeground="+Island.IsDesktop()+", minimized="+(action.WindowState==WindowState.Minimized));
            Assert(at==handle,"Windows can target the sun through the artwork on the desktop");
            var edge=art.PointToScreen(new System.Windows.Point(art.ActualWidth*.13,art.ActualHeight*.38));
            var sky=WindowFromPoint(new Point {X=(int)edge.X,Y=(int)edge.Y});
            Assert(!surfaces.Any(w=>new WindowInteropHelper(w).Handle==sky),"outer edge passes clicks");
            Console.WriteLine("PASS native Windows hit test on the sunlight and transparent periphery");
        }finally{
            if(toggled){
                Toggle();
                await Task.Delay(1450);
                for(int i=0;i<17 && At()!=app;i++)await Task.Delay(150);
                Console.WriteLine("After second Show Desktop: fixture="+(At()==app)+", class="+HitClass(At())+
                    ", foregroundIsDesktop="+Island.IsDesktop()+", fixtureMinimized="+(normal.WindowState==WindowState.Minimized));
            }
            Marshal.ReleaseComObject(shell);
        }
        try {
            if(!control && normal.WindowState==WindowState.Minimized) {
                Console.WriteLine("VM baseline cannot restore with ToggleDesktop alone. Checking an explicit return to the ordinary app.");
                normal.WindowState=WindowState.Normal;
                normal.Activate();
                await Task.Delay(1300);
            }
            Assert(At()==app && normal.WindowState!=WindowState.Minimized,"ordinary foreground window restored above widgets");
            Console.WriteLine("PASS Show Desktop and restored foreground priority, automatic baseline="+control);
        }finally{normal.Close();}
        action.ClickAt(.5,.5,false);
        await Task.Delay(60);
        action.ClickAt(.5,.5,false);
        var wishes=surfaces.FirstOrDefault(w=>w.Key=="wishes");
        if(wishes!=null) {
            wishes.ClickAt(.92,.18,false);
            Assert(store.Read(store.Current).State.Goals[0]==1,"goal increment saved");
            wishes.ClickAt(.92,.18,true);
            Assert(store.Read(store.Current).State.Goals[0]==0,"right-click undo saved");
        }
        Console.WriteLine("PASS main host opened on the real desktop, sun targeted, controls exercised");
    }
    internal static async Task Run(string root,string mountain,string bin) {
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
                await UseDesktop(home,bin);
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
