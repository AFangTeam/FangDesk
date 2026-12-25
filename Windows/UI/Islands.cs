using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Threading;
using static FangDesk.L;

namespace FangDesk;

internal sealed class Surface:FrameworkElement {
    public double DesignW,DesignH;
    public Action<Paint> RenderFrame;
    public Surface(double w,double h,Action<Paint> render) {
        DesignW=w;DesignH=h;RenderFrame=render;SnapsToDevicePixels=false;
        UseLayoutRounding=false;
    }
    protected override void OnRender(DrawingContext dc) {
        if(ActualWidth<=0 || ActualHeight<=0)return;
        dc.PushTransform(new ScaleTransform(ActualWidth/DesignW,ActualHeight/DesignH));
        RenderFrame(new Paint(dc));dc.Pop();
    }
}

// Independent owned surfaces stay off Alt+Tab and out of the foreground. Explorer is neither
// reparented nor restarted. No full-screen transparent window sits above the desktop.
internal sealed class Island:Window {
    const int EXSTYLE=-20, TOOLWINDOW=0x80, NOACTIVATE=0x08000000, TRANSPARENT=32;
    [DllImport("user32.dll")]static extern int GetWindowLongW(IntPtr hwnd,int index);
    [DllImport("user32.dll")]static extern int SetWindowLongW(IntPtr hwnd,int index,int value);
    [DllImport("user32.dll")]static extern bool SetWindowPos(IntPtr hwnd,IntPtr after,int x,int y,int w,int h,uint flags);
    [DllImport("user32.dll")]static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")]static extern IntPtr GetWindow(IntPtr hwnd,uint command);
    [DllImport("user32.dll",CharSet=CharSet.Unicode)]static extern int GetClassNameW(IntPtr window,StringBuilder name,int size);
    [DllImport("user32.dll")]static extern bool IsWindowVisible(IntPtr hwnd);
    IntPtr hwnd;
    bool passive,alwaysFront;
    public Box Frame;
    public string Key;
    public readonly Grid Panel=new Grid();
    public Surface Drawing;
    public HtmlView Html;
    public Action<double,double,bool> ClickAt;
    public Action<string> TextDrop;
    public bool VisibleNow=>IsVisible && WindowState!=WindowState.Minimized && IsWindowVisible(hwnd);
    public bool PassesClicks=>(GetWindowLongW(hwnd,EXSTYLE)&TRANSPARENT)!=0;

    public Island(string key,Box rect,Surface surface,bool pass=false,bool front=false) {
        Key=key;Frame=rect;passive=pass;alwaysFront=front;
        WindowStyle=WindowStyle.None;ResizeMode=ResizeMode.NoResize;WindowStartupLocation=WindowStartupLocation.Manual;
        ShowInTaskbar=false;ShowActivated=false;AllowsTransparency=true;Topmost=front;
        Background=pass?Brushes.Transparent:Paint.B("#01000000");
        Drawing=surface;
        if(surface!=null)Panel.Children.Add(surface);
        Content=Panel;Left=rect.X;Top=rect.Y;Width=rect.W;Height=rect.H;
        Title="FangDesk2027";Focusable=false;
        if(pass){IsHitTestVisible=false;return;}
        Cursor=Cursors.Hand;
        MouseLeftButtonDown+=(s,e)=>{if(ClickAt==null)return;var pt=e.GetPosition(this);ClickAt(pt.X/Width,pt.Y/Height,false);e.Handled=true;};
        MouseRightButtonUp+=(s,e)=>{if(ClickAt==null)return;var pt=e.GetPosition(this);ClickAt(pt.X/Width,pt.Y/Height,true);e.Handled=true;};
        DragOver+=(s,e)=>{
            e.Effects=TextDrop!=null && (e.Data.GetDataPresent(DataFormats.UnicodeText)||e.Data.GetDataPresent(DataFormats.FileDrop))?DragDropEffects.Copy:DragDropEffects.None;
            e.Handled=true;
        };
        Drop+=(s,e)=>{
            try {
                if(TextDrop==null)return;
                string copy=null;
                if(e.Data.GetDataPresent(DataFormats.FileDrop)) {
                    var files=e.Data.GetData(DataFormats.FileDrop) as string[];
                    if(files?.Length==1 && (Categories.Ext(files[0])=="txt"||Categories.Ext(files[0])=="md"))
                        copy=Disk.Read(Disk.Local(files[0]),196608);
                }else copy=e.Data.GetData(DataFormats.UnicodeText) as string;
                if(!string.IsNullOrWhiteSpace(copy)&&copy.Length<=60000)TextDrop(copy);
            }catch{}e.Handled=true;
        };
    }
    internal void Hint(string hint) {
        ToolTip=hint;ToolTipService.SetInitialShowDelay(this,620);
        AutomationProperties.SetName(this,hint);
    }
    static bool ShellLayer(IntPtr window) {
        if(window==IntPtr.Zero)return false;
        var name=new StringBuilder(64);
        GetClassNameW(window,name,64);
        return name.ToString()=="Progman" || name.ToString()=="WorkerW";
    }
    public void DesktopLevel() {
        if(alwaysFront || hwnd==IntPtr.Zero)return;
        // Show Desktop can lift the icon view above still-visible tool windows. Insert just
        // above the real shell view, below applications. Do not activate or become topmost.
        var desktop=Explorer.DesktopRoot;
        IntPtr after=new IntPtr(1); // Default to HWND_BOTTOM whenever a normal app has focus.
        if(IsDesktop() && ShellLayer(desktop)) {
            after=GetWindow(desktop,3); // GW_HWNDPREV
            if(after==hwnd)return;
            if(after!=IntPtr.Zero && (GetWindowLongW(after,EXSTYLE)&8)!=0)after=IntPtr.Zero;
        }
        SetWindowPos(hwnd,after,0,0,0,0,0x213); // NOSIZE | NOMOVE | NOACTIVATE | NOOWNERZORDER
    }
    protected override void OnSourceInitialized(EventArgs args) {
        base.OnSourceInitialized(args);
        hwnd=new WindowInteropHelper(this).Handle;
        int next=GetWindowLongW(hwnd,EXSTYLE)|TOOLWINDOW|NOACTIVATE;
        if(passive)next|=TRANSPARENT;
        SetWindowLongW(hwnd,EXSTYLE,next);DesktopLevel();
        HwndSource.FromHwnd(hwnd)?.AddHook(Filter);
    }
    IntPtr Filter(IntPtr ignored,int msg,IntPtr w,IntPtr l,ref bool handled) {
        if(msg==0x21) {handled=true;return new IntPtr(3);} // MA_NOACTIVATE
        return IntPtr.Zero;
    }
    protected override void OnActivated(EventArgs e) {base.OnActivated(e);DesktopLevel();}
    protected override void OnClosed(EventArgs e) {Html?.Dispose();Html=null;base.OnClosed(e);}
    internal static bool IsDesktop()=>ShellLayer(GetForegroundWindow());
    public void Reveal() {
        if(WindowState==WindowState.Minimized)WindowState=WindowState.Normal;
        if(!IsVisible)Show();
        DesktopLevel();
    }
    public void Redraw()=>Drawing?.InvalidateVisual();
}
