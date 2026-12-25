using System;
using System.Collections.Generic;
using System.Linq;
using System.IO;
using System.Text.RegularExpressions;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using static FangDesk.Check;
using static FangDesk.L;

namespace FangDesk;

internal sealed class Plan {
    internal const string Marks="auto sun moon constellation ripple arc glint flight planet sprig sail aurora meteor fireflies mistbow tide petals trace ink";
    internal const string Tools="calendar hour year photo wishes resume rest water habit palette milestone";
    public JObject Raw;
    public string Mode, Scope, Wall, Tone, Motif, Action, Target, Habit, Message;
    public int Minutes;
    public bool IsClassic => Mode=="classic";
    public bool Folders => Scope=="all" || Scope=="folders";
    public bool Widgets => Scope=="all" || Scope=="widgets";
    public bool Sky => Scope=="all" || Scope=="surprise";
    public bool Organize => Folders && (string)Raw["organize"]!="later";
    public string[] Words, Preferred, Fill;
    public JArray Goals;
    public List<HtmlCard> Cards=new List<HtmlCard>();
    public JObject Styles = new JObject();
    public JArray Lines;
    public bool HasArt => Lines!=null && (Motif=="ink"||Motif=="trace");
    public string[] ToolOrder() {
        var start=new List<string>();
        if(Action=="card") start.Add(Target);
        if(Action=="progress") start.Add("wishes");
        if(Action=="plan") start.Add("hour");
        if(new[]{"water","rest","habit"}.Contains(Action)) start.Add(Action);
        start.AddRange(Cards.Select(c=>c.File));
        if(Scope=="all")start.Add("wishes");
        start.AddRange(Preferred);
        start.AddRange(Fill);
        return start.Distinct().ToArray();
    }
    internal static JObject Initial(string mode) => new JObject {
        ["mode"]=mode,["scope"]="all",["wallpaper"]=mode=="classic"?"mountain":"keep",["organize"]="review"
    };
    internal static Plan Read(JObject json) {
        Fields(json,"version mode scope workspace wallpaper organize folders categoryNames tools fill habit milestone cards words goals action target minutes message rehearse motif tone skyLines theme layout language");
        if(json["version"]!=null) Number(json["version"],1,2);
        Choice(json["workspace"],"merge");
        Choice(json["language"],"zh en");
        var p=new Plan {
            Raw=(JObject)json.DeepClone(),
            Mode=Choice(json["mode"],"classic create gift","classic"),
            Scope=Choice(json["scope"],"all folders widgets surprise","all"),
            Tone=Choice(json["tone"],"auto coast sunrise night","auto"),
            Motif=Choice(json["motif"],Marks,"auto"),
            Action=Choice(json["action"],"focus progress plan reflection card water rest habit unfold","focus"),
            Target=String(json["target"],56),
            Habit=String(json["habit"],20,T("出门走一走","Walk outside")),
            Minutes=Number(json["minutes"],1,180,25),
            Message=String(json["message"],90),
            Words=json["words"]!=null?Strings(json["words"],4,4,14):CopyWords(),
            Preferred=json["tools"]!=null?Strings(json["tools"],0,11,20):new[]{"calendar","hour","year","resume"},
            Fill=json["fill"]!=null?Strings(json["fill"],0,11,20):new string[0]
        };
        p.Wall=Choice(json["wallpaper"],"keep mountain pick",p.IsClassic && p.Scope=="all"?"mountain":"keep");
        Choice(json["organize"],"review later");
        That((p.Scope=="all"||p.Scope=="surprise")||p.Wall=="keep","Use keep for just folders or widgets");
        That(p.Widgets || json["cards"]==null,"HTML needs widgets");
        That(p.Preferred.Concat(p.Fill).All(t=>Tools.Split(' ').Contains(t)),"Unknown widget");
        if(json["rehearse"]!=null)That(json["rehearse"].Type==JTokenType.Boolean,"rehearse must be true or false");
        if(json["goals"]!=null) {
            That(json["goals"] is JArray g && g.Count==3,"Supply three goals");
            p.Goals=(JArray)json["goals"].DeepClone();
            foreach(var item in p.Goals) {
                Fields(item as JObject,"title target count");
                That(String(item["title"],30)!=null,"A goal needs a title");
                int target=Number(item["target"],1,99999,1);
                item["count"]=Number(item["count"],0,target);
                item["target"]=target;
            }
        }else p.Goals=new JArray(new[]{T("做出好作品","Create"),T("学会新技能","Learn"),T("出门走一走","Get outside")}.Select((x,i)=>new JObject {["title"]=x,["target"]=new[]{12,3,52}[i],["count"]=0}));
        if(json["cards"]!=null) {
            That(json["cards"] is JArray ca && ca.Count<=6,"At most six HTML cards");
            foreach(var c in json["cards"]) p.Cards.Add(HtmlCard.Read(c as JObject));
            That(p.Cards.Select(c=>c.File).Distinct(Disk.Names).Count()==p.Cards.Count,"Duplicate HTML file");
        }
        That(p.Action=="card"?p.Sky && p.Cards.Any(c=>c.File==p.Target):p.Target==null,"Bind the action to a named card");
        if(!p.Widgets)That(p.Action=="focus"||p.Action=="reflection"||p.Action=="unfold","Missing linked widget");
        if(p.Action=="reflection" && p.Message==null)p.Message=string.Join("  ·  ",p.Words);
        if(json["milestone"]!=null) {
            var o=json["milestone"] as JObject;
            Fields(o,"title date");
            That(String(o["title"],24)!=null && DateTime.TryParseExact(String(o["date"],10),"yyyy-MM-dd",null,System.Globalization.DateTimeStyles.None,out _),"Use a title and yyyy-MM-dd");
        }
        if(json["theme"]!=null) p.Theme(json["theme"] as JObject);
        if(json["layout"]!=null) {
            var layout=json["layout"] as JObject;
            Fields(layout,"basis reserved omit");
            if(layout["reserved"]!=null) {
                Coords(layout["basis"],2,32768,1);
                That(layout["reserved"] is JArray zones && zones.Count<=32,"Too many reserved spaces");
                foreach(var b in layout["reserved"]) {
                    Coords(b,4,32768);
                    That((double)b[2]>0 && (double)b[3]>0 && (double)b[0]+(double)b[2]<=(double)layout["basis"][0] && (double)b[1]+(double)b[3]<=(double)layout["basis"][1],"Invalid reserved space");
                }
            }
            if(layout["omit"]!=null) foreach(var key in Strings(layout["omit"],0,17,56))
                That(key!=p.Target && (Tools.Split(' ').Contains(key)||p.Cards.Any(c=>c.File==key)),"Unknown or linked hidden card");
        }
        if(json["skyLines"]!=null) {
            That(json["skyLines"] is JArray lines && lines.Count>=1 && lines.Count<=6,"Use 1–6 paths");
            int total=0;
            p.Lines=(JArray)json["skyLines"];
            foreach(var item in p.Lines) {
                That(item is JArray a && a.Count>=2 && a.Count<=24,"Use 2–24 points per path");
                foreach(var pt in item)Coords(pt,2,100);
                That(item.Any(pt=>Math.Abs((double)pt[0]-(double)item[0][0])>=4 || Math.Abs((double)pt[1]-(double)item[0][1])>=4),"Path is too small");
                total+=item.Count();
            }
            That(total<=64 && p.HasArt,"Use ink or trace for at most 64 points");
        }
        That(p.HasArt || (p.Motif!="ink" && p.Motif!="trace"),"Supply skyLines");
        Categories.Validate(json);
        return p;
    }

    static void Coords(JToken a,int count,int limit,int min=0) => That(a is JArray l && l.Count==count &&
        a.All(t=>(t.Type==JTokenType.Float||t.Type==JTokenType.Integer) && (double)t>=min && (double)t<=limit),"Invalid coordinates");
    internal void Theme(JObject t) {
        Fields(t,"version widgets");
        if(t["version"]!=null)Number(t["version"],1,1);
        That(t["widgets"] is JObject,"Missing widget styles");
        foreach(var prop in ((JObject)t["widgets"]).Properties()) {
            That(Tools.Split(' ').Contains(prop.Name),"Unknown style name");
            var w=prop.Value as JObject;
            Fields(w,"paper ink accent pattern symbol size side crop");
            if(w["paper"]!=null) {
                foreach(var c in Strings(w["paper"],2,2,7,false))That(Regex.IsMatch(c,"^#[0-9a-fA-F]{6}$"),"Expected #RRGGBB");
            }
            foreach(var key in new[]{"ink","accent"}) if(w[key]!=null)
                That(Regex.IsMatch(String(w[key],7),"^#[0-9a-fA-F]{6}$"),"Expected #RRGGBB");
            Choice(w["size"],"1x1 2x1 4x4"); Choice(w["side"],"left right");
            if(w["pattern"]!=null) Choice(w["pattern"],"orbit waves ridges plain dots");
            if(w["symbol"]!=null)String(w["symbol"],48);
            if(w["crop"]!=null)Coords(w["crop"],2,1);
        }
        Styles=(JObject)t["widgets"];
    }
}
