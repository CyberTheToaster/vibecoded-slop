# Run with: nu test.nu

def assert-test [condition: bool, message: string] {
    if not $condition {
        error make {msg: $message}
    }
}

let sleep_script = ($env.FILE_PWD | path join "sleep.nu")
let test_file = ($nu.temp-dir | path join $"sleep-tracker-test-(random uuid).json")
let previous_data_file = $env.SLEEP_TRACKER_FILE?
$env.SLEEP_TRACKER_FILE = $test_file

let result = (try {
    let cli_help = (do { ^nu $sleep_script --help } | complete)
    assert-test ($cli_help.exit_code == 0 and ($cli_help.stdout | str contains "sleep.nu graph")) "CLI help did not list subcommands."

    let help_subcommand = (do { ^nu $sleep_script help } | complete)
    assert-test ($help_subcommand.exit_code == 0 and ($help_subcommand.stdout | str contains "Subcommands:")) "The help subcommand did not display generated help."

    let empty_history = (do { ^nu $sleep_script list } | complete)
    assert-test ($empty_history.exit_code == 0 and ($empty_history.stdout | str contains "No sleep sessions recorded yet.")) "Empty history was not handled."

    let bedtime = "2026-11-29T18:00:00"
    let wake_time = "2026-11-30T06:00:00"
    let log_result = (do { ^nu $sleep_script log $bedtime $wake_time } | complete)
    assert-test ($log_result.exit_code == 0 and ($log_result.stdout | str contains "Recorded sleep session")) "A valid sleep session could not be logged."

    let history = (do { ^nu $sleep_script list } | complete)
    assert-test ($history.exit_code == 0 and ($history.stdout | str contains "12h 00m") and not ($history.stdout | str contains "43200000000000")) "History did not format the session duration."

    let graph = (do { ^nu $sleep_script graph } | complete)
    assert-test ($graph.exit_code == 0 and ($graph.stdout | str contains "12.0h") and ($graph.stdout | str contains "████")) "The sleep graph did not render the session."

    let invalid_log = (do { ^nu $sleep_script log $wake_time $bedtime } | complete)
    let invalid_output = $"($invalid_log.stdout)\n($invalid_log.stderr)"
    assert-test ($invalid_log.exit_code != 0 and ($invalid_output | str contains "Wake time must be later than bedtime.")) "Invalid session dates were not rejected."

    let final_history = (do { ^nu $sleep_script list } | complete)
    assert-test ($final_history.exit_code == 0 and ($final_history.stdout | str contains "#1") and not ($final_history.stdout | str contains "#2")) "A rejected session changed the saved history."

    {passed: true, checks: 8}
} catch {|err|
    {passed: false, message: $err.msg}
})

if ($test_file | path exists) {
    rm $test_file
}

if $previous_data_file == null {
    hide-env SLEEP_TRACKER_FILE
} else {
    $env.SLEEP_TRACKER_FILE = $previous_data_file
}

if not $result.passed {
    error make {msg: $result.message}
}

print $"Passed ($result.checks) sleep tracker checks."
