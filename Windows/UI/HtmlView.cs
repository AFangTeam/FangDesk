using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Media;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.Wpf;

namespace FangDesk;

internal sealed class HtmlView:IDisposable {
    readonly Island window;
    readonly Profile profile;
    readonly string name;
    WebView2CompositionControl view;
    bool disposed,started;
    public bool Ready;
    public string Failure;
    public HtmlView(Island host,Profile profile,string name) {window=host;this.profile=profile;this.name=name;}
    public async Task Load(string storage,string size) {
        try {
            var browser=new WebView2CompositionControl {
                CreationProperties=new CoreWebView2CreationProperties{UserDataFolder=storage},
                DefaultBackgroundColor=System.Drawing.Color.Transparent,Focusable=false,
                Clip=new RectangleGeometry(new Rect(0,0,window.Width,window.Height),window.Width*(size=="1x1"?.134:.064),window.Width*(size=="1x1"?.134:.064))
            };
            view=browser;
            window.Panel.Children.Insert(0,browser);
            await browser.EnsureCoreWebView2Async();
            if(disposed)return;
            var core=browser.CoreWebView2;
            var cfg=core.Settings;
            cfg.AreHostObjectsAllowed=false;cfg.AreDevToolsEnabled=false;
            cfg.AreDefaultContextMenusEnabled=false;cfg.AreDefaultScriptDialogsEnabled=false;
            cfg.AreBrowserAcceleratorKeysEnabled=false;cfg.IsZoomControlEnabled=false;
            cfg.IsPasswordAutosaveEnabled=false;cfg.IsGeneralAutofillEnabled=false;
            cfg.IsWebMessageEnabled=true;cfg.IsStatusBarEnabled=false;
            core.IsMuted=true;
            browser.ZoomFactor=window.Width/(size=="1x1"?164:344);
            // A distinct origin per instance, served entirely in memory. No file access or network fallback.
            string document="https://"+Guid.NewGuid().ToString("N")+".invalid/index.html";
            byte[] markup=Encoding.UTF8.GetBytes(HtmlCard.Document(profile.Html[name]));
            ulong? navigation=null;
            core.NavigationStarting+=(_,e)=>{
                if(started||e.Uri!=document){e.Cancel=true;return;}
                started=true;navigation=e.NavigationId;
            };
            core.FrameNavigationStarting+=(_,e)=>e.Cancel=true;
            core.NewWindowRequested+=(_,e)=>e.Handled=true;
            core.PermissionRequested+=(_,e)=>{e.State=CoreWebView2PermissionState.Deny;e.Handled=true;};
            core.DownloadStarting+=(_,e)=>{e.Cancel=true;e.Handled=true;};
            core.LaunchingExternalUriScheme+=(_,e)=>e.Cancel=true;
            core.AddWebResourceRequestedFilter("*",CoreWebView2WebResourceContext.All);
            core.WebResourceRequested+=(_,e)=>{
                if(e.ResourceContext==CoreWebView2WebResourceContext.Document && e.Request.Uri==document && e.Request.Method=="GET")
                    e.Response=core.Environment.CreateWebResourceResponse(new MemoryStream(markup,false),200,"OK",
                        "Content-Type: text/html; charset=utf-8\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nX-DNS-Prefetch-Control: off");
                else if(!e.Request.Uri.StartsWith("data:image/",StringComparison.OrdinalIgnoreCase))
                    e.Response=core.Environment.CreateWebResourceResponse(null,403,"Offline","Content-Type: text/plain");
            };
            core.WebMessageReceived+=(_,e)=>{
                if(disposed||e.Source!=document)return;
                try {
                    var message=e.TryGetWebMessageAsString();
                    if(message==null||message.Length>8192)return;
                    var request=Disk.Parse(message);
                    Check.Fields(request,"id op value");
                    int id=Check.Number(request["id"],1,int.MaxValue);
                    var op=(string)request["op"];JToken value=null;
                    bool ok=false;
                    if(op=="load") {
                        if(profile.State.CardValues.TryGetValue(name,out string existing))value=JToken.Parse(existing);
                        ok=true;
                    }else if(op=="save" && request["value"]!=null) {
                        var copy=request["value"].ToString(Formatting.None);
                        if(copy.Length<=8192){
                            profile.State.CardValues.TryGetValue(name,out string old);
                            profile.State.CardValues[name]=copy;
                            ok=profile.Save();
                            if(!ok) {
                                if(old==null)profile.State.CardValues.Remove(name);else profile.State.CardValues[name]=old;
                            }
                        }
                    }
                    core.PostWebMessageAsJson(JsonConvert.SerializeObject(new{id,ok,value}));
                }catch{ /* Ignore messages outside the card's two-operation storage contract. */ }
            };
            core.NavigationCompleted+=(_,e)=>{
                if(disposed || Ready || navigation!=e.NavigationId)return;
                if(e.IsSuccess){
                    Ready=true;window.Drawing.Visibility=Visibility.Collapsed;
                }else Failure=e.WebErrorStatus.ToString();
            };
            core.Navigate(document);
        }catch(Exception e) {
            Failure=e.GetType().Name;
            if(!disposed)Dispose();
        }
    }
    internal async Task<bool> Activate() {
        if(!Ready||disposed)return false;
        try {
            string result=await view.CoreWebView2.ExecuteScriptAsync("!window.dispatchEvent(new CustomEvent('fangdeskactivate',{cancelable:true}))");
            return result=="true";
        }catch {return false;}
    }
    internal CoreWebView2 BrowserForTest=>view.CoreWebView2;
    public void Dispose() {
        disposed=true;Ready=false;
        if(view!=null){window.Panel.Children.Remove(view);view.Dispose();view=null;}
    }
}
