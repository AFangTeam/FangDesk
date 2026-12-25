using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using Microsoft.Win32.SafeHandles;
using Newtonsoft.Json.Linq;
using static FangDesk.Check;

namespace FangDesk;

// The Windows file ID survives a rename within a volume. Never follow a linked shell item.
internal static class Identity {
    [StructLayout(LayoutKind.Sequential)]
    struct Info {
        public uint Attributes,CreatedLo,CreatedHi,AccessLo,AccessHi,WriteLo,WriteHi,Serial,
            LengthHi,LengthLo,Links,IndexHi,IndexLo;
    }
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern SafeFileHandle CreateFileW(string file,uint access,uint share,IntPtr sec,uint how,uint flags,IntPtr template);
    [DllImport("kernel32.dll",SetLastError=true)]
    static extern bool GetFileInformationByHandle(SafeFileHandle file,out Info info);
    [DllImport("kernel32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern bool CreateDirectoryW(string path,IntPtr security);
    internal static void Create(string path) {
        if(RuntimeInformation.IsOSPlatform(OSPlatform.Windows)) {
            if(!CreateDirectoryW(path,IntPtr.Zero))throw new IOException("Folder could not be created exclusively");
        }else {
            That(!Disk.Exists(path),"Name conflict");
            Directory.CreateDirectory(path);
        }
    }
    internal static string Read(string path,bool folder) {
        var attr=File.GetAttributes(path);
        That(!Disk.Link(attr) && attr.HasFlag(FileAttributes.Directory)==folder,"Item unavailable");
        if(RuntimeInformation.IsOSPlatform(OSPlatform.Windows)) {
            using var h=CreateFileW(path,0,7,IntPtr.Zero,3,0x02200000,IntPtr.Zero);
            if(h.IsInvalid || !GetFileInformationByHandle(h,out var i) || Disk.Link((FileAttributes)i.Attributes) ||
                (i.IndexHi==0 && i.IndexLo==0))throw new IOException("No stable file ID");
            return $"{i.Serial:x8}-{i.IndexHi:x8}{i.IndexLo:x8}-{i.CreatedHi:x8}{i.CreatedLo:x8}";
        }
        // Only the portable fixture suite uses a non-Windows volume.
        return (folder?"D":"F")+File.GetCreationTimeUtc(path).Ticks;
    }
    internal static bool Same(string file,string id,bool folder) {
        try {return !string.IsNullOrWhiteSpace(id) && Read(file,folder)==id;}catch{return false;}
    }
    internal static string Hash(string path) {
        using var stream=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.Read,131072,FileOptions.SequentialScan);
        using var sha=SHA256.Create();
        return Convert.ToBase64String(sha.ComputeHash(stream));
    }
}
internal sealed class Transfer {
    public string Name, Destination, Id, Hash;
    public bool Folder,Done,Returned;
    public long Stamp,Length;
}
internal sealed class OwnedDirectory {
    public string Name,Id;
    public bool Gone;
    public Dictionary<string,string> Decorations=new Dictionary<string,string>();
}
internal sealed class Result {
    public int Moved,Protected,Skipped,Returned,Kept,Missing;
    public bool Problem;
    // Only verified returns may request a previous Explorer position.
    public Dictionary<string,int[]> Positions=new Dictionary<string,int[]>(Disk.Names);
}
internal sealed class Ledger {
    public int Schema=1;
    public string Root,RootId;
    public Bucket[] Categories;
    public List<OwnedDirectory> Dirs=new List<OwnedDirectory>();
    public List<Transfer> Items=new List<Transfer>();
    public bool RollingBack;
    public Dictionary<string,int[]> OriginalPoints=new Dictionary<string,int[]>();
    public string Monitor=null,Original=null,Backup=null,Replacement=null,ReplacementHash=null;
    public bool ChangedWall=false;
    public bool HasFolders => Categories!=null && Categories.Length>0;
    public bool HasPending => HasFolders||Replacement!=null;
    internal void Verify(string desktop) {
        That(Schema==1 && Root!=null && Disk.Names.Equals(Root,desktop) && Identity.Same(desktop,RootId,true),
             "Desktop location changed. Restore from the original local desktop.");
        That(Dirs!=null && Items!=null && OriginalPoints!=null,"Incomplete journal");
        if(!HasFolders) {That(Dirs.Count==0 && Items.Count==0,"Missing folder records");return;}
        That(Categories.Length>=3 && Categories.Length<=5 && Categories.All(c=>Leaf(c.Name,48)) &&
              Categories.Select(c=>c.Name).Distinct(Disk.Names).Count()==Categories.Length,"Invalid recovery categories");
        var names=new HashSet<string>(Categories.Select(c=>c.Name),Disk.Names);
        That(Dirs.All(d=>names.Contains(d.Name)) && Dirs.Select(d=>d.Name).Distinct(Disk.Names).Count()==Dirs.Count,"Unknown folder");
        That(Items.All(m=>Leaf(m.Name) && names.Contains(m.Destination) && !names.Contains(m.Name) && !string.IsNullOrEmpty(m.Id)),
            "Invalid move record");
    }
}

// All paths except the fixed desktop root consist of validated single names. No recursive
// copy, delete, overwrite or merge. A journal entry reaches disk before its corresponding move.
internal sealed class Organizer {
    internal readonly string FileName,Desktop;
    internal Ledger Log;
    internal Action<string> Checkpoint;
    internal Action<string> Diagnosis=null;
    internal Organizer(string desktop,string state) {
        Desktop=Disk.Local(desktop);
        FileName=Path.Combine(state,"recovery.json");
        if(Disk.Exists(FileName)) {
            Log=Disk.Json(FileName,33554432).ToObject<Ledger>();
            That(Log!=null,"Invalid recovery journal");
            Log.Verify(Desktop);
        }else Log=new Ledger {Root=Desktop,RootId=Identity.Read(Desktop,true)};
    }
    internal void Persist() {
        Log.Verify(Desktop);
        Disk.Write(FileName,Log);
    }
    internal void RememberPoints(Dictionary<string,int[]> coords) {
        foreach(var item in coords) if(Leaf(item.Key) && !Log.OriginalPoints.ContainsKey(item.Key))
            Log.OriginalPoints.Add(item.Key,item.Value);
    }
    internal bool ValidSet() => Log.HasFolders && !Log.RollingBack &&
        Log.Dirs.Count==Log.Categories.Length && Log.Dirs.All(d=>!d.Gone && Identity.Same(Join(Desktop,d.Name),d.Id,true));
    internal string ParentOf(string name) {
        var dir=Log.Dirs.Single(c=>Disk.Names.Equals(c.Name,name));
        var parent=Join(Desktop,dir.Name);
        That(!dir.Gone && Identity.Same(parent,dir.Id,true),"Folder was replaced");
        return parent;
    }
    internal static bool Unchanged(Entry f,string path) {
        if(!Identity.Same(path,f.Id,f.Folder))return false;
        return File.GetLastWriteTimeUtc(path).Ticks==f.Stamp && (f.Folder||new FileInfo(path).Length==f.Length);
    }
    static void Move(string from,string to,bool folder) {
        if(folder)Directory.Move(from,to);else File.Move(from,to);
    }
    internal Result Apply(Bucket[] bins,List<Entry> entries,Action<int,int> progress=null,
                          Action<OwnedDirectory,string,int> decorate=null) {
        Log.Verify(Desktop);
        That(!Log.RollingBack,"Finish recovery first");
        var result=new Result {Protected=entries.Count(e=>!e.Eligible),Skipped=entries.Count(e=>e.Eligible&&!e.Selected)};
        if(Log.HasFolders) {
            That(ValidSet() && bins.Select(x=>x.Name).SequenceEqual(Log.Categories.Select(x=>x.Name)),
                "Keep the current folders or recover them before changing the categories");
        } else {
            That(bins.Length>=3 && bins.Length<=5 && bins.All(b=>Leaf(b.Name,48) && !Disk.Exists(Join(Desktop,b.Name))),
                "A folder name is no longer available");
            Log.Categories=bins;Persist();
            for(int i=0;i<bins.Length;i++) {
                var b=bins[i];string path=Join(Desktop,b.Name);
                var item=new OwnedDirectory{Name=b.Name};
                Log.Dirs.Add(item);Persist();
                Identity.Create(path);
                item.Id=Identity.Read(path,true);Persist();
                decorate?.Invoke(item,path,i);
                Persist();
            }
        }
        var wanted=entries.Where(e=>e.Selected && e.Eligible).ToList();
        int index=0;
        foreach(var f in wanted) {
            progress?.Invoke(++index,wanted.Count);
            Transfer pending;
            string src=Join(Desktop,f.Name),dest;
            try {
                dest=Join(ParentOf(f.Destination),f.Name);
                That(dest.Length<247 && !Disk.Exists(dest) && Unchanged(f,src),"Changed after review");
                FileSystemInfo info=f.Folder?(FileSystemInfo)new DirectoryInfo(src):new FileInfo(src);
                That(Categories.Skip(info,Desktop,Array.Empty<string>(),f.Shortcut&&f.Selected)==null,"Protected");
                pending=new Transfer{Name=f.Name,Destination=f.Destination,Id=f.Id,Folder=f.Folder,
                    Length=f.Length,Stamp=f.Stamp,Hash=f.Folder?null:Identity.Hash(src)};
            }catch(Exception e) when(e is IOException || e is UnauthorizedAccessException || e is InvalidDataException) {
                Diagnosis?.Invoke("check "+e.GetType().Name+" "+e.HResult);
                result.Skipped++;continue;
            }
            Log.Items.Add(pending);Persist();
            Checkpoint?.Invoke("planned");
            try {
                ParentOf(f.Destination);
                That(Unchanged(f,src),"Changed during preparation");
                Move(src,dest,f.Folder);
            }catch(Exception e) when(e is IOException || e is UnauthorizedAccessException || e is InvalidDataException) {
                Diagnosis?.Invoke("move "+e.GetType().Name+" "+e.HResult);
                if(Identity.Same(src,f.Id,f.Folder)){pending.Returned=true;Persist();}
                result.Skipped++;continue;
            }
            Checkpoint?.Invoke("moved");
            pending.Done=Identity.Same(dest,f.Id,f.Folder);
            Persist();
            if(pending.Done)result.Moved++;else {result.Problem=true;break;}
        }
        return result;
    }

    internal Result Restore(Action<int,int> progress=null) {
        Log.Verify(Desktop);
        var result=new Result();
        if(!Log.HasFolders)return result;
        Log.RollingBack=true;Persist();
        int index=0;
        foreach(var m in Log.Items.AsEnumerable().Reverse().Where(x=>!x.Returned)) {
            progress?.Invoke(++index,Log.Items.Count);
            var home=Join(Desktop,m.Name);
            if(Identity.Same(home,m.Id,m.Folder)) {m.Returned=true;Persist();continue;}
            try {
                var current=Join(ParentOf(m.Destination),m.Name);
                if(!Identity.Same(current,m.Id,m.Folder)) {
                    if(!m.Done && !Disk.Exists(current)){m.Returned=true;continue;}
                    result.Missing++;continue;
                }
                if(Disk.Exists(home) || (!m.Folder && (File.GetLastWriteTimeUtc(current).Ticks!=m.Stamp ||
                     new FileInfo(current).Length!=m.Length || Identity.Hash(current)!=m.Hash))) {
                    result.Kept++;continue;
                }
                Move(current,home,m.Folder);
                Checkpoint?.Invoke("restored");
                m.Returned=Identity.Same(home,m.Id,m.Folder);
                if(!m.Returned){result.Kept++;continue;}
            }catch(Exception e) when(e is IOException || e is InvalidDataException || e is UnauthorizedAccessException) {
                result.Kept++;continue;
            }
            if(Log.OriginalPoints.TryGetValue(m.Name,out var pt) && pt?.Length==2)
                result.Positions[m.Name]=pt;
            result.Returned++;Persist();
        }
        foreach(var dir in Log.Dirs.Where(d=>!d.Gone)) {
            var path=Join(Desktop,dir.Name);
            try {
                if(!Disk.Exists(path)) {dir.Gone=true;continue;}
                if(!Identity.Same(path,dir.Id,true)) {result.Kept++;continue;}
                if(Log.Items.Any(i=>!i.Returned && i.Destination==dir.Name))continue;
                var contents=Directory.EnumerateFileSystemEntries(path).ToArray();
                if(contents.Any(f=>!dir.Decorations.ContainsKey(Path.GetFileName(f)))) {result.Kept++;continue;}
                foreach(var f in contents) {
                    var leaf=Path.GetFileName(f);
                    if((leaf=="desktop.ini"||leaf=="FangDesk.ico") && !Disk.Link(File.GetAttributes(f)) &&
                        Identity.Hash(f)==dir.Decorations[leaf]) {
                        File.SetAttributes(f,FileAttributes.Normal);
                        File.Delete(f);
                    }
                }
                if(Directory.EnumerateFileSystemEntries(path).Any()) {result.Kept++;continue;}
                if(!Identity.Same(path,dir.Id,true)){result.Kept++;continue;}
                if(dir.Decorations.Count>0)File.SetAttributes(path,FileAttributes.Directory);
                Directory.Delete(path,false);
                dir.Gone=true;
            }catch {result.Kept++;}
        }
        if(Log.Dirs.All(d=>d.Gone) && Log.Items.All(m=>m.Returned)) {
            Log.Categories=null;Log.Dirs.Clear();Log.Items.Clear();Log.RollingBack=false;
        }
        Persist();
        return result;
    }
}
