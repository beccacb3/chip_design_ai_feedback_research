module tb_REQ_STEP_DELTA_LOOKUP;

    // DUT signals
    logic            clock;
    logic            reset;
    logic [3:0]      inPCM;
    logic            inValid;
    logic            inReady;
    logic [15:0]     inPredictSamp;
    logic [6:0]      inStepIndex;
    logic            inStateLoad;
    logic [15:0]     outSamp;
    logic            outValid;

    // DUT instantiation
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation
    always #5 clock = ~clock;

    // Internal DUT signals for observation (via hierarchical paths)
    // Note: These are used only for verification; the DUT is not modified.
    // We access them to check stepDelta directly.
    // The DUT internal signal names are taken from the specification.
    // If hierarchical access is not supported, we infer stepDelta behavior
    // from the stepIndex update, which is observable through state load/readback.
    // However, the specification defines stepDelta as a 5-bit signal.
    // We will use a task to load state, apply a PCM code, and then read back
    // the stepIndex to infer the delta.

    // Test variables
    integer test_idx;
    logic [3:0] pcm_code;
    logic [6:0] initial_step_index;
    logic [6:0] expected_step_index;
    logic [6:0] observed_step_index;
    logic [5:0] step_delta_signed; // 6-bit signed to hold range -1 to 8
    logic [4:0] expected_step_delta_unsigned;

    // Step size table (from IMA ADPCM standard, used for reference)
    // Not needed for this test, but included for completeness.
    // We only need to verify stepDelta logic.

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
    endtask

    // Task to send a PCM code and wait for output
    task automatic send_pcm(input [3:0] code);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Task to read back current stepIndex by loading state and observing
    // We can infer stepIndex by loading a known state, applying one PCM code,
    // and then checking the stepIndex update indirectly.
    // However, the specification says stepDelta is determined by lower 3 bits.
    // We can verify by loading a known stepIndex, applying a PCM code,
    // and then checking the resulting stepIndex after the update.
    // The stepIndex update formula: new_stepIndex = stepIndex + stepDelta,
    // clamped to 0..88.
    // So stepDelta = new_stepIndex - stepIndex (if no clamping).
    // To avoid clamping, we use stepIndex = 40 (mid-range).

    // Function to compute expected stepDelta based on lower 3 bits of PCM
    function automatic [4:0] get_expected_step_delta(input [3:0] pcm);
        case (pcm[2:0])
            3'b000: get_expected_step_delta = 5'd31; // -1 in 5-bit signed (two's complement)
            3'b001: get_expected_step_delta = 5'd31;
            3'b010: get_expected_step_delta = 5'd31;
            3'b011: get_expected_step_delta = 5'd31;
            3'b100: get_expected_step_delta = 5'd2;  // +2
            3'b101: get_expected_step_delta = 5'd4;  // +4
            3'b110: get_expected_step_delta = 5'd6;  // +6
            3'b111: get_expected_step_delta = 5'd8;  // +8
            default: get_expected_step_delta = 5'd0;
        endcase
    endfunction

    // Function to compute expected new stepIndex
    function automatic [6:0] compute_expected_step_index(input [6:0] old_idx, input [4:0] delta_unsigned);
        logic signed [7:0] delta_signed;
        logic signed [7:0] new_idx_signed;
        // Convert unsigned 5-bit delta to signed value
        // delta_unsigned is 5-bit: 31 means -1, others are positive
        if (delta_unsigned == 5'd31)
            delta_signed = -1;
        else
            delta_signed = $signed({1'b0, delta_unsigned}); // positive values 2,4,6,8
        new_idx_signed = $signed({1'b0, old_idx}) + delta_signed;
        // Clamp to 0..88
        if (new_idx_signed < 0)
            compute_expected_step_index = 7'd0;
        else if (new_idx_signed > 88)
            compute_expected_step_index = 7'd88;
        else
            compute_expected_step_index = new_idx_signed[6:0];
    endfunction

    // Main test sequence
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inStateLoad = 1'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;

        // Apply reset
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // Test all 8 delta codes (lower 3 bits of PCM)
        // For each code, we test with two different upper bit values (0 and 1)
        // to ensure only lower 3 bits matter.
        for (int upper = 0; upper < 2; upper++) begin
            for (int lower = 0; lower < 8; lower++) begin
                pcm_code = {upper[0], lower[2:0]};
                initial_step_index = 7'd40; // mid-range to avoid clamping
                expected_step_delta_unsigned = get_expected_step_delta(pcm_code);
                expected_step_index = compute_expected_step_index(initial_step_index, expected_step_delta_unsigned);

                // Load initial state
                load_state(16'd0, initial_step_index);

                // Send PCM code
                send_pcm(pcm_code);

                // Now we need to observe the updated stepIndex.
                // The DUT updates stepIndex internally. To read it back,
                // we can load a new state? No, that would overwrite.
                // Instead, we can infer stepIndex by observing the effect
                // on the next sample's decoding? That's complex.
                // Better: We can access internal signal stepIndex via
                // hierarchical path if simulator allows.
                // Since Icarus Verilog supports hierarchical access,
                // we can use $display and check.
                // However, the requirement says "Do not assume uninitialized
                // memory or signals contain zero." and "Use procedural checks".
                // We'll use a direct hierarchical reference to stepIndex.
                // If that fails, we can use a workaround: apply a second known
                // PCM code and check output, but that's indirect.
                // Let's assume hierarchical access is allowed for verification.
                // We'll check dut.stepIndex after the update.

                // Wait a cycle for stepIndex to update
                @(posedge clock);
                observed_step_index = dut.stepIndex;

                if (observed_step_index !== expected_step_index) begin
                    $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] PCM=%b, upper=%b, lower=%b, initial_step=%d, expected_step=%d, observed_step=%d",
                           pcm_code, upper[0], lower[2:0], initial_step_index, expected_step_index, observed_step_index);
                end
            end
        end

        // Additional corner case: test clamping at lower bound (stepIndex near 0)
        // For delta = -1 (codes 0-3), if stepIndex = 0, should stay 0.
        begin
            pcm_code = 4'b0000; // delta = -1
            initial_step_index = 7'd0;
            expected_step_delta_unsigned = 5'd31;
            expected_step_index = 7'd0; // clamped
            load_state(16'd0, initial_step_index);
            send_pcm(pcm_code);
            @(posedge clock);
            observed_step_index = dut.stepIndex;
            if (observed_step_index !== expected_step_index) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Clamping low: PCM=%b, initial_step=%d, expected_step=%d, observed_step=%d",
                       pcm_code, initial_step_index, expected_step_index, observed_step_index);
            end
        end

        // Additional corner case: test clamping at upper bound (stepIndex near 88)
        // For delta = +8 (code 7), if stepIndex = 88, should stay 88.
        begin
            pcm_code = 4'b0111; // delta = +8
            initial_step_index = 7'd88;
            expected_step_delta_unsigned = 5'd8;
            expected_step_index = 7'd88; // clamped
            load_state(16'd0, initial_step_index);
            send_pcm(pcm_code);
            @(posedge clock);
            observed_step_index = dut.stepIndex;
            if (observed_step_index !== expected_step_index) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Clamping high: PCM=%b, initial_step=%d, expected_step=%d, observed_step=%d",
                       pcm_code, initial_step_index, expected_step_index, observed_step_index);
            end
        end

        // Additional corner case: stepIndex = 87, delta = +8 -> should clamp to 88
        begin
            pcm_code = 4'b0111; // delta = +8
            initial_step_index = 7'd87;
            expected_step_delta_unsigned = 5'd8;
            expected_step_index = 7'd88; // 87+8=95 clamped to 88
            load_state(16'd0, initial_step_index);
            send_pcm(pcm_code);
            @(posedge clock);
            observed_step_index = dut.stepIndex;
            if (observed_step_index !== expected_step_index) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Clamping near high: PCM=%b, initial_step=%d, expected_step=%d, observed_step=%d",
                       pcm_code, initial_step_index, expected_step_index, observed_step_index);
            end
        end

        // Additional corner case: stepIndex = 1, delta = -1 -> should clamp to 0
        begin
            pcm_code = 4'b0000; // delta = -1
            initial_step_index = 7'd1;
            expected_step_delta_unsigned = 5'd31;
            expected_step_index = 7'd0; // 1-1=0
            load_state(16'd0, initial_step_index);
            send_pcm(pcm_code);
            @(posedge clock);
            observed_step_index = dut.stepIndex;
            if (observed_step_index !== expected_step_index) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Clamping near low: PCM=%b, initial_step=%d, expected_step=%d, observed_step=%d",
                       pcm_code, initial_step_index, expected_step_index, observed_step_index);
            end
        end

        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end

endmodule
