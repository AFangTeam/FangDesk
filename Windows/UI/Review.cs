using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.IO;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Media;
using static FangDesk.L;
using static FangDesk.UI;

namespace FangDesk;

internal sealed class ReviewRow:INotifyPropertyChanged {
    readonly Entry source;
    readonly Action update;
    public ReviewRow(Entry f,Action a){source=f;update=a;}
    public bool Shortcut=>source.Shortcut;
    public string Name=>(source.Folder?"▰  ":source.Shortcut?"↗  ":"     ")+source.Name;
    public bool Selected {get=>source.Selected;set{source.Selected=value;PropertyChanged?.Invoke(this,new PropertyChangedEventArgs("Selected"));update();}}
    public string Destination {get=>source.Destination;set{if(value!=null)source.Destination=value;}}
    public event PropertyChangedEventHandler PropertyChanged;
}

internal sealed class Review {
    public Window Window;
    public bool Sort,Replace,Icons;
    public List<AlbumEntry> Pictures=new List<AlbumEntry>();
    public Picture Requested;
    TextBlock stats;
    Button apply;
    CheckBox changeWall,sortFiles,icons;
    DataGrid list;
    internal bool ClearNames=>list==null || rows.Count==0 || list.Columns[1].ActualWidth>=180;
    bool bulk;
    List<ReviewRow> rows;
    List<Entry> entries;
    Bucket[] bins;
    Image preview;
    Profile profile;
    Picture seen;
    readonly bool sweep;
    readonly Icons existing;
    readonly bool isMountain;
    readonly System.Windows.Threading.DispatcherTimer changed=new System.Windows.Threading.DispatcherTimer {Interval=TimeSpan.FromMilliseconds(200)};
    internal Review(Profile draft,Picture previous,Picture desired,List<Entry> items,Bucket[] buckets,bool cloud,bool auto,bool canSort,string reason=null,bool sweep=false,Icons existing=null,bool reuse=false,bool currentMountain=false) {
        this.sweep=sweep;this.existing=existing;this.isMountain=currentMountain;
        entries=items;bins=buckets;profile=draft;seen=previous;Requested=desired;
        var p=draft.Plan;
        Sort=(sweep||p.Organize) && canSort;
        Replace=!sweep && p.Sky && p.Wall!="keep" && previous.Static && desired.Path!=null;
        Icons=!reuse && !cloud && Sort;
        Window=Shell("FangDesk2027",976,sweep?680:785);
        Window.MinWidth=Math.Min(710,ScreenInfo.Work.W-20);
        bool compact=Window.Height<735;
        var root=new DockPanel{Margin=new Thickness(24,compact?10:15,24,compact?11:16)};
        Window.Content=root;
        var controls=new DockPanel{Margin=new Thickness(0,13,0,0)};
        DockPanel.SetDock(controls,Dock.Bottom);root.Children.Add(controls);
        var buttons=Row();DockPanel.SetDock(buttons,Dock.Right);controls.Children.Add(buttons);
        Pair(buttons,Button(T("取消","Cancel"),()=>Window.DialogResult=false));
        apply=Button(T("应用到桌面","Apply to desktop"),()=> {list?.CommitEdit();Window.DialogResult=true;},true);
        Pair(buttons,apply);
        stats=Text("",13,Gray);controls.Children.Add(stats);
        var stack=new StackPanel();
        root.Children.Add(new ScrollViewer{Content=stack,VerticalScrollBarVisibility=ScrollBarVisibility.Auto,HorizontalScrollBarVisibility=ScrollBarVisibility.Disabled});
        stack.Children.Add(Text(sweep?T("把新增文件放回常用分类","Review new files"):T("先看看你的新桌面","Review your desktop"),23,Ink,true));
        stack.Children.Add(Text(sweep?T("只整理本次勾选的项目，保留原有的壁纸、组件和文件夹位置。","Only checked items move. Keep the current wallpaper, widgets and folder positions."):
            T("这是布局预览。系统图标和个性卡片以实际显示为准。","Layout preview. Explorer positions and personal HTML cards may differ."),13,Gray,false,3));
        var columns=new Grid{Margin=new Thickness(0,14,0,13)};
        columns.ColumnDefinitions.Add(new ColumnDefinition{Width=new GridLength(1.14,GridUnitType.Star)});
        columns.ColumnDefinitions.Add(new ColumnDefinition{Width=new GridLength(1,GridUnitType.Star)});
        stack.Children.Add(columns);
        preview=new Image{Stretch=Stretch.Uniform,MaxHeight=sweep?148:compact?179:252,VerticalAlignment=VerticalAlignment.Top};
        RenderOptions.SetBitmapScalingMode(preview,BitmapScalingMode.HighQuality);columns.Children.Add(preview);
        var choices=new StackPanel{Margin=new Thickness(23,0,4,0)};
        Grid.SetColumn(choices,1);columns.Children.Add(choices);
        choices.Children.Add(Text(sweep?T("沿用原分类","Keep your categories"):p.IsClassic?T("阿方同款","AFang’s setup"):p.Mode=="gift"?T("为你定制","Made for you"):T("你的桌面","Your desktop"),18,Teal,true));
        CheckBox Add(string title,bool value,bool enabled,Action<bool> action) {
            var check=new CheckBox{Content=Text(title,14,Ink,true),Margin=new Thickness(0,10,0,0),IsChecked=value,IsEnabled=enabled,VerticalContentAlignment=VerticalAlignment.Center};
            check.Click+=(_,__)=>{action(check.IsChecked==true);Update();Render();};choices.Children.Add(check);return check;
        }
        if(!sweep && p.Sky && p.Wall!="keep") {
            changeWall=Add(T("替换主屏壁纸并备份原图","Back up and replace the main wallpaper"),Replace,Replace,v=>Replace=v);
            if(!Replace)choices.Children.Add(Text(T("当前壁纸无法安全还原，将保留原样。","The current wallpaper cannot be restored safely. It will stay in place."),13,"#97511F",false,4));
        }else if(!sweep)choices.Children.Add(Text(T("保留当前壁纸","Keep the current wallpaper"),14,Gray,false,6));
        if(sweep||p.Organize) {
            if(!sweep)sortFiles=Add(T("整理勾选的文件和文件夹","Move checked files and folders"),Sort,canSort,v=>Sort=v);
            if(!canSort)choices.Children.Add(Text(reason??T("未能访问本地桌面，跳过整理。","Desktop unavailable. Sorting is off."),13,"#9E4725",false,5));
            else {
                if(!cloud&&!reuse)icons=Add(T("给新建文件夹配色","Color new folder icons"),Icons,true,v=>Icons=v);
                choices.Children.Add(Text(string.Join("   /   ",bins.Select(b=>b.Name)),13,Teal,true,9));
                if(auto)choices.Children.Add(Text(T("保留自动排列，位置由资源管理器决定。","Auto-arrange stays on. Explorer chooses the positions."),12,Gray,false,6));
            }
        }
        if(!sweep && p.Widgets && bins!=null && items.Count>0 && (p.Preferred.Contains("photo")||p.Fill.Contains("photo")||p.IsClassic)) {
            var candidates=items.Where(f=>!f.Folder && f.Eligible && f.Group=="images" &&
                new[]{"jpg","jpeg","png","bmp"}.Contains(Categories.Ext(f.Name)) && !IsPrivate(f.Name))
                .OrderByDescending(f=>f.Stamp).Take(5).ToArray();
            if(candidates.Length>0){
                var pics=Button(T("预览并勾选我的作品","Choose personal photos"),()=>SelectPhotos(candidates));
                pics.HorizontalAlignment=HorizontalAlignment.Left;
                pics.Margin=new Thickness(0,11,0,0);choices.Children.Add(pics);
            }
        }
        if(!sweep && p.Cards.Count>0)choices.Children.Add(Text(T($"含 {p.Cards.Count} 张本地 HTML 卡片。仅应用信任的方案。",$"{p.Cards.Count} local HTML card(s). Only use a plan you trust."),12,Gray,false,8));
        if((sweep||p.Organize) && canSort) {
            stack.Children.Add(Text(cloud?T("这是 OneDrive 桌面，移动会同步到其他设备。","This OneDrive desktop syncs changes to other devices."):
                T("文件会真正移动，项目内的路径和引用可能失效。","These are real moves. Paths and project links may break."),14,"#92451C",true));
            stack.Children.Add(Text(T("原文件夹整夹移动。取消勾选仍在使用的工程。退出会保留改动，撤销请从托盘选择「还原原桌面」。",
                "Folders move as units. Uncheck linked work. Quit keeps changes. Use Restore in the tray to undo."),13,Gray,false,4));
            bool shortcuts=entries.Any(f=>f.Eligible&&f.Shortcut);
            if(shortcuts)stack.Children.Add(Text(T("↗ 个人快捷方式默认保留。勾选时只移动快捷方式本身，程序不动。",
                "↗ Personal shortcuts start unchecked. Moving one leaves the program in place."),13,Gray,false,4));
            var header=new DockPanel{Margin=new Thickness(0,compact?7:12,0,5)};
            var quick=Row();DockPanel.SetDock(quick,Dock.Right);header.Children.Add(quick);
            if(shortcuts)Pair(quick,Button(T("选中快捷方式","Select shortcuts"),()=>SetAll(true,true),false,94));
            Pair(quick,Button(shortcuts?T("选中普通项","Select files"):T("全选","All"),()=>SetAll(true),false,59));
            Pair(quick,Button(T("全不选","None"),()=>SetAll(false),false,68));
            header.Children.Add(Text(T("本机整理清单","Local move list"),16,Ink,true));
            stack.Children.Add(header);
            rows=entries.Where(e=>e.Eligible).Select(e=>new ReviewRow(e,Update)).ToList();
            list=new DataGrid {AutoGenerateColumns=false,CanUserAddRows=false,CanUserDeleteRows=false,CanUserResizeRows=false,CanUserReorderColumns=false,
                HeadersVisibility=DataGridHeadersVisibility.Column,GridLinesVisibility=DataGridGridLinesVisibility.Horizontal,
                HorizontalGridLinesBrush=Paint.B("#EAECE8"),BorderBrush=Paint.B("#E5E7E4"),Background=Brushes.White,
                RowHeight=31,ColumnHeaderHeight=29,FontSize=13,IsReadOnly=false,MaxHeight=174,MinHeight=rows.Count==0?0:62,ItemsSource=rows,
                EnableRowVirtualization=true,SelectionUnit=DataGridSelectionUnit.Cell};
            var cc=new DataGridTemplateColumn {Header=T("移动","Move"),Width=61,CellTemplate=new DataTemplate()};
            var f=new FrameworkElementFactory(typeof(CheckBox));f.SetValue(FrameworkElement.HorizontalAlignmentProperty,HorizontalAlignment.Center);
            f.SetValue(FrameworkElement.VerticalAlignmentProperty,VerticalAlignment.Center);
            f.SetBinding(CheckBox.IsCheckedProperty,new Binding("Selected"){Mode=BindingMode.TwoWay,UpdateSourceTrigger=UpdateSourceTrigger.PropertyChanged});
            cc.CellTemplate.VisualTree=f;list.Columns.Add(cc);
            var names=new DataGridTextColumn {Header=T("桌面项目","Desktop item"),Binding=new Binding("Name"),IsReadOnly=true,MinWidth=185,Width=355};
            var cell=new Style(typeof(TextBlock));
            cell.Setters.Add(new Setter(FrameworkElement.VerticalAlignmentProperty,VerticalAlignment.Center));
            cell.Setters.Add(new Setter(TextBlock.TextTrimmingProperty,TextTrimming.CharacterEllipsis));
            cell.Setters.Add(new Setter(FrameworkElement.ToolTipProperty,new Binding("Name")));
            names.ElementStyle=cell;list.Columns.Add(names);
            list.SizeChanged+=(_,e)=>names.Width=Math.Max(185,e.NewSize.Width-61-200-SystemParameters.VerticalScrollBarWidth-4);
            var dest=new DataGridTemplateColumn {Header=T("移入","Move into"),Width=200,CellTemplate=new DataTemplate()};
            var cb=new FrameworkElementFactory(typeof(ComboBox));
            cb.SetValue(ItemsControl.ItemsSourceProperty,bins.Select(b=>b.Name).ToArray());
            cb.SetBinding(ComboBox.SelectedItemProperty,new Binding("Destination"){Mode=BindingMode.TwoWay,UpdateSourceTrigger=UpdateSourceTrigger.PropertyChanged});
            dest.CellTemplate.VisualTree=cb;list.Columns.Add(dest);
            if(rows.Count!=0) stack.Children.Add(list);
            else stack.Children.Add(Text(T("没有可移动项目。继续会创建分类文件夹。","No eligible files. Continuing creates the category folders."),13,Gray));
            var left=entries.Where(e=>!e.Eligible).ToList();
            if(left.Count>0) {
                var details=new Expander {Header=T($"保留原位的项目 · {left.Count}",$"Kept in place · {left.Count}"),Margin=new Thickness(0,6,0,6)};
                details.Content=new ListBox {MaxHeight=130,ItemsSource=left.Select(f=>f.Name+"    ·    "+f.Reason).ToList()};
                stack.Children.Add(details);
            }
            stack.Children.Add(Text(T("公共桌面和系统图标始终留在原处。","Public Desktop items and system icons stay in place."),12,Gray,false,4));
        }
        changed.Tick+=(_,__)=>{changed.Stop();if(Window.IsVisible)Render();};
        Window.Closed+=(_,__)=>changed.Stop();
        Window.PreviewKeyDown+=(_,e)=>{if(e.Key==System.Windows.Input.Key.Escape)Window.Close();};
        Update();Render();
    }
    static bool IsPrivate(string x)=>System.Text.RegularExpressions.Regex.IsMatch(x,"证件|身份证|护照|合同|发票|住址|账单|费用|保单|体检|收款|银行卡|微信|二维码|QR|passport|invoice|private|screenshot|license|receipt|salary|ID.card|bank",System.Text.RegularExpressions.RegexOptions.IgnoreCase);
    public string Desktop;
    void SelectPhotos(Entry[] options) {
        if(string.IsNullOrEmpty(Desktop))return;
        var win=Shell(T("选择作品","Choose photos"),780,370);win.Owner=Window;
        var stack=new StackPanel {Margin=new Thickness(22)};win.Content=stack;
        stack.Children.Add(Text(T("只把勾选的作品放在桌面上","Only selected photos will appear on the desktop"),18,Ink,true));
        stack.Children.Add(Text(T("展示会持续到你取消。原图留在本机，文件被改动后停止展示。","These remain visible until removed. Originals stay local and edits stop display."),13,Gray,false,6));
        var thumbs=Row();thumbs.Margin=new Thickness(0,22,0,25);
        var selected=new Dictionary<CheckBox,AlbumEntry>();
        foreach(var entry in options){
            try {
                var full=Check.Join(Desktop,entry.Name);
                if(!Organizer.Unchanged(entry,full))continue;
                var image=Photos.Decode(full,264);if(image==null)continue;
                var label=new StackPanel();
                label.Children.Add(new Image{Source=image,Width=114,Height=129,Stretch=Stretch.UniformToFill});
                var title=Text(entry.Name,12,Ink,false,5);title.Width=114;title.MaxHeight=34;label.Children.Add(title);
                var c=new CheckBox{Content=label,Margin=new Thickness(0,0,9,0),IsChecked=Pictures.Any(p=>p.Path==full)};
                thumbs.Children.Add(c);selected[c]=AlbumEntry.From(full);
            }catch{}
        }
        stack.Children.Add(new ScrollViewer{Content=thumbs,HorizontalScrollBarVisibility=ScrollBarVisibility.Auto,VerticalScrollBarVisibility=ScrollBarVisibility.Disabled});
        var use=Button(T("使用所选照片","Use selection"),()=>win.DialogResult=true,true);
        use.HorizontalAlignment=HorizontalAlignment.Right;stack.Children.Add(use);
        if(win.ShowDialog()!=true)return;
        Pictures=selected.Where(v=>v.Key.IsChecked==true).Select(v=>v.Value).ToList();
        Update();Render();
    }
    void SetAll(bool yes,bool shortcuts=false) {
        bulk=true;
        try{foreach(var row in rows)if(!yes || row.Shortcut==shortcuts)row.Selected=yes;}
        finally{bulk=false;Update();}
    }
    void Render() {
        changed.Stop();
        var picture=Replace?Requested:seen;
        int w=existing==null?1440:(int)Math.Min(1920,ScreenInfo.W);
        int h=existing==null?810:(int)Math.Max(320,w*ScreenInfo.H/ScreenInfo.W);
        var ignore=new HashSet<string>(entries.Where(e=>Sort && e.Eligible && e.Selected).Select(e=>e.Name),Disk.Names);
        var areas=new List<Box>();
        Box? work=null;
        if(existing!=null) {
            var screen=ScreenInfo.Work;
            double k=w/ScreenInfo.W;
            work=new Box(screen.X*k,screen.Y*k,screen.W*k,screen.H*k);
            if(Sort)foreach(var b in bins)ignore.Add(b.Name);
            foreach(var r in existing.Other.Concat(existing.Local.Where(i=>!ignore.Contains(i.Key)).Select(i=>i.Value)))
                areas.Add(new Box(r.X*k,r.Y*k,r.W*k,r.H*k));
        }
        var selected=(sweep?profile.Album:Pictures).FirstOrDefault(a=>a.Valid());
        var photo=selected==null?null:Photos.Decode(selected.Path,420);
        preview.Source=Preview.Image(w,h,profile,picture,Sort?bins.Select(b=>b.Name).ToArray():null,null,areas,photo,work,
            Replace?profile.Plan.Wall=="mountain":isMountain);
    }
    void Update() {
        if(bulk)return;
        if(Window.IsVisible && existing!=null){changed.Stop();changed.Start();}
        if(list!=null)list.IsEnabled=Sort;
        if(icons!=null)icons.IsEnabled=Sort;
        int n=Sort?entries.Count(e=>e.Eligible&&e.Selected):0;
        stats.Text=Sort?T($"移入 {n} 项  ·  保留 {entries.Count-n} 项",$"Move {n}  ·  Leave {entries.Count-n}"):
            T("不移动文件","No file moves");
        if(Pictures.Count>0)stats.Text+=T($"  ·  展示 {Pictures.Count} 张照片",$"  ·  Show {Pictures.Count} photos");
        apply.IsEnabled=sweep?n>0:Sort||profile.Plan.Sky||profile.Plan.Widgets;
    }
}
