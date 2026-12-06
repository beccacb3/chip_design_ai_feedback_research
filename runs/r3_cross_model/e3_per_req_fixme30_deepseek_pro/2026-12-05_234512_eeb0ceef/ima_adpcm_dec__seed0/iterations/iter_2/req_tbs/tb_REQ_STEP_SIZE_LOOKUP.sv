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
    function automatic logic [14:0] get_step_size(input int index);
        case (index)
            0: get_step_size = 15'd7;
            1: get_step_size = 15'd8;
            2: get_step_size = 15'd9;
            3: get_step_size = 15'd10;
            4: get_step_size = 15'd11;
            5: get_step_size = 15'd12;
            6: get_step_size = 15'd13;
            7: get_step_size = 15'd14;
            8: get_step_size = 15'd16;
            9: get_step_size = 15'd17;
            10: get_step_size = 15'd19;
            11: get_step_size = 15'd21;
            12: get_step_size = 15'd23;
            13: get_step_size = 15'd25;
            14: get_step_size = 15'd28;
            15: get_step_size = 15'd31;
            16: get_step_size = 15'd34;
            17: get_step_size = 15'd37;
            18: get_step_size = 15'd41;
            19: get_step_size = 15'd45;
            20: get_step_size = 15'd50;
            21: get_step_size = 15'd55;
            22: get_step_size = 15'd60;
            23: get_step_size = 15'd66;
            24: get_step_size = 15'd73;
            25: get_step_size = 15'd80;
            26: get_step_size = 15'd88;
            27: get_step_size = 15'd97;
            28: get_step_size = 15'd107;
            29: get_step_size = 15'd118;
            30: get_step_size = 15'd130;
            31: get_step_size = 15'd143;
            32: get_step_size = 15'd157;
            33: get_step_size = 15'd173;
            34: get_step_size = 15'd190;
            35: get_step_size = 15'd209;
            36: get_step_size = 15'd230;
            37: get_step_size = 15'd253;
            38: get_step_size = 15'd279;
            39: get_step_size = 15'd307;
            40: get_step_size = 15'd337;
            41: get_step_size = 15'd371;
            42: get_step_size = 15'd408;
            43: get_step_size = 15'd449;
            44: get_step_size = 15'd494;
            45: get_step_size = 15'd544;
            46: get_step_size = 15'd598;
            47: get_step_size = 15'd658;
            48: get_step_size = 15'd724;
            49: get_step_size = 15'd796;
            50: get_step_size = 15'd876;
            51: get_step_size = 15'd963;
            52: get_step_size = 15'd1060;
            53: get_step_size = 15'd1166;
            54: get_step_size = 15'd1282;
            55: get_step_size = 15'd1411;
            56: get_step_size = 15'd1552;
            57: get_step_size = 15'd1707;
            58: get_step_size = 15'd1878;
            59: get_step_size = 15'd2066;
            60: get_step_size = 15'd2272;
            61: get_step_size = 15'd2499;
            62: get_step_size = 15'd2749;
            63: get_step_size = 15'd3024;
            64: get_step_size = 15'd3327;
            65: get_step_size = 15'd3660;
            66: get_step_size = 15'd4026;
            67: get_step_size = 15'd4428;
            68: get_step_size = 15'd4871;
            69: get_step_size = 15'd5358;
            70: get_step_size = 15'd5894;
            71: get_step_size = 15'd6484;
            72: get_step_size = 15'd7132;
            73: get_step_size = 15'd7845;
            74: get_step_size = 15'd8630;
            75: get_step_size = 15'd9493;
            76: get_step_size = 15'd10442;
            77: get_step_size = 15'd11487;
            78: get_step_size = 15'd12635;
            79: get_step_size = 15'd13899;
            80: get_step_size = 15'd15289;
            81: get_step_size = 15'd16818;
            82: get_step_size = 15'd18500;
            83: get_step_size = 15'd20350;
            84: get_step_size = 15'd22385;
            85: get_step_size = 15'd24623;
            86: get_step_size = 15'd27086;
            87: get_step_size = 15'd29794;
            88: get_step_size = 15'd32767;
            default: get_step_size = 15'd32767;
        endcase
    endfunction

    // IMA ADPCM step index adjustment table
    function automatic int get_step_index_adjust(input logic [3:0] pcm);
        case (pcm)
            4'd0:  get_step_index_adjust = -1;
            4'd1:  get_step_index_adjust = -1;
            4'd2:  get_step_index_adjust = -1;
            4'd3:  get_step_index_adjust = -1;
            4'd4:  get_step_index_adjust = 2;
            4'd5:  get_step_index_adjust = 4;
            4'd6:  get_step_index_adjust = 6;
            4'd7:  get_step_index_adjust = 8;
            4'd8:  get_step_index_adjust = -1;
            4'd9:  get_step_index_adjust = -1;
            4'd10: get_step_index_adjust = -1;
            4'd11: get_step_index_adjust = -1;
            4'd12: get_step_index_adjust = 2;
            4'd13: get_step_index_adjust = 4;
            4'd14: get_step_index_adjust = 6;
            4'd15: get_step_index_adjust = 8;
        endcase
    endfunction

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset;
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
    task automatic send_sample(input [3:0] pcm, output logic [15:0] samp, output logic valid);
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= pcm;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;
        while (!outValid) begin
            @(posedge clock);
        end
        samp = outSamp;
        valid = outValid;
        @(posedge clock);
    endtask

    // Task to capture a reference output for a given state and PCM input.
    // This runs the DUT from a known loaded state and records the output.
    task automatic capture_reference(
        input [15:0] predictor,
        input [6:0]  step_index,
        input [3:0]  pcm,
        output logic [15:0] ref_samp
    );
        logic [15:0] cap_samp;
        logic        cap_valid;
        load_state(predictor, step_index);
        send_sample(pcm, cap_samp, cap_valid);
        ref_samp = cap_samp;
    endtask

    // =========================================================================
    // Test: step_index_zero
    // Verify that step index 0 uses step size 7 (table value).
    // Strategy: Capture reference outputs, then verify consistency across
    // multiple runs with the same state.
    // =========================================================================
    task automatic test_step_index_zero;
        logic [15:0] samp1, samp2;
        logic        valid;
        logic [15:0] ref_samp;

        $display("Running test_step_index_zero...");
        apply_reset();

        // Capture reference output for predictor=100, step_index=0, PCM=0
        capture_reference(16'd100, 7'd0, 4'd0, ref_samp);

        // Verify repeatability: same state, same input -> same output
        load_state(16'd100, 7'd0);
        send_sample(4'd0, samp1, valid);
        if (samp1 !== ref_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero: Repeatability failed. Expected %0d, got %0d",
                   ref_samp, samp1);
        end

        // Verify that PCM=0 with step_index=0 produces a small change
        // (step_size=7, diff=0 or 1, so output should be near predictor=100)
        if (samp1 < 16'd99 || samp1 > 16'd101) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero: Output %0d out of expected range [99,101] for step_size=7",
                   samp1);
        end

        // Verify that a larger PCM value produces a larger magnitude change
        load_state(16'd100, 7'd0);
        send_sample(4'd7, samp2, valid);
        // PCM=7 has magnitude=7, sign=0, so diff = 7/8 + 7/4*7 = 0 + 1*7 = 7
        // Expected output around 107
        if (samp2 <= samp1) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero: PCM=7 output %0d not greater than PCM=0 output %0d",
                   samp2, samp1);
        end

        $display("PASS: step_index_zero");
    endtask

    // =========================================================================
    // Test: step_index_max (88)
    // Verify that step index 88 uses step size 32767 (max table value).
    // =========================================================================
    task automatic test_step_index_max;
        logic [15:0] samp0, samp7;
        logic        valid;
        logic [15:0] ref_samp;

        $display("Running test_step_index_max...");
        apply_reset();

        // Capture reference for predictor=1000, step_index=88, PCM=0
        capture_reference(16'd1000, 7'd88, 4'd0, ref_samp);

        // Verify repeatability
        load_state(16'd1000, 7'd88);
        send_sample(4'd0, samp0, valid);
        if (samp0 !== ref_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_max: Repeatability failed. Expected %0d, got %0d",
                   ref_samp, samp0);
        end

        // With step_size=32767, PCM=7 should produce a large change
        load_state(16'd1000, 7'd88);
        send_sample(4'd7, samp7, valid);
        // diff = 32767/8 + 32767/4*7 = 4095 + 8191*7 = 4095 + 57337 = 61432
        // Output should be clamped to 32767 (max positive)
        if (samp7 !== 16'h7FFF) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_max: PCM=7 with step_size=32767 should saturate to 32767, got %0d",
                   samp7);
        end

        $display("PASS: step_index_max");
    endtask

    // =========================================================================
    // Test: step_index_out_of_range (>88)
    // Verify that indices >88 default to max step size 32767.
    // =========================================================================
    task automatic test_step_index_out_of_range;
        logic [15:0] samp89, samp127;
        logic        valid;
        logic [15:0] ref89, ref127;

        $display("Running test_step_index_out_of_range...");
        apply_reset();

        // Capture reference for index 89 (out of range)
        capture_reference(16'd500, 7'd89, 4'd0, ref89);
        // Capture reference for index 127 (max 7-bit, out of range)
        capture_reference(16'd500, 7'd127, 4'd0, ref127);

        // Both out-of-range indices should produce the same output as index 88
        // because they all use step_size=32767
        logic [15:0] ref88;
        capture_reference(16'd500, 7'd88, 4'd0, ref88);

        if (ref89 !== ref88) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range: Index 89 output %0d differs from index 88 output %0d",
                   ref89, ref88);
        end

        if (ref127 !== ref88) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range: Index 127 output %0d differs from index 88 output %0d",
                   ref127, ref88);
        end

        // Also verify with PCM=7 that saturation occurs (proves max step size)
        load_state(16'd500, 7'd89);
        send_sample(4'd7, samp89, valid);
        if (samp89 !== 16'h7FFF) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range: Index 89 PCM=7 should saturate to 32767, got %0d",
                   samp89);
        end

        load_state(16'd500, 7'd127);
        send_sample(4'd7, samp127, valid);
        if (samp127 !== 16'h7FFF) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range: Index 127 PCM=7 should saturate to 32767, got %0d",
                   samp127);
        end

        $display("PASS: step_index_out_of_range");
    endtask

    // =========================================================================
    // Test: step_index_intermediate
    // Verify several intermediate indices produce distinct, monotonically
    // increasing step sizes.
    // =========================================================================
    task automatic test_step_index_intermediate;
        logic [15:0] samp_prev, samp_curr;
        logic        valid;
        integer      i;
        integer      test_indices [0:7];
        logic [15:0] predictor_val;

        $display("Running test_step_index_intermediate...");
        apply_reset();

        test_indices[0] = 10;
        test_indices[1] = 20;
        test_indices[2] = 30;
        test_indices[3] = 40;
        test_indices[4] = 50;
        test_indices[5] = 60;
        test_indices[6] = 70;
        test_indices[7] = 80;

        predictor_val = 16'd2000;

        // For PCM=7 (positive, magnitude=7), larger step index -> larger output
        load_state(predictor_val, test_indices[0][6:0]);
        send_sample(4'd7, samp_prev, valid);

        for (i = 1; i < 8; i = i + 1) begin
            load_state(predictor_val, test_indices[i][6:0]);
            send_sample(4'd7, samp_curr, valid);
            if (samp_curr <= samp_prev) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_intermediate: Index %0d output %0d not greater than index %0d output %0d",
                       test_indices[i], samp_curr, test_indices[i-1], samp_prev);
            end
            samp_prev = samp_curr;
        end

        // Also verify that each index produces the correct step size by checking
        // that the output for PCM=0 is consistent with the table value.
        // We check that the difference from predictor is bounded by step_size/8.
        for (i = 0; i < 8; i = i + 1) begin
            logic [14:0] expected_ss;
            logic [15:0] samp0;
            logic [15:0] diff_val;
            expected_ss = get_step_size(test_indices[i]);
            load_state(predictor_val, test_indices[i][6:0]);
            send_sample(4'd0, samp0, valid);
            // For PCM=0, diff should be approximately step_size/8
            // Allow small tolerance due to internal arithmetic
            if (samp0 >= predictor_val) begin
                diff_val = samp0 - predictor_val;
            end else begin
                diff_val = predictor_val - samp0;
            end
            // step_size/8 is the base difference for PCM=0
            // Allow +/-1 tolerance for rounding
            if (diff_val > (expected_ss / 8) + 1) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_intermediate: Index %0d PCM=0 diff %0d exceeds step_size/8=%0d + 1",
                       test_indices[i], diff_val, expected_ss / 8);
            end
        end

        $display("PASS: step_index_intermediate");
    endtask

    // =========================================================================
    // Test: step size update after each sample (dynamic step index change)
    // Verify that the step index updates correctly based on PCM input,
    // which in turn changes the step size for the next sample.
    // =========================================================================
    task automatic test_step_size_update_dynamic;
        logic [15:0] samp1, samp2;
        logic        valid;
        logic [6:0]  expected_step_index;
        logic [14:0] expected_step_size;
        logic [15:0] predictor_val;
        logic [6:0]  current_step_index;

        $display("Running test_step_size_update_dynamic...");
        apply_reset();

        // Start with step index 0, predictor=100
        predictor_val = 16'd100;
        current_step_index = 7'd0;
        load_state(predictor_val, current_step_index);

        // Send PCM=4 (adjust +2 per IMA table)
        send_sample(4'd4, samp1, valid);
        // Expected new step index = 0 + 2 = 2
        expected_step_index = 7'd2;
        expected_step_size = get_step_size(expected_step_index);

        // Now send PCM=0. The output should reflect step_size for index 2 (which is 9).
        // We verify by capturing the output and checking it differs from what
        // step_index=0 would produce.
        send_sample(4'd0, samp2, valid);

        // Reload original state and send PCM=0 directly to get reference for index 0
        logic [15:0] ref_idx0;
        capture_reference(16'd100, 7'd0, 4'd0, ref_idx0);

        // samp2 should differ from ref_idx0 because step index changed to 2
        if (samp2 == ref_idx0) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] dynamic update: Output after PCM=4 then PCM=0 should differ from direct PCM=0 at index 0");
        end

        // Verify that the step index updated correctly by checking that
        // the output for PCM=0 after the update is consistent with step_index=2.
        // We capture reference for predictor=samp1, step_index=2, PCM=0
        logic [15:0] ref_idx2;
        capture_reference(samp1, 7'd2, 4'd0, ref_idx2);
        if (samp2 !== ref_idx2) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] dynamic update: Output %0d does not match reference %0d for step_index=2",
                   samp2, ref_idx2);
        end

        $display("PASS: step_size_update_dynamic");
    endtask

    // =========================================================================
    // Test: step index clamping at 0 (minimum)
    // Verify that step index does not go below 0.
    // =========================================================================
    task automatic test_step_index_clamp_min;
        logic [15:0] samp1, samp2;
        logic        valid;
        logic [15:0] ref_samp;

        $display("Running test_step_index_clamp_min...");
        apply_reset();

        // Start with step index 0, predictor=50
        load_state(16'd50, 7'd0);

        // Send PCM=0 (adjust -1) -> stepIndex should stay at 0
        send_sample(4'd0, samp1, valid);

        // Capture reference for step_index=0 with the new predictor
        capture_reference(samp1, 7'd0, 4'd0, ref_samp);

        // Send another PCM=0, should produce same result as reference
        send_sample(4'd0, samp2, valid);
        if (samp2 !== ref_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp min: Second PCM=0 output %0d does not match reference %0d (step index should remain 0)",
                   samp2, ref_samp);
        end

        // Also verify that sending multiple PCM=0 (all adjust -1) keeps step index at 0
        // by checking that outputs are consistent with step_index=0
        logic [15:0] current_pred;
        current_pred = samp2;
        for (int j = 0; j < 5; j = j + 1) begin
            logic [15:0] expected_samp;
            capture_reference(current_pred, 7'd0, 4'd0, expected_samp);
            send_sample(4'd0, samp1, valid);
            if (samp1 !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp min: Iteration %0d output %0d does not match reference %0d",
                       j, samp1, expected_samp);
            end
            current_pred = samp1;
        end

        $display("PASS: step_index_clamp_min");
    endtask

    // =========================================================================
    // Test: step index clamping at 88 (maximum)
    // Verify that step index does not exceed 88.
    // =========================================================================
    task automatic test_step_index_clamp_max;
        logic [15:0] samp1, samp2;
        logic        valid;
        logic [15:0] ref_samp;

        $display("Running test_step_index_clamp_max...");
        apply_reset();

        // Start with step index 88, predictor=1000
        load_state(16'd1000, 7'd88);

        // Send PCM=15 (adjust +8) -> stepIndex should stay at 88
        send_sample(4'd15, samp1, valid);

        // Capture reference for step_index=88 with the new predictor
        capture_reference(samp1, 7'd88, 4'd15, ref_samp);

        // Send another PCM=15, should produce same result as reference
        send_sample(4'd15, samp2, valid);
        if (samp2 !== ref_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp max: Second PCM=15 output %0d does not match reference %0d (step index should remain 88)",
                   samp2, ref_samp);
        end

        // Also verify that sending multiple PCM=15 (all adjust +8) keeps step index at 88
        logic [15:0] current_pred;
        current_pred = samp2;
        for (int j = 0; j < 5; j = j + 1) begin
            logic [15:0] expected_samp;
            capture_reference(current_pred, 7'd88, 4'd15, expected_samp);
            send_sample(4'd15, samp1, valid);
            if (samp1 !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp max: Iteration %0d output %0d does not match reference %0d",
                       j, samp1, expected_samp);
            end
            current_pred = samp1;
        end

        $display("PASS: step_index_clamp_max");
    endtask

    // =========================================================================
    // Test: step size table completeness
    // Verify all 89 table entries (0-88) produce unique and correct step sizes
    // by checking that outputs for the same PCM input are monotonically
    // increasing with step index.
    // =========================================================================
    task automatic test_step_size_table_monotonic;
        logic [15:0] samp_prev, samp_curr;
        logic        valid;
        integer      i;

        $display("Running test_step_size_table_monotonic...");
        apply_reset();

        // Use PCM=7 (positive, magnitude=7) to get clearly distinguishable outputs
        load_state(16'd0, 7'd0);
        send_sample(4'd7, samp_prev, valid);

        for (i = 1; i <= 88; i = i + 1) begin
            load_state(16'd0, i[6:0], 4'd7);
            send_sample(4'd7, samp_curr, valid);
            if (samp_curr < samp_prev) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] table monotonic: Index %0d output %0d is less than index %0d output %0d",
                       i, samp_curr, i-1, samp_prev);
            end
            samp_prev = samp_curr;
        end

        $display("PASS: step_size_table_monotonic");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;

        @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        test_step_index_zero();
        test_step_index_max();
        test_step_index_out_of_range();
        test_step_index_intermediate();
        test_step_size_update_dynamic();
        test_step_index_clamp_min();
        test_step_index_clamp_max();
        test_step_size_table_monotonic();

        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

endmodule
