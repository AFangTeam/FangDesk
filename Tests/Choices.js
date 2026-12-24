// Appended to choose.js. No dialog, permission prompts, window access or screenshots.
function run() {
    let count=0
    for (const en of [false,true]) for (const hasNative of [false,true]) {
        for (const mode of [0,1,2]) for (const wall of (mode===0?[2]:[0,1,2]))
            for (const place of (hasNative?[0,1,2]:[0])) {
                const expected=[mode].concat(mode===0?[]:[wall],hasNative?[place]:[])
                for(let cancel=-1;cancel<expected.length;cancel++) {
                    let n=0
                    const r=interview((title,copy,options)=>{
                        if(n>=expected.length || options.length!==3)throw Error("Extra interview step")
                        if(!n && (options.some(s=>!/\d/.test(s)) || !/mountain|山景/.test(copy)))throw Error("Missing budget or original style")
                        if(!n && (!/surprise|惊喜/.test(options[2]) || !/reference|参考/.test(copy)))throw Error("No creative choice")
                        if(n && hasNative && n===expected.length-1 && !/recommended|推荐/.test(options[0]))throw Error("Missing default")
                        const i=n++
                        return cancel===i?-1:expected[i]
                    },en,"all","",hasNative)
                    if(cancel>=0){
                        if(r!==null || n!==cancel+1)throw Error("Cancel ignored")
                    } else if(n!==expected.length || r.mode!==["classic","create","gift"][mode]||
                        r.wallpaper!==["keep","image","mountain"][wall]||r.organize!=="review"||
                        r.workspace!==["merge","rearrange","new"][place] || "tone" in r)throw Error("Wrong setup")
                    if(r && (mode===2
                        ? !/know about me|记忆/.test(r.agentBrief) || !/just a reference|只供参考/.test(r.agentBrief)
                        : "agentBrief" in r))throw Error("Creative handoff missing or on the wrong route")
                    count++
                }
            }
        for (const scope of ["folders","widgets","surprise"]) {
            const r=interview(()=>{throw Error("Repeated a settled choice")},en,scope,"image",hasNative,"merge")
            if(!r || "agentBrief" in r || r.workspace!=="merge" || r.wallpaper!=="image")throw Error("Lost prior chapter")
            count++
        }
    }
    for(const en of [false,true]) {
        for(const visible of [false,true]) {
            let answered=0, reads=0
            const r=interview(()=>{answered++;return 0},en,"all","",()=>{
                if(answered!==1)throw Error("Recheck should follow route choice")
                reads++
                return visible
            })
            if(reads!==1 || answered!==(visible?2:1) || r.workspace!=="merge")
                throw Error("Visibility change during setup")
            count++
        }
        const cancelled=interview(()=>-1,en,"all","",()=>{throw Error("Rechecked after cancellation")})
        if(cancelled!==null)throw Error("Cancellation must win")
        count++
    }
    const screen={width:1920,height:1080}
    const sample={bundle:"com.apple.notificationcenterui",layer:2,visible:true,alpha:1,number:99,
                  bounds:{X:9,Y:71,Width:360,Height:180}}
    const ghost=Object.assign({},sample,{visible:false,number:123})
    const other=Object.assign({},sample,{bundle:"another.host"})
    const uncertain=classifyGeometry([ghost,other],screen,true)
    const empty=classifyGeometry([other,{...ghost,alpha:0,layer:1}],screen)
    const hidden=classifyGeometry([{...ghost,alpha:0}],screen)
    if(hidden.nativeState!=="uncertain" || hidden.native.length)throw Error("Hidden Apple window counted as visible or absent")
    const visible=classifyGeometry([sample,ghost,other],screen)
    const ids=classifyGeometry([sample,ghost,other],screen,true)
    if(uncertain.nativeState!=="uncertain" || uncertain.native.length || uncertain.other.length!==1 ||
       empty.nativeState!=="none-detected" || visible.nativeState!=="visible" ||
       visible.native.length!==1 || visible.native[0].length!==4 || ids.native.length!==1 ||
       ids.native[0][4]!==99 || JSON.stringify([uncertain,visible,ids]).includes("123"))
        throw Error("A cached or hidden window must not be counted, disclosed or captured")
    if(checkedCropIDs(ids,visible)!=="99" || inspection(ids).windowSet!=="99")throw Error("Valid sample rejected")
    for(const x of [-360,1920,-1,1700]) {
        const view=classifyGeometry([{...sample,bounds:{...sample.bounds,X:x}}],screen,true)
        if(inspection(view).windowSet || view.native.length!==(x===-1||x===1700?1:0))
            throw Error("Cross-screen window entered capture or did not reserve the intersection")
    }
    for(const bad of [[0],[-1],[4.5],[77,77],Array.from({length:33},(_,i)=>i+1)]) {
        if(inspection({...visible,native:bad.map(n=>[9,71,360,180,n])}).windowSet)
            throw Error("Unexpected capture ID or count accepted")
    }
    for(const [wall,policy] of [["broken","merge"],["keep","invalid"]]) {
        let failed=false
        try{interview(()=>0,false,"widgets",wall,true,policy)}catch(e){failed=true}
        if(!failed)throw Error("Corrupt saved settings are not cancellation")
    }
    for(const changed of [empty,uncertain,{...visible,native:[]},{...visible,basis:[1440,900]},
        {...visible,native:[[10,71,360,180]]},{...visible,native:visible.native.concat(visible.native)}]) {
        let blocked=false
        try{checkedCropIDs(ids,changed)}catch(e){blocked=true}
        if(!blocked)throw Error("Capture would exceed approved bounds")
    }
    return "PASS "+count+" bilingual route, wallpaper, native widget policy and cancellation cases"
}
