using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using Forms=System.Windows.Forms;
using static FangDesk.L;

namespace FangDesk;

internal sealed partial class Host:IDisposable {
    Profile active;
    readonly List<Island> windows=new List<Island>();
    readonly DispatcherTimer clock=new DispatcherTimer{Interval=TimeSpan.FromSeconds(1)};
    readonly DispatcherTimer animation=new DispatcherTimer{Interval=TimeSpan.FromMilliseconds(35)};
    Forms.NotifyIcon tray;
    EventWaitHandle reveal;
    RegisteredWaitHandle listener;
    Moments moments=new Moments();
    Layout layout;
    WallpaperSample sample;
    Picture picture;
    Icons icons;
    bool hidden,closing,desktopInFront;
    Island artControl,artFace,toast;
    double phase;
    string mountHash,geometry="",lastState;
    DateTime measured;
    BitmapSource pictureTile;
    int tickCount;
    double lastScale;
    string[] albumCache=Array.Empty<string>();
    internal void Notify(string text) {
        if(tray==null)return;
        tray.BalloonTipTitle="FangDesk2027";tray.BalloonTipText=text;tray.ShowBalloonTip(4800);
    }
    void Menu() {
        var menu=new Forms.ContextMenuStrip();
        void Item(string label,Action run)=>menu.Items.Add(label,null,(_,__)=>{
            if(locked||closing)return;
            try{run();}catch(Exception e){Program.ShowError(e);}
        });
        Item(T("显示 / 暂藏桌面组件","Show / hide widgets"),()=>ToggleVisibility());
        Item(T("触发壁纸互动","Use wallpaper action"),Trigger);
        Item(T("专注 / 暂停 / 继续","Focus / pause / resume"),Focus);
        Item(T("结束本次专注","End focus session"),StopFocus);
        Item(T("打开提词器","Open teleprompter"),()=>Prompter.Open(null));
        menu.Items.Add(new Forms.ToolStripSeparator());
        Item(T("重新检测位置","Refresh layout"),()=>{if(active!=null){hidden=false;Display();}});
        Item(T("整理新增文件…","Review new files…"),()=>_=Configure(null,true));
        Item(T("重新配置…","Set up desktop…"),()=>_=Configure(null));
        Item(T("载入 Agent 方案…","Load agent plan…"),()=>{var path=UI.Pick(true);if(path!=null)_=Configure(path);});
        Item(T("切换到上一套组件…","Switch to previous widgets…"),SwitchBack);
        Item(T("停止展示照片","Stop showing photos"),StopAlbum);
        menu.Items.Add(new Forms.ToolStripSeparator());
        Item(T("还原原桌面并退出…","Restore desktop and quit…"),()=>_=Restore());
        Item(T("退出 · 保留文件和壁纸","Quit · keep files and wallpaper"),Exit);
        tray=new Forms.NotifyIcon {
            Text="FangDesk2027",Icon=System.Drawing.Icon.ExtractAssociatedIcon(Path.Combine(store.Bin,"FangDesk.exe")),
            ContextMenuStrip=menu,Visible=true
        };
        tray.DoubleClick+=(_,__)=>ToggleVisibility();
        reveal=new EventWaitHandle(false,EventResetMode.AutoReset,@"Local\AFangTeam.FangDesk2027.Show");
        var ui=Dispatcher.CurrentDispatcher;
        listener=ThreadPool.RegisterWaitForSingleObject(reveal,(_,__)=>ui.BeginInvoke(new Action(()=>{
            if(locked||closing)return;
            if(active==null){_=Configure(null);return;}
            hidden=false;ShowWindows();Notify(T("从托盘右键菜单管理组件和还原。","Manage or restore the desktop from the tray."));
        })),null,Timeout.Infinite,false);
        clock.Tick+=(_,__)=>Tick();clock.Start();
        animation.Tick+=(_,__)=>{
            phase+=.027;
            if(phase>=1) {phase=0;animation.Stop();}
            artFace?.Redraw();
        };
    }
    void StopAlbum() {
        if(active==null || active.Album.Count==0)return;
        Disk.Write(Path.Combine(active.Folder,"album.json"),new {pictures=new string[0]});
        active.Album.Clear();Display();
    }
    void SwitchBack() {
        if(store.Previous==null){Notify(T("还没有上一套组件。","No earlier widget profile."));return;}
        if(!UI.Confirm(T("只换回上一套组件。文件和壁纸会保留。","Return to the previous widgets? Files and wallpaper stay in place.")))return;
        store.Switch(store.Previous);active=store.Read(store.Current);moments=new Moments();
        hidden=false;operation="active";Display();
    }
    void ToggleVisibility() {
        if(locked||closing)return;
        if(active==null){_=Configure(null);return;}
        hidden=!hidden;
        if(hidden)foreach(var w in windows)w.Hide();else ShowWindows();
        Status();
    }
    void ShowWindows() {
        if(windows.Count==0&&active!=null)Display();
        else foreach(var w in windows)w.Reveal();
    }
    void Exit(){if(closing)return;closing=true;Application.Current.Shutdown();}
    public void Dispose() {
        closing=true;clock.Stop();animation.Stop();DestroyWindows();
        listener?.Unregister(null);reveal?.Dispose();
        if(tray!=null) {tray.Visible=false;tray.ContextMenuStrip?.Dispose();tray.Icon?.Dispose();tray.Dispose();tray=null;}
        if(operation!="restored" && operation!="partial-restore" && operation!="interrupted" && operation!="cancelled")operation="quit";
        Status();
    }
    void DestroyWindows() {
        animation.Stop();phase=0;
        foreach(var win in windows.ToArray())win.Close();
        windows.Clear();toast=artControl=artFace=null;pictureTile=null;
    }
    string Geometry(Icons view) {
        var work=ScreenInfo.Work;
        return string.Join("/",work.Array())+";"+ScreenInfo.W+"/"+ScreenInfo.H+";"+view.Available+";"+view.Auto+";"+
            string.Join(";",view.Obstacles.Select(r=>string.Join(",",r.Array())).OrderBy(s=>s,StringComparer.Ordinal));
    }
    bool OriginalPhoto(string file) {
        if(!Photos.Valid(file))return false;
        try {
            if(new FileInfo(file).Length!=new FileInfo(store.Mountain).Length)return false;
            mountHash??=Identity.Hash(store.Mountain);
            return Identity.Hash(file)==mountHash;
        }catch{return false;}
    }
    public void Display() {
        DestroyWindows();
        if(active==null||closing)return;
        if(operation!="interrupted"&&operation!="cancelled")operation="active";
        var plan=active.Plan;
        picture=systemWallpaper.Current();lastScale=ScreenInfo.Scale;
        icons=Explorer.Read(desktop);
        measured=DateTime.UtcNow;
        geometry=Geometry(icons);
        sample=Photos.Inspect(picture.Path,picture.Position,OriginalPhoto(picture.Path),ScreenInfo.W,ScreenInfo.H);
        albumCache=active.Pictures.ToArray();
        List<Box> avoid=icons.Obstacles.ToList();
        if(!icons.Available) {
            avoid.Add(new Box(0,0,Math.Min(145,ScreenInfo.W*.12),ScreenInfo.H));
            avoid.Add(new Box(ScreenInfo.W-108,0,108,ScreenInfo.H));
        }
        layout=Layout.Make(plan,sample,ScreenInfo.W,ScreenInfo.H,ScreenInfo.Work,avoid,albumCache.Length>0);
        if(layout.Clock.Shown) {
            var face=new Island("clock",layout.Clock,new Surface(280,118,p=>Sky.Clock(p,plan,moments,layout.BrightTime)));
            face.ClickAt=(_,__,right)=>{if(right)StopFocus();else Trigger();};
            face.Hint(T("点一下互动 · 拖入文本或文稿开始提词","Click for the wallpaper action. Drop text, TXT or Markdown to read."));
            face.AllowDrop=true;face.TextDrop=Prompter.Open;
            windows.Add(face);
        }
        if(layout.Art.Shown) {
            var a=layout.Art;
            artFace=new Island("art",a,new Surface(a.W,a.H,p=>Sky.Draw(p,layout,sample,plan,moments,phase)),true);
            artControl=new Island("action",HitBox(layout),null);
            artControl.AllowDrop=true;artControl.TextDrop=Prompter.Open;
            artControl.Hint(ActionHint(plan.Action));
            artControl.ClickAt=(_,__,right)=>{if(right)StopFocus();else Trigger();};
            artControl.MouseEnter+=(_,__)=>{if(SystemParameters.ClientAreaAnimation&&!animation.IsEnabled)animation.Start();};
            windows.Add(artFace);windows.Add(artControl);
        }
        LoadPhoto();
        foreach(var tile in layout.Tiles) {
            Tiles.Size(tile.Size,out double width,out double height);
            var win=new Island(tile.Key,tile.Frame,new Surface(width,height,p=>Tiles.Draw(p,tile,active,sample,moments,pictureTile)));
            if(active.Html.ContainsKey(tile.Key)) {
                win.Html=new HtmlView(win,active,tile.Key);
                win.Cursor=System.Windows.Input.Cursors.Arrow;
            }else{
                win.ClickAt=(x,y,right)=>Card(tile,x,y,right);
                win.Hint(Tiles.Hint(tile.Key));
            }
            windows.Add(win);
        }
        desktopInFront=Island.IsDesktop();
        if(!hidden)foreach(var win in windows)win.Reveal();
        foreach(var w in windows.Where(w=>w.Html!=null))_ = LoadHtml(w,layout.Tiles.Find(t=>t.Key==w.Key).Size);
        Status();
    }
    internal static Box HitBox(Layout scene) {
        var box=scene.Art;
        double side=Math.Min(box.H,Math.Max(46,Math.Min(scene.Mark=="sun"?112:86,box.H*.57)));
        return new Box(box.CX-side/2,box.CY-side/2,side,side);
    }
    async Task LoadHtml(Island win,string size) {
        var view=win.Html;
        await view.Load(Path.Combine(store.Home,"Edge"),size);
        if(!closing && windows.Contains(win) && view.Failure!=null)
            Notify(T("HTML 卡片未能加载。请检查 Microsoft Edge WebView2 运行时。","HTML unavailable. Check the Microsoft Edge WebView2 Runtime."));
    }
    void LoadPhoto() {
        pictureTile=null;
        if(albumCache.Length==0)return;
        var path=albumCache[moments.PhotoSlot%albumCache.Length];
        if(active.Album.Any(a=>a.Path==path && a.Valid()))pictureTile=Photos.Decode(path,780);
    }
    void Tick() {
        if(locked||closing||active==null)return;
        try{
            var previous=moments.Now;
            bool edge=moments.Tick(DateTime.Now);tickCount++;
            if(previous.Date!=moments.Now.Date){active.State.NewDay();active.Save();}
            bool minute=previous.Minute!=moments.Now.Minute || previous.Hour!=moments.Now.Hour;
            if(edge||minute||moments.Focus||moments.Breath>0)Redraw();
            if(edge && moments.Finish && !layout.Clock.Shown)Notify(string.Join("   ·   ",active.Plan.Words));
            if(toast!=null && moments.Toast==null)CloseToast();
            if(hidden)return;
            var inFront=Island.IsDesktop();
            if(inFront && (!desktopInFront || windows.Any(w=>!w.VisibleNow)))ShowWindows();
            else if(desktopInFront && !inFront)foreach(var win in windows)win.DesktopLevel();
            desktopInFront=inFront;
            if(tickCount%10==0) {
                var next=systemWallpaper.Current();var live=Explorer.Read(desktop);
                if(!next.Same(picture) || Math.Abs(lastScale-ScreenInfo.Scale)>.01 || Geometry(live)!=geometry ||
                    !albumCache.SequenceEqual(active.Pictures)) {Display();return;}
                measured=DateTime.UtcNow;Status();
            }else if(tickCount%3==0 && windows.Any(w=>w.Html!=null))Status();
        }catch {operation="interrupted";Status();}
    }
    void Redraw(){foreach(var w in windows)w.Redraw();}
    void Status() {
        try{
            var expected=organizer?.Log.Categories;
            bool actual=icons?.Available==true && expected!=null && expected.All(b=>icons.Local.ContainsKey(b.Name));
            bool only=actual && icons.Local.Count==expected.Length && icons.Other.Count==0;
            if(icons!=null)icons.Row=requested;
            if(placement=="verified"&&icons?.Verified(expected)!=true)placement="explorer";
            var html=windows.Where(w=>w.Html!=null).ToList();
            var live=windows.Count(w=>w.VisibleNow);
            var plan=active?.Plan;
            bool shown=live>0&&!hidden && !closing;
            var info=new {
                version=Disk.Version, pid=Process.GetCurrentProcess().Id,operation, measuredUtc=measured,
                desktopVisible=shown,windowCount=live,mode=plan?.Mode,wallpaper=wallResult,
                folderCount=expected?.Length??0,moved,skipped,organizerComplete=fullSort && actual,onlyCategories=only,
                measuredFolders=actual,placement,autoArrange=icons?.Auto,explorerAvailable=icons?.Available==true,
                clockCentered=shown && layout.Clock.Shown && Math.Abs(layout.Clock.CX-layout.W/2)<.1,
                motif=shown && layout.Art.Shown?layout.Mark:"none",artwork=shown&&layout.Art.Shown?layout.Art.Array():Array.Empty<double>(),
                action=plan?.Action,focusActive=moments.Focus,focusPaused=moments.PausedAt!=null,artClickThrough=artFace?.PassesClicks==true,
                sideWidgets=shown?layout.Tiles.Count:0,htmlExpected=plan?.Cards.Count??0,htmlReady=html.Count(w=>w.Html.Ready),
                boundCardReady=plan?.Action=="card" && html.Any(w=>w.Key==plan.Target&&w.Html.Ready&&w.VisibleNow),
                foldersReviewed=operation=="active"&&expected!=null,canRestore=organizer?.Log.HasPending==true,
                wallpaperReadable=sample?.Bgra!=null,selectedPhotos=albumCache.Length,photoShown=shown&&pictureTile!=null&&layout.Tiles.Any(t=>t.Key=="photo"),
                workArea=shown?ScreenInfo.Work.Array():Array.Empty<double>(),scale=lastScale
            };
            var json=Newtonsoft.Json.JsonConvert.SerializeObject(info);
            if(lastState!=json){Disk.Text(store.Status,json);lastState=json;}
        }catch{}
    }
}
