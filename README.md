# ROCANDROLL

A Digital Audio Workstation (DAW) backend built in Roc, providing command-line tools for audio recording, playback, and effects processing using PipeWire. Designed as a foundation for future TUI and GUI interfaces.

## Features

- **Audio Recording**: Record microphone input to WAV files
- **Audio Playback**: Play WAV audio files
- **Audio Effects**: Apply hall reverb to audio files during playback
- **Device Listing**: Display available audio devices
- **CLI Interface**: Command-line operations for all functionality
- **PipeWire Backend**: Uses PipeWire for all audio I/O and processing
- **Extensible Architecture**: Built as a backend for future TUI/GUI interfaces

## Requirements

- [Roc](https://roc-lang.org/) (latest version)
- [PipeWire](https://pipewire.org/) with pw-cat tool (for audio file I/O and processing)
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
    - `PipeWire.roc` - Audio I/O and processing module
    - `effects/reverb.roc` - Audio effects implementations

## Building

```bash
roc build main.roc
# Or run directly:
roc run main.roc -- help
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
- `reverb <filename>` - Play the specified audio file with hall reverb applied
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

# Play with reverb
roc run main.roc reverb test.wav

# List devices
roc run main.roc devices
```

### Future Interfaces

A Terminal User Interface (TUI) is planned for future development, providing an interactive menu for easier access to all features.

## Architecture

The project is structured with separation of concerns:

- `main.roc` - Main CLI application logic and command parsing
- `PipeWire.roc` - Audio I/O operations module (record, play, device listing, file reading/writing)
- `effects/reverb.roc` - Audio effects processing (hall reverb implementation)

This modular design allows for easy extension and reuse of audio functionality. All audio processing is done in-house without external dependencies beyond PipeWire for I/O. The architecture is designed to support future TUI and GUI interfaces.

## Audio Configuration

ROCANDROLL uses PipeWire's default audio devices. Ensure your microphone and speakers are properly configured in your PipeWire/PulseAudio setup.

For troubleshooting audio issues:
- Check PipeWire status: `pactl info`
- List audio devices: `pactl list sources` and `pactl list sinks`

## Contributing

This is an experimental project built with Roc. Contributions are welcome! The codebase demonstrates:

- Roc's platform architecture
- Functional programming patterns
- Audio system integration
- Real-time audio processing algorithms

Future development will include TUI and GUI interfaces.

## License

UPL-1.0 License (following Roc's licensing)