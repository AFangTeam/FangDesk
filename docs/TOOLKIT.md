# Build a personal desktop with the prebuilt app

These are the app’s built-ins. [Free creation](FREE.md) can use any of them or work independently.

Use [the setup guide](AGENT_START.md) for the interview and pinned download. The viewer chooses creative freedom and, when needed, wallpaper. The agent proposes the rest from permitted context. Run `fd catalog` for keys, sizes, related actions and scene hints without inspecting a desktop.

## Let the Mac decide how many folders

Prefer this when you know someone's language but lack a detailed inventory. Add the following to their answers, keeping the chosen route. Omit `folders`. The installer enables `autoFolders`. Empty memory is fine. You can omit `categoryNames` as well.

```json
{
  "categoryNames": {
    "projects": "正在打样",
    "images": "旅途底片",
    "documents": "文案与脚本",
    "admin": "合作往来"
  }
}
```

FangDesk2027 chooses three to five groups. A folder counts as one project or collection, independent of the number of files inside. For unclear names it samples only immediate file suffixes in up to 48 directories, at most 50 directory entries each. A hint needs at least two files and a two-thirds majority of sampled suffixes. There is no recursion. The smallest related groups merge first. Give a suitable broad name when two related types will share a label.

| Roles that may share a destination | Examples |
|---|---|
| `media` and `audio` | Video exports and field recordings |
| `images` and `captures` | Photos, illustrations and screenshots |
| `documents` and `admin` | Drafts, papers, invoices and contracts |
| `archives` and `other` | Compressed files and general material |
| `projects` | Whole projects, source files and design files |

## Choose explicit folders when the workflow is clear

Provide `folders` instead of `categoryNames`. Each entry accepts `name`, `symbol`, `groups` and optional `keywords` or `extensions`. A group can belong to only one folder. Assign all nine groups when possible. Keywords match the top-level name, longest first. File extension overrides come next, then the group, then an explicit `other`. Without group rules, older four-folder plans keep their positional fallback. When there are three unlabelled groups, pictures and video share the first. Use lowercase extensions without dots. Avoid ambiguous keywords and duplicates.

| Example answers | Physical categories | Choices to adapt |
|---|---|---|
| [Local grouping](../Example/Adaptive.json) | 3–5 | Supply personal language, let the desktop mix decide |
| [Writer](../Example/Writer.json) | 3 | Separate work in progress, visual references and administration |
| [Classic](../Example/Classic.json) | 4 | Retain the familiar mountain layout |
| [Photographer](../Example/Photographer.json) | 5 | Separate originals, edits, visual references, client paperwork and backups |

An existing journal keeps the actual directories and recovery history stable. Another run can collect new items. Finish recovery before changing an existing directory set. Never delete a journal or rename a category on the viewer’s behalf. If the viewer only wants an appearance change, leave the physical setup alone.

## Choose action first and appearance second

`tools` are requested first. `fill` ranks optional tools, including `photo`. The host adds up to four optional cards in the top three side rows when space and balance permit. It can pair two half-width cards. A center conflict, a Finder row or an existing widget has priority. A named `layout.omit` or a viewer’s hidden tool stays out. Omitting `fill` uses the route’s defaults. `"fill":[]` leaves open slots alone. `wishes` is the separate annual card.

```json
{
  "tools": ["resume", "calendar", "photo"],
  "fill": ["habit", "rest", "palette"],
  "habit": "每天拍一张",
  "action": "habit",
  "motif": "auto"
}
```

Use the action and motif only with the surprise chapter. Use tools and fill only with widgets. The six new cards below each support `1x1` and `2x1`. Adapt their colors and patterns with [Theme.json](THEMES.md). The host handles persistence, date changes and layout.

![Six daily actions with test data](utilities.jpg)

| Tool | Use it for | Click |
|---|---|---|
| `resume` | Long-running work | Save the next step or open prior notes. Pairs with `reflection` |
| `water` | A daily counter | Add one cup. Right-click to subtract |
| `habit` | One repeatable activity | Toggle today. Set `habit` to a short title |
| `palette` | Design or visual work | Copy the hex value of a desktop theme swatch |
| `rest` | Long screen sessions | Start or end a 60-second break |
| `milestone` | A date the viewer cares about | Edit title and day. Defaults to Saturday |

A known date can use `"milestone":{"title":"第一次展览","date":"2027-04-10"}`. Avoid invented dates. Retain `hour`, `year`, `calendar` or `photo` when they already fit. Use [HTML or approved integrations](AUTHORING.md) for a missing behavior. If you use the clock chapter, choose a [compatible detail in the picture](SKY.md) and keep the clock centered.

## Personal interactions

Ask what a tap would do for this person. When the answer is clear, pair a useful action with an appropriate part of the wallpaper. A train departure can live on a side card with birds as the way to compare the next departure. A small paper plane can open a letter. Check [short recipes](CARDS.md) and [the 18 visual choices](SKY.md). The host also accepts original numeric paths. Keep an unhelpful slot empty.

## Photos and leftovers

Include `photo` in `tools` or `fill` when personal images suit the viewer. Leave theme images unset. Desktop photo discovery starts off in every route, including a folders-only first chapter. Only the viewer may open the preview in the local move checklist. It samples the checked loose files and the first level of checked folders. New photos start unchecked. The viewer picks individual images and confirms them with the moves. If no image is chosen the next suitable tool can fill the slot.

The host samples at most 120 entries per folder and 600 across folders, tries 24 likely images and previews up to five distinct pictures. Name filters can miss sensitive pictures. The host reads no system photo library. Do not request a screenshot or send pictures, file names or identifiers to the model.

Only approved pictures that actually moved are eligible. The Mac saves local references and content digests. At reload, the host verifies each file’s identity and bytes. Changed or unavailable images are skipped and the menu reports a count. New pictures never enter the album by themselves. Leaving the preview closed keeps the previous selection. Use the menu to stop desktop photos or add an image manually, including one moved in an earlier version. Manual replacements and explicit theme art take priority.

Verify the [receipt](TESTING.md). Report both how many folders were grouped and what remains. Protected files, a viewer exclusion or another Finder icon prevent a clean result. Never hide an icon or relax a safety check to reach the target.
