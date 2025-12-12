interface PipeWire
    exposes [
        recordMicrophone!,
        recordMicrophoneToFile!,
        playAudioFile!,
        listAudioDevices!,
        readAudioSamples!,
        writeAudioSamples!,
    ]
    imports [
        cli.Stdout,
        cli.Cmd,
        cli.File,
    ]

recordMicrophone! : {} => Result {} _
recordMicrophone! = |_|
    _ = Stdout.line!("Starting microphone recording for 5 seconds...") |> Result.map_err(|_| {})
    _ = runCommand! ["timeout", "5", "parec", "--device=@DEFAULT_SOURCE@", "--rate=44100", "--format=s16le", "--channels=2", "--file-format=wav", "/tmp/daw_recording.wav"] |> Result.map_err(|_| {})
    _ = Stdout.line!("Recording completed - saved to /tmp/daw_recording.wav") |> Result.map_err(|_| {})
    Ok {}

recordMicrophoneToFile! : Str => Result {} _
recordMicrophoneToFile! = |filename|
    _ = Stdout.line!("Starting microphone recording for 10 seconds to ${filename}...") |> Result.map_err(|_| {})
    _ = runCommand! ["timeout", "10", "parec", "--device=@DEFAULT_SOURCE@", "--rate=44100", "--format=s16le", "--channels=2", "--file-format=wav", filename] |> Result.map_err(|_| {})
    _ = Stdout.line!("Recording completed - saved to ${filename}") |> Result.map_err(|_| {})
    Ok {}

playAudioFile! : Str => Result {} _
playAudioFile! = |filename|
    _ = Stdout.line!("Playing ${filename}...") |> Result.map_err(|_| {})
    _ = runCommand! ["pw-cat", "-p", filename] |> Result.map_err(|_| {})
    _ = Stdout.line!("Playback completed") |> Result.map_err(|_| {})
    Ok {}

listAudioDevices! : {} => Result {} _
listAudioDevices! = |_|
    _ = Stdout.line!("Available audio sources (microphones):") |> Result.map_err(|_| {})
    _ = runCommand! ["pactl", "list", "sources", "short"] |> Result.map_err(|_| {})
    _ = Stdout.line!("") |> Result.map_err(|_| {})
    _ = Stdout.line!("Available audio sinks (speakers):") |> Result.map_err(|_| {})
    _ = runCommand! ["pactl", "list", "sinks", "short"] |> Result.map_err(|_| {})
    Ok {}

readAudioSamples! : Str => Result (List F64) _
readAudioSamples! = |filename|
    tempRaw = "/tmp/daw_samples.raw"
    # Convert WAV to raw 16-bit signed little-endian mono using ffmpeg
    _ = runCommand! ["ffmpeg", "-i", filename, "-f", "s16le", "-ac", "1", "-ar", "44100", tempRaw] |> Result.map_err(|_| {})
    # Read the raw file
    bytes = File.read_bytes! tempRaw |> Result.map_err(|_| []) |> Result.with_default([])
    samples = bytes_to_samples(bytes)
    Ok samples

bytes_to_samples : List U8 -> List F64
bytes_to_samples = |bytes|
    # Group by 2 bytes for 16-bit samples
    chunks = list_chunks(bytes, 2)
    chunks |> List.map(
        |chunk|
            when chunk is
                [low, high] ->
                    i16 = Num.int_cast(low) + Num.int_cast(high) * 256
                    signed_i16 = if i16 > 32767 then i16 - 65536 else i16
                    Num.to_f64(signed_i16) / 32768.0
                _ -> 0.0  # invalid
    )

list_chunks : List a, U64 -> List (List a)
list_chunks = |list, size|
    if size == 0 then
        []
    else
        List.walk(
            list,
            { chunks: [], current: [] },
            |state, item|
                new_current = List.append(state.current, item)
                if List.len(new_current) == size then
                    { chunks: List.append(state.chunks, new_current), current: [] }
                else
                    { chunks: state.chunks, current: new_current }
        ) |> .chunks

writeAudioSamples! : Str, List F64 => Result {} _
writeAudioSamples! = |filename, samples|
    tempRaw = "/tmp/daw_output.raw"
    # Convert F64 to bytes
    bytes = samples_to_bytes(samples)
    # Write to temp raw file
    _ = File.write_bytes! bytes tempRaw |> Result.map_err(|_| {})
    # Convert raw to WAV using ffmpeg
    _ = runCommand! ["ffmpeg", "-f", "s16le", "-ac", "1", "-ar", "44100", "-i", tempRaw, filename] |> Result.map_err(|_| {})
    Ok {}

samples_to_bytes : List F64 -> List U8
samples_to_bytes = |samples|
    samples |> List.map(
        |sample|
            clamped = if sample > 1.0 then 1.0 else if sample < -1.0 then -1.0 else sample
            i16 = Num.round(clamped * 32767.0) |> Num.to_i16
            low = Num.bitwise_and(i16, 255) |> Num.to_u8
            high = Num.shift_right_zf_by(i16, 8) |> Num.to_u8
            [low, high]
    ) |> List.join

runCommand! : List Str => Result {} _
runCommand! = |args|
    when List.first args is
        Ok cmd ->
            rest = List.drop_first args 1
            Cmd.exec! cmd rest
        Err _ -> Ok {}