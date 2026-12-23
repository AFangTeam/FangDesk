// Validates a local draft without evaluating its HTML. Never prints personal text.
ObjC.import("Foundation");
function inspect(plan, count) {
    const check=(ok, message)=>{if(!ok)throw Error(message)};
    const word=(s,n)=>typeof s==="string" && s.trim().length>0 &&
        Array.from(s).length<=n && !/[\x00-\x1f\x7f-\x9f]/.test(s);
    check(plan && plan.version===1,"version must be 1");
    check(Object.keys(plan).every(k=>["version","mode","wallpaper","motif","caption","message","words","minutes","colors","goals","placement","drawing"].includes(k)),"Unknown setup field");
    check(["classic","create","gift"].includes(plan.mode),"Choose an explicit mode");
    check(["keep","mountain"].includes(plan.wallpaper),"Choose keep or mountain");
    check(Number.isInteger(count) && count>=0 && count<=8 && (plan.mode!=="create" || count>0),"create needs 1–8 HTML cards");
    if ("motif" in plan) check(["auto","sun","moon","lantern","kite","constellation","drawing"].includes(plan.motif),"Unknown motif");
    if ("caption" in plan) check(word(plan.caption,16),"caption must be 1–16 characters");
    if ("minutes" in plan) check([5,15,25,45,60,90].includes(plan.minutes),"Unsupported duration");
    if ("colors" in plan) check(Array.isArray(plan.colors) && plan.colors.length===2 &&
        plan.colors.every(s=>typeof s==="string" && /^#[0-9a-fA-F]{6}$/.test(s)),"colors needs two hex colors");
    if ("message" in plan || plan.mode==="gift") check(word(plan.message,28),"Write a personal 1–28 character message");
    if ("words" in plan || plan.mode==="gift") check(Array.isArray(plan.words) && plan.words.length===4 &&
        plan.words.every(s=>word(s,4)),"Provide four short words, 1–4 characters each");
    if ("goals" in plan) check(Array.isArray(plan.goals) && plan.goals.length===3 && plan.goals.every(g=>
        g && word(g.title,20) && Number.isInteger(g.count) && Number.isInteger(g.target) &&
        g.count>=0 && g.target>0 && g.count<=g.target && g.target<100000),"Expected three valid goals");
    if ("placement" in plan) check(Array.isArray(plan.placement) && plan.placement.length===2 &&
        plan.placement.every(Number.isFinite) && plan.placement[0]>=0.33 && plan.placement[0]<=0.67 &&
        plan.placement[1]>=0.30 && plan.placement[1]<=0.48,"Placement outside upper center");
    if ("drawing" in plan || plan.motif==="drawing") check(plan.motif==="drawing" && Array.isArray(plan.drawing) &&
        plan.drawing.length>=1 && plan.drawing.length<=16 && plan.drawing.every(line=>
        Array.isArray(line) && line.length>=2 && line.length<=60 && line.every(p=>
        Array.isArray(p) && p.length===2 && p.every(v=>Number.isFinite(v)&&v>=0&&v<=100))),"Invalid motif strokes");
    return [plan.mode,plan.wallpaper,count].join(" ");
}
function run(args) {
    const data=$.NSData.dataWithContentsOfFile(args[0]);
    if(!data || data.length>65536)throw Error("Invalid file");
    const json=ObjC.unwrap($.NSString.alloc.initWithDataEncoding(data,$.NSUTF8StringEncoding));
    return inspect(JSON.parse(json),Number(args[1]));
}
