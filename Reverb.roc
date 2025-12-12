module [
    hallReverb,
    ReverbState,
    initHallReverb,
]

# Simple hall reverb using Schroeder algorithm
# Based on classic comb filters + all-pass filters

ReverbState : {
    combBuffers : List (List F64),  # 4 comb filter buffers
    combIndices : List U64,        # current indices for each comb
    allPassBuffers : List (List F64),  # 2 all-pass filter buffers
    allPassIndices : List U64,
}

# Initialize reverb state for hall reverb
# Sample rate assumed 44100 Hz
initHallReverb : {} -> ReverbState
initHallReverb = |_|
    # Comb filter delays for hall: ~30-50ms
    combDelays = [1617, 1557, 1491, 1422]  # samples at 44.1kHz
    combBuffers = List.map(combDelays, |delay| List.repeat(0.0, delay))
    combIndices = List.repeat(0u64, 4)

    # All-pass filter delays: ~5-10ms
    allPassDelays = [225, 556]
    allPassBuffers = List.map(allPassDelays, |delay| List.repeat(0.0, delay))
    allPassIndices = List.repeat(0u64, 2)

    {
        combBuffers,
        combIndices,
        allPassBuffers,
        allPassIndices,
    }

# Process a single sample through the reverb
# Returns updated state and wet output sample
processSample : ReverbState, F64 -> { state : ReverbState, wet : F64 }
processSample = |state, input|
    # Comb filter feedback gains for hall decay
    combGains = [0.84, 0.835, 0.845, 0.84]

    # Process through 4 parallel comb filters
    combOutputs = List.map3(
        state.combBuffers,
        state.combIndices,
        combGains,
        |buffer, index, gain|
            delayLen = List.len(buffer)
            delayed = buffer |> List.get(index) |> Result.with_default(0.0)
            output = delayed * gain + input * 0.1  # mix input slightly
            # Update buffer
            newBuffer = buffer |> List.set(index, output)
            (newBuffer, (index + 1) % Num.int_cast(delayLen), output)
    )

    newCombBuffers = combOutputs |> List.map(|(b, _, _)| b)
    newCombIndices = combOutputs |> List.map(|(_, i, _)| i)
    combSum = combOutputs |> List.map(|(_, _, o)| o) |> List.sum

    # Process through 2 series all-pass filters
    allPassGains = [0.5, 0.5]  # all-pass gains

    currentInput = combSum
    { buffers: newAllPassBuffers, indices: newAllPassIndices, finalOutput } = List.map3(
        state.allPassBuffers,
        state.allPassIndices,
        allPassGains,
        |buffer, index, gain|
            delayLen = List.len(buffer)
            delayed = buffer |> List.get(index) |> Result.with_default(0.0)
            output = -gain * currentInput + delayed + gain * delayed
            feedforward = currentInput + gain * output
            # Update buffer
            newBuffer = buffer |> List.set(index, feedforward)
            newIndex = (index + 1) % Num.int_cast(delayLen)
            (newBuffer, newIndex, output)
    ) |> List.walk(
        { buffers: [], indices: [], finalOutput: currentInput },
        |acc, (b, i, o)|
            {
                buffers: List.append(acc.buffers, b),
                indices: List.append(acc.indices, i),
                finalOutput: o,
            }
    )

    wet = finalOutput * 0.3  # scale wet signal

    newState = {
        combBuffers: newCombBuffers,
        combIndices: newCombIndices,
        allPassBuffers: newAllPassBuffers,
        allPassIndices: newAllPassIndices,
    }

    { state: newState, wet }

# Apply hall reverb to a list of samples
# Returns the wet signal (reverb only)
hallReverb : List F64 -> List F64
hallReverb = |samples|
    initialState = initHallReverb({})
    samples |> List.walk(
        { state: initialState, wets: [] },
        |acc, sample|
            result = processSample(acc.state, sample)
            {
                state: result.state,
                wets: List.append(acc.wets, result.wet),
            }
    ) |> .wets