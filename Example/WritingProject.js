// Small opt-in project demonstrating the other end of a FangDesk port.
// Runs once. No background service, remote calls, shell or dynamic actions.
ObjC.import("Foundation")
function run(args) {
    const fm=$.NSFileManager.defaultManager
    const parts=["Library","Application Support","FangDesk","Series6","Ports","writing-demo"]
    let base=ObjC.unwrap($.NSHomeDirectory())
    const join=(a,b)=>ObjC.unwrap($(a).stringByAppendingPathComponent(b))
    function safe(path,kind) {
        const a=fm.attributesOfItemAtPathError(path,null)
        if(!a || ObjC.unwrap(a.objectForKey($.NSFileType))!==(kind==="folder"?"NSFileTypeDirectory":"NSFileTypeRegular"))
            throw Error("Unexpected item in project port")
        if(kind==="file" && Number(ObjC.unwrap(a.objectForKey($.NSFileSize)))>16384)throw Error("Project file too large")
    }
    function ensure(path){
        if(!fm.fileExistsAtPath(path) && !fm.createDirectoryAtPathWithIntermediateDirectoriesAttributesError(path,false,$.NSDictionary.dictionary,null))
            throw Error("Port directory not available")
        safe(path,"folder")
    }
    function read(path){
        safe(path,"file")
        return JSON.parse(ObjC.unwrap($.NSString.stringWithContentsOfFileEncodingError(path,$.NSUTF8StringEncoding,null)))
    }
    function write(path,value){
        if(fm.fileExistsAtPath(path))safe(path,"file")
        if(!$(JSON.stringify(value)).writeToFileAtomicallyEncodingError(path,true,$.NSUTF8StringEncoding,null))throw Error("Could not persist local state")
    }
    if(!["prepare","consume"].includes(args[0]))throw Error("Choose prepare or consume")
    parts.forEach(part=>{base=join(base,part);ensure(base)})
    const inbox=join(base,"Requests"),out=join(base,"Replies")
    ensure(inbox);ensure(out)
    const statePath=join(base,"state.json")
    const now=()=>Math.floor(Date.now()/1000)
    const state=fm.fileExistsAtPath(statePath)?read(statePath):
      {version:1,actions:["finish-step"],updated:0,value:{title:"新年写作计划",goal:8,count:0},lastRequest:"",handled:[]}
    if(state.version!==1||!Array.isArray(state.handled)||!Number.isInteger(state.value.count))throw Error("Unexpected demo state")
    // Only one consumer per project. The existing project owns its state and permissions.
    if(args[0]==="consume"){
        const queue=ObjC.deepUnwrap(fm.contentsOfDirectoryAtPathError(inbox,null))
        for(const leaf of queue) {
            if(!/^[A-F0-9]{8}-(?:[A-F0-9]{4}-){3}[A-F0-9]{12}\.json$/.test(leaf))continue
            const replyPath=join(out,leaf)
            if(fm.fileExistsAtPath(replyPath))continue
            const ticket=read(join(inbox,leaf))
            if(ticket.version!==1||ticket.id+".json"!==leaf||ticket.action!=="finish-step")continue
            if(!Number.isInteger(ticket.expires)||ticket.expires<now()||ticket.expires>now()+30)continue
            if(!state.handled.includes(ticket.id) && state.value.count<state.value.goal) {
                state.value.count++
                state.handled=state.handled.concat(ticket.id).slice(-16)
                state.lastRequest=ticket.id
                state.updated=now()
                write(statePath,state)
            }
            write(replyPath,{version:1,id:ticket.id,action:"finish-step",ok:state.handled.includes(ticket.id)})
        }
    }
    state.updated=now()
    write(statePath,state)
    return "Writing demo · "+state.value.count+" / "+state.value.goal
}
