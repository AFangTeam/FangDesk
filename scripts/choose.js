// Local fallback for an agent without a native question tool. No file or network access.
function interview(ask,en,scope,existing) {
    scope=scope||"all"
    const routes=en?[
        "AFang's complete mountain desktop · low · ~3–8k tokens",
        "Restyle native widgets · medium · ~5–15k+ tokens",
        "Agent originals · high · ~12–40k+ tokens"
    ]:[
        "阿方同款 · 山景整套 · 较低 · 约 3 千–8 千 Token",
        "按我的桌面改造原生卡片 · 中等 · 约 5 千–1.5 万以上",
        "让 Agent 自由创作 · 较高 · 约 1.2 万–4 万以上"
    ]
    const mode=scope==="all"?ask(en?"Which desktop would you like?":"你想要哪一种桌面？",
      en?"Use AFang's full set, match one preview to your wallpaper and habits, or invent useful tools and a personal surprise. Estimates only. Daily use is local.":
      "同款直接用山景和原版卡片。改造会按你的壁纸和习惯给一版预览。自由创作会设计新工具和新年互动。用量仅为估算，日常使用不耗模型 Token。",routes):["folders","widgets","surprise"].indexOf(scope)
    if(mode<0||mode>=3)return null
    const wall=scope==="all"&&mode===0?1:existing&&scope!=="all"?["keep","mountain"].indexOf(existing):ask(en?"Keep your wallpaper?":"要保留现在的壁纸吗？",
      en?"A readable wallpaper becomes a local still on a separate regular desktop. Neither option changes system settings.":
      "保留时在本机读取壁纸静帧，按留白、主体和颜色来设计。两种选择都只在选定的普通桌面显示，不改系统壁纸。",
      en?["Keep my wallpaper","Show AFang's mountains"]:["保留我的壁纸，让设计融进画面","显示阿方同款山景"])
    if(wall<0||wall>1)return null
    const result={scope:scope,mode:["classic","create","gift"][mode],wallpaper:["keep","mountain"][wall]}
    if(scope==="all"||scope==="folders") {
        const org=ask(en?"How should the four categories work?":"桌面下方的四个分类，怎样使用？",
          en?"Visual only leaves all originals in place. Review allows type counts and a local checklist. Only files you select and confirm can move. Moving may affect project links or iCloud.":
          "建议只分组，点开可查看原件，文件路径不变。选实际整理，允许统计类型并在本机列出清单，勾选确认后才移动，可能影响工程和 iCloud。",
          en?["Visual only, no scan now","Review real moves"]:["只分组，保留原位置（推荐）","查看清单，自己确认要移动的散文件"])
        if(org<0||org>1)return null
        result.organize=["later","review"][org]
    }
    if(mode===1 && (scope==="all" || scope==="widgets" && !existing)) {
        const shade=ask(en?"One color direction for the preview?":"预览想要什么颜色？",
          en?"Your agent can adjust individual widgets after you see them. Choose the first option for automatic wallpaper colors.":
          "先出一版，之后直接告诉 Agent 想改哪一张。选第一项，就跟随壁纸的颜色。",
          en?["Match wallpaper","Cool coast","Warm sunrise","Night sky"]:["跟随壁纸","清凉海岸","日出暖色","暮色星空"])
        if (shade<0||shade>3)return null
        result.tone=["auto","coast","sunrise","night"][shade]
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
