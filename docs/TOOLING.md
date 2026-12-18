# Development tooling

Set up 2026-12-18. Versions are pinned in `rokit.toml`; anyone running `rokit install`
in this folder gets the same ones.

## How the pieces fit

```
 Claude Code ──edits──▶ src/*.luau ──rojo serve──▶ Roblox Studio (Rojo plugin)
      │                     │                            ▲
      │                lune run scripts/check            │
      │          (format, lint, types, tests, build)     │
      └──────────── Studio MCP server (built into Studio) ┘
                    run Luau, playtest, read output, screenshot
```

- **Source of truth is the files in `src/`**, not the place file. Rojo syncs them into Studio.
- **Pure game logic** (damage, recoil maths, match rules) lives in `src/shared` with no Roblox
  APIs, so Lune can unit-test it outside Studio in about a second.
- **Anything that needs the engine** (physics, replication, UI) is tested inside Studio
  through the MCP server's playtest tools.

## Installed tools

| Tool | Version | Job | Talks to Studio? |
|---|---|---|---|
| Rokit | 1.2.0 | Installs and pins the tools below | No |
| Rojo | 7.8.0 | Syncs `src/` into Studio; builds `.rbxl` files | Yes, through its Studio plugin |
| StyLua | 2.7.0 | Formatter | No |
| Selene | 0.33.0 | Linter (Roblox standard library) | No |
| luau-lsp | 1.71.0 | Type checker | No |
| Lune | 0.11.2 | Runs Luau scripts and unit tests outside Studio | No |
| Roblox Studio MCP server | built into Studio | Lets Claude run Luau, start and stop playtests, read the console, take screenshots, edit scripts | Yes, directly |

All installed from the official GitHub releases. Rokit is in `%USERPROFILE%\.rokit\bin`
(added to the user PATH); the Rojo plugin is `RojoManagedPlugin.rbxm` in Studio's
Plugins folder.

## Daily commands (from the project root)

| Command | What it does |
|---|---|
| `lune run scripts/check` | Every automated check; must pass before a commit |
| `lune run tests/Movement.spec` | One test file |
| `lune run tests/run` | Unit tests only |
| `rojo serve` | Live-sync into Studio (then press Connect in the Rojo plugin) |
| `stylua src tests scripts` | Reformat |

## AI tool evaluation (GDD Part 11)

What each tool can actually do, as of December 2026. "Direct" means it changes the
running Studio session; "files only" means it produces code or assets someone imports.

| Tool | Role here | Studio access | Cost | Verdict |
|---|---|---|---|---|
| Claude Code | Main developer: writes code, runs checks, drives Studio through MCP | Direct (via the Studio MCP server) | Your existing plan | **Primary** |
| Roblox Studio MCP server | Bridge between Claude and Studio. Tools include `execute_luau`, `start_stop_play`, `get_console_output`, `screen_capture`, `multi_edit`, `character_navigation` | Direct | Free | **Used** |
| Roblox Assistant | Built into Studio; planning mode, playtesting agent (beta), mesh generation | Direct | Free; screenshots need your own API key | **Secondary**, for quick in-Studio asks |
| Studio generation tools (`generate_mesh`, `generate_material`, `generate_animation`) | Placeholder props, materials and animations during grey-box | Direct (exposed through MCP) | Not checked | **Trial in M2**; quality not yet judged |
| Cursor | Alternative editor with AI | Files only (or the same MCP server) | Not checked | Installed on this PC, not needed |
| VS Code + luau-lsp extension | Reading and hand-editing code with type hints | Files only | Free | **Optional** for you |
| Blender | Final weapon and map models (M4) | Files only (export `.fbx` → import) | Free | **Deferred** to M4 |
| AI 3D model services (e.g. Meshy) | Possible prop source for M4 | Files only | Not checked | Not evaluated yet; licence terms must be checked first |
| AI sound generation | Weapon and ambience audio | Files only | Not checked | Not evaluated yet; licence terms must be checked first |

Limits to know:
- The MCP server only works while Studio is open on this PC, and only after you turn it on
  (below). Claude can read and change **any place you can open in Studio**, so only connect
  clients you trust.
- No AI tool here makes production-quality weapon models, animations or sound on its own.
  Those still need an artist or licensed packs in M4; the grey-box phase doesn't need them.
- All of `src/` is type-checked against `types/roblox.d.luau` (luau-lsp 1.71.0's definitions
  for game scripts). Re-download that file when luau-lsp is upgraded.
- Built-in server-side rewind hit detection is not in Roblox yet, so we write it (GDD, Weapons).

Sources: [Roblox Studio MCP docs](https://create.roblox.com/docs/studio/mcp),
[Studio MCP updates, Feb 2026](https://devforum.roblox.com/t/studio-mcp-server-updates-and-external-llm-support-for-assistant/4415631),
[Roblox Studio going agentic, Apr 2026](https://about.roblox.com/newsroom/2026/04/roblox-studio-going-agentic),
[Rojo releases](https://github.com/rojo-rbx/rojo/releases), [Rokit releases](https://github.com/rojo-rbx/rokit/releases).

## One-time steps only you can do

1. **Turn on the MCP server.** In Studio: open Assistant → `…` → Manage MCP Servers →
   turn on *Enable Studio as MCP server*. This creates `%LOCALAPPDATA%\Roblox\mcp.bat`,
   which `.mcp.json` in this folder points at.
2. **Approve it in Claude.** Start a new Claude Code session in this folder and approve the
   `Roblox_Studio` server when asked.
3. **Connect Rojo.** Run `rojo serve` here, then in Studio click the Rojo plugin → Connect.
