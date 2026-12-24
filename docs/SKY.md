# One detail in the wallpaper

The clock stays centered. The part you click can be somewhere else. Pick an action that will matter tomorrow, then look for a detail that belongs in the picture. A night commuter could tap the bright point in an aurora to see a later train. Someone who takes their camera everywhere might tap a paper plane to open [a letter](CARDS.md).

![Four local test renders showing an aurora behind a mountain, fireflies in the woods, birds near a treetop and a reflection below a sunset](immersive.jpg)

These are outputs of the desktop renderer at 20:27 with four [public photos](../NOTICE.md), the same focus action and automatic scene choice. No hand-placed coordinates or landscape tags. Recognition depends on the visible crop and macOS. These photos are only in the gallery.

## The short path

1. For a full personal design or the wallpaper chapter, choose a daily [action](AUTHORING.md) and four meaningful short words. Omit `motif` or use `"auto"`. Keep the design questions to the creative direction and wallpaper. If you already know what would matter to this person, try an original shape below.
2. The app reads a local wallpaper thumbnail, subject and scene hints on the Mac. It checks the safe area, the clock, the Finder row and occupied rectangles. It can place art off the clock axis. The art itself passes clicks through. A smaller control handles the bright point, leading bird, mast or other anchor. Hover for a hint or use the clock for the same action. Brief motion respects Reduce Motion. Time, tools and folders remain usable.
3. In the [setup guide](AGENT_START.md) check `fd status`. Prefer `skyRecommendation` when the preferred shape didn’t fit. Confirm the actual action. Never capture the screen without permission.

A picture with a large face, competing highlight, very busy pattern or little room can get a small glint or a quiet clock. A missing or unreadable wallpaper may limit the choices. The classic mountain keeps its calibrated sun. A recognized ridge can also mask the sun on a personal photograph. No solid rectangle is drawn behind the time. The host checks changes in the current wallpaper **file URL** about every ten seconds while on the selected desktop. A live wallpaper changing frames in the same file may not be detected.

## Draw something personal

Here is an excerpt of [one complete input](../Example/PaperPlane.json). It draws a folded paper plane and links it to a local WebKit letter. Three closed polygons model the folds. An open line becomes the wake.

```json
{
  "motif": "ink",
  "skyLines": [
    [[34,43],[73,5],[48,64],[34,43]],
    [[48,64],[73,5],[56,85],[48,64]],
    [[48,64],[48,96],[52,72],[48,64]],
    [[4,66],[14,74],[26,76],[42,70]]
  ],
  "action": "card",
  "target": "Letter.html"
}
```

![Paper plane on a waterfall desktop with a matching envelope on the right](paper-plane.jpg)

- `ink` fills closed paths in order and strokes open paths. To close a path repeat its first point at the end. `trace` uses the same coordinates as a constellation. An old `drawing` field is ignored. Use `skyLines` in the initial answers or in [Theme.json](THEMES.md) alongside `widgets`.
- Use 1–6 paths with 2–24 points each and at most 64 points total. Each point is `[x,y]` with finite values from 0 to 100. The visible drawing area is roughly 3.2 times wider than it is tall. The origin is top left. Include a point at least 4 units from each path’s first point. Put the detail to click close to the center. The host chooses scale, location and light or dark ink.
- Choose a motif the viewer would recognize from their own routine. Try a trail line, a favorite bridge or the silhouette of an instrument. Use an abstracted outline. Omit exact routes, addresses, faces, private words, logos and text boxes. An original drawing is optional. No executable artwork is loaded.
- The template name and the letter are separate from the shape. Keep the card on a side rail. A fallback preserves its click action. If the shape matters, check `artwork.customInk` or `artwork.customTrace` before claiming that it appeared.

## Choices in the app

| Scene | Candidates | What the person might do |
|---|---|---|
| Mountain or clear light | `sun`, `arc`, `flight` | Focus, then watch 2027 and four words appear. Take a short break with a flock of swifts. |
| Night sky | `aurora`, `meteor`, `moon`, `planet`, `constellation` | Open a note, check when to leave or start a timer. The aurora samples darker silhouettes to stay behind them. |
| Water and spray | `mistbow`, `tide`, `ripple`, `sail` | Mark a habit, count cups or leave a thought for tomorrow. The bow needs spray. A sunset reflection alone never suggests a boat. |
| Trees and blossoms | `fireflies`, `sprig`, `petals` | Find missing items before a walk or record a small step. |
| Open space | `ink`, `trace`, `glint` | Draw a personal gesture, connect a few stars or keep one quiet point. |

![Sun, crescent, mist rainbow, arc, constellation and glint](elements.jpg)

Two skies here are illustrations. The others are repository photographs. The [four controlled scenes](marks.jpg) use supplied test labels to exercise individual marks.

## Read the result

`fd status` reports `clockCentered`, `elementVisible`, `motif`, `skyChoices`, `skyAdjusted` and `artwork`. A visible `independent` mark has a separate `frame`, small `hit` region, `pointerPassThrough:true` on the illustration window and `backplate:false`. `ridge` uses the terrain mask. `inline` is a quieter fallback. Geometry is in screen points from the upper left. A focus view or reading session can hide the ordinary artwork. Never count an unavailable mark as visible.

For a requested change, use a current `skyChoices` value such as `fd sky glint`, or `fd sky auto` for the recommendation. Wait for `theme` to match the returned ID, then verify the result. Right-click the clock or the active part of the artwork for **壁纸元素** when choices exist. Keep or cancel the preview. Avoid multiple previews during setup. The viewer can continue using the clock if an individual mark is unavailable.
