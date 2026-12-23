// Appended to choose.js. Simulates answers, never opens a dialog.
function run() {
    let cases=0
    for(const en of [true,false]) {
        for(const first of [-1,0,1,2])for(const second of [-1,0,1])for(const third of [-1,0,1]){
            const answers=[first,second,third]
            let tone=false
            const result=interview((title,text,opts)=>{
                if(opts.length===4){tone=true;return 3}
                if(answers.length===3&&(opts.length!==3||opts.some(x=>!/[0-9]/.test(x))))throw Error("No cost information")
                return answers.shift()
            },en)
            if((first<0||second<0||(first!==0&&third<0))!==!result)throw Error("Cancel failed")
            if(answers.length!==(first<0?2:first===0||second<0?1:0))throw Error("Asked after cancellation")
            if(result && (tone!==(first===1) || tone && result.tone!=="night"))throw Error("Wrong tone")
            if(result && (result.mode!==["classic","create","gift"][first] ||
                result.wallpaper!==(first===0?"mountain":["keep","mountain"][second]) ||
                result.organize!==["later","review"][first===0?second:third]))throw Error("Choice mismatch")
            cases++
        }
        for (const tone of [-1,0,1,2,3]){
            const answers=[1,0,0,tone]
            const result=interview(()=>answers.shift(),en,"all")
            if(answers.length || (tone<0 ? result!==null : result.tone!==["auto","coast","sunrise","night"][tone]))
                throw Error("Mismatch in tone or cancel")
            cases++
        }
        const revisit=[2,1,0]
        const full=interview(()=>revisit.shift(),en,"all","keep")
        if(!full || full.wallpaper!=="mountain" || full.organize!=="later" || revisit.length)
            throw Error("Full setup should ask for a wallpaper again")
        cases++
        for(const scope of ["widgets","surprise"]) {
            const extra=interview(()=>{throw Error("Repeated established answer")},en,scope,"keep")
            if(!extra||extra.scope!==scope||extra.wallpaper!=="keep"||extra.organize)throw Error("Bad chapter")
            cases++
        }
    }
    return "PASS "+cases+" bilingual choice and cancellation cases"
}
