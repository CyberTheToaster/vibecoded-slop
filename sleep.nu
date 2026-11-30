# Sleep Tracker CLI
# Run with: nu sleep.nu <command> [arguments]

const TUI_WIDTH = 48

 def data-path [] {
    if ($env.SLEEP_TRACKER_FILE? | is-not-empty) {
        $env.SLEEP_TRACKER_FILE
    } else {
        $nu.home-dir | path join ".sleep-tracker" "entries.json"
    }
}

def read-entries [] {
    let path = (data-path)
    if ($path | path exists) {
        open --raw $path | from json
    } else {
        []
    }
}

def log-session [bedtime: string, wake_time: string] {
    let bed = (try { $bedtime | into datetime } catch { error make {msg: $"Invalid bedtime '($bedtime)'. Use an ISO 8601 date-time."} })
    let wake = (try { $wake_time | into datetime } catch { error make {msg: $"Invalid wake time '($wake_time)'. Use an ISO 8601 date-time."} })

    if $wake <= $bed {
        error make {msg: "Wake time must be later than bedtime."}
    }

    let entry = {
        bedtime: $bedtime
        wake_time: $wake_time
        duration: ($wake - $bed)
    }
    let entries = ((read-entries) | append $entry)
    let path = (data-path)
    mkdir ($path | path dirname)
    $entries | to json | save --force $path
    print $"Recorded sleep session: ($entry.duration)"
}

def list-sessions [title: string = "Sleep History"] {
    let entries = (read-entries)
    print (tui-border-top)
    print (tui-row ($title | fill --alignment center --width ($TUI_WIDTH - 2)))
    print (tui-divider)
    if ($entries | is-empty) {
        print (tui-row "No sleep sessions recorded yet.")
    } else {
        $entries
        | enumerate
        | each {|item|
            let bedtime = ($item.item.bedtime | into datetime)
            let wake_time = ($item.item.wake_time | into datetime)
            let duration = ($wake_time - $bedtime | into int)
            let minutes = ($duration / 60000000000 | math round | into int)
            let hours = ($minutes / 60 | math floor | into int)
            let remainder = ($minutes - ($hours * 60) | fill --width 2 --character "0")
            let bedtime_label = ($bedtime | format date "%Y-%m-%d %H:%M")
            let wake_label = ($wake_time | format date "%Y-%m-%d %H:%M")
            print (tui-row $"  #($item.index + 1)  ($bedtime_label) → ($wake_label)")
            print (tui-row $"    Duration: ($hours)h ($remainder)m")
            if $item.index < (($entries | length) - 1) {
                print (tui-divider)
            }
        }
    }
    print (tui-border-bottom)
}

def graph-row [entry: any] {
    let bedtime = ($entry.bedtime | into datetime)
    let wake_time = ($entry.wake_time | into datetime)
    let hours = (($wake_time - $bedtime | into int) / 3600000000000)
    let filled = (($hours * 2 | math round | into int))
    let filled = if $filled > 24 { 24 } else if $filled < 0 { 0 } else { $filled }
    let bar = (0..23 | each {|cell|
        if $cell == 16 { "│" } else if $cell < $filled { "█" } else { "·" }
    } | str join)
    let date = ($bedtime | format date "%Y-%m-%d")
    let duration = $"($hours | math round --precision 1)h"
    $"($date)  ($bar)  ($duration)"
}

def print-sleep-graph [] {
    let entries = (read-entries)
    print (tui-border-top)
    print (tui-row ("Sleep Duration" | fill --alignment center --width ($TUI_WIDTH - 2)))
    print (tui-divider)
    if ($entries | is-empty) {
        print (tui-row "No sleep sessions recorded yet.")
    } else {
        print (tui-row "Date        0h      4h      8h      12h")
        $entries | each {|entry| print (tui-row (graph-row $entry)) }
        print (tui-divider)
        print (tui-row "Each block = 30 min; │ marks the 8h goal.")
    }
    print (tui-border-bottom)
}

def tui-border-top [] {
    $"╭(($"─" | fill --width $TUI_WIDTH --character "─"))╮"
}

def tui-border-bottom [] {
    $"╰(($"─" | fill --width $TUI_WIDTH --character "─"))╯"
}

def tui-divider [] {
    $"├(($"─" | fill --width $TUI_WIDTH --character "─"))┤"
}

def tui-row [text: string] {
    let padded = ($text | fill --width $TUI_WIDTH --alignment left)
    $"│($padded)│"
}

def clear-tui [] {
    print -n $"(ansi cursor_home)(ansi clear_screen)"
}

def render-tui [status: string = ""] {
    clear-tui
    print (tui-border-top)
    print (tui-row ("Sleep Tracker" | fill --alignment center --width ($TUI_WIDTH - 2)))
    print (tui-divider)
    print (tui-row "")
    print (tui-row "  1  Log a sleep session")
    print (tui-row "  2  View sleep sessions")
    print (tui-row "  3  Sleep duration graph")
    print (tui-row "  4  Help")
    print (tui-row "  5  Quit")
    print (tui-row "")
    if ($status | is-not-empty) {
        print (tui-divider)
        print (tui-row $status)
        print (tui-row "")
    }
    print (tui-border-bottom)
}

def pause-tui [] {
    print ""
    input "Press Enter to return..."
}

def run-tui [] {
    mut status = ""

    loop {
        render-tui $status
        $status = ""

        let choice = (input --numchar 1 "Choose an option [1-5]: ")
        match $choice {
            "1" => {
                clear-tui
                print (tui-border-top)
                print (tui-row ("Log Sleep Session" | fill --alignment center --width ($TUI_WIDTH - 2)))
                print (tui-divider)
                print (tui-row "  Enter date-times as ISO 8601 below.")
                print (tui-border-bottom)
                print ""
                let bedtime = (input "Bedtime (ISO 8601): ")
                let wake_time = (input "Wake time (ISO 8601): ")
                let action_status = (try {
                    log-session $bedtime $wake_time
                    "Session recorded."
                } catch {|err|
                    $err.msg
                })
                $status = $action_status
            }
            "2" => {
                clear-tui
                list-sessions
                pause-tui
            }
            "3" => {
                clear-tui
                print-sleep-graph
                pause-tui
            }
            "4" => {
                clear-tui
                show-help
                pause-tui
            }
            "5" => {
                break
            }
            _ => {
                $status = "Choose 1, 2, 3, 4, or 5."
            }
        }
    }

    clear-tui
    print (tui-border-top)
    print (tui-row ("Goodbye." | fill --alignment center --width ($TUI_WIDTH - 2)))
    print (tui-border-bottom)
}

def show-help [] {
    print (help main)
}

# Sleep Tracker: record and review your sleep schedule.
#
# Running without a subcommand displays generated help.
# Set SLEEP_TRACKER_FILE to choose a data file; otherwise entries are saved in
# ~/.sleep-tracker/entries.json.
def main [] {
    show-help
}

# Open the interactive sleep tracker menu.
def "main tui" [] {
    run-tui
}

# Record a sleep session. Wake time must be later than bedtime.
def "main log" [
    bedtime: string # Bedtime as an ISO 8601 date-time.
    wake_time: string # Wake time as an ISO 8601 date-time.
] {
    log-session $bedtime $wake_time
}

# Show recorded sleep sessions and their durations.
def "main list" [] {
    list-sessions
}

# Show sleep durations as a bar graph with an 8-hour goal marker.
def "main graph" [] {
    print-sleep-graph
}

# Show Nushell-generated help for all commands.
def "main help" [] {
    show-help
}
