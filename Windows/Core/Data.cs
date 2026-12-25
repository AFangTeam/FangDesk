using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace FangDesk;

internal static class L {
    internal static bool Chinese = CultureInfo.CurrentUICulture.TwoLetterISOLanguageName == "zh";
    internal static string T(string zh, string en) => Chinese ? zh : en;
    internal static string Day => DateTime.Today.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    internal static string[] CopyWords() => Chinese
        ? new[] {"出发","陪伴","好奇","留白"} : new[] {"Begin","Belong","Explore","Rest"};
}

internal static class Check {
    internal static void That(bool condition, string hint) {
        if (!condition) throw new InvalidDataException(hint);
    }
    internal static bool Plain(string s, int max) => !string.IsNullOrWhiteSpace(s)
        && s.Length <= max && !Regex.IsMatch(s, @"[\p{Cc}\u202A-\u202E\u2066-\u2069]");
    internal static bool Leaf(string s, int limit=180) => Plain(s, limit) && s.Trim()==s
        && !s.EndsWith(".", StringComparison.Ordinal) && !s.StartsWith(".", StringComparison.Ordinal)
        && !Regex.IsMatch(s, @"[\\/:""<>|*?]|^(?:con|prn|aux|nul|conin\$|conout\$|(?:lpt|com)[0-9¹²³]) *(?:\.|$)", RegexOptions.IgnoreCase | RegexOptions.CultureInvariant)
        && !s.Equals("desktop.ini", StringComparison.OrdinalIgnoreCase);
    internal static string Join(string parent, string leaf) {
        That(Leaf(leaf), "Invalid Windows file name");
        return Path.Combine(parent, leaf);
    }
    internal static bool SafeCard(string file) => Leaf(file,56) && Regex.IsMatch(file, @"^[A-Za-z][A-Za-z0-9_-]*\.html$");
    internal static void Fields(JObject obj, string allowed) {
        That(obj != null, "Expected a JSON object");
        var keys = new HashSet<string>(allowed.Split(' '), StringComparer.Ordinal);
        foreach (var item in obj.Properties()) That(keys.Contains(item.Name) && item.Value.Type != JTokenType.Null, "Unknown or empty field. See the Windows guide.");
    }
    internal static int Number(JToken t, int min, int max, int fallback=0) {
        if (t==null) return fallback;
        That(t.Type==JTokenType.Integer && (long)t>=min && (long)t<=max, "Number is outside the allowed range");
        return (int)t;
    }
    internal static string String(JToken t, int max, string fallback=null) {
        if (t==null) return fallback;
        That(t.Type==JTokenType.String && Plain((string)t,max), "Expected short plain text");
        return (string)t;
    }
    internal static string Choice(JToken t, string choices, string fallback=null) {
        var s=String(t,64,fallback);
        That(s==null || choices.Split(' ').Contains(s), "Unsupported value. Choose from "+choices);
        return s;
    }
    internal static string[] Strings(JToken input, int min, int max, int length, bool unique=true) {
        That(input is JArray a && a.Count>=min && a.Count<=max,"Check the number of items");
        var items=input.Select(t=>String(t,length)).ToArray();
        That(!unique || items.Distinct(StringComparer.OrdinalIgnoreCase).Count()==items.Length,"Duplicate entry");
        return items;
    }
}

internal static class Disk {
    internal static readonly Encoding Utf8 = new UTF8Encoding(false,true);
    internal static readonly StringComparer Names=StringComparer.OrdinalIgnoreCase;
    internal static JObject Parse(string text) {
        using var reader=new JsonTextReader(new StringReader(text)) {
            DateParseHandling=DateParseHandling.None, MaxDepth=18, FloatParseHandling=FloatParseHandling.Decimal
        };
        var obj=JObject.Load(reader,new JsonLoadSettings {DuplicatePropertyNameHandling=DuplicatePropertyNameHandling.Error});
        Check.That(!reader.Read(),"Expected one JSON object");
        return obj;
    }
    internal static string Read(string path,int max=262144) {
        var info=new FileInfo(path);
        Check.That(info.Exists && info.Length<=max && !Link(info.Attributes),"Missing, oversized or linked file");
        return File.ReadAllText(path,Utf8);
    }
    internal static JObject Json(string path, int max=262144) => Parse(Read(path,max));
    internal static bool Link(FileAttributes flags) => (flags & (FileAttributes.ReparsePoint|FileAttributes.Offline|(FileAttributes)0x00440000))!=0;
    internal static bool Remote(string path) => path.StartsWith(@"\\",StringComparison.Ordinal) || path.StartsWith("//",StringComparison.Ordinal);
    internal static string Local(string path) {
        Check.That(!string.IsNullOrWhiteSpace(path) && !Remote(path),"Choose a local file");
        var full=Path.GetFullPath(path);
        Check.That(!Remote(full) && full.Substring(Path.GetPathRoot(full).Length).IndexOf(':')<0, "Use a normal local file");
#if NETFRAMEWORK
        Check.That(new DriveInfo(Path.GetPathRoot(full)).DriveType==DriveType.Fixed,"Choose a local fixed drive");
#endif
        return full;
    }
    internal static bool Exists(string path) {
        try { File.GetAttributes(path);return true; }
        catch (FileNotFoundException) {return false;}
        catch (DirectoryNotFoundException) {return false;}
    }
    internal static void Write(string path, object value) => Text(path,JsonConvert.SerializeObject(value,Formatting.None));
    internal static void Text(string path,string text) {
        var dir=Path.GetDirectoryName(path);
        Directory.CreateDirectory(dir);
        Check.That(!Link(File.GetAttributes(dir)) && (!Exists(path)||!Link(File.GetAttributes(path))),"Choose a private, local storage folder");
        var tmp=Path.Combine(dir,Guid.NewGuid().ToString("N")+".tmp");
        using (var f=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None)) {
            var b=Utf8.GetBytes(text);
            f.Write(b,0,b.Length);f.Flush(true);
        }
        if(File.Exists(path)) File.Replace(tmp,path,null); else File.Move(tmp,path);
    }
    internal static string Version => "0.1.0";
}
