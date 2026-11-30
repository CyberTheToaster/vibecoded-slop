# Sleep Tracker

A small command-line sleep tracker written in Nushell. It records sleep sessions as JSON on your machine, with no external dependencies.

## Requirements

- [Nushell](https://www.nushell.sh/) 0.100 or later

## Quick start

```sh
nu sleep.nu help
nu sleep.nu tui
nu sleep.nu log "2026-11-29T22:30:00" "2026-11-30T06:45:00"
nu sleep.nu list
```

The interactive TUI lets you log sessions and review your history from a menu.
Choose `Sleep duration graph` to see your sleep lengths against an 8-hour goal.
Press a menu number to select it immediately; Enter is not needed. Choose `Help`
to see Nushell's generated command documentation. Use `5` to exit.

`log` expects bedtime and wake time as ISO 8601 date-times. Include a UTC offset when you need an unambiguous time across time zones, for example `2026-11-29T22:30:00-05:00`.

## Commands

- `nu sleep.nu log <bedtime> <wake-time>` — record a sleep session. Wake time must be after bedtime.
- `nu sleep.nu list` — show recorded sessions and their durations.
- `nu sleep.nu graph` — show a bar graph of sleep durations against an 8-hour goal.
- `nu sleep.nu tui` — open the interactive menu.
- `nu sleep.nu help` or `nu sleep.nu --help` — show Nushell-generated command help.
- `nu sleep.nu log --help` — show help for a specific subcommand.

Data is stored at `~/.sleep-tracker/entries.json` by default. Set `SLEEP_TRACKER_FILE` to choose another file, for example:

```sh
$env.SLEEP_TRACKER_FILE = ".local/sleep.json"
nu sleep.nu list
```

The data file is local and plain JSON. Back it up if you want to keep your history.

## Website

The Tailwind landing page is in `site/`. Build it locally with `npm ci` followed
by `npm run build`; the static site is written to `dist/`. The Pages workflow
deploys it on pushes to `main` and can also be started manually. In the GitHub
repository settings, configure Pages to use **GitHub Actions** as the source.

## Testing

Run `nu test.nu` to smoke-test the CLI, logging, validation, history formatting,
and graph output. The tests use a unique temporary data file and do not touch
your sleep history. The interactive TUI is not automated by this script.

## Packaging

Push a version tag such as `v1.0.0` to create a GitHub release containing `.tar.gz`
and `.zip` source packages. You can also run the **Package** workflow manually to
download the same archives as a workflow artifact. Nushell must be installed to
run the packaged script.
