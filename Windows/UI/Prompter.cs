using System;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Threading;
using static FangDesk.L;

namespace FangDesk;

// Explicit local text drops only. No clipboard watcher, uploads or saved scripts.
internal static class Prompter {
    static Window viewer;
    internal static void Open(string text) {
        if(viewer!=null){viewer.Activate();return;}
        var title=T("提词器","Teleprompter");
        if(text==null) {
            var file=new Microsoft.Win32.OpenFileDialog {Title=title,Filter="Text (*.txt, *.md)|*.txt;*.md"};
            if(file.ShowDialog()!=true)return;
            text=Disk.Read(Disk.Local(file.FileName),196608);
        }
        if(string.IsNullOrWhiteSpace(text))return;
        var win=UI.Shell(title,785,420);viewer=win;win.Topmost=true;
        win.WindowStartupLocation=WindowStartupLocation.Manual;
        win.Left=ScreenInfo.Work.CX-win.Width/2;win.Top=ScreenInfo.Work.Y+8;
        win.Background=Paint.B("#15222B");
        var rows=new DockPanel {Margin=new Thickness(22)};
        var tools=UI.Row();tools.HorizontalAlignment=HorizontalAlignment.Center;
        DockPanel.SetDock(tools,Dock.Bottom);rows.Children.Add(tools);
        var body=UI.Text(text,34,"#FFF9E9",true);body.LineHeight=56;body.Margin=new Thickness(17,48,17,118);
        var scroll=new ScrollViewer{Content=body,VerticalScrollBarVisibility=ScrollBarVisibility.Hidden,
            HorizontalScrollBarVisibility=ScrollBarVisibility.Disabled,Focusable=false,Margin=new Thickness(0,0,0,14)};
        rows.Children.Add(scroll);
        bool play=false;
        var runner=new DispatcherTimer {Interval=TimeSpan.FromMilliseconds(32)};
        var speed=new Slider{Minimum=10,Maximum=150,Value=44,Width=118,Margin=new Thickness(10,0,6,0)};
        Button toggle=null;
        void Pause(){play=!play;toggle.Content=play?T("暂停","Pause"):T("播放","Play");if(play)runner.Start();else runner.Stop();}
        toggle=UI.Button(T("播放","Play"),Pause,true);UI.Pair(tools,toggle);
        UI.Pair(tools,UI.Button(T("回到开头","Restart"),()=>scroll.ScrollToTop()));
        UI.Pair(tools,UI.Text(T("速度","Speed"),13,"#F2EDD8"));
        UI.Pair(tools,speed);
        UI.Pair(tools,UI.Button(T("关闭","Close"),()=>win.Close()));
        runner.Tick+=(_,__)=>{if(scroll.VerticalOffset>=scroll.ScrollableHeight){Pause();return;}scroll.ScrollToVerticalOffset(scroll.VerticalOffset+speed.Value*.032);};
        win.PreviewKeyDown+=(_,e)=>{
            if(e.Key==Key.Space){Pause();e.Handled=true;}
            else if(e.Key==Key.Escape)win.Close();
            else if(e.Key==Key.Up || e.Key==Key.Down){speed.Value+=e.Key==Key.Up?5:-5;e.Handled=true;}
        };
        win.Closed+=(_,__)=>{runner.Stop();viewer=null;};
        win.Content=rows;win.Show();
    }
}
