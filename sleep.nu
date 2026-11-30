# Sleep Tracker CLI
# Run with: nu sleep.nu <command> [arguments]

 def data-path [] {
    if ($env.SLEEP_TRACKER_FILE? | is-not-empty) {
        $env.SLEEP_TRACKER_FILE
    } else {
        $nu.home-path | path join ".sleep-tracker" "entries.json"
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

def list-sessions [] {
    let entries = (read-entries)
    if ($entries | is-empty) {
        print "No sleep sessions recorded yet."
    } else {
        $entries
        | enumerate
        | each {|item|
            {
                "#": ($item.index + 1)
                Bedtime: $item.item.bedtime
                Wake: $item.item.wake_time
                Duration: $item.item.duration
            }
        }
        | table
        | print
    }
}

def run-tui [] {
    loop {
        print ""
        print "Sleep Tracker"
        print "1. Log a sleep session"
        print "2. View sleep sessions"
        print "3. Quit"

        let choice = (input "Choose an option [1-3]: ")
        match $choice {
            "1" => {
                let bedtime = (input "Bedtime (ISO 8601): ")
                let wake_time = (input "Wake time (ISO 8601): ")
                try {
                    log-session $bedtime $wake_time
                } catch {|err|
                    print $err.msg
                }
            }
            "2" => list-sessions
            "3" => {
                print "Goodbye."
                break
            }
            _ => {
                print "Choose 1, 2, or 3."
            }
        }
    }
}

def show-help [] {
    print "Sleep Tracker — record and review your sleep schedule"
    print ""
    print "Usage:"
    print '  nu sleep.nu tui'
    print '  nu sleep.nu log <bedtime> <wake-time>'
    print '  nu sleep.nu list'
    print '  nu sleep.nu help'
    print ""
    print "Use ISO 8601 date-times, e.g. 2026-11-29T22:30:00 and 2026-11-30T06:45:00."
}

def main [command?: string, ...args: string] {
    match ($command | default "help") {
        "tui" => {
            if ($args | length) != 0 {
                error make {msg: "Usage: nu sleep.nu tui"}
            }
            run-tui
        }
        "log" => {
            if ($args | length) != 2 {
                error make {msg: "Usage: nu sleep.nu log <bedtime> <wake-time>"}
            }
            log-session $args.0 $args.1
        }
        "list" => {
            if ($args | length) != 0 {
                error make {msg: "Usage: nu sleep.nu list"}
            }
            list-sessions
        }
        "help" => show-help
        _ => {
            error make {msg: $"Unknown command '($command)'. Run 'nu sleep.nu help' for usage."}
        }
    }
}
