using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading;
using Newtonsoft.Json.Linq;
using static FangDesk.L;

namespace FangDesk;

internal sealed class Session {
    public string Note="",Next="",Day;
    public int Water;
    public bool Habit;
    public int[] Goals;
    public Dictionary<string,string> CardValues=new Dictionary<string,string>();
    public void NewDay() {
        if(Day!=L.Day){Day=L.Day;Water=0;Habit=false;}
    }
    public void Start(Plan p) {
        NewDay();
        if(Goals==null||Goals.Length!=3)Goals=p.Goals.Select(v=>(int)v["count"]).ToArray();
        if(CardValues==null)CardValues=new Dictionary<string,string>();
    }
    public void Carry(Profile old,Plan fresh) {
        if(old==null)return;
        old.State.NewDay();
        Note=old.State.Note;Next=old.State.Next;Water=old.State.Water;
        if(old.Plan.Habit==fresh.Habit)Habit=old.State.Habit;
        for(int i=0;i<3;i++) for(int j=0;j<3;j++)
            if((string)fresh.Goals[i]["title"]==(string)old.Plan.Goals[j]["title"])
                Goals[i]=Math.Min((int)fresh.Goals[i]["target"],old.State.Goals[j]);
        // Only an identical card may inherit the corresponding local data.
        foreach(var pair in old.State.CardValues)
            if(old.Html.ContainsKey(pair.Key) && fresh.Cards.Any(c=>c.File==pair.Key))CardValues[pair.Key]=pair.Value;
    }
}
internal sealed class AlbumEntry {
    public string Path,Id;
    public long Size,Stamp;
    public bool Valid() {
        try {
            return Photos.Valid(Path) && Identity.Same(Path,Id,false) && new FileInfo(Path).Length==Size && File.GetLastWriteTimeUtc(Path).Ticks==Stamp;
        }catch{return false;}
    }
    public static AlbumEntry From(string path)=>new AlbumEntry {Path=path, Id=Identity.Read(path,false),
        Size=new FileInfo(path).Length,Stamp=File.GetLastWriteTimeUtc(path).Ticks};
}
internal sealed class Profile {
    public string Id,Folder;
    public Plan Plan;
    public Session State;
    public Dictionary<string,string> Html=new Dictionary<string,string>();
    public List<AlbumEntry> Album=new List<AlbumEntry>();
    public List<string> Pictures=>Album.Where(a=>a.Valid()).Select(a=>a.Path).ToList();
    public bool Save() {
        try{if(Folder!=null)Disk.Write(Path.Combine(Folder,"state.json"),State);return true;}catch{return false;}
    }
    public static Profile Draft(Plan p,string source,string assets) {
        var profile=new Profile{Plan=p,State=new Session()};
        profile.State.Start(p);
        foreach(var card in p.Cards) {
            var dir=source!=null && Disk.Exists(Path.Combine(source,card.File))?source:assets;
            Check.That(!Disk.Link(File.GetAttributes(dir)),"Choose a local folder");
            profile.Html[card.File]=card.Load(assets,dir);
        }
        return profile;
    }
}

internal sealed class Profiles {
    public readonly string Home,Bin;
    public string Mountain=>Path.Combine(Bin,"Assets","Mountain.jpg");
    public string Templates=>Path.Combine(Bin,"Cards");
    string Index=>Path.Combine(Home,"active.json");
    public string Status=>Path.Combine(Home,"status.json");
    public string Current,Previous;
    public Profiles(string home,string bin) {
        Home=Disk.Local(home);Bin=Disk.Local(bin);
        Directory.CreateDirectory(Home);
        Check.That(!Disk.Link(File.GetAttributes(Home)),"Use a local profile folder");
        if(Disk.Exists(Index)) {
            var obj=Disk.Json(Index);
            Current=(string)obj["current"];Previous=(string)obj["previous"];
        }
    }
    string FolderOf(string id) {
        Check.That(Guid.TryParseExact(id,"N",out _),"Invalid profile");
        return Path.Combine(Home,"Profiles",id);
    }
    public Profile Read(string id) {
        if(id==null)return null;
        var folder=FolderOf(id);
        Check.That(!Disk.Link(File.GetAttributes(folder)),"Missing profile");
        var data=Disk.Json(Path.Combine(folder,"plan.json"));
        if(data["language"]!=null)Chinese=(string)data["language"]=="zh";
        var p=Plan.Read(data);
        var profile=new Profile{Plan=p,Id=id,Folder=folder};
        foreach(var card in p.Cards)profile.Html.Add(card.File,Disk.Read(Path.Combine(folder,card.File),524288));
        profile.State=Disk.Json(Path.Combine(folder,"state.json")).ToObject<Session>();
        profile.State.Start(p);
        var album=Disk.Json(Path.Combine(folder,"album.json"));
        profile.Album=album["pictures"].ToObject<List<AlbumEntry>>();
        return profile;
    }
    public Profile Draft(string path) {
        path=Disk.Local(path);
        var obj=Disk.Json(path,65536);
        if(obj["language"]!=null)Chinese=(string)obj["language"]=="zh";
        return Profile.Draft(Plan.Read(obj),Path.GetDirectoryName(path),Templates);
    }
    public void Put(Profile profile,Profile prior=null) {
        string id=Guid.NewGuid().ToString("N"),folder=FolderOf(id);
        Directory.CreateDirectory(folder);
        profile.State.Carry(prior,profile.Plan);
        if(prior!=null)foreach(string key in profile.State.CardValues.Keys.ToArray()) {
            if(!prior.Html.TryGetValue(key,out var old)||!profile.Html.TryGetValue(key,out var now)||now!=old)
                profile.State.CardValues.Remove(key);
        }
        Disk.Write(Path.Combine(folder,"plan.json"),profile.Plan.Raw);
        Disk.Write(Path.Combine(folder,"state.json"),profile.State);
        Disk.Write(Path.Combine(folder,"album.json"),new {pictures=profile.Album});
        foreach(var item in profile.Html) {
            Check.That(Check.SafeCard(item.Key),"Invalid card file");
            Disk.Text(Path.Combine(folder,item.Key),item.Value);
        }
        profile.Id=id;profile.Folder=folder;
        Read(id);
        Switch(id);
    }
    internal void Switch(string id) {
        if(id!=null)Read(id);
        Disk.Write(Index,new {current=id,previous=Current});
        Previous=Current;Current=id;
    }
}
