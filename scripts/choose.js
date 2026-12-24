// A geometry probe is not consent to inspect pixels. No window titles or app lists leave this process.
function classifyGeometry(windows, screen, includeIDs=false) {
    const native=[], other=[]
    let uncertain=false
    for(const w of windows) {
        const b=w.bounds
        if(!b || !(w.layer>=1 && w.layer<=3) ||
            b.Width<72 || b.Height<72 || b.Width>=screen.width*.85 || b.Height>=screen.height*.96 ||
            b.X>=screen.width || b.Y>=screen.height || b.X+b.Width<=0 || b.Y+b.Height<=0) continue
        const id=w.bundle
        if(id==="com.afangteam.fangdesk.series7") continue
        const apple=id==="com.apple.notificationcenterui" || id.startsWith("com.apple.widgetkit")
        // Hidden windows can belong to a different Space or a cached preview. Never reserve or capture them.
        if(!w.visible || w.alpha<=0.01) {
            if(apple && (w.layer===2 || w.alpha>0.01))uncertain=true
            continue
        }
        const x=Math.max(0,b.X), y=Math.max(0,b.Y)
        const r=[x,y,Math.min(screen.width,b.X+b.Width)-x,Math.min(screen.height,b.Y+b.Height)-y]
        if(apple) {
            // Reserve intersections, but never capture across a screen edge.
            const whole=b.X>=0 && b.Y>=0 && b.X+b.Width<=screen.width && b.Y+b.Height<=screen.height
            if(includeIDs)r.push(whole?w.number:null)
            native.push(r)
        } else other.push(r)
    }
    const order=(a,b)=>a[1]-b[1]||a[0]-b[0]||a[3]-b[3]||a[2]-b[2]
    return {basis:[screen.width,screen.height],native:native.sort(order),other:other.sort(order),
        nativeState:native.length?"visible":uncertain?"uncertain":"none-detected"}
}
function desktopGeometry(includeIDs=false, checkHidden=false) {
    ObjC.import("AppKit")
    ObjC.import("CoreGraphics")
    const screen=$.NSScreen.screens.firstObject.frame.size
    const level=$.CGWindowLevelForKey($.kCGDesktopIconWindowLevelKey)
    // An inspection may report uncertainty. Crop eligibility always uses only on-screen windows.
    const hint=checkHidden
    const raw=ObjC.castRefToObject($.CGWindowListCopyWindowInfo(hint?0:1,0))
    if(!screen.width || !screen.height || !raw || !Number(raw.count))
        throw Error("Geometry unavailable. Use a viewer-supplied screenshot or reserved areas.")
    const windows=[]
    for(let i=0;i<Number(raw.count);i++){
        const w=raw.objectAtIndex(i)
        const value=key=>ObjC.unwrap(w.objectForKey(key))
        const layer=value("kCGWindowLayer")-level
        if(!(layer>=1 && layer<=3))continue
        const visible=!hint || !!value("kCGWindowIsOnscreen")
        const bounds=ObjC.deepUnwrap(w.objectForKey("kCGWindowBounds"))
        const alpha=value("kCGWindowAlpha")
        let bundle=""
        try {
            const app=$.NSRunningApplication.runningApplicationWithProcessIdentifier(value("kCGWindowOwnerPID"))
            bundle=(ObjC.unwrap(app.bundleIdentifier)||"").toLowerCase()
        }catch(e){}
        windows.push({layer,bounds,alpha,visible,bundle,number:includeIDs?value("kCGWindowNumber"):null})
    }
    return classifyGeometry(windows,screen,includeIDs)
}

function inspection(view) {
    const ids=view.native.map(b=>b[4])
    const summary={...view,native:view.native.map(b=>b.slice(0,4))}
    // setup.zsh replaces the transient IDs with a fingerprint before handing the map to the agent.
    if(ids.length && ids.length<=32 && ids.every(i=>Number.isInteger(i)&&i>0) && new Set(ids).size===ids.length)
        summary.windowSet=ids.join(" ")
    return summary
}
function checkedCropIDs(view, approved) {
    const list=view.native
    if(!approved || approved.nativeState!=="visible" || view.nativeState!=="visible" ||
       !inspection(view).windowSet ||
       JSON.stringify(approved.basis)!==JSON.stringify(view.basis) ||
       JSON.stringify(approved.native)!==JSON.stringify(list.map(b=>b.slice(0,4))))
        throw Error("Native widget count or bounds changed. Do not capture. Use supplied crops or reserved areas.")
    return list.map(b=>b[4]).join(" ")
}
// Call only after specific permission for the visible set in the previous inspection.
function cropIDs(snapshot) {
    ObjC.import("CoreGraphics")
    if(typeof $.CGPreflightScreenCaptureAccess!=="function")ObjC.bindFunction("CGPreflightScreenCaptureAccess",["bool",[]])
    if(!$.CGPreflightScreenCaptureAccess())throw Error("No screen access. Ask for a screenshot or free areas instead.")
    return checkedCropIDs(desktopGeometry(true),JSON.parse(snapshot))
}
function interview(ask,en=false,scope="all",existing="",hasNative=false,prior="") {
    const routes=en?[
        "AFang's complete desktop · low · ~3–8k tokens",
        "Adapt my desktop · medium · ~5–15k+ tokens",
        "Let my agent surprise me · high · ~12–40k+ tokens"
    ]:[
        "阿方同款 · 整套配齐 · 较低 · 约 3 千–8 千 Token",
        "改造我的桌面 · 中等 · 约 5 千–1.5 万以上 Token",
        "让 Agent 自由创作，给我惊喜 · 较高 · 约 1.2 万–4 万+ Token"
    ]
    const all=scope==="all"
    const mode=all?ask(en?"How much should your agent design?":"你想要怎样的桌面？",
      en?"Get AFang’s mountains and widgets, adapt yours, or let your agent draw on what it knows about you. For option 3 this project is just a reference. Keep your widgets and review file moves first. Token estimates only.":
      "同款配齐山景、太阳和组件。改造会重新搭配现有工具。第三项只把项目当参考，让 Agent 凭对你的了解，做能帮到你、打动你的组件。保留已有组件，整理前由你核对。用量为估算。",routes):["folders","widgets","surprise"].indexOf(scope)
    if(mode<0||mode>=3)return null
    const walls=["keep","image","mountain"]
    if(!all && existing && !walls.includes(existing))throw Error("Unknown saved wallpaper")
    if(!all && prior && !["new","merge","rearrange"].includes(prior))throw Error("Unknown saved desktop policy")
    const wall=all&&mode===0?2:existing&&!all?walls.indexOf(existing):ask(en?"Which wallpaper?":"你想用哪张壁纸？",
      en?"Keep the clock centered. Let a detail of the picture become a shortcut. A new image changes the system wallpaper after review.":
      "时间居中，互动藏进风景里。选新图会在你确认后更换系统壁纸。",
      en?["Keep my current wallpaper","Choose an image on my Mac","Use AFang's mountains"]:
      ["保留当前壁纸","从 Mac 选择一张图片","采用阿方同款山景"])
    if(wall<0||wall>2)return null
    let workspace=!all && prior?prior:"merge"
    if((all || !prior) && (typeof hasNative==="function"?hasNative():hasNative)) {
        const i=ask(en?"Keep your existing widgets?":"已有的原生小组件，怎么安排？",
          en?"Keep them and fill the gaps. Or see a plan and move them yourself. A new regular desktop needs Mission Control and may still show the widgets. No automatic screenshots or deletion.":
          "融合会保留原件、避开已有位置。重新排版会先展示建议，由你移动原件。全新桌面需要手动新建，可能仍显示原生组件。不会自动截图或删除。",
          en?["Keep & blend (recommended)","Rearrange after a proposal","New regular desktop"]:
          ["保留并融合（推荐）","重新排版，先看方案","全新桌面，保留原桌面"])
        if(i<0||i>2)return null
        workspace=["merge","rearrange","new"][i]
    }
    const result={scope:scope,mode:["classic","create","gift"][mode],wallpaper:walls[wall],workspace}
    if(all||scope==="folders")result.organize="review"
    // The stand-alone surprise chapter also uses gift. Only the full third choice hands off creative direction.
    if(all && mode===2)result.agentBrief=en?
        "Use what you know about me to make widgets that genuinely help me and might surprise or move me. FangDesk2027 is just a reference. Choose what to build and how. On a whole desktop, consider making one detail of the wallpaper respond to a tap. Design your own shape if it fits. Use only permitted context. Never invent memories or expose private details.":
        "从你对我的了解和我们之间的记忆出发，自由做出真正能帮到我、让我惊喜甚至感动的小组件。FangDesk2027 只供参考，做什么、怎么做都交给你。设计整套桌面时，也可以顺着壁纸画一个只属于我的形状，点一下就做一件有用的事。只用我允许使用的信息，不编造回忆，不展示隐私。"
    return result
}
function run(argv) {
    if(argv[0]==="inspect")return JSON.stringify(inspection(desktopGeometry(true,true)))
    if(argv[0]==="crop-ids")return cropIDs(argv[1])
    const app=Application.currentApplication()
    app.includeStandardAdditions=true
    if(argv[0]==="pick"){
        try{return app.chooseFile({withPrompt:/^en/.test(argv[1])?"Choose a wallpaper image":"选一张用在 FangDesk2027 的壁纸",ofType:["public.jpeg","public.png","public.heic","org.webmproject.webp"]}).toString()}
        catch(e){if(e.errorNumber===-128)return "";throw e}
    }
    function ask(title,copy,items) {
        try {
            const answer=app.chooseFromList(items,{withTitle:"FangDesk2027",withPrompt:title+"\n\n"+copy,defaultItems:[items[0]],
                okButtonName:en?"Continue":"继续",cancelButtonName:en?"Cancel":"取消",
                multipleSelectionsAllowed:false,emptySelectionAllowed:false})
            return answer?items.indexOf(answer[0]):-1
        } catch(e){if(e.errorNumber===-128)return -1;throw e}
    }
    const en=argv[0]==="en"
    // Preserve the current Finder desktop by default. Only an explicit request opens workspace options.
    const present=argv[3]==="present"
    return JSON.stringify(interview(ask,en,argv[1]||"all",argv[2]||"",present,argv[4]||"")||{cancelled:true})
}
