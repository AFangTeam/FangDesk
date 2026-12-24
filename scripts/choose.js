// A geometry probe is not consent to inspect pixels. No window titles or app lists leave this process.
function desktopGeometry(includeIDs=false) {
    ObjC.import("AppKit")
    ObjC.import("CoreGraphics")
    const screen=$.NSScreen.screens.firstObject.frame.size
    const level=$.CGWindowLevelForKey($.kCGDesktopIconWindowLevelKey)
    const raw=ObjC.deepUnwrap(ObjC.castRefToObject($.CGWindowListCopyWindowInfo(1,0)))
    if(!screen.width || !screen.height || !Array.isArray(raw) || !raw.length)
        throw Error("Geometry unavailable. Use a viewer-supplied screenshot or reserved areas.")
    const native=[],other=[]
    for (const w of raw) {
        const b=w.kCGWindowBounds, layer=w.kCGWindowLayer-level
        if (!b || !(layer>=1 && layer<=3) || w.kCGWindowAlpha<=0.01 ||
            b.Width<72 || b.Height<72 || b.Width>=screen.width*.85 || b.Height>=screen.height*.96 ||
            b.X>=screen.width || b.Y>=screen.height || b.X+b.Width<=0 || b.Y+b.Height<=0) continue
        let id=""
        try {id=(ObjC.unwrap($.NSRunningApplication.runningApplicationWithProcessIdentifier(w.kCGWindowOwnerPID).bundleIdentifier)||"").toLowerCase()}catch(e){}
        if (id==="com.afangteam.fangdesk.series6") continue
        const x=Math.max(0,b.X), y=Math.max(0,b.Y)
        let r=[x,y,Math.min(screen.width,b.X+b.Width)-x,Math.min(screen.height,b.Y+b.Height)-y]
        if(id==="com.apple.notificationcenterui" || id.startsWith("com.apple.widgetkit")) {
            if(includeIDs)r.push(w.kCGWindowNumber)
            native.push(r)
        } else other.push(r)
    }
    const order=(a,b)=>a[1]-b[1]||a[0]-b[0]||a[3]-b[3]||a[2]-b[2]
    return {basis:[screen.width,screen.height],native:native.sort(order),other:other.sort(order)}
}

// The agent calls this only after specific permission to analyze the native widget crops.
function cropIDs() {
    ObjC.import("CoreGraphics")
    if(typeof $.CGPreflightScreenCaptureAccess!=="function")ObjC.bindFunction("CGPreflightScreenCaptureAccess",["bool",[]])
    if(!$.CGPreflightScreenCaptureAccess())throw Error("No screen access. Ask for a screenshot or free areas instead.")
    const list=desktopGeometry(true).native
    if(!list.length || list.length>32 || list.some(b=>!(Number.isInteger(b[4])&&b[4]>0)))
        throw Error("No reliable native windows. Ask for a screenshot or reserved areas.")
    return list.map(b=>b[4]).join(" ")
}
function interview(ask,en=false,scope="all",existing="",hasNative=false,prior="") {
    const routes=en?[
        "AFang's complete desktop · low · ~3–8k tokens",
        "Adapt my desktop · medium · ~5–15k+ tokens",
        "Let my agent create · high · ~12–40k+ tokens"
    ]:[
        "阿方同款 · 整套配齐 · 较低 · 约 3 千–8 千 Token",
        "改造我的桌面 · 中等 · 约 5 千–1.5 万以上 Token",
        "让 Agent 自由创作 · 较高 · 约 1.2 万–4 万以上 Token"
    ]
    const all=scope==="all"
    const mode=all?ask(en?"How much should your agent design?":"你想要怎样的桌面？",
      en?"AFang's full mountain wallpaper, sun, widget style and layout in one go. Adapt the built-in tools to your habits, or let your agent invent new ones. Token estimates only.":
      "阿方同款一次配齐原版山景壁纸、太阳、小组件和整套视觉排版。改造会按你的习惯重新搭配现有组件。自由创作会设计新工具和新年惊喜。用量仅为估算。",routes):["folders","widgets","surprise"].indexOf(scope)
    if(mode<0||mode>=3)return null
    const walls=["keep","image","mountain"]
    const wall=all&&mode===0?2:existing&&!all?walls.indexOf(existing):ask(en?"Which wallpaper?":"你想用哪张壁纸？",
      en?"Color, layout and the centered interaction follow this choice. Your system wallpaper stays unchanged.":
      "配色、两侧卡片和中央互动都会跟着画面走。不改系统壁纸。",
      en?["Keep my current wallpaper","Choose an image on my Mac","Use AFang's mountains"]:
      ["保留当前壁纸","从 Mac 选择一张图片","采用阿方同款山景"])
    if(wall<0||wall>2)return null
    let workspace=!all && prior?prior:"new"
    if(hasNative && (all || !prior)) {
        const i=ask(en?"Keep your existing widgets?":"已有的原生小组件，怎么安排？",
          en?"Keep them and fill the gaps. Or see a plan and move them yourself. A new regular desktop needs Mission Control and may still show the widgets. No automatic screenshots or deletion.":
          "融合会保留原件、避开已有位置。重新排版会先展示建议，由你移动原件。全新桌面需要手动新建，可能仍显示原生组件。不会自动截图或删除。",
          en?["Keep & blend (recommended)","Rearrange after a proposal","New regular desktop"]:
          ["保留并融合（推荐）","重新排版，先看方案","全新桌面，保留原桌面"])
        if(i<0||i>2)return null
        workspace=["merge","rearrange","new"][i]
    }
    const result={scope:scope,mode:["classic","create","gift"][mode],wallpaper:walls[wall],workspace}
    if(all||scope==="folders")result.organize="later"
    return result
}
function run(argv) {
    if(argv[0]==="inspect")return JSON.stringify(desktopGeometry())
    if(argv[0]==="crop-ids")return cropIDs()
    const app=Application.currentApplication()
    app.includeStandardAdditions=true
    if(argv[0]==="pick"){
        try{return app.chooseFile({withPrompt:/^en/.test(argv[1])?"Choose a wallpaper image":"选一张用在 FangDesk 的壁纸",ofType:["public.jpeg","public.png","public.heic","org.webmproject.webp"]}).toString()}
        catch(e){if(e.errorNumber===-128)return "";throw e}
    }
    function ask(title,copy,items) {
        try {
            const answer=app.chooseFromList(items,{withTitle:"FangDesk",withPrompt:title+"\n\n"+copy,defaultItems:[items[0]],
                okButtonName:en?"Continue":"继续",cancelButtonName:en?"Cancel":"取消",
                multipleSelectionsAllowed:false,emptySelectionAllowed:false})
            return answer?items.indexOf(answer[0]):-1
        } catch(e){if(e.errorNumber===-128)return -1;throw e}
    }
    const en=argv[0]==="en"
    const present=argv[3]==="present" || (argv[3]!=="clear" && desktopGeometry().native.length>0)
    return JSON.stringify(interview(ask,en,argv[1]||"all",argv[2]||"",present,argv[4]||"")||{cancelled:true})
}
