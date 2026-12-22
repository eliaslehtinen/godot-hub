# godothub: implementation plan

## Goal

A Godot version manager for Linux x86_64, written in GDScript as a Godot 4 project. It downloads, lists, launches and removes Godot versions. This plan covers the CLI. A GUI will be added later on top of the same services.

This is a rewrite. The previous scripts are in `old/` (ignored by Godot through `.gdignore`) and are for reference only.

## Instructions for the AI assistant

- Do not write code. Review my code against the plan and explain any problems.
- Do not add features from later phases or from "Out of scope".
- Use static typing everywhere, and `##` doc comments on public functions.
- This is a learning project: prefer simple, readable code, and briefly explain non-obvious choices.
- Reuse code from `old/` where the phase says so.
- If a Godot API is uncertain, say so instead of guessing.

## Architecture rules

1. Dependencies go one way: CLI/GUI -> services -> core. Services never reference the CLI or GUI.
2. The only autoloads are `Http` and `Hub`, loaded in that order. An autoload script must not have a `class_name` equal to its autoload name.
3. No network access at startup. Only commands that need the catalog may refresh it.
4. Use `await` for async work, not chains of signal callbacks.
5. The disk is the source of truth for installed versions. Never store installed flags elsewhere.
6. Services do not print. They return errors, and the CLI displays them.
7. Fallible functions return an empty `String` on success or an error message on failure. Functions that return an object return `null` when nothing is found.

## File structure

```
main.tscn / main.gd         Main scene: chooses CLI or GUI mode
hub.gd                      Autoload "Hub": creates and holds the services
core/paths.gd               class_name Paths
core/release_tag.gd         class_name ReleaseTag
core/assets.gd              class_name Assets
core/installed_version.gd   class_name InstalledVersion
services/http.gd            Autoload "Http"
services/catalog.gd         class_name Catalog
services/version_store.gd   class_name VersionStore
services/installer.gd       class_name Installer
services/launcher.gd        class_name Launcher
cli/cli.gd                  class_name Cli
old/                        Previous implementation (.gdignore)
```

Everything except `main.gd`, `hub.gd` and `http.gd` extends `RefCounted`.

## Data on disk

```
user://versions/<tag>/             An installed version
user://versions/<tag>/meta.cfg     Its metadata
user://versions/<tag>.partial/     An install in progress
user://cache/catalog.json          Cached remote releases
```

`meta.cfg` (ConfigFile), section `[version]`:

- `tag`: for example `4.8-stable`
- `binary`: path relative to the version folder
- `installed_at`: Unix timestamp

`catalog.json`:

- `updated_at`: Unix timestamp
- `releases`: array of `{ tag, asset_name, download_url, size }`

## Components

### Paths
Constants and static helpers for every path above, plus `globalize(path)`. No other script hard-codes a `user://` path.

### ReleaseTag
- Typed fields: major, minor, patch, subpatch, status, status number.
- Status order: dev < alpha < beta < rc < stable.
- Static `parse(text)` returns a `ReleaseTag`, or `null` if the text is invalid. It must match the whole string, so input such as `../../x` is rejected.
- `is_less_than(other) -> bool`, usable with `Array.sort_custom()`.
- Override `_to_string()` to return the original tag.
- Must handle multi-digit numbers (`4.10` > `4.9`, `10.0` > `4.8`).

### Assets
Selects the Linux x86_64 zip from a release's asset names. The only place with file name patterns:

- Godot 4: `^Godot_v.+_linux\.x86_64\.zip$`
- Godot 3: `^Godot_v.+_x11\.64\.zip$`

### InstalledVersion
Representation of an installed versions metadata.
- `tag: String` - The release tag string
- `binary: String` - Absolute path to the Godot executable
- `installed_at: float` - Unix timestamp

### Http
Extends `Node`, because `HTTPRequest` must be in the scene tree.

- A fetch function that returns the result, response code, headers and body.
- A download function that saves to a file.
- Each call creates its own `HTTPRequest`, awaits `request_completed`, then frees the node.
- If `request()` returns an error, return a failure immediately. Do not await, because the signal will never fire.
- Set a 30 second timeout on API requests. Do not use a short timeout for downloads, because it limits the whole transfer.
- Send the GitHub API headers on API requests only.

### Catalog
- `load_cache()`, `is_stale()` (older than 6 hours), `refresh()`, `list(...)`, `find(tag)`.
- Source: `https://api.github.com/repos/godotengine/godot-builds/releases?per_page=100`. Follow the `Link` header to later pages.
- Use `tag_name`, not `name`. Skip tags that do not parse and releases with no matching asset.
- `refresh()` builds a new list and replaces the old one only after every page succeeds. On failure, the old list and cache stay unchanged.

### VersionStore
- `list()`: installed versions, newest first. A version is installed if its folder has a valid `meta.cfg`. Ignore `.partial` folders.
- `find(tag)`: returns an InstalledVersion object or null if metadata isn't valid, `is_installed(tag)`, `write_metadata(folder, tag, binary)`.
- `remove(tag)`: moves the version folder to the trash. It must also work on a version folder that has no `meta.cfg`.

### Installer
`install(release)` is one async function:

1. Fail if the version is already installed. If the folder exists without a valid `meta.cfg`, fail and suggest running `uninstall` first.
2. Delete any leftover `.partial` folder, then create a new one.
3. Download the zip into it.
4. Extract it, checking every open and write. Close the reader.
5. Delete the zip and check that the binary exists (the zip name without `.zip`).
6. Make the binary executable.
7. Write `meta.cfg`.
8. Rename the `.partial` folder to the final name.

If any step fails, delete the `.partial` folder and return an error.

### Launcher
- Reads the binary path from the version's metadata and checks that the file exists.
- Starts it with `OS.create_process()` and an absolute path. A result of `-1` is an error.
- If no Godot arguments are given, pass `--project-manager`. Without arguments, Godot runs any `project.godot` in the current directory, which could be godothub itself.

### Hub
Creates the services and passes in their dependencies. No other startup work except creating missing folders.

### Main and CLI
- `main.gd` uses CLI mode if there are user arguments or the display server is `headless`. Otherwise it shows a placeholder GUI.
- `Cli.run(args)` is async and returns an exit code. `main.gd` awaits it, then calls `get_tree().quit(code)` once.
- Commands are stored in a Dictionary: name -> handler, usage, description. Help text is generated from it.
- Unknown commands and flags are errors.
- Exit codes: 0 success, 1 failure, 2 incorrect usage.
- Results go to stdout. Errors and status messages go to stderr.

## Commands

| Command | Behavior |
|---|---|
| `list` | Print installed versions, one per line |
| `list --remote [--rc] [--beta] [--dev] [--no-stable]` | Print available Godot 4 versions, newest first |
| `refresh` | Update the catalog now |
| `install <tag>...` | Install versions one at a time |
| `uninstall <tag>...` | Move versions to the trash |
| `run <tag> [-- <godot args>]` | Start a version, then exit |
| `help` | Print usage |

Example: `godothub --headless -- run 4.8-stable -- -e --path /path/to/project`

Godot consumes the first `--`. The second separates godothub's arguments from those passed to the launched version.

## Phases

### Phase 1: `list`
Build `Paths`, `ReleaseTag`, `VersionStore`, `Hub`, `main.gd` and a minimal `Cli`. Reuse the tag parsing and comparison logic from `old/`.

Done when:
- `list` prints installed versions in the right order and exits with code 0.
- It works when `user://versions` does not exist.
- An unknown command exits with code 2.

To test, add a `meta.cfg` by hand to an existing version folder.

### Phase 2: `run`
Build `Launcher`.

Done when:
- `run <tag>` opens the project manager, and godothub exits while Godot stays open.
- Arguments after the second `--` reach Godot.
- A version that is not installed gives a clear error and exit code 1.

### Phase 3: `refresh` and `list --remote`
Build `Http`, `Assets` and `Catalog`. Reuse `get_next_page_url()`, the headers and the URLs from `old/`.

Done when:
- The first `list --remote` downloads the catalog, prints it and exits.
- A second run within 6 hours makes no network requests.
- With the network off, `refresh` exits with code 1 and keeps the old cache.
- With the network off and a stale cache, `list --remote` warns and prints the cached list.
- `list` and `run` never use the network.

### Phase 4: `install`
Build `Installer`. Reuse the unzip and permission code from `old/`. Install several versions with a simple loop that awaits each one. Do not build a queue.

Done when:
- An installed version appears in `list` and starts with `run`.
- If one of several installs fails, the rest still run and the exit code is 1.
- An unknown tag gives a clear error and exit code 1.
- A failed download leaves no `.partial` folder and no installed version.

### Phase 5: `uninstall` and `help`
Reuse the move-to-trash code from `old/`.

Done when:
- An uninstalled version is in the trash and no longer in `list`.
- Uninstalling a missing version gives a clear error and exit code 1.
- `help`, or no arguments in headless mode, lists every command.

## Out of scope for now

GUI, project list, C# builds, arm64, partial versions such as `4.8`, default version, download progress, checksum verification, install queue, desktop entry, wrapper script.
