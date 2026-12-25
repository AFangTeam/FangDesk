using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using static FangDesk.L;

namespace FangDesk;

internal static class Tiles {
    internal static string Title(string key)=>key switch{
        "calendar"=>T("月历","Calendar"),"hour"=>T("接下来一小时","The next hour"),
        "year"=>T("今年的足迹","This year"),"wishes"=>T("新年心愿","New year"),
        "resume"=>T("上次做到哪","Pick up where I left off"),"habit"=>T("今天的一小步","One step today"),
        "photo"=>T("我的作品","My photos"),"water"=>T("今天喝水了吗","A glass of water"),
        "rest"=>T("给眼睛放个假","Look away"),"milestone"=>T("重要日子","A day to remember"),
        "palette"=>T("壁纸色卡","Wallpaper colors"),_=>T("自定义组件","Personal card")
    };
    internal static string Hint(string key)=>key switch {
        "calendar"=>T("左、右箭头切换月份，点日期返回今天","Arrows change month. Tap the date for today."),
        "hour" or "resume"=>T("点一下修改，只存在本机","Click to edit locally"),
        "wishes"=>T("点加号前进一步，点进度减一步","Tap + to advance or the count to undo"),
        "year"=>T("点击开始一次专注","Tap to focus"),
        "rest"=>T("点击开始或取消 20 秒休息","Tap for a 20-second rest"),
        "water"=>T("点一下加一杯，右键减一杯","Click to count. Right click to undo."),
        "palette"=>T("点一下复制颜色","Tap a color to copy it"),
        "habit"=>T("点击完成或撤销","Mark today or undo"),
        "photo"=>T("点击换一张","Click for the next photo"),
        _=>Title(key)
    };
    public static void Size(string size,out double w,out double h) {
        w=size=="1x1"?164:344;h=size=="4x4"?344:164;
    }
    internal static Brush Wash(Palette t)=>Paint.Fade(t.Paper,t.Wash,74);
    internal static string[] Swatches(WallpaperSample sample,Palette palette) {
        if(sample.Bgra==null)return new[]{palette.Paper,palette.Sun,palette.Back,palette.Mid,palette.Fore};
        var colors=new List<string>();
        for(int j=0;j<5;j++) {
            int x=sample.Width*(j+3)/10,y=sample.Height*(1+j*2)/10;
            int index=4*(y*sample.Width+x);
            var b=sample.Bgra;
            colors.Add($"#{b[index+2]:X2}{b[index+1]:X2}{b[index]:X2}");
        }
        return colors.ToArray();
    }

    public static void Draw(Paint p,Tile tile,Profile profile,WallpaperSample sample,Moments tick,BitmapSource photo=null) {
        string key=tile.Key;
        var data=profile.State;var plan=profile.Plan;
        var style=plan.Styles[key];
        var theme=Palette.Make(plan.Tone=="auto"?sample.Tone:plan.Tone,style);
        string ink=theme.Ink,accent=theme.Accent;
        Size(tile.Size,out var w,out var h);
        bool compact=w<200;
        var now=tick.Now;
        p.D.PushClip(new RectangleGeometry(new Rect(0,0,w,h),22,22));
        p.R(0,0,w,h,Wash(theme));
        if(key=="photo"&&photo!=null) {
            Photos.Draw(p.D,photo,new Rect(0,0,w,h),4,(double?)style?["crop"]?[0]??.5,(double?)style?["crop"]?[1]??.5);
            p.D.Pop();return;
        }
        if(h>200 && key!="year" && key!="photo") {
            p.R(0,0,w,180,Paint.Fade(theme.Back,theme.Sun));
            p.Mountains(0,0,w,180,theme);
            p.D.PushTransform(new TranslateTransform(0,180));h=164;
        }
        void Head(string s)=>p.Text(s,19,15,w-36,compact?12:14,accent,true);
        switch(key) {
        case "calendar":{
            DateTime day=now.AddMonths(tick.LookingMonth);
            p.R(0,0,117,h,Paint.Fade(theme.Sun,theme.Back));
            p.Mountains(0,57,117,107,theme);
            p.Text(Chinese?"星期"+"日一二三四五六"[(int)now.DayOfWeek]:now.ToString("dddd",CultureInfo.InvariantCulture),0,13,117,14,"#432A30",true,1);
            p.Text(now.Day.ToString(),0,21,117,55,"#342331",true,1);
            int left=(new DateTime(now.Year+1,1,1)-now.Date).Days;
            p.Text(T($"距元旦 {left} 天",$"{left} days left"),2,h-24,113,12,"#FFFFFF",true,1);
            p.Text(Chinese?day.ToString("yyyy 年 M 月"):day.ToString("MMMM yyyy",CultureInfo.InvariantCulture),132,13,140,14,ink,true);
            p.Text("‹",266,5,34,23,accent,true,1);p.Text("›",301,5,34,23,accent,true,1);
            var first=new DateTime(day.Year,day.Month,1);int offset=(int)first.DayOfWeek;
            for(int col=0;col<7;col++)p.Text((Chinese?"日一二三四五六":"SMTWTFS")[col].ToString(),129+col*28.9,39,25,11,accent,true,1);
            for(int i=0;i<DateTime.DaysInMonth(day.Year,day.Month);i++) {
                int cell=i+offset;
                double x=129+(cell%7)*28.9,y=55+cell/7*17.3;
                bool today=tick.LookingMonth==0 && now.Day==i+1;
                if(today)p.Dot(x+12.5,y+8,9.15,Paint.B(theme.Mid));
                p.Text((i+1).ToString(),x,y,25,11.7,today?"#FFFFFF":ink,true,1);
            }
            break;
        }
        case "hour": {
            p.R(0,49,w,115,Paint.Fade("#00FFFFFF",theme.Back));
            p.Mountains(-8,66,w+16,98,theme);
            Head(now.ToString("HH:mm")+"   →   "+now.AddHours(1).ToString("HH:mm"));
            p.Text(string.IsNullOrWhiteSpace(data.Next)?Title(key):data.Next,19,47,w-36,21,ink,true,0,59);
            p.Dot(w-33,30,15,"#6BFFFFFF");p.Line(w-38,35,w-28,25,accent,2.7);
            break;
        }
        case "wishes": {
            p.R(0,0,112,h,Paint.Fade(theme.Paper,theme.Back));p.Mountains(0,51,112,113,theme);
            p.Text("2027",0,4,112,31,ink,true,1);p.Text(Title(key),0,43,112,12,ink,true,1);
            p.Text(plan.Words[tick.Word%4]+"   ↻",3,135,106,13,"#FFFFFF",true,1);
            for(int i=0;i<3;i++) {
                double y=14+i*49;int target=(int)plan.Goals[i]["target"],value=data.Goals[i];
                string count=value+" / "+target;
                double tw=count.Length>7?78:54;
                p.Text((string)plan.Goals[i]["title"],127,y+4,168-tw,13.5,ink,true);
                p.Text(count,294-tw,y+5,tw,count.Length>9?9:12,ink,true,2);
                p.R(127,y+31,165,3.6,"#230F1820",2);
                p.R(127,y+31,165*Math.Min(1,value/(double)target),3.6,accent,2);
                p.Dot(317,y+14,15,"#17564830");p.Text(value>=target?"✓":"+",302,y+1,30,17,accent,true,1);
            }
            break;
        }
        case "year":{
            int count=DateTime.IsLeapYear(now.Year)?366:365;
            int day=now.DayOfYear;
            double pct=100*(day-1+now.TimeOfDay.TotalDays)/count;
            if(compact) {
                Head(now.Year.ToString());p.Mountains(0,80,w,84,theme);
                p.Text(pct.ToString("0.0")+"%",16,44,w-30,30,ink,true);
            }else {
                p.Text(now.Year.ToString(),20,7,150,h>200?41:28,ink,false,0,0,"Georgia, Cambria, Segoe UI");
                p.Text(pct.ToString("0.0")+"%",147,15,176,h>200?27:18,accent,false,2,0,"Georgia, Cambria, Segoe UI");
                double dh=h>200?16.2:7.55;
                for(int i=0;i<count;i++) {
                    double x=23+(i%31)*9.94,y=(h>200?72:51)+i/31*dh,r=h>200?3:2;
                    if(i==day-1)p.Ring(x,y,r+2,r+2,theme.Mid,1);
                    p.Dot(x,y,r,i<day?Paint.Mix(theme.Mid,theme.Fore,i/(double)count):"#3272747D");
                }
                if(h>200) {
                    p.Mountains(-2,264,348,80,theme);
                    p.Text(T($"第 {day} 天",$"Day {day}"),21,268,210,13,ink,true);
                }
            }
            break;
        }
        case "resume":
            Head("▰   "+Title(key));
            p.Text(string.IsNullOrWhiteSpace(data.Note)?T("明天，从哪里继续？","Where will you begin tomorrow?"):data.Note,19,49,306,19,ink,true,0,62);
            p.Line(18,115,326,115,"#33857D70");
            p.Text(T("留一句话","Leave a note"),19,127,242,13,accent);
            p.Dot(310,139,14,accent);p.Line(306,143,314,135,"#FFFFFF",2);
            break;
        case "habit":
        case "water":
        case "rest":{
            Head(Title(key));
            string text=key=="water"?data.Water+T(" 杯"," cups"):key=="rest"?(tick.Breath>0?tick.Breath+" s":T("望远 20 秒","20 seconds")):plan.Habit;
            p.Text(text,18,43,w-30,compact?17:23,ink,true,0,62);
            if(key=="water") {
                for(int j=0;j<8;j++)p.R(19+j*(w-36)/8,116,(w-36)/8-5,20,j<data.Water?theme.Mid:"#24577881",6);
            }else if(key=="habit") {
                p.Dot(34,121,17,data.Habit?accent:"#200D4537");p.Text(data.Habit?"✓":"+",19,106,30,20,data.Habit?"#FFFFFF":ink,true,1);
                p.Text(data.Habit?T("已完成","Done"):T("点一下","Today"),60,111,w-65,14,ink,true);
            }else {
                p.Ring(w-54,113,29,15,accent,1.7);p.Dot(w-54,113,tick.Breath>0?5:8,accent);
                if(!compact)p.Text(T("看一眼远处","Rest your eyes"),20,104,w-132,13,accent);
            }
            break;
        }
        case "palette": {
            Head(Title(key));
            var swatches=Swatches(sample,theme);
            for(int i=0;i<5;i++){
                p.R(15+i*(w-28)/5,49,(w-28)/5-4,compact?90:73,swatches[i],8);
                if(!compact)p.Text(swatches[i],12+i*(w-28)/5,128,64,10,ink,true,1);
            }break;
        }
        case "milestone":{
            var day=DateTime.ParseExact((string)plan.Raw["milestone"]["date"],"yyyy-MM-dd",CultureInfo.InvariantCulture);
            int diff=(day-now.Date).Days;
            Head((string)plan.Raw["milestone"]["title"]);
            p.Mountains(0,76,w,88,theme);
            p.Text(diff==0?T("就是今天","Today"):diff>0?T($"还有 {diff} 天",$"{diff} days left"):T($"第 {-diff+1} 天",$"Day {-diff+1}"),16,43,w-30,23,ink,true);
            break;
        }
        default: {
            p.Mountains(0,h*.46,w,h*.54,theme);
            p.Text(key=="photo"?T("请选择作品","Choose photos"):T("个性卡片","Personal card"),17,18,w-34,15,ink,true);
            p.Text(key=="photo"?T("仅展示已勾选照片","Selected only"):T("需要 WebView2","Needs WebView2"),17,48,w-34,13,ink);
            break;
        }
        }
        if(tile.Size=="4x4" && key!="year" && key!="photo")p.D.Pop();
        p.D.Pop();
    }
    internal static int GoalAt(double y)=>Math.Max(0,Math.Min(2,(int)((y-5)/49)));
}
