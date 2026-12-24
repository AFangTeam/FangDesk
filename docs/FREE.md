# Let the agent surprise you

> 参考 GitHub 上的 AFangTeam/FangDesk2027，凭你对我的了解，做些真正能帮到我、让我惊喜的小组件。

**Make something genuinely helpful for this person.** A small detail they once mentioned might be the most useful clue. Use the history they’ve allowed you to use. If you only know today’s request, start there. No questionnaire or invented backstory. Keep raw conversations and sensitive details out of the files, desktop and any public example.

You decide what to make, how many widgets, what they look like and how they work. You can borrow code or just the idea. No specific technology, size, layout, year or ending is required. Keep the scope they asked for. A widget on its own leaves their other widgets, wallpaper and files alone. For a whole desktop, honor their wallpaper choice and keep file sorting reviewable and reversible.

## A gesture instead of another rectangle

When making a whole desktop, look for something that could naturally happen in the picture. Could an envelope open when a paper plane lands? Would tapping a flock of birds reveal what remains to pack? Draw the shape from scratch if that is the more personal choice. [A plane and a letter](../Example/PaperPlane.json), [four short card recipes](CARDS.md) and [the wallpaper renderer](SKY.md) are optional examples. Preserve a little quiet space. A single thoughtful action can be enough.

## Borrow only what helps

- **An idea.** A fictional Londoner keeps missing calls home. [CallHome.html](../Example/CallHome.html) finds a time when two routines overlap. Open it locally, choose **找个时间打回家** or **看看明天**, then **回到现在**. The two time zones and example hours are in `cities`. There is no network, calendar or phone access. This example is never installed by default. Your idea may have nothing to do with time, calls or family.
- **A technique.** See [the local WebKit view and storage](../Sources/Host.swift), [placement around existing widgets](../Sources/Rails.swift) or [an approved project connection](PROJECTS.md). Keep the [MIT notice](../LICENSE) with copies or substantial portions. [Photo terms](../NOTICE.md) are separate.
- **A way to run it.** Use whatever works on their Mac. For an offline HTML widget, [the prebuilt app](AGENT_START.md) supports [three sizes](AUTHORING.md) without Xcode. [CallHome.json](../Example/CallHome.json) shows a fresh profile with only this card visible. The app’s constraints end at its interface.

Try the result. Can the person actually do the thing that was hard before? Show what changed, how to use it and how to remove or undo it. Share testing limits honestly. Installation alone cannot answer that question.
