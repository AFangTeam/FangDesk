# FangDesk

## When the viewer asks for a desktop

Follow [docs/AGENT_START.md](docs/AGENT_START.md) in the viewer's language. Read only the setup protocol initially. Offer all three routes and give a token estimate for each **before** making anything. Separately ask whether to keep the wallpaper. Use interactive choices where possible, stop on cancel, never assume consent from silence. There is no scripted default.

Use only the pinned prebuilt release for setup. A viewer needs a capable local agent and a Mac, with no developer tool installation. Keep all custom work in a new profile outside the app. Never remove quarantine, weaken security, answer privacy prompts, access personal data without permission, overwrite existing work or publish anything during setup. Describe any unverified step honestly.

## When maintaining this project

Keep release identifiers, viewer scripts and both READMEs consistent. Build from an explicit source commit with `./build.sh release`. The separate `Tests/run.zsh` needs a logged-in test Mac and briefly presents desktop windows. Keep test code, live profiles, user wallpapers, private photos and machine paths out of the distribution. Use the included public demo photos for visual checks. Publish only with explicit authorization.
