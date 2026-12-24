// Appended to choose.js. No dialog, permission prompts, window access or screenshots.
function run() {
    let count=0
    for (const en of [false,true]) for (const hasNative of [false,true]) {
        for (const mode of [0,1,2]) for (const wall of (mode===0?[2]:[0,1,2]))
            for (const place of (hasNative?[0,1,2]:[2])) {
                const expected=[mode].concat(mode===0?[]:[wall],hasNative?[place]:[])
                for(let cancel=-1;cancel<expected.length;cancel++) {
                    let n=0
                    const r=interview((title,copy,options)=>{
                        if(n>=expected.length || options.length!==3)throw Error("Extra interview step")
                        if(!n && (options.some(s=>!/\d/.test(s)) || !/mountain|山景/.test(copy)))throw Error("Missing budget or original style")
                        if(n && hasNative && n===expected.length-1 && !/recommended|推荐/.test(options[0]))throw Error("Missing default")
                        const i=n++
                        return cancel===i?-1:expected[i]
                    },en,"all","",hasNative)
                    if(cancel>=0){
                        if(r!==null || n!==cancel+1)throw Error("Cancel ignored")
                    } else if(n!==expected.length || r.mode!==["classic","create","gift"][mode]||
                        r.wallpaper!==["keep","image","mountain"][wall]||r.organize!=="later"||
                        r.workspace!==["merge","rearrange","new"][place] || "tone" in r)throw Error("Wrong setup")
                    count++
                }
            }
        for (const scope of ["folders","widgets","surprise"]) {
            const r=interview(()=>{throw Error("Repeated a settled choice")},en,scope,"image",hasNative,"merge")
            if(!r || r.workspace!=="merge" || r.wallpaper!=="image")throw Error("Lost prior chapter")
            count++
        }
    }
    return "PASS "+count+" bilingual route, wallpaper, native widget policy and cancellation cases"
}
