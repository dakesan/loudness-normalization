#!/bin/bash
# Loudness Normalization Script (2-pass EBU R128)
# Target: -18 LUFS, -1.5 dBTP, LRA 11
# Optimized for WhisperX transcription

set -euo pipefail

# Default target values
TARGET_I=-18
TARGET_TP=-1.5
TARGET_LRA=11

usage() {
    cat << EOF
Usage: $0 <input_file> [output_file]

Performs 2-pass EBU R128 loudness normalization using FFmpeg.

Arguments:
    input_file    Input audio file (WAV, MP3, etc.)
    output_file   Output file (optional, defaults to normalized_<input>)

Target values:
    Integrated Loudness: ${TARGET_I} LUFS
    True Peak: ${TARGET_TP} dB
    Loudness Range: ${TARGET_LRA}

Examples:
    $0 input.wav
    $0 input.wav output.wav
EOF
    exit 1
}

# Check arguments
if [[ $# -lt 1 ]]; then
    usage
fi

INPUT_FILE="$1"
BASENAME=$(basename "$INPUT_FILE")
DIRNAME=$(dirname "$INPUT_FILE")

# Set output filename
if [[ $# -ge 2 ]]; then
    OUTPUT_FILE="$2"
else
    OUTPUT_FILE="${DIRNAME}/normalized_${BASENAME}"
fi

# Check input file exists
if [[ ! -f "$INPUT_FILE" ]]; then
    echo "Error: Input file not found: $INPUT_FILE"
    exit 1
fi

# Check FFmpeg is available
if ! command -v ffmpeg &> /dev/null; then
    echo "Error: FFmpeg is not installed"
    exit 1
fi

# Get input sample rate to preserve it
SAMPLE_RATE=$(ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate -of csv=p=0 "$INPUT_FILE")

echo "=== Loudness Normalization (2-pass) ==="
echo "Input:  $INPUT_FILE"
echo "Output: $OUTPUT_FILE"
echo "Sample Rate: ${SAMPLE_RATE} Hz (preserved)"
echo "Target: ${TARGET_I} LUFS, ${TARGET_TP} dBTP, LRA ${TARGET_LRA}"
echo ""

# Pass 1: Analyze
echo "Pass 1: Analyzing loudness..."
LOUDNORM_OUTPUT=$(ffmpeg -i "$INPUT_FILE" \
    -af "loudnorm=I=${TARGET_I}:TP=${TARGET_TP}:LRA=${TARGET_LRA}:print_format=json" \
    -f null - 2>&1 | grep -A 12 '"input_i"')

# Extract measured values from JSON
MEASURED_I=$(echo "$LOUDNORM_OUTPUT" | grep '"input_i"' | sed 's/.*: *"\([^"]*\)".*/\1/')
MEASURED_TP=$(echo "$LOUDNORM_OUTPUT" | grep '"input_tp"' | sed 's/.*: *"\([^"]*\)".*/\1/')
MEASURED_LRA=$(echo "$LOUDNORM_OUTPUT" | grep '"input_lra"' | sed 's/.*: *"\([^"]*\)".*/\1/')
MEASURED_THRESH=$(echo "$LOUDNORM_OUTPUT" | grep '"input_thresh"' | sed 's/.*: *"\([^"]*\)".*/\1/')
TARGET_OFFSET=$(echo "$LOUDNORM_OUTPUT" | grep '"target_offset"' | sed 's/.*: *"\([^"]*\)".*/\1/')

echo "Measured values:"
echo "  Integrated Loudness: ${MEASURED_I} LUFS"
echo "  True Peak: ${MEASURED_TP} dB"
echo "  Loudness Range: ${MEASURED_LRA}"
echo "  Threshold: ${MEASURED_THRESH}"
echo "  Target Offset: ${TARGET_OFFSET}"
echo ""

# Pass 2: Normalize with measured values (preserving sample rate)
echo "Pass 2: Applying normalization..."
ffmpeg -y -i "$INPUT_FILE" \
    -af "loudnorm=I=${TARGET_I}:TP=${TARGET_TP}:LRA=${TARGET_LRA}:measured_I=${MEASURED_I}:measured_TP=${MEASURED_TP}:measured_LRA=${MEASURED_LRA}:measured_thresh=${MEASURED_THRESH}:offset=${TARGET_OFFSET}:linear=true" \
    -ar "$SAMPLE_RATE" \
    "$OUTPUT_FILE"

echo ""
echo "=== Normalization Complete ==="
echo "Output saved to: $OUTPUT_FILE"

# Verify output
echo ""
echo "Verifying output loudness..."
ffmpeg -i "$OUTPUT_FILE" \
    -af "loudnorm=I=${TARGET_I}:TP=${TARGET_TP}:LRA=${TARGET_LRA}:print_format=summary" \
    -f null - 2>&1 | grep -E "(Input|Output)" | head -8
