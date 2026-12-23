// Agent fallback on Macs without a native Ask/Question tool.
// No files, downloads, wallpaper reads or account access.
function interview(ask, english) {
    const routes = english ? [
        "AFang's setup   ·   low   ·   3–8k tokens",
        "Create a new widget   ·   medium   ·   8–30k+",
        "A New Year surprise   ·   high   ·   12–40k+"
    ] : [
        "阿方同款　·　较低　·　约 3 千–8 千 Token",
        "全新组件　·　中等　·　约 8 千–3 万以上",
        "新年惊喜　·　较高　·　约 1.2 万–4 万以上"
    ];
    const choice = ask(
        english ? "1 / 2    What would you like your agent to make?" : "1 / 2　这次想让 Agent 为你做什么？",
        english ? "Choose the original, a new everyday tool, or an interactive gift inspired by a memory. Setup budgets are estimates, not bills. Daily use is local." :
            "直接用同款、做一个解决日常麻烦的工具，或把一段回忆变成会动的新年礼物。\n含配置的用量仅为预算示例，排错可能更多。日常运行不调用模型。", routes);
    if (choice < 0 || choice >= routes.length) return null;
    const walls = english ? ["Keep my current wallpaper", "Show AFang's mountains while running"] :
        ["保留现在的壁纸，自动匹配图案和位置", "显示阿方山景，退出后恢复原貌"];
    const second = ask(
        english ? "2 / 2    Which background?" : "2 / 2　要保留你现在的壁纸吗？",
        english ? "FangDesk can analyze a readable wallpaper locally. The mountain layer disappears on quit. Neither option changes system settings." :
            "保留时仅在 Mac 本机分析可读取的壁纸。山景放在图标下方，退出即消失。两种选择都不改系统壁纸设置。", walls);
    if (second < 0 || second >= walls.length) return null;
    return {version:1, mode:["classic","create","gift"][choice], wallpaper:["keep","mountain"][second]};
}

function run(argv) {
    const en=argv[0]==="en";
    const app=Application.currentApplication();
    app.includeStandardAdditions=true;
    function ask(title,copy,items) {
        try{
            const answer=app.chooseFromList(items,{withTitle:"FangDesk", withPrompt:title+"\n\n"+copy,
              okButtonName:en?"Continue":"继续",cancelButtonName:en?"Cancel":"取消",
              multipleSelectionsAllowed:false,emptySelectionAllowed:false});
            return answer ? items.indexOf(answer[0]) : -1;
        }catch(e){if(e.errorNumber===-128)return -1;throw e}
    }
    return JSON.stringify(interview(ask,en) || {cancelled:true});
}
