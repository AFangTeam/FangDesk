// Local fallback for an agent without a native question tool. No file or network access.
function interview(ask,en,scope,existing) {
    scope=scope||"all"
    const routes=en?[
        "AFang's setup · low · ~3–8k tokens",
        "Co-design · medium · ~8–30k+ tokens",
        "Surprise me · high · ~12–40k+ tokens"
    ]:[
        "阿方同款 · 较低 · 约 3 千–8 千 Token",
        "一起设计 · 中等 · 约 8 千–3 万以上",
        "交给 Agent 惊喜 · 较高 · 约 1.2 万–4 万以上"
    ]
    const mode=scope==="all"?ask(en?"How much should your agent invent?":"你希望 Agent 自由发挥到什么程度？",
      en?"Use the original templates, design around one need together, or let your agent invent the tools and the New Year interaction. Rough budgets only. Setup and revisions cost tokens. Daily use is local.":
      "直接用同款，围绕一个需求一起做，或把工具和新年惊喜都交给 Agent。用量仅为估算，排错可能更多。平时使用不耗模型 Token。",routes):["folders","widgets","surprise"].indexOf(scope)
    if(mode<0||mode>=3)return null
    const wall=existing&&scope!=="all"?["keep","mountain"].indexOf(existing):ask(en?"Keep your wallpaper?":"要保留现在的壁纸吗？",
      en?"The app analyzes readable pictures locally. Mountains appear behind your icons until quit. Neither choice changes system settings.":
      "保留时在 Mac 上分析可读图片，按留白、主体和颜色来设计。选山景，退出应用即还原。两种选择都不改系统壁纸。",
      en?["Keep my wallpaper","Show AFang's mountains"]:["保留我的壁纸，让设计融进画面","显示阿方同款山景"])
    if(wall<0||wall>1)return null
    const result={scope:scope,mode:["classic","create","gift"][mode],wallpaper:["keep","mountain"][wall]}
    if(scope==="all"||scope==="folders") {
        const org=ask(en?"Review desktop organization?":"要让 Agent 帮你整理文件吗？",
          en?"Review uses local top-level file type counts and opens a private checklist on your Mac. Only selected files move after you confirm. Later leaves everything as it is.":
          "选预览，仅在本机统计桌面顶层文件类型，稍后展示分类清单。你勾选并确认后才会移动文件。选稍后，不读取桌面文件。",
          en?["Review before moving","Later, do not scan now"]:["先看分类清单，确认后再整理","稍后再说，现在不扫描"])
        if(org<0||org>1)return null
        result.organize=["review","later"][org]
    }
    return result
}
function run(argv) {
    const en=argv[0]==="en"
    const app=Application.currentApplication()
    app.includeStandardAdditions=true
    function ask(title,copy,items) {
        try {
            const answer=app.chooseFromList(items,{withTitle:"FangDesk",withPrompt:title+"\n\n"+copy,
                okButtonName:en?"Continue":"继续",cancelButtonName:en?"Cancel":"取消",
                multipleSelectionsAllowed:false,emptySelectionAllowed:false})
            return answer?items.indexOf(answer[0]):-1
        } catch(e){if(e.errorNumber===-128)return -1;throw e}
    }
    return JSON.stringify(interview(ask,en,argv[1]||"all",argv[2]||null)||{cancelled:true})
}
