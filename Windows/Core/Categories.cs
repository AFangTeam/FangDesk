using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using Newtonsoft.Json.Linq;
using static FangDesk.Check;
using static FangDesk.L;

namespace FangDesk;

internal sealed class Entry {
    public string Name, Group, Reason, Destination, Id;
    public bool Folder,Selected;
    public long Stamp,Length;
    public bool Eligible => Reason==null;
    public bool Shortcut => !Folder && Categories.IsShortcut(Name);
}

internal sealed class Bucket {
    public string Name;
    public string[] Groups=Array.Empty<string>(),Words=Array.Empty<string>(),Extensions=Array.Empty<string>();
    public Bucket() {}
    public Bucket(string name, params string[] groups) {Name=name;Groups=groups;}
}

internal static class Categories {
    internal const string Groups="images media audio projects captures documents admin archives other";
    static readonly Dictionary<string,string> Types = new Dictionary<string,string> {
        ["images"]="jpg png jpeg gif tif tiff heic heif dng webp bmp avif cr2 cr3 arw nef rw2 raf orf",
        ["media"]="m4v mp4 mkv avi mov webm mpv mpg mpeg mxf braw mts",
        ["audio"]="wav aac mp3 flac alac m4a aiff ogg wma mid",
        ["projects"]="psd afphoto prproj aep drp blend step stl 3mf f3d ai fig indesign xcodeproj csproj sln py cpp cs ipynb html sketch svg",
        ["documents"]="txt md doc docx rtf pdf xls xlsx csv ppt pptx odt ods odp epub tex pages key numbers",
        ["archives"]="zip tar rar 7z gz tgz bz2 xz iso bak",
        ["admin"]="eml msg pfx ics"
    };
    static readonly Dictionary<string,string> Kinds=Types.SelectMany(k=>k.Value.Split(' ').Select(e=>new {e,k.Key})).ToDictionary(p=>p.e,p=>p.Key,Disk.Names);
    static readonly HashSet<string> Protected=new HashSet<string>("lnk url website library-ms appref-ms exe dll com bat cmd sys ps1 scr vbs vbe msi msp mst msix appx reg cpl hta js jse wsf wsh jar pif scf shb chm partial crdownload part download tmp pfx pem key".Split(' '),Disk.Names);
    internal static bool IsShortcut(string name)=>Check.Leaf(name) && (Ext(name)=="lnk" || Ext(name)=="url");
    internal static string Ext(string name)=>Path.GetExtension(name).TrimStart('.').ToLowerInvariant();
    public static void Validate(JObject input) {
        if(input["folders"]!=null) {
            That(input["folders"] is JArray a && a.Count>=3 && a.Count<=5,"Expected 3–5 folders");
            var seen=new HashSet<string>(Disk.Names);
            foreach(var token in input["folders"]) {
                var f=token as JObject;
                Fields(f,"name groups extensions keywords symbol");
                string name=String(f["name"],28);
                That(Leaf(name,28) && seen.Add(name),"Use unique, valid Windows folder names");
                if(f["groups"]!=null)foreach(var t in Strings(f["groups"],0,9,12)) Choice(t,Groups);
                if(f["extensions"]!=null)foreach(var t in Strings(f["extensions"],0,60,16))That(Regex.IsMatch(t,"^[A-Za-z0-9_-]+$"),"Expected a plain extension");
                if(f["keywords"]!=null) Strings(f["keywords"],0,28,32);
                if(f["symbol"]!=null) String(f["symbol"],64);
            }
        }
        if(input["categoryNames"]!=null) {
            var obj=input["categoryNames"] as JObject;
            Fields(obj,Groups);
            foreach(var property in obj.Properties())That(Leaf(String(property.Value,28),28),"Invalid category name");
        }
    }
    static string Kind(string name) {
        if(Regex.IsMatch(name,@"截[屏图]|屏幕快照|screenshot|snipping|snip \d",RegexOptions.IgnoreCase))return "captures";
        if(Regex.IsMatch(name,@"报销|发票|合同|收据|receipt|invoice|contract|税务|quotation",RegexOptions.IgnoreCase))return "admin";
        return Kinds.TryGetValue(Ext(name),out var g)?g:"other";
    }
    static string DirectoryKind(string path) {
        var name=Path.GetFileName(path);
        if(Regex.IsMatch(name,"工程|项目|project|studio|code|repo|设计|工程",RegexOptions.IgnoreCase))return "projects";
        if(Regex.IsMatch(name,"相册|旅拍|照片|摄影|photos?|camera|DCIM",RegexOptions.IgnoreCase))return "images";
        var guess=Kind(name);
        if(guess!="other")return guess;
        try {
            var hint=Directory.EnumerateFileSystemEntries(path).Take(32).Select(Path.GetFileName)
                .Where(n=>!n.StartsWith(".")).Select(Kind).Where(t=>t!="other")
                .GroupBy(t=>t).OrderByDescending(t=>t.Count()).ThenBy(t=>t.Key,StringComparer.Ordinal).FirstOrDefault();
            return hint?.Key??"projects";
        }catch{return "projects";}
    }
    internal static string Skip(FileSystemInfo f,string parent,IEnumerable<string> preserve,bool offerShortcuts=false) {
        if(!Leaf(f.Name)||f.Name.StartsWith("~$")||f.FullName.Length>215) return T("特殊名称或长路径","Special name or long path");
        var a=f.Attributes;
        if(Disk.Link(a))return T("云占位或重定向","Cloud placeholder or link");
        if((a&(FileAttributes.System|FileAttributes.Hidden|FileAttributes.Encrypted))!=0)return T("系统或隐藏项目","Hidden or protected");
        if(preserve.Any(keep=>keep!=null&&(Disk.Names.Equals(keep,f.FullName)||keep.StartsWith(f.FullName+Path.DirectorySeparatorChar,StringComparison.OrdinalIgnoreCase))))
            return T("正在使用","In use");
        if(f is FileInfo && ((Protected.Contains(Ext(f.Name))&&!(offerShortcuts&&IsShortcut(f.Name)))||(a&FileAttributes.ReadOnly)!=0))return T("快捷方式、应用或受保护文件","Shortcut, app or protected file");
        return null;
    }
    public static List<Entry> Scan(string desktop,IEnumerable<string> preserve, Bucket[] previous=null,bool offerShortcuts=false) {
        var output=new List<Entry>();
        var known=previous==null?new HashSet<string>():new HashSet<string>(previous.Select(b=>b.Name),Disk.Names);
        foreach(var item in new DirectoryInfo(desktop).EnumerateFileSystemInfos()) {
            if(known.Contains(item.Name))continue;
            var entry=new Entry{Name=item.Name,Folder=item is DirectoryInfo};
            try {
                // Directory enumeration can return stale NTFS directory-entry metadata.
                // Use the same path query as the final pre-move check, including for folders.
                item.Refresh();
                entry.Reason=Skip(item,desktop,preserve,offerShortcuts);
                if(entry.Reason==null) {
                    entry.Id=Identity.Read(item.FullName,entry.Folder);
                    entry.Stamp=File.GetLastWriteTimeUtc(item.FullName).Ticks;
                    entry.Length=entry.Folder?0:new FileInfo(item.FullName).Length;
                    entry.Group=entry.Folder?DirectoryKind(item.FullName):entry.Shortcut?"other":Kind(item.Name);
                    entry.Selected=!entry.Shortcut;
                }
            }catch {entry.Reason=T("无法安全读取","Unavailable");}
            output.Add(entry);
        }
        return output.OrderBy(e=>!e.Eligible).ThenByDescending(e=>e.Folder).ThenBy(e=>e.Name,Disk.Names).ToList();
    }

    static string[] Split(JToken t)=>t?.Values<string>().ToArray()??Array.Empty<string>();
    internal static Bucket[] Choose(Plan p,List<Entry> input,IEnumerable<string> occupied) {
        var output=new List<Bucket>();
        if(p.Raw["folders"]!=null) {
            int i=0;int n=p.Raw["folders"].Count();
            var defaults=new[]{new[]{"images","media","audio"},new[]{"projects"},new[]{"captures","archives"},new[]{"documents","admin"},new[]{"other"}};
            foreach(JObject obj in p.Raw["folders"]) {
                output.Add(new Bucket((string)obj["name"],obj["groups"]!=null?Split(obj["groups"]):defaults.Skip(i).Take(i==n-1?5:1).SelectMany(x=>x).ToArray()) {
                    Words=Split(obj["keywords"]),Extensions=Split(obj["extensions"])
                });i++;
            }
        }else{
            // Separate frequent families, then give the long tail a single honest destination.
            string[] names=Chinese?new[]{"照片作品","视频素材","声音收藏","个人项目","截图参考","文稿资料","往来票据","归档备份","灵感收藏"}:
                new[]{"Photos","Footage","Audio","Projects","Captures","Documents","Receipts","Archives","Collections"};
            var all=Groups.Split(' ');
            var score=all.ToDictionary(x=>x,x=>input.Count(f=>f.Eligible && f.Group==x));
            int distinct=score.Count(k=>k.Value>0);
            bool exact=distinct>=3 && distinct<=5 && score["other"]==0;
            int count=distinct==0?4:Math.Min(5,Math.Max(3,distinct));
            int[] prior={0,3,5,4,1,2,6,7};
            foreach(int i in prior.OrderByDescending(i=>score[all[i]]).Take(exact?count:count-1))
                output.Add(new Bucket((string)p.Raw["categoryNames"]?[all[i]]??names[i],all[i]));
            var rest=all.Except(output.SelectMany(c=>c.Groups)).ToArray();
            foreach(var g in rest.Where(g=>g!="other")) {
                string mate=g switch {"images"=>"media","media"=>"images","audio"=>"media","captures"=>"images","documents"=>"admin","admin"=>"documents",_=>null};
                var bin=output.Find(b=>b.Groups.Contains(mate));
                if(bin!=null) bin.Groups=bin.Groups.Concat(new[]{g}).ToArray();
            }
            rest=all.Except(output.SelectMany(c=>c.Groups)).ToArray();
            bool links=input.Any(f=>f.Eligible && f.Shortcut) && input.All(f=>!f.Eligible || f.Group!="other" || f.Shortcut);
            if(!exact)output.Add(new Bucket((string)p.Raw["categoryNames"]?["other"]??(links && rest.All(g=>g=="other"||score[g]==0)?
                T("常用入口","Shortcuts"):names[8]),rest));
        }
        var seen=new HashSet<string>(occupied,Disk.Names);
        foreach(var b in output) {
            string label=b.Name; int n=2;
            while(!seen.Add(b.Name))b.Name=label+" ("+(n++)+")";
        }
        return output.ToArray();
    }
    public static void Match(List<Entry> entries,Bucket[] bins) {
        foreach(var item in entries.Where(e=>e.Eligible)) {
            var b=bins.FirstOrDefault(dest=>dest.Words.Any(k=>item.Name.IndexOf(k,StringComparison.OrdinalIgnoreCase)>=0))
                ??bins.FirstOrDefault(dest=>dest.Extensions.Contains(Ext(item.Name),Disk.Names))
                ??bins.FirstOrDefault(dest=>dest.Groups.Contains(item.Group))
                ??bins.FirstOrDefault(dest=>dest.Groups.Contains("other"))
                ??bins[bins.Length-1];
            item.Destination=b.Name;
        }
    }
}
