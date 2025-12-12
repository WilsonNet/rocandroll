app [main!] { cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.20.0/X73hGh05nNTkDHU06FHC0YfFaQB1pimX7gncRcao5mU.tar.br" }

import cli.Stdout
import cli.Arg exposing [Arg]
import PipeWire

main! : List Arg => Result {} _
main! = |args|
    argStrings = List.map(args, Arg.display)
    when argStrings is
        [] -> showHelp! {}
        [_] -> showHelp! {}
        [_, "record"] -> PipeWire.recordMicrophone! {}
        [_, "record", filename] -> PipeWire.recordMicrophoneToFile! filename
        [_, "play", filename] -> PipeWire.playAudioFile! filename
        [_, "devices"] -> PipeWire.listAudioDevices! {}
        [_, "help"] -> showHelp! {}
        _ -> showHelp! {}

showHelp! : {} => Result {} _
showHelp! = |_|
    _ = Stdout.line!("DAW Backend CLI - PipeWire Audio Recording")
    _ = Stdout.line!("")
    _ = Stdout.line!("Commands:")
    _ = Stdout.line!("  record              Record 5 seconds to /tmp/daw_recording.wav")
    _ = Stdout.line!("  record <filename>   Record 10 seconds to specified file")
    _ = Stdout.line!("  play <filename>     Play audio file")
    _ = Stdout.line!("  devices             List available audio devices")
    _ = Stdout.line!("  help                Show this help")
    Ok {}


