using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows;
using System.Windows.Interop;
using System.Windows.Media;

namespace FangDesk;

// Desktop item IDs come from the shell view, not from a remote ListView or a screen capture.
// IFolderView works in client coordinates. Keep raw points for restore and use DIPs for layout.
internal sealed class Icons {
    public bool Available,Auto;
    public double Dx=80,Dy=96,Scale=1;
    public int OffsetX,OffsetY;
    public readonly Dictionary<string,int[]> Points=new Dictionary<string,int[]>(Disk.Names);
    public readonly Dictionary<string,Box> Local=new Dictionary<string,Box>(Disk.Names);
    public readonly List<Box> Other=new List<Box>();
    public IEnumerable<Box> Obstacles=>Local.Values.Concat(Other);
    public Box[] Row;
    public string State="unknown";
    internal bool Verified(Bucket[] bins) {
        if(!Available || bins==null || bins.Length==0 || !bins.All(b=>Local.ContainsKey(b.Name)))return false;
        if(Row==null||Row.Length!=bins.Length)return false;
        for(int i=0;i<bins.Length;i++) {
            var actual=Local[bins[i].Name];
            if(Math.Abs(actual.CX-Row[i].CX)>Dx*.67 || Math.Abs(actual.CY-Row[i].CY)>Dy*.67)return false;
        }
        return true;
    }
}
internal static class Explorer {
    [StructLayout(LayoutKind.Sequential)]
    struct PointI {public int X,Y;}
    [ComImport,Guid("85CB6900-4D95-11CF-960C-0080C7F4EE85"),InterfaceType(ComInterfaceType.InterfaceIsDual)]
    interface IWindows {
        void Count();void Item();void NewEnum();void Register();void RegisterPending();void Revoke();
        void OnNavigate();void OnActivated();
        [PreserveSig]int FindWindowSW([In]ref object location,[In]ref object root,int kind,out int handle,int options,
            [MarshalAs(UnmanagedType.IDispatch)]out object found);
    }
    [ComImport,Guid("6D5140C1-7436-11CE-8034-00AA006009FA"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IServices {
        void QueryService(ref Guid service,ref Guid iid,[MarshalAs(UnmanagedType.Interface)]out IBrowser browser);
    }
    [ComImport,Guid("000214E2-0000-0000-C000-000000000046"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IBrowser {
        void GetWindow();void Help();void InsertMenus();void SetMenu();void RemoveMenus();void StatusText();
        void Enable();void Translate();void Browse();void ViewState();void Control();void Message();
        void QueryActiveShellView([MarshalAs(UnmanagedType.Interface)]out IView view);
    }
    [ComImport,Guid("000214E3-0000-0000-C000-000000000046"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IView {void GetWindow(out IntPtr window);}
    [ComImport,Guid("CDE725B0-CCC9-4519-917E-325D72FAB4CE"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IFolderView {
        void ViewMode();void SetViewMode();void GetFolder();
        void Item(int index,out IntPtr pidl);
        void ItemCount(uint flags,out int count);
        void Items();void Selection();void Focused();
        [PreserveSig]int GetItemPosition(IntPtr id,out PointI point);
        [PreserveSig]int GetSpacing(out PointI size);
        void GetDefaultSpacing();
        [PreserveSig]int GetAutoArrange();
        void SelectItem();
        [PreserveSig]int SelectAndPositionItems(uint count,
            [In,MarshalAs(UnmanagedType.LPArray,SizeParamIndex=0)]IntPtr[] ids,
            [In,MarshalAs(UnmanagedType.LPArray,SizeParamIndex=0)]PointI[] coords,uint flags);
    }
    [DllImport("shell32.dll",CharSet=CharSet.Unicode)]static extern bool SHGetPathFromIDListW(IntPtr item,StringBuilder file);
    [DllImport("user32.dll")]static extern IntPtr GetAncestor(IntPtr window,uint flags);
    internal static IntPtr DesktopRoot { get; private set; }
    [DllImport("user32.dll")]static extern bool ClientToScreen(IntPtr window,ref PointI origin);
    [DllImport("shell32.dll",CharSet=CharSet.Unicode)]static extern void SHChangeNotify(int kind,uint flags,string path, IntPtr other);
    internal static void Refresh(string path) => SHChangeNotify(0x00001000,0x1005,path,IntPtr.Zero);
    internal static Icons Read(string desktop,Dictionary<string,int[]> requested=null) {
        var result=new Icons();
        var handles=new List<IntPtr>();
        var references=new List<object>();
        try {
            object Create() => Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("9BA05972-F6A8-11CF-A442-00A0C90A8F39")));
            var windows=(IWindows)Create();references.Add(windows);
            object location=0,empty=null;
            if(windows.FindWindowSW(ref location,ref empty,8,out _,1,out object dispatch)!=0||dispatch==null)return result;
            references.Add(dispatch);
            var service=new Guid("4C96BE40-915C-11CF-99D3-00AA004AE837");
            var iid=typeof(IBrowser).GUID;
            ((IServices)dispatch).QueryService(ref service,ref iid,out var browser);
            references.Add(browser);
            browser.QueryActiveShellView(out var view);references.Add(view);
            view.GetWindow(out var window);
            var origin=new PointI();
            if(window==IntPtr.Zero || !ClientToScreen(window,ref origin))return result;
            DesktopRoot=GetAncestor(window,2); // GA_ROOT of the live desktop folder view.
            var folder=(IFolderView)view;
            folder.ItemCount(2,out int count); // SVGIO_ALLVIEW
            if(count<0||count>12000 || folder.GetSpacing(out var spacing)!=0 || spacing.X<=0||spacing.Y<=0)return result;
            result.OffsetX=origin.X;result.OffsetY=origin.Y;
            result.Auto=folder.GetAutoArrange()!=1; // Only S_FALSE permits manual placement.
            result.Scale=ScreenInfo.Scale;
            result.Dx=spacing.X/result.Scale;result.Dy=spacing.Y/result.Scale;
            var ids=new List<IntPtr>();var places=new List<PointI>();
            var full=new StringBuilder(260);
            for(int i=0;i<count;i++) {
                folder.Item(i,out var pidl);
                if(pidl==IntPtr.Zero)continue;
                handles.Add(pidl);
                if(folder.GetItemPosition(pidl,out var pt)!=0)continue;
                var box=new Box((origin.X+pt.X)/result.Scale,(origin.Y+pt.Y)/result.Scale,result.Dx,result.Dy);
                full.Clear();
                string path=SHGetPathFromIDListW(pidl,full)?full.ToString():"";
                string name=Path.GetFileName(path);
                if(!string.IsNullOrEmpty(path) && Disk.Names.Equals(Path.GetDirectoryName(path),desktop)) {
                    result.Local[name]=box;
                    result.Points[name]=new[]{pt.X,pt.Y};
                    if(!result.Auto && requested!=null && requested.TryGetValue(name,out var p) && p.Length==2 &&
                        Math.Abs((long)p[0])<=65535 && Math.Abs((long)p[1])<=65535) {
                        ids.Add(pidl);places.Add(new PointI{X=p[0],Y=p[1]});
                    }
                }else result.Other.Add(box);
            }
            result.Available=true;
            if(requested!=null && !result.Auto && ids.Count>0 && ids.Count==requested.Count)
                result.State=folder.SelectAndPositionItems((uint)ids.Count,ids.ToArray(),places.ToArray(),0x80)==0?"requested":"refused";
            else result.State=result.Auto?"auto":"measured";
        }catch {result.Available=false;}
        finally {
            foreach(var ptr in handles)Marshal.FreeCoTaskMem(ptr);
            for(int i=references.Count-1;i>=0;i--)if(references[i]!=null&&Marshal.IsComObject(references[i]))
                try{Marshal.ReleaseComObject(references[i]);}catch{}
        }
        return result;
    }

    internal static Box[] Place(string desktop,Bucket[] bins,Icons icons,Box work,List<Box> reserved) {
        if(bins==null||!icons.Available||icons.Auto||bins.Any(b=>!icons.Local.ContainsKey(b.Name)))return null;
        var extra=icons.Local.Where(v=>bins.All(b=>!Disk.Names.Equals(b.Name,v.Key))).Select(v=>v.Value);
        var targets=Layout.FolderRow(bins.Length,work,icons.Dx,icons.Dy,extra.Concat(icons.Other).Concat(reserved));
        if(targets.Length!=bins.Length)return null;
        var map=new Dictionary<string,int[]>(Disk.Names);
        for(int i=0;i<bins.Length;i++)map.Add(bins[i].Name,new[]{
            (int)Math.Round(targets[i].X*icons.Scale)-icons.OffsetX,
            (int)Math.Round(targets[i].Y*icons.Scale)-icons.OffsetY});
        Read(desktop,map);
        return targets;
    }
}
internal static class ScreenInfo {
    public static double W=>SystemParameters.PrimaryScreenWidth;
    public static double H=>SystemParameters.PrimaryScreenHeight;
    public static double Scale { get {
        using var g=System.Drawing.Graphics.FromHwnd(IntPtr.Zero);
        return Math.Max(.5,g.DpiX/96.0);
    }}
    public static Box Work {
        get {var b=SystemParameters.WorkArea; return new Box(b.X,b.Y,b.Width,b.Height);}
    }
}
