# ROCANDROLL

A Digital Audio Workstation (DAW) backend built in Roc, providing command-line and terminal user interface tools for audio recording and playback using PipeWire.

## Features

- **Audio Recording**: Record microphone input to WAV files
- **Audio Playback**: Play WAV audio files
- **Device Listing**: Display available audio devices
- **CLI Interface**: Simple command-line operations
- **TUI Interface**: Interactive terminal menu for easy navigation
- **PipeWire Integration**: Leverages PipeWire for audio processing

## Requirements

- [Roc](https://roc-lang.org/) (latest version)
- [PipeWire](https://pipewire.org/) (for audio functionality)
- Linux environment with ALSA/PulseAudio compatibility

## Installation

1. Install Roc:
   ```bash
   # Follow instructions at https://roc-lang.org/install
   ```

2. Ensure PipeWire is installed and running:
   ```bash
   # On Ubuntu/Debian:
   sudo apt install pipewire pipewire-audio
   ```

3. Clone or download the project files:
   - `main.roc` - CLI application
   - `PipeWire.roc` - Audio functionality module
   - `tui.roc` - Terminal UI application

## Building

### CLI Version
```bash
roc build main.roc
# Or run directly:
roc run main.roc -- help
```

### TUI Version
```bash
roc run tui.roc
```

## Usage

### Command Line Interface

Run the CLI with:
```bash
roc run main.roc [command]
```

#### Commands

- `record` - Record 5 seconds of microphone input to `/tmp/daw_recording.wav`
- `record <filename>` - Record 10 seconds to specified file
- `play <filename>` - Play the specified audio file
- `devices` - List available audio sources and sinks
- `help` - Show help information

#### Examples

```bash
# Record 5 seconds
roc run main.roc record

# Record to custom file
roc run main.roc record my_recording.wav

# Play audio
roc run main.roc play test.wav

# List devices
roc run main.roc devices
```

### Terminal User Interface

The TUI provides an interactive menu:

```bash
roc run tui.roc
```

Navigate using:
- Arrow keys (↑/↓) or j/k keys for menu navigation
- Enter to select an option
- Escape to exit
- 'd' to toggle debug overlay

The TUI will prompt for filenames when recording to a custom file or playing audio.

## Architecture

The project is structured with separation of concerns:

- `main.roc` - Main CLI application logic
- `PipeWire.roc` - Audio operations module (record, play, device listing)
- `tui.roc` - Terminal user interface using ANSI escape sequences

This modular design allows for easy extension and reuse of audio functionality.

## Audio Configuration

ROCANDROLL uses PipeWire's default audio devices. Ensure your microphone and speakers are properly configured in your PipeWire/PulseAudio setup.

For troubleshooting audio issues:
- Check PipeWire status: `pactl info`
- List audio devices: `pactl list sources` and `pactl list sinks`

## Contributing

This is an experimental project built with Roc. Contributions are welcome! The codebase demonstrates:

- Roc's platform architecture
- Functional programming patterns
- Terminal UI development
- Audio system integration

## License

UPL-1.0 License (following Roc's licensing)