app [main!] { cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.20.0/X73hGh05nNTkDHU06FHC0YfFaQB1pimX7gncRcao5mU.tar.br" }

import cli.Stdout
import cli.Arg exposing [Arg]
import PipeWire
import Reverb

main! : List Arg => Result {} _
main! = |args|
    argStrings = List.map(args, Arg.display)
    when argStrings is
        [] -> showHelp! {}
        [_] -> showHelp! {}
        [_, "record"] -> PipeWire.recordMicrophone! {}
        [_, "record", filename] -> PipeWire.recordMicrophoneToFile! filename
        [_, "play", filename] -> PipeWire.playAudioFile! filename
        [_, "reverb", filename] -> playWithReverb! filename
        [_, "devices"] -> PipeWire.listAudioDevices! {}
        [_, "help"] -> showHelp! {}
        _ -> showHelp! {}

playWithReverb! : Str => Result {} _
playWithReverb! = |filename|
    samples = PipeWire.readAudioSamples! filename |> Result.with_default([])
    wet = Reverb.hallReverb(samples)
    mixed = List.map2(samples, wet, |dry, w| dry + w * 0.3)
    tempFile = "/tmp/daw_reverb.wav"
    _ = PipeWire.writeAudioSamples! tempFile mixed |> Result.map_err(|_| {})
    _ = PipeWire.playAudioFile! tempFile |> Result.map_err(|_| {})
    Ok {}

showHelp! : {} => Result {} _
showHelp! = |_|
    _ = Stdout.line!("DAW Backend CLI - PipeWire Audio Recording")
    _ = Stdout.line!("")
    _ = Stdout.line!("Commands:")
    _ = Stdout.line!("  record              Record 5 seconds to /tmp/daw_recording.wav")
    _ = Stdout.line!("  record <filename>   Record 10 seconds to specified file")
    _ = Stdout.line!("  play <filename>     Play audio file")
    _ = Stdout.line!("  reverb <filename>   Play audio file with hall reverb")
    _ = Stdout.line!("  devices             List available audio devices")
    _ = Stdout.line!("  help                Show this help")
    Ok {}


