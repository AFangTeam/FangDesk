// Appended to choose.js. Simulates answers, never opens a dialog.
function run() {
    let cases=0
    for(const en of [true,false]) {
        for(const first of [-1,0,1,2])for(const second of [-1,0,1])for(const third of [-1,0,1]){
            const answers=[first,second,third]
            const result=interview((title,text,opts)=>{
                if(answers.length===3&&(opts.length!==3||opts.some(x=>!/[0-9]/.test(x))))throw Error("No cost information")
                return answers.shift()
            },en)
            if((first<0||second<0||third<0)!==!result)throw Error("Cancel failed")
            if(answers.length!==(first<0?2:second<0?1:0))throw Error("Asked after cancellation")
            if(result && (result.mode!==["classic","create","gift"][first] ||
                result.wallpaper!==["keep","mountain"][second] ||
                result.organize!==["review","later"][third]))throw Error("Choice mismatch")
            cases++
        }
        const revisit=[2,1,1]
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
