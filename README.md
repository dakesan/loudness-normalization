# Loudness Normalization

A shell script for EBU R128 loudness normalization using FFmpeg.

## Background

This tool was developed to investigate whether loudness normalization improves transcription accuracy with WhisperX. The hypothesis was that normalizing audio to a consistent loudness level (-18 LUFS) would help the model produce more accurate transcriptions by aligning input audio with the distribution the model was trained on.

**Result:** Loudness normalization actually degraded transcription quality. Some audio segments were not transcribed at all after normalization. WhisperX appears to handle varying input levels robustly without preprocessing, and normalization can introduce artifacts that interfere with the model's performance.

## Features

- 2-pass EBU R128 loudness normalization
- Preserves original sample rate
- Target: -18 LUFS, -1.5 dBTP, LRA 11

## Requirements

- FFmpeg (with loudnorm filter support)

## Usage

```bash
./normalize.sh input.wav              # Output: normalized_input.wav
./normalize.sh input.wav output.wav   # Output: output.wav
```

## License

MIT
