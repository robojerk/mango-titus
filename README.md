# mango-titus

Wayland desktop on [mangowm](https://github.com/mangowm/mango), shaped for the same day-to-day habits as [dwm-titus](https://github.com/ChrisTitusTech/dwm-titus).

## Parallel install (dwm-titus coexistence)

mango-titus is namespaced so it can **live alongside dwm-titus** on the same machine:

| Role | Path |
|------|------|
| Config | `~/.config/mango-titus/` |
| Data | `~/.local/share/mango-titus/` |
| Cache | `~/.cache/mango-titus/` |
| Session | **Mango Titus** (`mango-titus.desktop` → `mango-titus-session`) |

The installer does **not** overwrite `~/.config/quickshell`, does **not** install `dwm-*` into `~/.local/bin`, and leaves stock mangowm `~/.config/mango` alone unless you pass `--replace-mango-config`. Pick **dwm** or **Mango Titus** at the display manager; both can remain installed.

## Install

```bash
git clone https://github.com/ChrisTitusTech/mango-titus.git
cd mango-titus
./install.sh
```

Optional:

```bash
./install.sh --replace-mango-config   # opt-in: also touch stock ~/.config/mango
```

Ensure `~/.local/bin` is on your `PATH`. The installer places `mango-titus-session` in `/usr/local/bin` so display managers can find it.

### Starting the session

With a display manager, log out, select **Mango Titus**, and log back in.

From a TTY:

```bash
mango-titus-session
```

## Layout

| Path | Role |
|------|------|
| `config.conf`, `bind.conf`, `rule.conf`, … | mangowm config → `~/.config/mango-titus/` |
| `scripts/mango-titus-session` | Session entry (`mango -c` namespaced config) |
| `mango-titus.desktop` | Wayland session for display managers |
| `dms/` | DankMaterialShell runtime scraps (deployed under the namespaced tree) |
| `install.sh` | Arch / Fedora bootstrap |

## Smoke checks

After install:

- [ ] Fresh user: only `mango-titus` paths appear; no new `dwm-*` under `~/.local/bin`
- [ ] Machine with dwm-titus already installed: `~/.config/quickshell` unchanged
- [ ] Display manager lists **Mango Titus** and **dwm** separately
