// Appended to plan.js. Only the public sample photos, never a user's wallpaper.
function run(argv) {
    const results=argv.map(name=>landscape($.NSURL.fileURLWithPath(name)))
    const distinct=new Set(results.flat())
    if(results.some(tags=>tags.length>4 || tags.some(word=>!/^[a-z_]+$/.test(word))) ||
       landscape($.NSURL.URLWithString("https://example.org/photo.jpg")).length!==0)
        throw Error("Scene hints must be a short list of safe local nouns")
    return "PASS bounded landscape hints · "+results.length+" examples · "+distinct.size+" distinct hints (empty is allowed on unsupported systems)"
}
