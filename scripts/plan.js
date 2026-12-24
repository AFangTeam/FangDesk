// Configuration only. Never evaluate generated HTML or log the viewer's private text.
ObjC.import("Foundation");
const check = (ok, message) => { if (!ok) throw Error(message) }
const object = a => a && typeof a === "object" && !Array.isArray(a)
const text = (a,n) => typeof a==="string" && a.trim().length>0 && Array.from(a).length<=n &&
    !/[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]/.test(a)
const keys = (a,allowed) => object(a) && Object.keys(a).every(k=>allowed.includes(k))
const id = a => text(a,40) && /^[a-z][a-z0-9_-]*$/.test(a)
const unique = a => Array.isArray(a) && new Set(a).size===a.length
const stages = ["folders","widgets","surprise"]
const modes = ["classic","create","gift"]
const extraTools=["resume","rest","water","palette","habit","milestone"]
const skyNames = ["auto","sun","moon","constellation","ripple","arc","glint","flight","planet","sprig","sail",
    "aurora","meteor","fireflies","mistbow","tide","petals","trace","ink"]
const groups = ["media","audio","projects","images","captures","documents","admin","archives","other"]
const skyActions = ["focus","progress","plan","unfold","reflection","card","water","rest","habit"]
// These short recipes are input only. Never persist the recipe in setup.json or a status report.
const templates = {Letter:"4x4",Pack:"2x1",NextTrain:"2x1",CallHome:"4x4"}
function checkTemplate(card) {
    const name=card.template, data=card.data
    check(keys(card,["template","side","data"]) && text(name,16) &&
        Object.prototype.hasOwnProperty.call(templates,name) && object(data),"Unknown card template or missing data")
    if(name==="Letter") {
        check(keys(data,["title","lines"]) && text(data.title,7) && Array.isArray(data.lines)
          && data.lines.length>=1 && data.lines.length<=4 && data.lines.every(v=>text(v,13)),
          "Letter needs a title of at most 7 characters and 1–4 lines up to 13 characters each")
    } else if(name==="Pack") {
        check(keys(data,["title","items"]) && text(data.title,6) && unique(data.items) &&
          data.items.length===4 && data.items.every(v=>text(v,4)),
          "Pack needs a short title and four distinct labels up to 4 characters each")
    } else if(name==="NextTrain") {
        const d=data.departures
        check(keys(data,["name","departures","days","lead"]) && text(data.name,7) &&
          unique(d) && d.length>=1 && d.length<=96 && d.every((s,i)=>text(s,5) &&
          /^([01]\d|2[0-3]):[0-5]\d$/.test(s) && (!i || s>d[i-1])) &&
          unique(data.days) && data.days.length>0 && data.days.every(n=>Number.isInteger(n) && n>=0 && n<=6) &&
          Number.isInteger(data.lead) && data.lead>=1 && data.lead<=180,
          "NextTrain needs the route, sorted local HH:MM departures, weekdays 0–6 and 1–180 minutes of lead time")
    } else {
        check(keys(data,["cities","minutes"]) && Number.isInteger(data.minutes) && data.minutes>=1 && data.minutes<=90 &&
          Array.isArray(data.cities) && data.cities.length===2 && data.cities.every(c=>
            keys(c,["name","zone","start","end"]) && text(c.name,5) && text(c.zone,56) &&
            /^[A-Za-z0-9_+\/-]+$/.test(c.zone) && !$.NSTimeZone.timeZoneWithName(c.zone).isNil() &&
            Number.isInteger(c.start) && Number.isInteger(c.end) && c.start>=0 && c.end<=1440 && c.end-c.start>=data.minutes),
          "CallHome needs two named time zones and same-day windows in local minutes")
    }
}
function recipes(input) {
    check(object(input) && (!("cards" in input) || Array.isArray(input.cards)),"Expected a plan and optional cards array")
    const list=(input.cards||[]).filter(c=>object(c) && "template" in c)
    if(list.length) {
        check(["create","gift"].includes(input.mode) && ["all","widgets"].includes(input.scope||"all"),
          "Add templates to a personalized widgets or full setup")
        list.forEach(checkTemplate)
        check(unique(list.map(c=>c.template)),"Only one copy of each template fits a draft")
    }
    return list
}
function fillTemplate(input,name,file) {
    const card=recipes(input).find(c=>c.template===name)
    check(card,"Missing card data")
    const body=ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(file,$.NSUTF8StringEncoding,null))
    const slot=/<script type="application\/json" id="settings">[^<]*<\/script>/g
    check((body.match(slot)||[]).length===1,"Template missing its data slot")
    // JSON stays inert even with literal closing tags, replacement tokens or HTML in a label.
    const data=JSON.stringify(card.data).replace(/</g,"\\u003c").replace(/>/g,"\\u003e").replace(/&/g,"\\u0026")
    return body.replace(slot,()=>'<script type="application/json" id="settings">'+data+'</script>')
}
function catalog() {
    const sizes={hour:["2x1"],calendar:["1x1","2x1"],wishes:["1x1","2x1"],photo:["1x1","2x1","4x4"],year:["4x4"]}
    for(const k of extraTools)sizes[k]=["1x1","2x1"]
    return {reference:"Optional host features. For free creation start with the person. Reuse, adapt or build independently.",
        folders:{min:3,max:5,groups,precedence:["longest keyword","extension","group","other"],omitFolders:"local adaptive",categoryNames:"group to personal label"},
        tools:Object.keys(sizes).filter(k=>k!=="wishes"),sizes,annual:"wishes",fill:["photo"].concat(extraTools),
        templates,templateExample:{template:"Pack",data:{title:"出门之前",items:["钥匙","耳机","水壶","充电线"]}},
        motifs:skyNames,actions:skyActions,links:{reflection:"resume",plan:"hour",progress:"wishes",habit:"habit",water:"water",rest:"rest"},
        scenes:{flight:"clear sky",planet:"night",sprig:"forest",sail:"calm water",aurora:"dark open sky",
            meteor:"night sky",fireflies:"shaded foliage",mistbow:"waterfall spray",tide:"water reflections",
            petals:"blossoms",trace:"personal star path",ink:"original silhouette from skyLines"},
        skyLines:"Personal drawing for trace (lit vertices) or ink (filled loops and open lines). 1-6 paths, 2-24 points each, 64 total. Each [x,y] from 0 to 100. No text or executable code.",
        availability:"live skyChoices only"}
}
const sky = ["motif","skyLines","caption","message","minutes","colors","placement","drawing","action","target","rehearse"]
const design = ["workspace","layout","chapters","organize","folders","autoFolders","categoryNames","cards","tools","fill","habit","milestone","action","target","rehearse"]
const regular = ["version","mode","wallpaper","motif","skyLines","caption","message","words","minutes","colors","goals","placement","drawing"]
function checkSkyLines(lines) {
    check(Array.isArray(lines) && lines.length>=1 && lines.length<=6 &&
        lines.every(line=>Array.isArray(line) && line.length>=2 && line.length<=24 &&
            line.every(p=>Array.isArray(p) && p.length===2 && p.every(n=>Number.isFinite(n) && n>=0 && n<=100)) &&
            line.some(p=>Math.hypot(p[0]-line[0][0],p[1]-line[0][1])>=4)) &&
        lines.reduce((n,line)=>n+line.length,0)<=64,"Use 1–6 nonempty sky lines, 2–24 distinct points per line and at most 64 points in 0–100")
}
function inspectLayout(spec,plan) {
    check(keys(spec,["basis","reserved","positions","omit"]),"Unknown layout key")
    const basis=spec.basis||[], avoid="reserved" in spec?spec.reserved:[], hide="omit" in spec?spec.omit:[]
    const pos="positions" in spec?spec.positions:{}
    const names=["calendar","hour","photo","year","wishes"].concat(extraTools).concat((plan.cards||[]).map(c=>c.file))
    check(keys(pos,names) && unique(hide) && hide.every(n=>names.includes(n)&&!(n in pos)&&n!==plan.target &&
        !(n==="hour"&&plan.action==="plan") && !(n==="wishes"&&plan.action==="progress")),"Check card names, duplicates or linked actions")
    if("basis" in spec || Object.keys(pos).length || avoid.length)
        check(Array.isArray(basis)&&basis.length===2&&basis.every(n=>Number.isFinite(n)&&n>=1&&n<=32768),"Use full main-screen width and height")
    const point=(p,n)=>Array.isArray(p)&&p.length===n&&p.every(Number.isFinite)&&
        p[0]>=0&&p[1]>=0&&p[0]<basis[0]&&p[1]<basis[1]
    check(Array.isArray(avoid)&&avoid.length<=32&&avoid.every(r=>point(r,4)&&r[2]>0&&r[3]>0&&
        r[0]+r[2]<=basis[0]&&r[1]+r[3]<=basis[1]),"Reserved areas must fit the source image")
    check(Object.keys(pos).every(n=>point(pos[n],2)),"Invalid rail anchor")
}
function inspect(plan,files) {
    check(object(plan) && [1,2].includes(plan.version),"Invalid version")
    const current = plan.version===2
    check(keys(plan,current?regular.concat(design):regular),"Unknown setup field")
    check(modes.includes(plan.mode),"Choose a mode")
    check(["keep","mountain"].includes(plan.wallpaper) || (current&&plan.wallpaper==="image"),"Choose keep, image or mountain")
    if("workspace" in plan)check(["merge","rearrange","new"].includes(plan.workspace),"Invalid desktop policy")
    if("layout" in plan)inspectLayout(plan.layout,plan)
    check(files.length<=8 && (current || plan.mode!=="create" || files.length>0),"Missing / too many cards")
    if("motif" in plan) check(skyNames.concat(["lantern","kite","drawing"]).includes(plan.motif),"Unknown motif")
    if("skyLines" in plan) {
        check(current && Array.isArray(plan.chapters) && plan.chapters.includes("surprise"),"Enable the clock chapter for skyLines")
        checkSkyLines(plan.skyLines)
    }
    if("caption" in plan) check(text(plan.caption,16),"caption must be 1–16 characters")
    if("minutes" in plan) check([5,15,25,45,60,90].includes(plan.minutes),"Unsupported duration")
    if("colors" in plan) check(Array.isArray(plan.colors) && plan.colors.length===2 &&
        plan.colors.every(s=>text(s,7)&&/^#[0-9a-fA-F]{6}$/.test(s)),"colors needs two hex colors")
    if("goals" in plan) check(Array.isArray(plan.goals) && plan.goals.length===3 && plan.goals.every(g=>
        keys(g,["title","target","count"]) && text(g.title,20) && Number.isInteger(g.count) && Number.isInteger(g.target) &&
        g.count>=0 && g.target>0 && g.count<=g.target && g.target<100000),"Expected three valid goals")
    if(plan.goals && current) check(unique(plan.goals.map(g=>g.title.trim().normalize("NFC").toLowerCase())),"Give each goal a distinct title")
    if("placement" in plan) check(Array.isArray(plan.placement) && plan.placement.length===2 &&
        plan.placement.every(Number.isFinite) && plan.placement[0]>=0.33 && plan.placement[0]<=0.67 &&
        plan.placement[1]>=0.30 && plan.placement[1]<=0.48,"Placement outside upper center")
    if("drawing" in plan || plan.motif==="drawing") check(plan.motif==="drawing" && Array.isArray(plan.drawing) &&
        plan.drawing.length>=1 && plan.drawing.length<=16 && plan.drawing.every(line=>
        Array.isArray(line) && line.length>=2 && line.length<=60 && line.every(p=>
        Array.isArray(p) && p.length===2 && p.every(v=>Number.isFinite(v)&&v>=0&&v<=100))),"Invalid motif strokes")
    let gift=plan.mode==="gift"
    if(current) {
        const c=plan.chapters
        check(unique(c) && c.length && c.every(k=>stages.includes(k)),"Choose chapters")
        gift=c.includes("surprise") && plan.action==="unfold"
        if(c.includes("surprise"))check(Array.isArray(plan.words) && plan.words.length===4 &&
            plan.words.every(s=>text(s,4)) && unique(plan.words.map(s=>s.trim().normalize("NFC").toLowerCase())),
            "Ask your agent to distill four distinct 2027 keywords")
        if(!c.includes("surprise")) check(!sky.some(k=>k in plan),"Enable the surprise chapter first")
        if(c.includes("folders")) {
            check(["review","later"].includes(plan.organize),"Ask before reading the desktop")
            check(Array.isArray(plan.folders) && plan.folders.length>=3 && plan.folders.length<=5,"Give three to five folder definitions")
            if("autoFolders" in plan)check(typeof plan.autoFolders==="boolean","Invalid grouping policy")
            if("categoryNames" in plan) {
                const nameMap=plan.categoryNames
                check(plan.autoFolders===true && keys(nameMap,groups) && Object.keys(nameMap).length>0 &&
                    Object.values(nameMap).every(n=>text(n,16)&&n.trim()===n&&/^[\p{L}\p{M}\p{N}][\p{L}\p{M}\p{N} _-]*$/u.test(n)) &&
                    unique(Object.values(nameMap).map(n=>n.normalize("NFC").toLowerCase())),"Use short unique names for auto categories")
            }
            const roles=[]
            for(const f of plan.folders){
                check(keys(f,["name","symbol","extensions","keywords","groups"]) && text(f.name,16) && f.name.trim()===f.name &&
                    /^[\p{L}\p{M}\p{N}][\p{L}\p{M}\p{N} _-]*$/u.test(f.name),"Simple folder names only")
                if("groups" in f){
                    check(unique(f.groups)&&f.groups.every(g=>groups.includes(g)),"Unknown folder group")
                    roles.push(...f.groups)
                }
                if("symbol" in f)check(text(f.symbol,64) && /^[a-z0-9.]+$/.test(f.symbol),"Invalid symbol")
                if("extensions" in f)check(Array.isArray(f.extensions)&&f.extensions.length<=32&&f.extensions.every(s=>text(s,14)&&/^[a-z0-9]+$/.test(s)),"Invalid extensions")
                if("keywords" in f)check(Array.isArray(f.keywords)&&f.keywords.length<=12&&f.keywords.every(s=>text(s,20)),"Invalid keywords")
            }
            check(unique(roles),"Each group must have a single destination")
            check(unique(plan.folders.map(f=>f.name.normalize("NFC").toLowerCase())),"Duplicate folder names")
        } else check(!("organize" in plan || "folders" in plan || "autoFolders" in plan || "categoryNames" in plan),"Enable folders first")
        const cards="cards" in plan?plan.cards:[]
        const tools="tools" in plan?plan.tools:[]
        check(unique(tools) && tools.every(s=>["calendar","hour","year","photo"].concat(extraTools).includes(s)),"Unknown or duplicate native tool")
        check(Array.isArray(cards) && cards.length===files.length,"Card list must match Widgets")
        for(const card of cards) {
            check(keys(card,["file","size","side","project"]) && text(card.file,69) && /^[a-zA-Z0-9_-]{1,64}\.html$/.test(card.file) && files.includes(card.file),"Check card filename")
            check(["1x1","2x1","4x4"].includes(card.size),"Use 1x1, 2x1 or 4x4")
            if("side" in card)check(["auto","left","right"].includes(card.side),"Invalid side")
            if("project" in card){
                const p=card.project
                check(keys(p,["id","action","label"]) && id(p.id) &&
                    (("action" in p || "label" in p)?id(p.action)&&text(p.label,32):true),"Only one named local capability is allowed")
            }
        }
        check(unique(cards.map(x=>x.file.toLowerCase())),"Duplicate cards")
        if(!c.includes("widgets"))check(!cards.length && !tools.length && !("fill" in plan || "habit" in plan || "milestone" in plan),"Enable widgets first")
        if("fill" in plan)check(unique(plan.fill) && plan.fill.every(n=>["photo"].concat(extraTools).includes(n)),"Check the ordered optional widget names")
        if("habit" in plan)check(text(plan.habit,12),"Short habit title required")
        if("milestone" in plan){
            const item=plan.milestone
            check(keys(item,["title","date"]) && text(item.title,12) && text(item.date,10) && /^(19|20|21)\d\d-\d\d-\d\d$/.test(item.date),"Use a short title and YYYY-MM-DD")
            const date=new Date(item.date+"T12:00:00Z")
            check(!isNaN(date.valueOf()) && date.toISOString().slice(0,10)===item.date,"Invalid day")
        }
        if(c.includes("widgets") && plan.mode!=="classic")check((tools.length||cards.length)&&plan.goals,"Add a tool and three personal goals")
        if("action" in plan)check(skyActions.includes(plan.action),"Invalid sky action")
        if(plan.action==="plan")check(c.includes("widgets") && (!("tools" in plan)||tools.includes("hour")),"Plan action needs the hour card")
        if("rehearse" in plan)check(typeof plan.rehearse==="boolean","rehearse must be true or false")
        check(plan.action==="card"?files.includes(plan.target):!("target" in plan),"Card action needs a named target")
        if("message" in plan)check("words" in plan,"Add four keywords with the letter")
    }
    if("message" in plan||gift)check(text(plan.message,28),"Write a personal 1–28 character message")
    if("words" in plan||gift)check(Array.isArray(plan.words) && plan.words.length===4 && plan.words.every(s=>text(s,4)),"Provide four short words, 1–4 characters each")
    return [plan.mode,plan.wallpaper,files.length,current?plan.chapters.join("+"):"legacy"].join(" ")
}
function read(path) {
    const data=$.NSData.dataWithContentsOfFile(path)
    check(data && data.length<=65536,"Invalid file")
    try { return JSON.parse(ObjC.unwrap($.NSString.alloc.initWithDataEncoding(data,$.NSUTF8StringEncoding))) }
    catch(e) { throw Error("Invalid UTF-8 JSON input") }
}
// A one-word direction covers all native controls. Explicit per-card overrides can
// be placed in the draft afterwards without recompiling the application.
function paletteFor(input) {
    if(!("tone" in input) || input.tone==="auto")return ""
    const themes={
      coast:[["#F1F8F6","#B0D9DC"],"#152E42","#17656B","waves","sailboat.fill"],
      sunrise:[["#FFF8E9","#F7CE98"],"#462434","#A34028","ridges","sun.max.fill"],
      night:[["#132038","#364767"],"#FFF8E4","#F9CE8F","stars","moon.stars.fill"]
    }
    check(["coast","sunrise","night"].includes(input.tone),"Unknown tone")
    const [paper,ink,accent,pattern,symbol]=themes[input.tone], widgets={}
    for(const k of ["hour","calendar","year","wishes"]) {
      widgets[k]={paper,ink,accent,pattern:k==="calendar"?"orbit":k==="wishes"?"ridges":pattern}
      if(k==="hour")widgets[k].symbol=symbol
    }
    for(const k of extraTools)widgets[k]={paper,ink,accent,pattern:"plain"}
    widgets.photo={accent}
    return JSON.stringify({version:1,widgets},null,2)
}
function compose(input,base) {
    if(recipes(input).length) {
        input=Object.assign({},input,{cards:input.cards.map(c=>{
            if(!("template" in c))return c
            const file=c.template+".html"
            check(!base || !(base.cards||[]).some(b=>b.file===file),"A prior card uses that name. Use a new profile or retain the existing card")
            return Object.assign({file,size:templates[c.template]},"side" in c?{side:c.side}:{})
        })})
    }
    // Interview guidance is for the agent only. Never copy it into the app, echo it or evaluate it.
    if(object(input) && "agentBrief" in input) {
        check(input.mode==="gift" && (input.scope==="all" || input.scope==="widgets") && text(input.agentBrief,512),
            "Only the creative interview can supply an agent brief")
        input=Object.assign({},input)
        delete input.agentBrief
    }
    if("tone" in input) {
        check(input.mode!=="classic" && ["all","widgets",undefined].includes(input.scope),"Use tone on a custom widget plan")
        paletteFor(input)
        input=Object.assign({},input)
        delete input.tone
    }
    const scope=input.scope||"all"
    check(stages.includes(scope)||scope==="all","Unknown scope")
    check(keys(input,regular.concat(design,["scope"])) && !("chapters" in input),"Invalid answer field")
    if(base)check(base.version===2,"Use a fresh profile for a legacy plan")
    const requested=scope==="all"?stages:[scope]
    const requestedRoute=input.mode||(base&&base.mode)
    check(modes.includes(requestedRoute),"Choose how much to personalize")
    // Reopening a chapter must not promote an installed design or drop its original prompter.
    const revisiting=base && scope!=="all" && base.chapters.includes(scope)
    const route=revisiting?base.mode:requestedRoute
    const mode=base && scope!=="all"?base.mode:route
    if(base && scope==="all" && route==="classic" && (base.mode!=="classic" || (base.cards||[]).length))
        throw Error("Use fresh for a separate classic profile, or extend selected chapters")
    const plan=Object.assign({},base||{})
    if(base && input.motif && input.motif!=="drawing")delete plan.drawing
    if(base && input.action && input.action!=="card")delete plan.target
    const additions=input.cards
    const limit=scope==="all"?regular.concat(design):["scope","version","mode","wallpaper","workspace","layout"].concat(
      scope==="folders"?["organize","folders","autoFolders","categoryNames"]:scope==="widgets"?["goals","words","cards","tools","fill","habit","milestone"]:sky.concat(["words","goals"]))
    if(scope!=="all")check(keys(input,limit),"A chapter cannot overwrite another chapter")
    Object.assign(plan,input)
    delete plan.scope
    plan.mode=mode
    plan.version=2
    // Read older plans without perpetuating decorative stickers or lateral clock offsets.
    if(["lantern","kite"].includes(plan.motif)){plan.motif="auto";delete plan.caption}
    if (Array.isArray(plan.placement)&&plan.placement.length===2&&Number.isFinite(plan.placement[0])&&
        plan.placement[0]>=0.33&&plan.placement[0]<=0.67) plan.placement[0]=0.5
    plan.chapters=stages.filter(s=>requested.includes(s)||(base && base.chapters.includes(s)))
    if(!("workspace" in plan))plan.workspace="merge"
    if(requested.includes("folders")){
        if(!("organize" in input))plan.organize="review"
        check(["review","later"].includes(plan.organize),"Choose review or later")
        if(input.folders && !("autoFolders" in input)) {
            delete plan.autoFolders
            if(!("categoryNames" in input))delete plan.categoryNames
        }
        if(input.categoryNames && !input.folders && !("autoFolders" in input))plan.autoFolders=true
        if(!plan.folders && !("autoFolders" in input))plan.autoFolders=true
        if(!plan.folders)plan.folders=["影音创作","项目文件","灵感图片","文档资料"].map(name=>({name:name}))
    }
    // An empty agent memory is a normal first run. Explicit invalid values still fail validation.
    // These are starting points, never claims about what someone did or previously told the agent.
    if((requested.includes("widgets") || requested.includes("surprise")) && !("goals" in plan)){
        plan.goals=[{title:"读十分钟书",target:24,count:0},{title:"出门走走",target:52,count:0},{title:"留下一段回忆",target:12,count:0}]
    }
    if(requested.includes("widgets") && route!=="classic"){
        if(!("tools" in plan) && !(plan.cards||[]).length)
            plan.tools=route==="gift"?["hour","photo"]:["hour","calendar","year","photo"]
        check((plan.cards||[]).length||(plan.tools||[]).length,"Choose one real tool")
        check(plan.goals,"Add personal goals")
        if(!("tools" in plan))plan.tools=[]
    }
    if(requested.includes("surprise") && !("words" in plan))plan.words=["专注","好奇","散步","记录"]
    if(requested.includes("surprise") && !("action" in plan))plan.action=route==="gift"?"reflection":"focus"
    if(requested.includes("surprise") && route!=="classic"){
        check(plan.words && plan.action,"Choose four personal keywords and a primary action")
        if(!("rehearse" in plan))plan.rehearse=route==="create"
    }
    if(base && additions){
        const merged=(base.cards||[]).slice()
        for (const a of additions){
            const i=merged.findIndex(f=>f.file===a.file)
            if(i<0)merged.push(a)
            else merged[i]=a
        }
        plan.cards=merged
    }
    // Promote a chapter sequence without changing inherited classic defaults.
    if(base && scope!=="all" && modes.indexOf(route)>modes.indexOf(mode) &&
        (!plan.chapters.includes("surprise") || plan.words) &&
        (!plan.chapters.includes("widgets") || (plan.goals && ((plan.cards||[]).length || (plan.tools||[]).length)))) {
        if(base.chapters.includes("surprise") && !requested.includes("surprise") && !("rehearse" in plan))plan.rehearse=mode==="classic"
        plan.mode=route
    }
    if(plan.chapters.includes("widgets") && plan.mode!=="classic" && !plan.tools && !plan.cards)plan.tools=["hour"]
    return plan
}
// Optional, explicit opt-in. Only landscape nouns may leave this process.
function landscape(url) {
    try {
        if(!url || !url.isFileURL || !["","localhost"].includes(ObjC.unwrap(url.host)||""))return []
        if(!["jpg","jpeg","png","tiff","tif","heic","heif","webp","avif"].includes(ObjC.unwrap(url.pathExtension).toLowerCase()))return []
        const meta=$.NSFileManager.defaultManager.attributesOfItemAtPathError(url.path,null)
        if(!meta || ObjC.unwrap(meta.objectForKey($.NSFileType))!=="NSFileTypeRegular" ||
           Number(ObjC.unwrap(meta.objectForKey($.NSFileSize)))>33554432)return []
        ObjC.import("Vision")
        const q=$.VNClassifyImageRequest.alloc.init
        const h=$.VNImageRequestHandler.alloc.initWithURLOptions(url,$.NSDictionary.dictionary)
        if(!h.performRequestsError($.NSArray.arrayWithObject(q),null))return []
        const allow=["cityscape","skyscraper","sky","blue_sky","cloudy","stars","night","night_sky",
                     "mountain","forest","woodland","tree","foliage","flower","blossom","cherry_blossom","waterfall","ocean","beach","lake","river","snow","sunset_sunrise","lava","fire"]
        const tags=[], results=q.results
        for(let i=0;i<results.count && tags.length<4;i++){
            const value=results.objectAtIndex(i), name=ObjC.unwrap(value.identifier)
            if(value.confidence>=0.38 && allow.includes(name))tags.push(name)
        }
        return tags
    } catch(e){return []}
}
function inspectTheme(theme,files) {
    const allowed=catalog().sizes
    const hex=x=>typeof x==="string" && x.length===7 && /^#[a-fA-F0-9]{6}$/.test(x)
    const unit=x=>Number.isFinite(x)&&x>=0&&x<=1
    check(keys(theme,["version","widgets","motif","skyLines"]) && theme.version===1 && keys(theme.widgets,Object.keys(allowed)),"Theme.json version 1 and native widget names required")
    if("skyLines" in theme)checkSkyLines(theme.skyLines)
    if("motif" in theme)check(skyNames.includes(theme.motif),"Choose a motif from skyChoices or auto")
    const used=new Set()
    for (const k of Object.keys(theme.widgets)) {
        const a=theme.widgets[k]
        check(keys(a,["paper","ink","accent","pattern","symbol","images","crop","opacity","size","side"]),"Unknown theme property")
        if("paper" in a)check(Array.isArray(a.paper) && a.paper.length===2 && a.paper.every(hex),"Two paper colors required")
        for(const name of ["ink","accent"])if(name in a)check(hex(a[name]),"Use #RRGGBB")
        if("pattern" in a)check(["plain","orbit","stars","ridges","waves"].includes(a.pattern),"Invalid pattern")
        if("symbol" in a)check(text(a.symbol,64)&&/^[a-z0-9.]+$/.test(a.symbol),"Invalid symbol")
        if("side" in a)check(["left","right","auto"].includes(a.side),"Invalid rail")
        if("size" in a)check(allowed[k].includes(a.size),"Unsupported size for this widget")
        if("opacity" in a)check(unit(a.opacity),"Invalid opacity")
        if("crop" in a)check(Array.isArray(a.crop)&&a.crop.length===2&&a.crop.every(unit),"Crop needs normalized x and y")
        if("images" in a) {
            check(unique(a.images)&&a.images.length<=(k==="photo"?5:1),"Use one image per widget or up to five for photo")
            for(const file of a.images) {
                check(text(file,70)&&/^[A-Za-z0-9_-]{1,64}\.(jpg|jpeg|heic|png|webp)$/.test(file)&&files.includes(file),"Check Backgrounds")
                used.add(file)
            }
        }
    }
    check(used.size===files.length,"Do not include unused photos")
    return "Theme OK"
}
function run(args) {
    if(args[0]==="templates")return recipes(read(args[1])).map(c=>c.template).join(" ")
    if(args[0]==="fill-card")return fillTemplate(read(args[1]),args[2],args[3])
    if(args[0]==="catalog")return JSON.stringify(catalog())
    if(args[0]==="layout-request"){
        const p=read(args[1])
        check(p.version===2,"Use a current profile")
        let body={id:args[2],profile:args[3]}
        if(args[4]==="undo")body.undo=true
        else {
            body.layout=args[4]==="reset"?(p.layout||{}):read(args[4])
            inspectLayout(body.layout,p)
        }
        const json=JSON.stringify(body)
        check(json.length<64000,"Layout too large")
        return json
    }
    if(args[0]==="layout-inherit"){
        const r=read(args[1]),p=read(args[2])
        if(r.version===args[3]&&r.profile===args[4]&&r.layout&&r.layout.spec){
            inspectLayout(r.layout.spec,p)
            return JSON.stringify(r.layout.spec)
        }
        return ""
    }
    if(args[0]==="sky-choice"){
        const live=JSON.parse(args[1]), choice=args[2]
        check(live.elementVisible===true && live.clockCentered===true && live.onSelectedDesktop===true &&
            ["preview","ready"].includes(live.status) && typeof live.theme==="string",
            "Return to the selected desktop with the clock visible")
        check(skyNames.includes(choice) && Array.isArray(live.skyChoices) &&
            (choice==="auto" || live.skyChoices.includes(choice)),"Choose auto or one of the live skyChoices")
        return live.theme
    }
    if(args[0]==="sky-theme"){
        const look=args[1] ? read(args[1]) : {version:1,widgets:{}}
        check(skyNames.includes(args[2]),"Unknown wallpaper mark")
        look.motif=args[2]
        return JSON.stringify(look)
    }
    if(args[0]==="theme")return inspectTheme(read(args[1]),args.slice(2))
    if(args[0]==="scene"){
        let hints=[]
        try {
            ObjC.import("AppKit")
            const screen=$.NSScreen.screens.firstObject
            hints=landscape($.NSWorkspace.sharedWorkspace.desktopImageURLForScreen(screen))
        } catch(e){}
        return JSON.stringify({landscape:hints})
    }
    if(args[0]==="palette")return paletteFor(read(args[1]))
    if(args[0]==="make"){
        const base=args[2]?read(args[2]):null
        if(base && ["keep","mountain","image"].includes(args[3]))base.wallpaper=args[3]
        if(base && args[4])base.layout=JSON.parse(args[4])
        const plan=compose(read(args[1]),base)
        inspect(plan,(plan.cards||[]).map(f=>f.file))
        return JSON.stringify(plan,null,2)
    }
    if(args[0]==="summary"){
        const p=read(args[1])
        const creative=p.version===2 && p.mode==="gift" && ["all","widgets"].includes(args[3])
        return JSON.stringify({mode:p.mode,workspace:p.workspace||"merge",wallpaper:args[2]||p.wallpaper,chapters:p.chapters,tools:p.tools,
            ...(creative?{agentNote:"Host setup only. Use permitted memories or present needs to build and test a useful personal interaction. For a full desktop consider a wallpaper detail linked to that action. Templates are optional. Setup alone cannot verify that work."}:{}),
            cards:(p.cards||[]).map(c=>[c.file,c.size]),hasFolderPlan:!!p.folders,folderMode:p.autoFolders?"local":(p.folders||[]).length,fill:p.fill,organize:p.organize,hasNote:!!p.message,hasGoals:!!p.goals,action:p.action})
    }
    if(args[0]==="retain-goals"){
        const previous=read(args[1]), next=read(args[2])
        check(next.version===2 && next.chapters.some(c=>c==="widgets"||c==="surprise") &&
            next.words && next.words.length===4,"First prepare a new plan with four new keywords")
        check(Array.isArray(previous.goals) && previous.goals.length===3 && previous.goals.every(g=>
          keys(g,["title","target","count"]) && text(g.title,48) && Number.isInteger(g.target) && Number.isInteger(g.count) &&
          g.count>=0 && g.count<=g.target && g.target>=1 && g.target<=99999),"Previous goals are invalid")
        check(Array.isArray(previous.weeks) && previous.weeks.length===52 &&
             previous.weeks.every(n=>Number.isInteger(n)&&n>=0&&n<=3),"Previous weeks are invalid")
        return JSON.stringify({goals:previous.goals,words:next.words,focus:0,weeks:previous.weeks})
    }
    if(args[0]==="inherit"){
        const old=read(args[1]),p=read(args[2]),saved=read(args[3])
        if(p.goals && JSON.stringify(old.goals)!==JSON.stringify(p.goals)){
            saved.goals=p.goals.map(g=>{
                const match=saved.goals.find(old=>old.title===g.title)
                return {title:g.title,count:match?Math.min(match.count,g.target):g.count,target:g.target}
            })
        }
        if(p.words && JSON.stringify(old.words)!==JSON.stringify(p.words))saved.words=p.words
        return JSON.stringify(saved)
    }
    return inspect(read(args[0]),args.slice(1))
}
