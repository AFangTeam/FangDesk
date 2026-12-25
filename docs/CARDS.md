# Personal cards in a short configuration

Start with something the viewer finds difficult or cares about. Use only context they allow. One small interaction is enough. These four shortcuts in the [app](AGENT_START.md) are optional. For a different idea [make anything](FREE.md).

Put one of the objects below in the `cards` array of a `create` or `gift` input with `scope:"all"` or `scope:"widgets"`. Add `"side":"left"` or `"side":"right"` only if helpful. The [paper plane](../Example/PaperPlane.json) shows the entire flow in one file.

`fd fresh` or `fd prepare` takes the selected HTML from a checkout or the matching release tag, verifies its SHA-256, and fills in data locally. Only the preset filename goes into a download URL. It writes a normal HTML file in the new draft. You can still edit that file. There is no runtime network request, app rebuild or daily model call. A prior card with the same filename is preserved. Use a new profile for a replacement. Keep the draft and installed files private. The examples are fictional.

## A letter to open when the work is done

<p><img src="postcard.png" width="312" alt="Minimal dusk horizon letter before opening"> <img src="postcard-open.png" width="312" alt="A short note to a photographer about keeping a moment for themselves"></p>

```json
{"template":"Letter","data":{"title":"等你忙完了","lines":["拍了那么多次日落，","下一次，留几分钟给自己。","等天色暗下来再回去，","那几分钟不用拍给谁看。"]}}
```

[Letter.html](../Example/Letter.html) · 4×4. Write one small observation and a gentle invitation. Title up to 7 characters, 1–4 lines up to 13 characters each. Tap to open or close. The visible copy also folds after 35 seconds or when WebKit reports the page hidden. The personalized text remains in the local HTML file. This is a surprise, never a place for secrets.

## Leave on time

<img src="next-train.png" width="344" alt="Transit departure card showing the latest time to leave">

```json
{"template":"NextTrain","data":{"name":"海岸线","departures":["07:52","08:14","08:36","17:48","18:10","18:32"],"days":[1,2,3,4,5],"lead":18}}
```

[NextTrain.html](../Example/NextTrain.html) · 2×1. Subtract the walk and buffer from the next catchable departure. Tap to compare the following departure and return. Use a **known schedule only**. Omit this card if the route or timing is unknown. It uses the Mac’s local clock, a fixed list of 1–96 sorted unique 24-hour times, weekdays from Sunday 0 through Saturday 6, and a lead of 1–180 minutes. Name up to 7 characters. No delay or holiday feed. The packaged example is marked 示例.

## Remember what to bring

<img src="pack.png" width="344" alt="A packing list with two out of four items checked">

```json
{"template":"Pack","data":{"title":"出门之前","items":["钥匙","耳机","水壶","充电线"]}}
```

[Pack.html](../Example/Pack.html) · 2×1. Choose four specific objects, each up to 4 characters. Title up to 6. Tap an item to check or undo. Count or linked artwork emphasizes what is missing without checking anything. Check marks are saved by FangDesk and clear on the next local day. Outside the host, a browser preview only holds changes while the page is open.

## Find a time to call home

<img src="call-home-next.png" width="312" alt="A suggestion that fits both cities">

```json
{"template":"CallHome","data":{"minutes":20,"cities":[{"name":"伦敦","zone":"Europe/London","start":690,"end":840},{"name":"上海","zone":"Asia/Shanghai","start":1110,"end":1290}]}}
```

[CallHome.html](../Example/CallHome.html) · 4×4. Two time zones, two same-day windows in local minutes since midnight and a 1–90 minute call. The card estimates an overlap within 48 hours. It never calls anyone. Use known routines and short display names up to 5 characters.

## Link an action

For a full setup, add `"action":"card","target":"Letter.html"` at the top level. Substitute the selected filename, including case. The app sends the same `fangdeskactivate` event as a custom card. The app keeps your action when it picks a quieter shape. For a card alone, omit the action, target and sky fields. Test a tap, reversal and the next launch. For precise layout control or an original behavior see [authoring](AUTHORING.md).
