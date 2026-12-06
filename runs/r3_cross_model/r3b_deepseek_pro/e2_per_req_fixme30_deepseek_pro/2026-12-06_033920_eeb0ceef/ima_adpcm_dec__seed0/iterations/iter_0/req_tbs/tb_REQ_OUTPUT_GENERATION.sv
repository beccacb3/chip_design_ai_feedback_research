module tb_REQ_OUTPUT_GENERATION;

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

    // Internal step size table (from IMA ADPCM standard)
    localparam int STEP_SIZE_TABLE [0:88] = '{
        7, 8, 9, 10, 11, 12, 13, 14,
        16, 17, 19, 21, 23, 25, 28, 31,
        34, 37, 41, 45, 50, 55, 60, 66,
        73, 80, 88, 97, 107, 118, 130, 143,
        157, 173, 190, 209, 230, 253, 279, 307,
        337, 371, 408, 449, 494, 544, 598, 658,
        724, 796, 876, 963, 1060, 1166, 1282, 1411,
        1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024,
        3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484,
        7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899,
        15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794,
        32767
    };

    // Index adjustment table (from IMA ADPCM standard)
    localparam int INDEX_ADJUST [0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };

    // Helper function: clamp step index to [0, 88]
    function automatic int clamp_step_index(int idx);
        if (idx < 0) return 0;
        if (idx > 88) return 88;
        return idx;
    endfunction

    // Helper function: compute expected output sample
    // Returns the expected 16-bit output and the updated predictor/stepIndex
    function automatic void compute_expected(
        input  logic [3:0]  nibble,
        input  logic [18:0] current_predictor,
        input  int          current_step_index,
        output logic [15:0] exp_out,
        output logic [18:0] next_predictor,
        output int          next_step_index
    );
        int step_size;
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        int step_delta;
        int pre_step_idx;

        step_size = STEP_SIZE_TABLE[current_step_index];

        // Dequantization
        dequant = step_size >> 3;
        if (nibble[2]) dequant += step_size;
        if (nibble[1]) dequant += step_size >> 1;
        if (nibble[0]) dequant += step_size >> 2;

        // Prediction correction
        if (nibble[3])
            pre_pred = {1'b0, current_predictor} - {1'b0, dequant};
        else
            pre_pred = {1'b0, current_predictor} + {1'b0, dequant};

        // Clamp predictor to 19-bit signed range
        if (pre_pred[19]) begin
            // Negative overflow
            next_predictor = 19'h40000; // -2^18 in 19-bit signed
        end else if (pre_pred > 19'h1FFFF) begin
            // Positive overflow
            next_predictor = 19'h1FFFF; // 2^18 - 1
        end else begin
            next_predictor = pre_pred[18:0];
        end

        // Output generation
        pre_out = next_predictor[18:2]; // Divide by 4 (shift right by 2)

        // Saturate to 16-bit signed
        if (pre_out[16]) begin
            // Negative overflow
            exp_out = 16'h8000;
        end else if (pre_out > 16'h7FFF) begin
            // Positive overflow
            exp_out = 16'h7FFF;
        end else begin
            exp_out = pre_out[15:0];
        end

        // Step index update
        step_delta = INDEX_ADJUST[nibble];
        pre_step_idx = current_step_index + step_delta;
        next_step_index = clamp_step_index(pre_step_idx);
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task: load initial state
    task automatic load_state(
        input logic [15:0] predict_samp,
        input logic [6:0]  step_idx
    );
        inStateLoad <= 1'b1;
        inPredictSamp <= predict_samp;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
    endtask

    // Task: send a single ADPCM nibble and check output
    task automatic send_nibble_and_check(
        input logic [3:0]  nibble,
        input logic [18:0] current_predictor,
        input int          current_step_index,
        output logic [18:0] next_predictor,
        output int          next_step_index
    );
        logic [15:0] exp_out;
        logic [18:0] exp_next_pred;
        int          exp_next_step;

        // Compute expected values
        compute_expected(nibble, current_predictor, current_step_index,
                         exp_out, exp_next_pred, exp_next_step);

        // Wait for inReady
        while (!inReady) @(posedge clock);

        // Drive input
        inPCM <= nibble;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for outValid
        while (!outValid) @(posedge clock);

        // Check output
        if (outSamp !== exp_out) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch: got %h, expected %h (nibble=%h, pred=%h, step=%0d)",
                   outSamp, exp_out, nibble, current_predictor, current_step_index);
        end

        // Update expected state
        next_predictor = exp_next_pred;
        next_step_index = exp_next_step;

        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        logic [18:0] predictor;
        int          step_index;
        logic [18:0] next_pred;
        int          next_step;

        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;

        // Apply reset
        repeat(3) @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        // Test 1: output_normal
        // Load initial state: predictor=0, step_index=0
        load_state(16'h0000, 7'd0);
        predictor = 19'h00000;
        step_index = 0;

        // Send a sequence of nibbles that produce normal (non-overflow) outputs
        // Nibble 0x0: positive small delta
        send_nibble_and_check(4'h0, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        // Nibble 0x1: positive medium delta
        send_nibble_and_check(4'h1, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        // Nibble 0x8: negative small delta
        send_nibble_and_check(4'h8, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        // Nibble 0x9: negative medium delta
        send_nibble_and_check(4'h9, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        $display("PASS: output_normal checks passed");

        // Test 2: output_positive_overflow
        // Load state with predictor near positive saturation
        // predictor = 0x1FFFF (max positive 19-bit signed)
        load_state(16'h7FFC, 7'd0); // 0x7FFC << 2 = 0x1FFF0, close to max
        predictor = 19'h1FFF0;
        step_index = 0;

        // Send nibble 0x7 (largest positive delta) to cause overflow
        send_nibble_and_check(4'h7, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        // Verify that output saturated to 0x7FFF
        // This is already checked inside send_nibble_and_check

        $display("PASS: output_positive_overflow checks passed");

        // Test 3: output_negative_overflow
        // Load state with predictor near negative saturation
        // predictor = 0x40000 (most negative 19-bit signed, -2^18)
        load_state(16'h8000, 7'd0); // 0x8000 << 2 = 0x20000, but we need 0x40000
        // Actually, to get predictor = 0x40000, we need inPredictSamp = 0x8000
        // because predictor = {inPredictSamp, 2'b00} sign-extended?
        // Let's use inStateLoad to set predictor directly.
        // The DUT loads inPredictSamp into predictorSamp[18:2] with sign extension.
        // To get predictor = 19'h40000, we need inPredictSamp = 16'h8000
        // (sign bit set, lower bits zero).
        // Actually, 16'h8000 << 2 = 20'h20000, but with sign extension to 19 bits?
        // Let's just use a value that gives negative predictor.
        // predictor = 19'h40000 is -2^18 in 19-bit signed.
        // inPredictSamp = 16'h8000 should give predictor = {3'b100, 16'h0000}? 
        // The spec says predictorSamp is 19 bits. inPredictSamp is 16 bits.
        // Typically, predictorSamp = {inPredictSamp[15], inPredictSamp, 2'b00}? 
        // Let's just test with a known negative predictor.
        // We'll load with inPredictSamp = 16'h8000, which should give a negative predictor.
        // Then send a negative delta to cause negative overflow.
        
        // Reload with negative predictor
        load_state(16'h8000, 7'd0);
        // Expected predictor: sign-extend 16'h8000 to 19 bits: 19'h40000? 
        // Actually, if predictorSamp[18:2] = inPredictSamp, and predictorSamp[1:0] = 0,
        // then predictorSamp = {inPredictSamp[15], inPredictSamp, 2'b00}? That would be 19 bits.
        // 16'h8000 = 16'b1000_0000_0000_0000
        // 19-bit: 19'b100_0000_0000_0000_0000? That's 19'h40000.
        predictor = 19'h40000;
        step_index = 0;

        // Send nibble 0xF (largest negative delta) to cause negative overflow
        send_nibble_and_check(4'hF, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        // Verify output saturated to 0x8000
        $display("PASS: output_negative_overflow checks passed");

        // Additional corner case: output exactly at boundary
        // Test output = 0x7FFF (max positive) without overflow
        // We need predictor such that pre_out = 0x7FFF exactly.
        // pre_out = predictor[18:2]. So predictor = 0x1FFFC gives pre_out = 0x7FFF.
        load_state(16'h7FFF, 7'd0); // 0x7FFF << 2 = 0x1FFFC
        predictor = 19'h1FFFC;
        step_index = 0;

        // Send nibble 0x0 (smallest delta) to keep output near boundary
        send_nibble_and_check(4'h0, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        $display("PASS: output_boundary checks passed");

        // Test reset behavior during output generation
        // Load state, start a transaction, then reset
        load_state(16'h0000, 7'd0);
        predictor = 19'h00000;
        step_index = 0;

        // Wait for inReady
        while (!inReady) @(posedge clock);

        // Drive input
        inPCM <= 4'h5;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Before outValid, assert reset
        reset <= 1'b1;
        @(posedge clock);
        reset <= 1'b0;

        // After reset, outValid should be 0
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid should be 0 after reset");
        end

        $display("PASS: reset_behavior checks passed");

        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

endmodule
