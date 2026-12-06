module tb_REQ_STEP_SIZE_LOOKUP;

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

    // IMA ADPCM standard step size table (index 0 to 88)
    // Values are 16-bit unsigned, but stepSize is 15 bits internally.
    // The table values fit within 15 bits (max 32767).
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

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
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

    // Task to load initial state via inStateLoad
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send one ADPCM sample and wait for output
    // Returns the output sample and outValid
    task automatic send_sample(input [3:0] pcm, output logic [15:0] samp, output logic valid);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= pcm;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
        samp = outSamp;
        valid = outValid;
        @(posedge clock); // consume the valid cycle
    endtask

    // Function to get expected step size from index
    function automatic logic [14:0] get_expected_step_size(input [6:0] index);
        if (index <= 7'd88)
            get_expected_step_size = STEP_SIZE_TABLE[index];
        else
            get_expected_step_size = 15'd32767; // max step size for out-of-range
    endfunction

    // Test: step_index_zero
    task automatic test_step_index_zero();
        logic [15:0] samp;
        logic        valid;
        logic [14:0] expected_step;
        logic [14:0] actual_step;

        $display("Running test_step_index_zero...");
        apply_reset();
        // Load state with step index 0
        load_state(16'd0, 7'd0);

        // Send a dummy sample to trigger step size update
        // The step size should be looked up from index 0
        send_sample(4'd0, samp, valid);

        // After processing, the internal stepSize should be STEP_SIZE_TABLE[0] = 7
        // We cannot directly observe stepSize, but we can infer it from the output behavior.
        // However, the specification says step size is updated on every clock edge based on current step index.
        // We need to verify that the step size used for dequantization matches the table.
        // We can do this by sending a known PCM value and checking the output sample.
        // The output sample depends on predictorSamp, stepSize, and inPCM.
        // We can compute the expected output based on the IMA ADPCM algorithm.

        // For step_index_zero, the step size should be 7.
        // Let's verify by computing expected output for a known input.
        // We'll use a fresh load to set predictorSamp to a known value.
        load_state(16'd100, 7'd0); // predictor=100, stepIndex=0 -> stepSize=7
        // Send PCM=0 (which decodes to diff = stepSize/8 = 0 for PCM=0? Actually PCM=0 decodes to diff = stepSize/8 = 0)
        // IMA ADPCM decoding:
        // diff = stepSize/8 + stepSize/4*(pcm[2:0]) if pcm[3]==0, else ...
        // For pcm=0: diff = stepSize/8 = 7/8 = 0 (integer division)
        // predicted sample = predictorSamp + diff (if sign bit 0) = 100 + 0 = 100
        // Clamp to 16-bit signed range.
        send_sample(4'd0, samp, valid);
        if (samp !== 16'd100) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero: Expected outSamp=100, got %0d", samp);
        end

        // Now test with PCM=1 (sign=0, magnitude=1)
        // diff = stepSize/8 + stepSize/4*1 = 0 + 1 = 1? Actually stepSize=7: 7/8=0, 7/4=1, diff=1
        // predicted = 100 + 1 = 101
        load_state(16'd100, 7'd0);
        send_sample(4'd1, samp, valid);
        if (samp !== 16'd101) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero: Expected outSamp=101, got %0d", samp);
        end

        $display("PASS: step_index_zero");
    endtask

    // Test: step_index_max (88)
    task automatic test_step_index_max();
        logic [15:0] samp;
        logic        valid;

        $display("Running test_step_index_max...");
        apply_reset();
        load_state(16'd1000, 7'd88); // stepSize = 32767

        // For PCM=0: diff = 32767/8 = 4095
        // predicted = 1000 + 4095 = 5095
        send_sample(4'd0, samp, valid);
        if (samp !== 16'd5095) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_max: Expected outSamp=5095, got %0d", samp);
        end

        // For PCM=1: diff = 32767/8 + 32767/4*1 = 4095 + 8191 = 12286
        // predicted = 1000 + 12286 = 13286
        load_state(16'd1000, 7'd88);
        send_sample(4'd1, samp, valid);
        if (samp !== 16'd13286) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_max: Expected outSamp=13286, got %0d", samp);
        end

        $display("PASS: step_index_max");
    endtask

    // Test: step_index_out_of_range (>88)
    task automatic test_step_index_out_of_range();
        logic [15:0] samp;
        logic        valid;

        $display("Running test_step_index_out_of_range...");
        apply_reset();
        // Load state with step index 89 (out of range)
        load_state(16'd500, 7'd89); // stepSize should default to 32767

        // For PCM=0: diff = 32767/8 = 4095
        // predicted = 500 + 4095 = 4595
        send_sample(4'd0, samp, valid);
        if (samp !== 16'd4595) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range: Expected outSamp=4595, got %0d", samp);
        end

        // Test with index 127 (max 7-bit)
        load_state(16'd500, 7'd127);
        send_sample(4'd0, samp, valid);
        if (samp !== 16'd4595) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range (127): Expected outSamp=4595, got %0d", samp);
        end

        $display("PASS: step_index_out_of_range");
    endtask

    // Test: step_index_intermediate
    task automatic test_step_index_intermediate();
        logic [15:0] samp;
        logic        valid;
        int          idx;
        logic [14:0] expected_step;
        logic [15:0] expected_samp;
        logic [15:0] predictor_val;

        $display("Running test_step_index_intermediate...");
        apply_reset();

        // Test several intermediate indices
        // We'll test indices: 10, 20, 30, 40, 50, 60, 70, 80
        int test_indices[] = '{10, 20, 30, 40, 50, 60, 70, 80};
        predictor_val = 16'd2000;

        foreach (test_indices[i]) begin
            idx = test_indices[i];
            expected_step = get_expected_step_size(idx[6:0]);
            load_state(predictor_val, idx[6:0]);

            // Send PCM=0 to get predictable output
            // diff = stepSize/8
            // predicted = predictor_val + diff
            expected_samp = predictor_val + (expected_step / 8);
            send_sample(4'd0, samp, valid);
            if (samp !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_intermediate idx=%0d: Expected outSamp=%0d, got %0d",
                       idx, expected_samp, samp);
            end
        end

        $display("PASS: step_index_intermediate");
    endtask

    // Test: step size update after each sample (dynamic step index change)
    task automatic test_step_size_update_dynamic();
        logic [15:0] samp;
        logic        valid;
        logic [6:0]  current_step_index;
        logic [14:0] expected_step;
        logic [15:0] expected_samp;
        logic [15:0] predictor_val;

        $display("Running test_step_size_update_dynamic...");
        apply_reset();

        // Start with step index 0
        predictor_val = 16'd100;
        load_state(predictor_val, 7'd0);
        current_step_index = 7'd0;

        // Send a sequence of PCM values and verify step size updates correctly
        // PCM values chosen to cause specific step index changes
        // IMA ADPCM step index adjustment:
        // index += index_adjust[pcm & 4'h7] if pcm[3]==0 else index_adjust[pcm & 4'h7]? 
        // Actually standard IMA: stepIndex = stepIndex + stepIndexAdjust[pcm] clamped to 0..88
        // stepIndexAdjust table (for 4-bit PCM):
        // -1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8
        // But the specification says stepDelta is 5 bits, and preStepIndex is 8 bits.
        // We'll trust the DUT implements standard IMA.

        // Standard IMA step index adjustment table (indexed by PCM[3:0]):
        int step_adjust [0:15] = '{-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8};

        // Send PCM=4 (adjust +2)
        // Expected: stepIndex = 0 + 2 = 2, stepSize = STEP_SIZE_TABLE[2] = 9
        // diff = 9/8 + 9/4*0? PCM=4: sign=0, magnitude=4? Actually PCM=4 is 0100: sign=0, magnitude=4
        // diff = stepSize/8 + stepSize/4*4 = 1 + 9 = 10? Wait: stepSize=9: 9/8=1, 9/4=2, 2*4=8, diff=9
        // predicted = 100 + 9 = 109
        expected_step = get_expected_step_size(7'd2);
        expected_samp = predictor_val + (expected_step / 8) + (expected_step / 4) * 4;
        send_sample(4'd4, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] dynamic update: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end
        // Update expected state
        predictor_val = expected_samp;
        current_step_index = 7'd2;

        // Send PCM=15 (adjust +8) -> stepIndex = 2+8=10, stepSize=50
        expected_step = get_expected_step_size(7'd10);
        // PCM=15: sign=1, magnitude=7 -> diff = -(stepSize/8 + stepSize/4*7) = -(6 + 12*7) = -(6+84) = -90
        // predicted = predictor_val - 90 = 109 - 90 = 19
        expected_samp = predictor_val - (expected_step / 8 + (expected_step / 4) * 7);
        send_sample(4'd15, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] dynamic update 2: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        $display("PASS: step_size_update_dynamic");
    endtask

    // Test: step index clamping at 0
    task automatic test_step_index_clamp_min();
        logic [15:0] samp;
        logic        valid;
        logic [15:0] predictor_val;

        $display("Running test_step_index_clamp_min...");
        apply_reset();

        // Start with step index 0, send PCM that would decrease index (e.g., PCM=0 adjusts by -1)
        // Index should clamp at 0, stepSize remains 7
        predictor_val = 16'd50;
        load_state(predictor_val, 7'd0);

        // Send PCM=0 (adjust -1) -> stepIndex stays 0, stepSize=7
        // diff = 7/8 = 0
        // predicted = 50 + 0 = 50
        send_sample(4'd0, samp, valid);
        if (samp !== 16'd50) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp min: Expected outSamp=50, got %0d", samp);
        end

        // Send another PCM=0, should still be stepSize=7
        send_sample(4'd0, samp, valid);
        if (samp !== 16'd50) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp min 2: Expected outSamp=50, got %0d", samp);
        end

        $display("PASS: step_index_clamp_min");
    endtask

    // Test: step index clamping at 88
    task automatic test_step_index_clamp_max();
        logic [15:0] samp;
        logic        valid;
        logic [15:0] predictor_val;

        $display("Running test_step_index_clamp_max...");
        apply_reset();

        // Start with step index 88, send PCM that would increase index (e.g., PCM=15 adjusts +8)
        // Index should clamp at 88, stepSize remains 32767
        predictor_val = 16'd1000;
        load_state(predictor_val, 7'd88);

        // Send PCM=15 (adjust +8) -> stepIndex stays 88, stepSize=32767
        // diff = -(32767/8 + 32767/4*7) = -(4095 + 8191*7) = -(4095 + 57337) = -61432
        // predicted = 1000 - 61432 = -60432, but clamped to 16-bit signed: -32768
        // Actually the DUT clamps to 16-bit signed range.
        expected_samp = 16'h8000; // -32768
        send_sample(4'd15, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp max: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        // Send PCM=15 again, should still use stepSize=32767
        // predictor is now -32768, diff = -61432, sum = -94200, clamped to -32768
        send_sample(4'd15, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp max 2: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        $display("PASS: step_index_clamp_max");
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;

        // Release reset
        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        // Run all tests
        test_step_index_zero();
        test_step_index_max();
        test_step_index_out_of_range();
        test_step_index_intermediate();
        test_step_size_update_dynamic();
        test_step_index_clamp_min();
        test_step_index_clamp_max();

        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

endmodule
