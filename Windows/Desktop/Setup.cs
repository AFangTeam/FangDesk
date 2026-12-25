using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using static FangDesk.L;

namespace FangDesk;

internal sealed partial class Host {
    readonly Profiles store;
    readonly IWallpaper systemWallpaper;
    readonly WallChanges walls;
    readonly string desktop;
    Organizer organizer;
    bool locked;
    int moved,skipped;
    string placement="unchanged",wallResult="unchanged",operation="idle";
    bool fullSort;
    Box[] requested;
    public Host(Profiles profiles) {
        store=profiles;
        desktop=Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
        systemWallpaper=new WindowsWallpaper();walls=new WallChanges(systemWallpaper,store.Home);
    }
    internal async void Start(string mode,string file) {
        try {
            try{active=store.Read(store.Current);}catch(Exception e){Program.ShowError(e);}
            Menu();
            if(Disk.Exists(Path.Combine(store.Home,"recovery.json"))) {
                try {Journal();} catch {Notify(T("还原记录暂时无法读取，请保留记录并检查桌面路径。","Recovery unavailable. Keep the record and check the desktop location."));}
            }
            if(mode=="--restore") {await Restore();if(active==null)Exit();else if(windows.Count==0)Display();return;}
            if(mode=="--review"||mode=="--setup"||active==null)await Configure(file);
            else Display();
        }catch(Exception e){Program.ShowError(e);Exit();}
    }
    Organizer Journal()=>organizer??=new Organizer(desktop,store.Home);
    Profile Choose(string path) {
        if(path!=null)return store.Draft(path);
        string mode=UI.Choose(false);
        if(mode==null)return null;
        if(mode=="gift") {
            string file=UI.Pick(true);
            return file==null?null:store.Draft(file);
        }
        var data=Plan.Initial(mode);
        if(mode!="classic") {
            var wall=UI.Choose(true);if(wall==null)return null;
            data["wallpaper"]=wall;
        }
        return Profile.Draft(Plan.Read(data),null,store.Templates);
    }
    async Task Configure(string file,bool sweep=false) {
        if(locked)return;
        locked=true;
        try {
            if(sweep && (active==null||organizer?.ValidSet()!=true)){
                Notify(T("先从「重新配置」完成首次整理，或完成上次还原。","Complete the first setup or finish recovery from the tray."));
                return;
            }
            var draft=sweep?active:Choose(file);if(draft==null)return;
            var plan=draft.Plan;
            var previous=systemWallpaper.Current();
            var next=sweep?previous.Path:plan.Wall=="mountain"?store.Mountain:plan.Wall=="pick"?UI.Pick(false):previous.Path;
            if(!sweep&&plan.Wall=="pick"&&next==null)return;
            if(!sweep&&plan.Wall!="keep"&&Photos.Decode(next,240)==null)throw new InvalidDataException(T("请使用本机可读的 JPG、PNG 或 BMP 图片。","Choose a readable JPG, PNG or BMP on this PC."));
            var desired=new Picture {Path=next,Position=previous.Position,Static=previous.Static,Monitor=previous.Monitor};
            Organizer engine=null;
            string warning=null;
            try{engine=Journal();}
            catch{warning=T("桌面路径或还原记录无法校验，保留原文件和壁纸。","Could not verify the desktop or its recovery record. Files and wallpaper will stay put.");}
            var entries=new List<Entry>();Bucket[] bins=null;
            if(engine==null)desired.Path=null;
            bool canSort=engine!=null && (sweep||plan.Organize);
            bool cloud=desktop.IndexOf("OneDrive",StringComparison.OrdinalIgnoreCase)>=0;
            if(canSort) {
                if(engine.Log.HasFolders && !engine.ValidSet()) {
                    warning=T("请先在托盘里完成上次还原。","Finish the previous recovery from the tray first.");canSort=false;
                }else {
                    var preserve=new[]{store.Home,store.Bin.TrimEnd(Path.DirectorySeparatorChar),previous.Path,next,
                        engine.Log.Original,file==null?null:Disk.Local(file)}
                        .Concat(sweep?active.Album.Select(a=>a.Path):Enumerable.Empty<string>()).ToArray();
                    try {
                        entries=await Task.Run(()=>Categories.Scan(desktop,preserve,engine.Log.Categories,offerShortcuts:true));
                        var names=entries.Select(v=>v.Name).ToList();
                        var common=Environment.GetFolderPath(Environment.SpecialFolder.CommonDesktopDirectory);
                        if(Directory.Exists(common))names.AddRange(Directory.EnumerateFileSystemEntries(common).Select(Path.GetFileName));
                        bins=engine.Log.Categories??Categories.Choose(plan,entries,names);
                        Categories.Match(entries,bins);
                    }catch{canSort=false;bins=null;}
                }
            }
            if(sweep && (!canSort||!entries.Any(e=>e.Eligible))) {
                MessageBox.Show(canSort?T("没有新增的可整理项目。云占位和正在展示的照片会留在原处。","No new eligible items. Placeholders and displayed photos stay put."):
                    warning??T("桌面暂时无法读取。","Desktop unavailable."),"FangDesk2027");
                return;
            }
            var before=Explorer.Read(desktop);
            var review=new Review(draft,previous,desired,entries,bins,cloud,before.Auto,canSort,warning,sweep,before,engine?.Log.HasFolders==true,OriginalPhoto(previous.Path)){Desktop=desktop};
            operation="review";Status();
            if(review.Window.ShowDialog()!=true) {
                operation="cancelled";Status();return;
            }
            var waiting=Busy(T("正在布置桌面","Setting up your desktop"),out var progress);
            waiting.Show();
            try {
                DestroyWindows();
                requested=null;fullSort=false;moved=skipped=0;
                wallResult="unchanged";placement="unchanged";
                operation="applying";Status();
                if(review.Replace && engine!=null)
                    wallResult=walls.Apply(engine,previous,next)?"verified":"preserved";
                if(review.Sort && canSort) {
                    var selected=new HashSet<string>(entries.Where(f=>f.Selected&&f.Eligible).Select(e=>e.Name),Disk.Names);
                    engine.RememberPoints(before.Points.Where(k=>selected.Contains(k.Key)).ToDictionary(k=>k.Key,k=>k.Value));
                    string tone=plan.Tone=="auto"?Photos.Inspect(systemWallpaper.Current().Path,previous.Position,review.Replace&&plan.Wall=="mountain",ScreenInfo.W,ScreenInfo.H).Tone:plan.Tone;
                    Action<OwnedDirectory,string,int> iconMaker=null;
                    if(review.Icons && !cloud)
                        iconMaker=(rec,dir,i)=>waiting.Dispatcher.Invoke(()=>Paint.Decorate(rec,dir,i,tone));
                    var result=await Task.Run(()=>engine.Apply(bins,entries,(i,n)=>Report(progress,i,n),iconMaker));
                    moved=result.Moved;skipped=result.Skipped+result.Protected;
                    Explorer.Refresh(desktop);
                    Icons live=null;
                    for(int i=0;i<8;i++) {
                        await Task.Delay(240);live=Explorer.Read(desktop);
                        if(!live.Available || bins.All(b=>live.Local.ContainsKey(b.Name)))break;
                    }
                    if(!sweep)requested=Explorer.Place(desktop,bins,live,ScreenInfo.Work,Layout.Reserved(plan,ScreenInfo.W,ScreenInfo.H));
                    if(requested!=null){await Task.Delay(420);live=Explorer.Read(desktop);live.Row=requested;}
                    placement=!live.Available?"unknown":live.Auto?"auto":live.Verified(bins)?"verified":"explorer";
                    fullSort=!result.Problem && result.Skipped==0 && engine.ValidSet();
                }
                foreach(var item in review.Pictures) {
                    if(!item.Valid() && engine!=null) {
                        var transfer=engine.Log.Items.LastOrDefault(m=>m.Done && !m.Returned && m.Id==item.Id);
                        if(transfer!=null)item.Path=Check.Join(engine.ParentOf(transfer.Destination),transfer.Name);
                    }
                    if(item.Valid())draft.Album.Add(item);
                }
                if(!sweep){
                    store.Put(draft,active);
                    active=draft;hidden=false;moments=new Moments();
                }
                operation="active";Display();
                var note=review.Sort?T($"已移动 {moved} 项，保留 {skipped} 项。",$"Moved {moved}, kept {skipped}. "):T("未移动文件。","No files moved. ");
                if(placement=="auto"||placement=="explorer")note+=T("位置由资源管理器决定。","Explorer controls icon positions. ");
                if(!sweep && (wallResult=="preserved" || plan.Wall!="keep"&&!review.Replace))note+=T("原壁纸已保留。","Original wallpaper kept. ");
                Notify(note+T("右键托盘图标可还原。","Use the tray to restore."));
                if(!sweep && !plan.Widgets&&!plan.Sky)Notify(T("整理结束，可从任务栏托盘还原。","Sorting finished. Restore is available in the tray."));
            }finally{waiting.Close();}
        }catch(Exception e) {
            operation="interrupted";Status();Program.ShowError(e);
        }finally {
            locked=false;
            if(active==null && organizer?.Log.HasPending!=true)Exit();
            else if(active!=null && windows.Count==0 && !hidden)Display();
        }
    }
    Window Busy(string text,out TextBlock progress) {
        var window=UI.Shell("FangDesk2027",456,188);
        window.ResizeMode=ResizeMode.NoResize;
        var body=new StackPanel{Margin=new Thickness(26)};
        body.Children.Add(UI.Text(text,20,UI.Ink,true));
        progress=UI.Text(T("请保留应用和本机还原记录","Keep the app and the recovery record"),13,UI.Gray,false,10);
        body.Children.Add(progress);
        body.Children.Add(new ProgressBar {Height=5,IsIndeterminate=true,Margin=new Thickness(0,22,0,0),Foreground=Paint.B(UI.Teal)});
        window.Content=body;return window;
    }
    static void Report(TextBlock view,int index,int n) {
        if(index%5==0 || index==n||index==1)view.Dispatcher.BeginInvoke(new Action(()=>view.Text=$"{index}  /  {n}"));
    }
    internal async Task Restore() {
        if(locked)return;
        locked=true;
        try {
            var engine=Journal();
            int count=engine.Log.Items.Count(m=>!m.Returned);
            if(!UI.Confirm(T($"将检查 {count} 个移动记录，退回未修改的散文件和原文件夹，恢复可核验的壁纸。改动过的散文件、冲突和后来放入分类的内容会保留。组件将关闭。",
                $"Check {count} move records and restore unchanged files, original folders and a verified wallpaper? Edited files, conflicts and new additions stay put. Widgets will close.")))return;
            operation="restoring";Status();
            var waiting=Busy(T("正在还原","Restoring your desktop"),out var progress);
            waiting.Show();DestroyWindows();
            Result result;string wall;
            try {
                result=await Task.Run(()=>engine.Restore((i,n)=>Report(progress,i,n)));
                var points=result.Positions;
                wall=walls.Restore(engine);
                if(points.Count>0) {
                    Explorer.Refresh(desktop);await Task.Delay(670);
                    var live=Explorer.Read(desktop);
                    var returned=points.Where(k=>live.Points.ContainsKey(k.Key))
                        .ToDictionary(k=>k.Key,k=>k.Value,Disk.Names);
                    if(returned.Count>0 && !live.Auto)Explorer.Read(desktop,returned);
                }
                if(!engine.Log.HasFolders){engine.Log.OriginalPoints.Clear();engine.Persist();}
                if(store.Current!=null)store.Switch(null);
                active=null;operation=engine.Log.HasPending?"partial-restore":"restored";Status();
            }finally{waiting.Close();}
            MessageBox.Show(T($"退回 {result.Returned} 项。保留 {result.Kept+result.Missing} 项。"+
                (wall=="unavailable"?"壁纸暂时无法还原。":"")+(engine.Log.HasPending?"保留了还原记录，可稍后再试。":""),
                $"Returned {result.Returned}. Kept or unavailable {result.Kept+result.Missing}. "+
                (wall=="unavailable"?"Wallpaper unavailable. ":"")+(engine.Log.HasPending?"Recovery record retained. You can retry later.":"")),"FangDesk2027");
            Exit();
        }catch(Exception e) {Program.ShowError(e);}
        finally{locked=false;}
    }
}
