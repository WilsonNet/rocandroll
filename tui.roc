app [main!] {
    cli: platform "https://github.com/roc-lang/basic-cli/releases/download/0.20.0/X73hGh05nNTkDHU06FHC0YfFaQB1pimX7gncRcao5mU.tar.br",
    ansi: "https://github.com/lukewilliamboswell/roc-ansi/releases/download/0.8.0/RQlGWlkQEfxtkSYKl0nHNQaOFT0-Jh7NNFEX2IPXlec.tar.br",
}

import cli.Stdout
import cli.Stdin
import cli.Tty
import cli.Utc
import ansi.ANSI
import PipeWire

Model : {
    screen : ANSI.ScreenSize,
    cursor : ANSI.CursorPosition,
    prev_draw : Utc.Utc,
    curr_draw : Utc.Utc,
    inputs : List ANSI.Input,
    debug : Bool,
    state : [Menu, InputFilename { action : [RecordToFile, PlayFile], buffer : Str }, Confirm Str, ShowHelp, ShowDevices, Exiting],
}

init : Model
init = {
    cursor: { row: 3, col: 3 },
    screen: { width: 0, height: 0 },
    prev_draw: Utc.from_millis_since_epoch(0),
    curr_draw: Utc.from_millis_since_epoch(0),
    inputs: List.with_capacity(1000),
    debug: Bool.false,
    state: Menu,
}

render : Model -> List ANSI.DrawFn
render = |model|
    debug = if model.debug then debug_screen(model) else []

    when model.state is
        Menu -> List.join([menu_screen(model), debug])
        InputFilename { action, buffer } -> List.join([input_screen(model, action, buffer), debug])
        Confirm msg -> List.join([confirm_screen(model, msg), debug])
        ShowHelp -> List.join([help_screen(model), debug])
        ShowDevices -> List.join([devices_screen(model), debug])
        Exiting -> []

main! = |_|

    # TUI for DAW Backend CLI
    Tty.enable_raw_mode!({})
    model = run_ui_loop!(init)?
    # Restore terminal
    Stdout.write!(ANSI.to_str(Reset))?
    Tty.disable_raw_mode!({})

    # Exit
    when model.state is
        Exiting -> Stdout.line!("Exiting TUI...")
        _ -> Stdout.line!("Unexpected exit...")

run_ui_loop! : Model => Result Model []_
run_ui_loop! = |prev_model|

    # Get the time of this draw
    now = Utc.now!({})

    # Update screen size (in case it was resized since the last draw)
    terminal_size = get_terminal_size!({})?

    # Update the model with screen size and time of this draw
    model = { prev_model & screen: terminal_size, prev_draw: prev_model.curr_draw, curr_draw: now }

    # Draw the screen
    draw_fns = render(model)
    ANSI.draw_screen(model, draw_fns) |> Stdout.write! |> try

    # Get user input
    input = Stdin.bytes!({}) |> Result.map_ok(ANSI.parse_raw_stdin) |> try

    # Parse user input into a command
    command = parse_input(input)

    # Update model so we can keep a history of user input
    model_with_input = { model & inputs: List.append(model.inputs, input) }

    # Action command
    when command is
        Exit -> Ok({ model_with_input & state: Exiting })
        Nothing -> run_ui_loop!(model_with_input)
        ToggleDebug -> run_ui_loop!({ model_with_input & debug: !model_with_input.debug })
        MoveCursor(direction) -> run_ui_loop!(ANSI.update_cursor(model_with_input, direction))
        EnterPressed ->
            when model_with_input.state is
                Menu ->
                    selected = get_selected_menu(model_with_input)
                    when selected is
                        Ok(option) -> handle_menu_selection(model_with_input, option)
                        Err(_) -> run_ui_loop!(model_with_input)

                InputFilename { action, buffer } -> handle_input_submit(model_with_input, action, buffer)
                Confirm msg -> handle_confirm(model_with_input, msg)
                ShowHelp -> run_ui_loop!({ model_with_input & state: Menu })
                ShowDevices -> run_ui_loop!({ model_with_input & state: Menu })
                Exiting -> Ok(model_with_input)

        EscapePressed ->
            when model_with_input.state is
                Menu -> Ok({ model_with_input & state: Exiting })
                InputFilename _ -> run_ui_loop!({ model_with_input & state: Menu })
                Confirm _ -> run_ui_loop!({ model_with_input & state: Menu })
                ShowHelp -> run_ui_loop!({ model_with_input & state: Menu })
                ShowDevices -> run_ui_loop!({ model_with_input & state: Menu })
                Exiting -> Ok(model_with_input)

        InputChar(char) ->
            when model_with_input.state is
                InputFilename { action, buffer } ->
                    new_buffer = Str.concat(buffer, char)
                    run_ui_loop!({ model_with_input & state: InputFilename { action, buffer: new_buffer } })
                _ -> run_ui_loop!(model_with_input)

        Backspace ->
            when model_with_input.state is
                InputFilename { action, buffer } ->
                    new_buffer = if Str.is_empty(buffer) then "" else Str.to_utf8(buffer) |> List.drop_last(1u64) |> Str.from_utf8 |> Result.with_default("")
                    run_ui_loop!({ model_with_input & state: InputFilename { action, buffer: new_buffer } })
                _ -> run_ui_loop!(model_with_input)

                Confirm msg ->
                    # Confirm with Enter, cancel with Escape
                    when input is
                        Action(Enter) -> handle_confirm(model_with_input, msg)
                        Action(Escape) -> run_ui_loop!({ model_with_input & state: Menu })
                        _ -> run_ui_loop!(model_with_input)

                ShowHelp ->
                    # Any key to return to menu
                    run_ui_loop!({ model_with_input & state: Menu })

                ShowDevices ->
                    # Any key to return to menu
                    run_ui_loop!({ model_with_input & state: Menu })

                Exiting -> Ok(model_with_input)

        InputChar(char) ->
            when model_with_input.state is
                InputFilename { action, buffer } ->
                    new_buffer = Str.concat(buffer, char)
                    run_ui_loop!({ model_with_input & state: InputFilename { action, buffer: new_buffer } })
                _ -> run_ui_loop!(model_with_input)

        Backspace ->
            when model_with_input.state is
                InputFilename { action, buffer } ->
                    new_buffer = if Str.is_empty(buffer) then "" else Str.to_utf8(buffer) |> List.drop_last(1u64) |> Str.from_utf8 |> Result.with_default("")
                    run_ui_loop!({ model_with_input & state: InputFilename { action, buffer: new_buffer } })
                _ -> run_ui_loop!(model_with_input)

        Nothing -> run_ui_loop!(model_with_input)

parse_input : ANSI.Input -> [Exit, ToggleDebug, MoveCursor [Up, Down, Left, Right], EnterPressed, EscapePressed, InputChar Str, Backspace, Nothing]
parse_input = |input|
    when input is
        Arrow(Up) -> MoveCursor(Up)
        Arrow(Down) -> MoveCursor(Down)
        Arrow(Left) -> MoveCursor(Left)
        Arrow(Right) -> MoveCursor(Right)
        Lower letter -> if letter == D then ToggleDebug else InputChar(ANSI.lower_to_str(letter))
        Action(Enter) -> EnterPressed
        Action(Escape) -> EscapePressed
        Ctrl C -> Exit
        Upper letter -> InputChar(ANSI.lower_to_str(letter))
        Symbol Backspace -> Backspace
        _ -> Nothing

MenuOption : [RecordDefault, RecordToFile, PlayFile, ListDevices, ShowHelp, Quit]

menu_options : List Str
menu_options = [
    "Record 5 seconds to /tmp/daw_recording.wav",
    "Record to custom file",
    "Play audio file",
    "List audio devices",
    "Show help",
    "Quit",
]

get_selected_menu : Model -> Result MenuOption [NothingSelected]
get_selected_menu = |model|
    index = model.cursor.row - 3
    when List.get(menu_options, Num.to_u64(index)) is
        Ok _ ->
            when index is
                0 -> Ok(RecordDefault)
                1 -> Ok(RecordToFile)
                2 -> Ok(PlayFile)
                3 -> Ok(ListDevices)
                4 -> Ok(ShowHelp)
                5 -> Ok(Quit)
                _ -> Err(NothingSelected)
        Err _ -> Err(NothingSelected)

handle_menu_selection : Model, MenuOption -> Result Model []_
handle_menu_selection = |model, option|
    when option is
        RecordDefault ->
            # Execute directly
            PipeWire.recordMicrophone! {} |> try
            run_ui_loop!({ model & state: Menu })

        RecordToFile ->
            # Go to input
            run_ui_loop!({ model & state: InputFilename { action: RecordToFile, buffer: "" } })

        PlayFile ->
            # Go to input
            run_ui_loop!({ model & state: InputFilename { action: PlayFile, buffer: "" } })

        ListDevices ->
            # List devices
            PipeWire.listAudioDevices! {} |> try
            run_ui_loop!({ model & state: ShowDevices })

        ShowHelp ->
            # Show help screen
            run_ui_loop!({ model & state: ShowHelp })

        Quit ->
            Ok({ model & state: Exiting })

handle_input_submit : Model, [RecordToFile, PlayFile], Str -> Result Model []_
handle_input_submit = |model, action, buffer|
    if Str.is_empty(buffer) then
        # Invalid, return to input
        run_ui_loop!(model)
    else
        when action is
            RecordToFile ->
                PipeWire.recordMicrophoneToFile! buffer |> try
                run_ui_loop!({ model & state: Menu })

            PlayFile ->
                PipeWire.playAudioFile! buffer |> try
                run_ui_loop!({ model & state: Menu })

handle_confirm : Model, Str -> Result Model []_
handle_confirm = |model, msg|
    # For now, not used, but can be for confirmations
    run_ui_loop!({ model & state: Menu })

menu_screen : Model -> List ANSI.DrawFn
menu_screen = |model|
    [
        ANSI.draw_cursor({ bg: Standard(Green) }),
        ANSI.draw_text("DAW Backend CLI - Select an option", { r: 1, c: 1, fg: Standard(Green) }),
        ANSI.draw_text("Use arrow keys or j/k to navigate, Enter to select, Esc to quit", { r: 2, c: 1, fg: Standard(White) }),
        ANSI.draw_box({ r: 0, c: 0, w: model.screen.width, h: model.screen.height }),
    ]
    |> List.concat(
        List.map_with_index(
            menu_options,
            |option, idx|
                row = 3 + Num.to_u16(idx)
                selected = model.cursor.row == row
                if selected then
                    ANSI.draw_text("> ${option}", { r: row, c: 2, fg: Standard(Green) })
                else
                    ANSI.draw_text("  ${option}", { r: row, c: 2, fg: Standard(White) }),
        )
    )

input_screen : Model, [RecordToFile, PlayFile], Str -> List ANSI.DrawFn
input_screen = |model, action, buffer|
    prompt = when action is
        RecordToFile -> "Enter filename to record to:"
        PlayFile -> "Enter filename to play:"
    [
        ANSI.draw_cursor({ bg: Standard(Green) }),
        ANSI.draw_text(prompt, { r: 1, c: 1, fg: Standard(Yellow) }),
        ANSI.draw_text(buffer, { r: 3, c: 1, fg: Standard(White) }),
        ANSI.draw_text("Press Enter to submit, Backspace to delete", { r: 5, c: 1, fg: Standard(White) }),
        ANSI.draw_box({ r: 0, c: 0, w: model.screen.width, h: model.screen.height }),
    ]

confirm_screen : Model, Str -> List ANSI.DrawFn
confirm_screen = |model, msg|
    [
        ANSI.draw_cursor({ bg: Standard(Green) }),
        ANSI.draw_text(msg, { r: 1, c: 1, fg: Standard(Yellow) }),
        ANSI.draw_text("Press Enter to confirm, Escape to cancel", { r: 3, c: 1, fg: Standard(White) }),
        ANSI.draw_box({ r: 0, c: 0, w: model.screen.width, h: model.screen.height }),
    ]

help_screen : Model -> List ANSI.DrawFn
help_screen = |model|
    help_text = [
        "DAW Backend CLI - PipeWire Audio Recording",
        "",
        "Commands:",
        "  Record 5 seconds     Record 5 seconds to /tmp/daw_recording.wav",
        "  Record to file       Record 10 seconds to specified file",
        "  Play file            Play audio file",
        "  List devices         List available audio devices",
        "  Help                 Show this help",
        "",
        "Press any key to return to menu",
    ]
    [
        ANSI.draw_cursor({ bg: Standard(Green) }),
        ANSI.draw_box({ r: 0, c: 0, w: model.screen.width, h: model.screen.height }),
    ]
    |> List.concat(
        List.map_with_index(
            help_text,
            |line, idx|
                ANSI.draw_text(line, { r: Num.to_u16(idx + 1), c: 1, fg: Standard(White) }),
        )
    )

devices_screen : Model -> List ANSI.DrawFn
devices_screen = |model|
    [
        ANSI.draw_cursor({ bg: Standard(Green) }),
        ANSI.draw_text("Audio devices listed above. Press any key to return to menu.", { r: 1, c: 1, fg: Standard(Yellow) }),
        ANSI.draw_box({ r: 0, c: 0, w: model.screen.width, h: model.screen.height }),
    ]

debug_screen : Model -> List ANSI.DrawFn
debug_screen = |state|
    cursor_str = "CURSOR R${Num.to_str(state.cursor.row)}, C${Num.to_str(state.cursor.col)}"
    screen_str = "SCREEN H${Num.to_str(state.screen.height)}, W${Num.to_str(state.screen.width)}"
    input_delta_str = "DELTA ${Num.to_str(Utc.delta_as_millis(state.prev_draw, state.curr_draw))} millis"
    last_input =
        state.inputs
        |> List.last
        |> Result.map_ok(ANSI.input_to_str)
        |> Result.map_ok(|str| "INPUT ${str}")
        |> Result.with_default("NO INPUT YET")

    [
        ANSI.draw_text(last_input, { r: state.screen.height - 5, c: 1, fg: Standard(Magenta) }),
        ANSI.draw_text(input_delta_str, { r: state.screen.height - 4, c: 1, fg: Standard(Magenta) }),
        ANSI.draw_text(cursor_str, { r: state.screen.height - 3, c: 1, fg: Standard(Magenta) }),
        ANSI.draw_text(screen_str, { r: state.screen.height - 2, c: 1, fg: Standard(Magenta) }),
        ANSI.draw_v_line({ r: 1, c: state.screen.width // 2, len: state.screen.height, fg: Standard(White) }),
        ANSI.draw_h_line({ c: 1, r: state.screen.height // 2, len: state.screen.width, fg: Standard(White) }),
    ]

get_terminal_size! : {} => Result ANSI.ScreenSize _
get_terminal_size! = |{}|

    # Move the cursor to bottom right corner of terminal
    cmd = [Cursor(Abs({ row: 999, col: 999 })), Cursor(Position(Get))] |> List.map(Control) |> List.map(ANSI.to_str) |> Str.join_with("")
    Stdout.write!(cmd)?

    # Read the cursor position
    Stdin.bytes!({})
    |> Result.map_ok(ANSI.parse_cursor)
    |> Result.map_ok(|{ row, col }| { width: col, height: row })