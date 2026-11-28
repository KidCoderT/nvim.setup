# nvim-configs

My two Neovim configs in one repo, LazyVim and NvChad, side by side.

| Command | Opens | Config folder |
|---|---|---|
| `nvim`, `lv` | LazyVim | `lazyvim/` |
| `chad`, `nvchad` | NvChad | `nvchad/` |

## How it works

Neovim picks its config folder from the `NVIM_APPNAME` environment variable:

- not set → `%LOCALAPPDATA%\nvim`
- `nvim-chad` → `%LOCALAPPDATA%\nvim-chad`

Neovim keeps looking in those two places. They're **directory junctions** (Windows folder shortcuts) that point into this repo:

```
%LOCALAPPDATA%\
├── nvim-configs\          ← this repo (the real files)
│   ├── lazyvim\
│   ├── nvchad\
│   └── bin\               ← lv / chad / nvchad commands
├── nvim       ⇒ junction to nvim-configs\lazyvim
├── nvim-chad  ⇒ junction to nvim-configs\nvchad
├── nvim-data\             ← LazyVim plugins, Mason, undo, sessions (not in git)
└── nvim-chad-data\        ← same for NvChad (not in git)
```

`nvim\` and `nvim-configs\lazyvim\` are the **same folder**, and the same goes for `nvim-chad\` and `nvim-configs\nvchad\`. Edit either path and the change shows up in both, because only one copy exists. Deleting a junction only removes the shortcut. Deleting files *through* a junction deletes the real files.

Plugin data lives in the `-data` folders, outside the repo. Git never sees it.

## The commands

`lv` clears `NVIM_APPNAME`, and `chad` sets it to `nvim-chad` just for that run. They're defined in a few places so every shell has them:

| Shell | Defined in |
|---|---|
| Any shell: cmd, Cmder, PowerShell, Win+R | `bin\*.cmd` (needs `bin` on PATH) |
| PowerShell | `Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1` |
| Cmder, PowerShell tab | `%CMDER_ROOT%\config\user_profile.ps1` |
| Cmder, cmd tab | `%CMDER_ROOT%\config\user_aliases.cmd` |

The shell profile entries are only shortcuts. Once `bin` is on PATH, the `.cmd` files are enough on their own.

Copies of those shell snippets live in `bin\` if you want them:

| File | For | How to use |
|---|---|---|
| `bin\aliases.ps1` | PowerShell, Cmder PowerShell tab | add `. "$env:LOCALAPPDATA\nvim-configs\bin\aliases.ps1"` to `$PROFILE` or `user_profile.ps1` |
| `bin\aliases.doskey` | cmd, Cmder cmd tab | paste the lines into `user_aliases.cmd`, or run `doskey /macrofile=...\bin\aliases.doskey` |

## Setting up a new machine

```powershell
cd $env:LOCALAPPDATA
git clone <this repo> nvim-configs
New-Item -ItemType Junction -Path nvim      -Target "$env:LOCALAPPDATA\nvim-configs\lazyvim"
New-Item -ItemType Junction -Path nvim-chad -Target "$env:LOCALAPPDATA\nvim-configs\nvchad"
[Environment]::SetEnvironmentVariable('Path', [Environment]::GetEnvironmentVariable('Path','User') + ";$env:LOCALAPPDATA\nvim-configs\bin", 'User')
```

Open a new terminal and run `lv` or `chad`. lazy.nvim installs the plugin versions pinned in each `lazy-lock.json`.

## Adding another config

1. Put it in a new folder, e.g. `nvim-configs\foo\`.
2. `New-Item -ItemType Junction -Path $env:LOCALAPPDATA\nvim-foo -Target $env:LOCALAPPDATA\nvim-configs\foo`
3. Copy `bin\chad.cmd` to `bin\foo.cmd` and change `nvim-chad` to `nvim-foo`.
