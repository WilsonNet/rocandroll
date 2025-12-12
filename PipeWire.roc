interface PipeWire
    exposes [
        recordMicrophone!,
        recordMicrophoneToFile!,
        playAudioFile!,
        listAudioDevices!,
    ]
    imports [
        cli.Stdout,
        cli.Cmd,
    ]

recordMicrophone! : {} => Result {} _
recordMicrophone! = |_|
    _ = Stdout.line!("Starting microphone recording for 5 seconds...")
    # Use parec to record from default microphone
    _ = runCommand! ["timeout", "5", "parec", "--device=@DEFAULT_SOURCE@", "--rate=44100", "--format=s16le", "--channels=2", "--file-format=wav", "/tmp/daw_recording.wav"]
    Stdout.line!("Recording completed - saved to /tmp/daw_recording.wav")

recordMicrophoneToFile! : Str => Result {} _
recordMicrophoneToFile! = |filename|
    _ = Stdout.line!("Starting microphone recording for 10 seconds to ${filename}...")
    # Use parec to record to specified file
    _ = runCommand! ["timeout", "10", "parec", "--device=@DEFAULT_SOURCE@", "--rate=44100", "--format=s16le", "--channels=2", "--file-format=wav", filename]
    Stdout.line!("Recording completed - saved to ${filename}")

playAudioFile! : Str => Result {} _
playAudioFile! = |filename|
    _ = Stdout.line!("Playing ${filename}...")
    _ = runCommand! ["aplay", filename]
    Stdout.line!("Playback completed")

listAudioDevices! : {} => Result {} _
listAudioDevices! = |_|
    _ = Stdout.line!("Available audio sources (microphones):")
    _ = runCommand! ["pactl", "list", "sources", "short"]
    _ = Stdout.line!("")
    _ = Stdout.line!("Available audio sinks (speakers):")
    _ = runCommand! ["pactl", "list", "sinks", "short"]
    Ok {}

runCommand! : List Str => Result {} _
runCommand! = |args|
    when List.first args is
        Ok cmd ->
            rest = List.drop_first args 1
            Cmd.exec! cmd rest
        Err _ -> Ok {}