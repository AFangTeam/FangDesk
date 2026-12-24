# The clock and its surroundings

Follow this for every FangDesk2027 setup that includes the clock. Start with `motif:"auto"`. The Mac samples the visible crop of a local wallpaper. It returns a small list of compatible marks. An agent can make one choice from this list without seeing the photo.

![Six rendered clock details, showing a sun behind a peak, crescent, ripples, arc, stars and a fine glint](elements.jpg)

The grid uses the app’s drawing code at 20:27. The two night skies are illustrated test scenes. The other four are gallery test photographs. All six go through the same selection code with no preset labels. Available choices depend on the visible crop, image recognition and space for the clock.

## Rules shared by all agents

1. **One axis.** The colon belongs at half the primary display width, even with a side Dock. The host places the date, time, hover countdown and reveal. It may adjust height. A translucent backing appears on high-contrast crops where digits could disappear. Leave the upper center free of cards, artwork, duplicate clocks and captions. The time has priority over FangDesk2027 pins and restored side cards. Existing native widgets keep their positions. If the axis is occupied try a smaller centered mark. When none fits report the conflict and leave the original visible.
2. **One mark.** Choose only from `skyChoices` in the live receipt. Start with `skyRecommendation`. Use a quieter choice when the person prefers less detail. Do not upload a screenshot, paste an illustration over the wallpaper, hard-code coordinates or recolor the clock. If there is a face or a strong light, avoid adding another focal point.
3. **One useful click.** Choose the [action](AUTHORING.md) for the person independently of the mark. A ripple might record a swim or open tomorrow’s note. Keep the same action and four words if the mark changes. Use a side card for a custom interaction.
4. **One composition.** Use the wallpaper’s palette or a single coordinated tone. Keep card widths balanced across the two sides, with the 3–5 Finder folders below the center. Leave a slot empty when it adds no value. Limit a card to one accent and one primary action. Leave animation to the interaction or timer.

| Mark | Good context | Behavior |
|---|---|---|
| `sun` · 落日 | Original mountains, a reliable daylight ridge or open sky | Sinks behind a traced ridge. In open sky, shrinks and fades. |
| `moon` · 弦月 | Quiet night sky with no existing luminary detected | The crescent changes with the session. |
| `ripple` · 涟漪 | Water and enough calm space | A single drop approaches fine rings. |
| `arc` · 弧光 | Open, low-detail patches | One point travels along a thin arc. |
| `constellation` · 疏星 | Clear night with room for a few points | Light passes between stars. |
| `glint` · 微光 | Buildings, portraits, dense textures, uncertain or unavailable imagery | A fine divider. It recedes when it would cover a detected face. |
| `flight` · 归鸟 | Open daylight sky with no competing light source | A small flock is a candidate for `rest`. |
| `sprig` · 新芽 | A quiet patch in a forest scene | A branch can check today’s `habit`. |
| `sail` · 远帆 | Clear water, avoiding waterfalls and night | A sailboat can save a `reflection`. |
| `planet` · 星环 | Quiet dark sky with no visible moon or competing source | A ringed planet can start a short `rest`. |

![Four additional marks shown on illustrated test fields](marks.jpg)

These four illustrations use controlled scene hints to test the app’s drawing code. On the viewer’s Mac, only use live choices. A detected face, busy patch, city or competing light rules out these extra marks.

## Change the selection in the same preview

Use the [setup guide](AGENT_START.md) shorthand. `fd status` prints the receipt even when it exits nonzero during preview. For example, on a mountain photograph the app may return this subset.

```json
{"status":"preview","screenCenterX":735,"clockCenterX":735,"clockCentered":true,
 "skyChoices":["sun","arc","glint"],"skyRecommendation":"sun","motif":"sun","skyAdjusted":false}
```

If a subtler mark helps, `fd sky glint` requests a preview using the live theme, including its photos. `fd sky auto` restores the local recommendation. Wait for `theme` to match the returned ID before another edit. Check `motif`, `clockCentered` and the person’s actual click. The original mountain scene normally offers only its calibrated sun. When a choice is unavailable, keep the recommendation. Do not cycle through every option.

The viewer can also right-click the clock and open **壁纸元素** when there is a choice. Let them keep or cancel the preview. If composing a full [theme](THEMES.md), merge the chosen `motif` into the same file so a later style revision retains it. `skyAdjusted` indicates that the host overrode a conflicting preference or a legacy lateral offset. All displays use the same six marks. Historical stickers, line drawings and free placement never override the layout.
