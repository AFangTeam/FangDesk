using System;
using System.Linq;
using System.Windows;
using System.Windows.Media;
using static FangDesk.L;

namespace FangDesk;

internal sealed partial class Host {
    static string ActionHint(string action) => action switch {
        "card"=>T("点一下打开关联卡片","Use the linked card"),
        "reflection" or "unfold"=>T("打开留给你的话","A note for you"),
        "plan"=>T("计划接下来的一小时","Plan the next hour"),
        "progress"=>T("查看心愿进度","See your goals"),
        "water"=>Tiles.Hint("water"),"rest"=>Tiles.Hint("rest"),"habit"=>Tiles.Hint("habit"),
        _=>T("点击专注或暂停 · 右键结束 · 拖入文稿提词","Start or pause. Right click to end. Drop text to read.")
    };
    void CloseToast() {
        if(toast==null)return;
        windows.Remove(toast);toast.Close();toast=null;moments.Toast=null;
    }
    void Flash(string text,int seconds=5) {
        CloseToast();
        if(string.IsNullOrWhiteSpace(text)||layout==null)return;
        double width=Math.Min(490,layout.W*.44),h=text.Length>44?104:76;
        var target=new[]{.56,.63,.48,.34,.73}.Select(y=>new Box(layout.W*.5-width*.5,layout.H*y,width,h))
            .FirstOrDefault(b=>layout.Fits(b));
        if(!target.Shown){Notify(text);return;}
        moments.Flash(text,seconds);
        var bright=sample.At(target,layout.W,layout.H,out _) < .54;
        toast=new Island("message",target,new Surface(width,h,p=>{
            p.Text(text,2,9,width-4,17,bright?"#FFFDF4":"#392732",true,1,h-10,"Segoe UI, Microsoft YaHei UI",true);
        }),true);
        windows.Add(toast);if(!hidden)toast.Reveal();
    }
    void Focus() {
        if(active==null || locked)return;
        if(!active.Plan.Sky){Notify(T("此方案未启用时钟。","This plan has no clock."));return;}
        moments.Now=DateTime.Now;CloseToast();
        if(moments.Focus)moments.Toggle();else moments.Start(active.Plan.Minutes);
        Redraw();Status();
    }
    void StopFocus() {
        if(locked || !moments.Focus)return;
        if(UI.Confirm(T("结束这次专注？","End this focus session?"))) {moments.Stop();Redraw();Status();}
    }
    async void Trigger() {
        if(active==null || locked)return;
        if(moments.Focus){Focus();return;}
        var plan=active.Plan;
        try {
            switch(plan.Action) {
            case "card":
                var linked=windows.Find(w=>w.Key==plan.Target);
                if(linked?.Html==null || !await linked.Html.Activate())
                    Flash(T("请直接点侧边卡片，或检查 WebView2。","Tap the card or check WebView2."));
                break;
            case "reflection":case "unfold":Flash(plan.Message??string.Join("   ·   ",plan.Words),15);break;
            case "progress":Flash(string.Join("    ",plan.Goals.Select((g,i)=>(string)g["title"]+"  "+active.State.Goals[i]+"/"+(int)g["target"])),10);break;
            case "plan":Edit(true);break;
            case "water":case "rest":case "habit":Card(new Tile{Key=plan.Action,Size="2x1"},.5,.5,false);break;
            default:Focus();break;
            }
        }catch(Exception e){Program.ShowError(e);}
    }
    void Edit(bool next) {
        locked=true;
        try {
            string s=UI.Edit(Tiles.Title(next?"hour":"resume"),next?active.State.Next:active.State.Note);
            if(s==null)return;
            if(next)active.State.Next=s;else active.State.Note=s;
            Save();Redraw();
        }finally{locked=false;}
    }
    void Save(){if(!active.Save())Notify(T("未能保存，请检查本机存储。","Could not save. Check local storage."));}
    void Card(Tile tile,double x,double y,bool right) {
        if(locked||active==null)return;
        var data=active.State;var plan=active.Plan;data.NewDay();
        var key=tile.Key;
        if(tile.Size=="4x4"&&key!="year"&&key!="photo")y=(y*344-180)/164;
        if(y<0&&key!="photo")return;
        bool modified=false;
        try {
            switch(key) {
            case "calendar":
                moments.LookingMonth=y*164<44 && x*344>263?Math.Max(-120,Math.Min(120,moments.LookingMonth+(x*344>301?1:-1))):0;break;
            case "hour":case "resume":if(!right)Edit(key=="hour");break;
            case "wishes":
                if(x*344<115){moments.Word=(moments.Word+1)%4;break;}
                int i=Tiles.GoalAt(y*164);
                int delta=right||x*344<299?-1:1;
                if(x*344<224&&!right){Flash((string)plan.Goals[i]["title"]);break;}
                int max=(int)plan.Goals[i]["target"];
                int old=data.Goals[i];data.Goals[i]=Math.Max(0,Math.Min(max,old+delta));modified=true;
                if(old<max && data.Goals[i]==max)Flash(T("你做到了。","You made it.")+"  "+(string)plan.Goals[i]["title"]);
                break;
            case "photo":
                if(albumCache.Length>0){moments.PhotoSlot=(moments.PhotoSlot+(right?albumCache.Length-1:1))%albumCache.Length;LoadPhoto();}break;
            case "habit":data.Habit=!data.Habit;modified=true;break;
            case "water":data.Water=Math.Min(99,Math.Max(0,data.Water+(right?-1:1)));modified=true;break;
            case "palette":
                var t=Palette.Make(plan.Tone=="auto"?sample.Tone:plan.Tone);
                string hex=Tiles.Swatches(sample,t)[Math.Max(0,Math.Min(4,(int)(x*5)))];
                Clipboard.SetText(hex);Flash(T("已复制  ","Copied  ")+hex);break;
            case "rest":moments.RestUntil=moments.Breath>0?(DateTime?)null:DateTime.Now.AddSeconds(20);break;
            case "milestone":Flash((string)plan.Raw["milestone"]["date"]);break;
            case "year":Focus();break;
            }
            if(modified)Save();
            Redraw();
        }catch(Exception e){Program.ShowError(e);}
    }
}
