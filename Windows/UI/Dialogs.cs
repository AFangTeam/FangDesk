using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using static FangDesk.L;

namespace FangDesk;

internal static class UI {
    public const string Ink="#202C37",Gray="#52636B",Teal="#165548",Paper="#F8F8F5";
    public static TextBlock Text(string value,double size=14,string color=Ink,bool strong=false,double gap=0) =>
        new TextBlock {Text=value,FontSize=size,Foreground=Paint.B(color),FontWeight=strong?FontWeights.SemiBold:FontWeights.Normal,
            TextWrapping=TextWrapping.Wrap,Margin=new Thickness(0,gap,0,0),VerticalAlignment=VerticalAlignment.Center};
    public static Button Button(string value,Action action,bool primary=false,double minWidth=84) {
        var button=new Button {Content=value,MinWidth=minWidth,MinHeight=36,Padding=new Thickness(15,7,15,7),
            FontSize=14,FontWeight=FontWeights.SemiBold,Background=Paint.B(primary?Teal:"#ECEFEA"),
            Foreground=Paint.B(primary?"#FFFFFF":Ink),BorderThickness=new Thickness(0),Cursor=Cursors.Hand,
            HorizontalContentAlignment=HorizontalAlignment.Center,VerticalContentAlignment=VerticalAlignment.Center};
        var chrome=new FrameworkElementFactory(typeof(Border));
        chrome.SetValue(Border.CornerRadiusProperty,new CornerRadius(8));
        chrome.SetValue(Border.BackgroundProperty,new TemplateBindingExtension(Control.BackgroundProperty));
        chrome.SetValue(Border.PaddingProperty,new TemplateBindingExtension(Control.PaddingProperty));
        var content=new FrameworkElementFactory(typeof(ContentPresenter));
        content.SetValue(FrameworkElement.HorizontalAlignmentProperty,HorizontalAlignment.Center);
        content.SetValue(FrameworkElement.VerticalAlignmentProperty,VerticalAlignment.Center);
        chrome.AppendChild(content);
        button.Template=new ControlTemplate(typeof(Button)){VisualTree=chrome};
        button.MouseEnter+=(_,__)=>button.Background=Paint.B(primary?"#227767":"#DBE8DE");
        button.MouseLeave+=(_,__)=>button.Background=Paint.B(primary?Teal:"#ECEFEA");
        button.Click+=(_,__)=>action();
        return button;
    }
    public static Window Shell(string title,double w,double h) {
        return new Window{Title=title,FontFamily=new FontFamily("Segoe UI, Microsoft YaHei UI, Microsoft YaHei"),
          WindowStartupLocation=WindowStartupLocation.CenterScreen,Background=Paint.B(Paper),Foreground=Paint.B(Ink),
          Width=Math.Min(w,Math.Max(320,ScreenInfo.Work.W-20)),Height=Math.Min(h,Math.Max(240,ScreenInfo.Work.H-20)),
          UseLayoutRounding=true,SnapsToDevicePixels=true};
    }
    public static StackPanel Row()=>new StackPanel {Orientation=Orientation.Horizontal,VerticalAlignment=VerticalAlignment.Center};
    public static void Pair(StackPanel row,UIElement button) {
        if(button is FrameworkElement e)e.Margin=new Thickness(row.Children.Count>0?9:0,0,0,0);
        row.Children.Add(button);
    }
    public static bool Confirm(string text)=>MessageBox.Show(text,"FangDesk2027",MessageBoxButton.OKCancel,MessageBoxImage.Question,
        MessageBoxResult.Cancel)==MessageBoxResult.OK;

    static FrameworkElement Artwork(string id) {
        var view=new Surface(94,68,p=>{
            var q=Palette.Make(id=="gift"?"night":id=="classic"||id=="mountain"?"sunrise":id=="pick"?"grove":"coast");
            p.D.PushClip(new RectangleGeometry(new Rect(0,0,94,68),10,10));
            p.R(0,0,94,68,Paint.Fade(q.Paper,id=="gift"?q.Fore:q.Back));
            if(id=="gift"){
                p.Halo(70,17,34,"#6ED4AA99");
                foreach(var dot in new[]{(16,18),(76,45),(60,57),(29,7),(85,20)})p.Dot(dot.Item1,dot.Item2,1.1,"#FFE6AC");
                p.Path(new[]{new Point(4,47),new Point(12,51),new Point(21,52),new Point(31,48),new Point(35,43)},null,"#A4FFFFF5");
                p.Path(new[]{new Point(22,32),new Point(76,11),new Point(42,40)},"#FFEDD2");
                p.Path(new[]{new Point(42,39),new Point(76,11),new Point(51,55)},"#FBB870");
                p.Path(new[]{new Point(42,40),new Point(51,55),new Point(42,60)},"#C77F57");
            }else{
                if(id=="classic"||id=="mountain") {
                    p.Halo(53,30,24,"#FFFFF3DB");p.Dot(53,30,12,"#FFF7DA");
                    p.Mountains(0,14,94,54,q,false);
                }else{
                    q.Pattern=id=="create"?"waves":"ridges";
                    p.Mountains(0,0,94,68,q);
                    if(id=="create") {
                        p.R(10,12,26,14,"#EBFEFFFE",4);p.R(10,30,26,14,"#E7FEFFFE",4);
                        p.Line(15,19,28,19,q.Accent,1.6);p.Dot(18,37,3,q.Back);p.Dot(27,37,3,q.Mid);
                        p.R(71,38,14,14,"#EEFFFDF3",4);
                    }
                }
            }
            p.D.Pop();
        }){Width=88,Height=64,Margin=new Thickness(0,0,16,0),VerticalAlignment=VerticalAlignment.Center};
        return view;
    }
    internal static Window Choices(bool wall,Action<string> select) {
        var win=Shell("FangDesk2027",625,530);
        win.Background=Paint.B("#F0F3EF");
        var stack=new StackPanel{Margin=new Thickness(31,25,31,20)};
        win.Content=new ScrollViewer{VerticalScrollBarVisibility=ScrollBarVisibility.Auto,HorizontalScrollBarVisibility=ScrollBarVisibility.Disabled,Content=stack};
        stack.Children.Add(Text("FANGDESK   /   2027",12,Teal,true));
        stack.Children.Add(Text(wall?T("想从哪张壁纸开始？","Choose a wallpaper"):T("这张桌面，想交给谁设计？","Who should design your desktop?"),24,Ink,true,8));
        stack.Children.Add(Text(wall?T("色彩和留白交给 FangDesk。","Colors and spacing adapt to the picture."):
            T("先选方向。文件和壁纸要等你核对后才会改变。","Review the wallpaper and any real file moves before applying."),14,Gray,false,8));
        void Add(string id,string label,string subtitle) {
            var b=Button(label,()=>{select(id);win.DialogResult=true;});
            b.Background=Brushes.White;
            b.Margin=new Thickness(0,13,0,0);
            b.HorizontalContentAlignment=HorizontalAlignment.Stretch;
            var row=new DockPanel {Margin=new Thickness(0,4,0,4),Width=Math.Max(250,win.Width-126)};
            if(win.Width>485)row.Children.Add(Artwork(id));
            var arrow=Text("›",26,Teal);DockPanel.SetDock(arrow,Dock.Right);row.Children.Add(arrow);
            var panel=new StackPanel{Margin=new Thickness(0,1,8,1),VerticalAlignment=VerticalAlignment.Center};
            panel.Children.Add(Text(label,16,Teal,true));panel.Children.Add(Text(subtitle,13,Gray,false,4));
            row.Children.Add(panel);
            b.Content=row;AutomationProperties.SetName(b,label);AutomationProperties.SetHelpText(b,subtitle);stack.Children.Add(b);
        }
        if(wall) {
            Add("keep",T("保留当前壁纸","Keep my wallpaper"),T("从你熟悉的画面里找出一处互动。","Add an interaction to a familiar scene."));
            Add("pick",T("选择一张本机图片","Choose a local picture"),T("从电脑选一张 JPG、PNG 或 BMP。","Choose a JPG, PNG or BMP on this PC."));
            Add("mountain",T("阿方同款山景","AFang’s mountains"),T("日出、山谷和暖色的卡片。","Layers of light and warm, illustrated cards."));
        }else{
            Add("classic",T("阿方同款","AFang’s setup"),T("山景、太阳和整套组件一次配好。约 3–8k tokens。","Mountains, sun and matching widgets. About 3–8k tokens."));
            Add("create",T("改造我的桌面","Adapt my desktop"),T("保留你的风格，按习惯调整工具。约 5–15k+ tokens。","Use familiar tools and your own colors. About 5–15k+ tokens."));
            Add("gift",T("让 Agent 自由创作，给我惊喜","Let my agent surprise me"),T("让 Agent 按记忆写一份方案，再打开它。约 12–40k+ tokens。","Open a plan your agent made from shared context. About 12–40k+ tokens."));
        }
        if(!wall)stack.Children.Add(Text(T("仅估算 Agent 的配置用量。直接运行和日常使用不消耗模型额度。","Estimates cover agent setup. The app itself uses no AI tokens."),12,Gray,false,14));
        win.PreviewKeyDown+=(_,e)=>{if(e.Key==Key.Escape)win.Close();};
        return win;
    }
    public static string Choose(bool wallpaper) {
        string choice=null;
        return Choices(wallpaper,v=>choice=v).ShowDialog()==true?choice:null;
    }
    public static string Pick(bool plan) {
        var dlg=new Microsoft.Win32.OpenFileDialog {CheckFileExists=true,Multiselect=false,
            Title=plan?T("打开 Agent 为你写的方案","Open your agent’s plan"):T("选择本机壁纸","Choose a local picture"),
            Filter=plan?"FangDesk (*.json)|*.json":"Pictures (*.jpg, *.jpeg, *.png, *.bmp)|*.jpg;*.jpeg;*.png;*.bmp"};
        return dlg.ShowDialog()==true?dlg.FileName:null;
    }
    public static string Edit(string title,string initial) {
        var win=Shell(title,495,244);var stack=new StackPanel {Margin=new Thickness(24)};
        stack.Children.Add(Text(title,18,Ink,true));
        var field=new TextBox{Text=initial,FontSize=16,Margin=new Thickness(0,16,0,15),MaxLength=52,Height=63,
            TextWrapping=TextWrapping.Wrap,Padding=new Thickness(10,8,10,8),VerticalContentAlignment=VerticalAlignment.Center};
        stack.Children.Add(field);
        var row=Row();row.HorizontalAlignment=HorizontalAlignment.Right;
        Pair(row,Button(T("取消","Cancel"),()=>win.DialogResult=false));
        var save=Button(T("保存","Save"),()=>win.DialogResult=true,true);save.IsDefault=true;
        Pair(row,save);stack.Children.Add(row);win.Content=stack;
        win.Loaded+=(_,__)=>{field.Focus();field.SelectAll();};
        win.PreviewKeyDown+=(_,e)=>{if(e.Key==Key.Escape)win.Close();};
        return win.ShowDialog()==true?field.Text.Trim():null;
    }
}
