# fivem-resource-audit

Check a FiveM server before you start it: missing manifests, duplicate resources, broken ensure lines, oversized streams.

Catches the problems that make a FiveM server fail to start or load half its resources, before you start it. Works with QBCore, Qbox, ESX or anything else, it only looks at files.

## Usage

```
resource-audit "C:\FXServer\server-data"
resource-audit                   # current folder
```

## Notes

- What it checks:
  - resources with no `fxmanifest.lua` / `__resource.lua`
  - the same resource name in two places (only one of them loads)
  - `ensure` lines in server.cfg pointing at resources that do not exist
  - resources on disk that server.cfg never ensures
  - deprecated `__resource.lua` manifests
  - `dependency` entries that are not installed
  - streamed assets over 16 MB (texture loss, long loading screens)
- Category folders like `[qb]` and `[standalone]` are handled.

## Install

Download `resource-audit.cmd` (or clone the repo) and run it from a terminal. Put it in a folder that is on your PATH to call it from anywhere. Windows 10 and 11, nothing else to install.

---

Part of a set of small Windows tools. More on [my profile](https://github.com/VwcDev). MIT licensed.
