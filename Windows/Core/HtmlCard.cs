using System;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using static FangDesk.Check;

namespace FangDesk;

internal sealed class HtmlCard {
    public string File,Size,Side,Template;
    public JObject Data;
    public static HtmlCard Read(JObject o) {
        bool preset=o?["template"]!=null;
        Fields(o,preset?"template data side":"file size side");
        var c=new HtmlCard { Side=Choice(o["side"],"left right") };
        if(!preset) {
            c.File=String(o["file"],56);
            That(SafeCard(c.File),"Use a simple local HTML file name");
            c.Size=Choice(o["size"],"1x1 2x1 4x4","2x1");
            return c;
        }
        c.Template=Choice(o["template"],"Letter Pack NextTrain CallHome");
        c.Size=c.Template=="Letter" || c.Template=="CallHome" ? "4x4":"2x1";
        c.File=c.Template+".html";
        var d=o["data"] as JObject;
        switch(c.Template) {
        case "Letter":
            Fields(d,"title lines");That(String(d["title"],14)!=null,"Missing letter title");
            Strings(d["lines"],1,4,26,false);break;
        case "Pack":
            Fields(d,"title items");That(String(d["title"],12)!=null,"Missing pack title");
            Strings(d["items"],4,4,9);break;
        case "NextTrain":
            Fields(d,"name days departures lead");
            That(String(d["name"],15)!=null && Number(d["lead"],1,180)>0,"Check station or lead time");
            var times=Strings(d["departures"],1,96,5);
            That(times.All(v=>Regex.IsMatch(v,@"^([01][0-9]|2[0-3]):[0-5][0-9]$")) && times.SequenceEqual(times.OrderBy(v=>v,StringComparer.Ordinal)),"Sort departures as HH:mm");
            That(d["days"] is JArray days && days.Count>=1 && days.Count<=7 && days.Select(t=>Number(t,0,6)).Distinct().Count()==days.Count,"Weekdays use 0–6");
            break;
        case "CallHome":
            Fields(d,"cities minutes");var duration=Number(d["minutes"],1,90);
            That(duration>0 && d["cities"] is JArray cities && cities.Count==2,"Use two cities and a call length");
            foreach(var t in d["cities"]) {
                var city=t as JObject;
                Fields(city,"name zone start end");
                That(String(city["name"],12)!=null && Regex.IsMatch(String(city["zone"],56,""),"^[a-zA-Z0-9_+/-]+$") &&
                    city["start"]!=null && Number(city["end"],1,1440)-Number(city["start"],0,1439)>=duration,"Check time zones and windows");
            }
            break;
        }
        c.Data=d;
        return c;
    }
    public string Load(string presets,string custom) {
        string source=Disk.Read(Path.Combine(Template==null?custom:presets,File),384*1024);
        That(!string.IsNullOrWhiteSpace(source),"Empty card");
        if(Template==null)return source;
        var slot=new Regex(@"<script type=""application/json"" id=""settings"">[^<]*</script>");
        That(slot.Matches(source).Count==1,"Template data missing");
        return slot.Replace(source, m=>"<script type=\"application/json\" id=\"settings\">"+
            Data.ToString(Formatting.None).Replace("<",@"\u003c").Replace(">",@"\u003e").Replace("&",@"\u0026")+"</script>");
    }

    // No URL parameters or filesystem bridge. Each document can persist only its own small JSON value.
    public static string Document(string source) =>
        @"<!doctype html><html><head><meta charset=""utf-8""><meta http-equiv=""Content-Security-Policy"" content=""default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; media-src 'none'; connect-src 'none'; frame-src 'none'; worker-src 'none'; object-src 'none'; form-action 'none'; base-uri 'none'"">
<style>html,body{margin:0;overflow:hidden;background:transparent;font-family:Segoe UI,Microsoft YaHei UI,sans-serif}button{font-family:inherit}</style>
<script>(()=>{const channel=window.chrome.webview, pending=new Map(); let n=0;
function send(op,value){return new Promise((ok,fail)=>{const id=++n;
 const p=JSON.stringify({op,id,value});if(!p||p.length>8192||pending.size>15) return fail(Error('storage'));
 pending.set(id,{ok,fail});channel.postMessage(p)})}
channel.addEventListener('message',({data})=>{const p=pending.get(data.id);if(!p)return;
 pending.delete(data.id);if(data.ok)p.ok(data.value);else p.fail(Error('storage'))});
Object.defineProperty(window,'FangDesk',{value:Object.freeze({load:()=>send('load'),save:v=>send('save',v)})});
})();</script></head>" + source.Replace("-apple-system","'Segoe UI','Microsoft YaHei UI',sans-serif");
}
