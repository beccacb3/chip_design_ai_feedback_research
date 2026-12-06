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
    // Use a function to look up values instead of an unpacked array
    // to avoid Icarus Verilog syntax issues.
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
            default: get_step_size = 15'd32767; // out-of-range defaults to max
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

    // Function to compute expected output sample based on IMA ADPCM algorithm
    // This uses the standard IMA ADPCM decoding formula
    function automatic logic [15:0] compute_expected_output(
        input [15:0] predictor,
        input [6:0] step_index,
        input [3:0] pcm
    );
        logic [14:0] step_size;
        logic [18:0] diff;
        logic [19:0] new_pred;
        logic [3:0] magnitude;
        logic sign;
        logic [18:0] temp1;
        logic [18:0] temp2;

        step_size = get_step_size(step_index);
        sign = pcm[3];
        magnitude = pcm[2:0];

        // diff = step_size/8 + step_size/4 * magnitude
        temp1 = step_size / 8;
        temp2 = (step_size / 4) * magnitude;
        diff = temp1 + temp2;

        if (sign == 1'b1) begin
            // Negative difference
            new_pred = {1'b0, predictor} - {1'b0, diff};
        end else begin
            // Positive difference
            new_pred = {1'b0, predictor} + {1'b0, diff};
        end

        // Clamp to 16-bit signed range
        if (new_pred[19] == 1'b1) begin
            // Negative overflow
            if (new_pred < 20'hFFF8000) begin
                compute_expected_output = 16'h8000;
            end else begin
                compute_expected_output = new_pred[15:0];
            end
        end else begin
            // Positive overflow
            if (new_pred > 20'h0007FFF) begin
                compute_expected_output = 16'h7FFF;
            end else begin
                compute_expected_output = new_pred[15:0];
            end
        end
    endfunction

    // Test: step_index_zero
    task automatic test_step_index_zero;
        logic [15:0] samp;
        logic        valid;
        logic [15:0] expected_samp;

        $display("Running test_step_index_zero...");
        apply_reset();

        // Load state with step index 0, predictor=100
        load_state(16'd100, 7'd0);

        // Send PCM=0, expect output based on step size 7
        expected_samp = compute_expected_output(16'd100, 7'd0, 4'd0);
        send_sample(4'd0, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero PCM=0: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        // Reload state and test PCM=1
        load_state(16'd100, 7'd0);
        expected_samp = compute_expected_output(16'd100, 7'd0, 4'd1);
        send_sample(4'd1, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_zero PCM=1: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        $display("PASS: step_index_zero");
    endtask

    // Test: step_index_max (88)
    task automatic test_step_index_max;
        logic [15:0] samp;
        logic        valid;
        logic [15:0] expected_samp;

        $display("Running test_step_index_max...");
        apply_reset();

        // Load state with step index 88, predictor=1000
        load_state(16'd1000, 7'd88);

        // Send PCM=0
        expected_samp = compute_expected_output(16'd1000, 7'd88, 4'd0);
        send_sample(4'd0, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_max PCM=0: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        // Reload state and test PCM=1
        load_state(16'd1000, 7'd88);
        expected_samp = compute_expected_output(16'd1000, 7'd88, 4'd1);
        send_sample(4'd1, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_max PCM=1: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        $display("PASS: step_index_max");
    endtask

    // Test: step_index_out_of_range (>88)
    task automatic test_step_index_out_of_range;
        logic [15:0] samp;
        logic        valid;
        logic [15:0] expected_samp;

        $display("Running test_step_index_out_of_range...");
        apply_reset();

        // Load state with step index 89 (out of range), predictor=500
        // Step size should default to 32767 (max)
        load_state(16'd500, 7'd89);

        // Send PCM=0
        expected_samp = compute_expected_output(16'd500, 7'd89, 4'd0);
        send_sample(4'd0, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range 89: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        // Test with index 127 (max 7-bit)
        load_state(16'd500, 7'd127);
        expected_samp = compute_expected_output(16'd500, 7'd127, 4'd0);
        send_sample(4'd0, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_out_of_range 127: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        $display("PASS: step_index_out_of_range");
    endtask

    // Test: step_index_intermediate
    task automatic test_step_index_intermediate;
        logic [15:0] samp;
        logic        valid;
        logic [15:0] expected_samp;
        logic [15:0] predictor_val;
        integer      i;
        integer      idx;
        // Test several intermediate indices
        integer test_indices[0:7];

        $display("Running test_step_index_intermediate...");
        apply_reset();

        // Initialize test indices
        test_indices[0] = 10;
        test_indices[1] = 20;
        test_indices[2] = 30;
        test_indices[3] = 40;
        test_indices[4] = 50;
        test_indices[5] = 60;
        test_indices[6] = 70;
        test_indices[7] = 80;

        predictor_val = 16'd2000;

        for (i = 0; i < 8; i = i + 1) begin
            idx = test_indices[i];
            load_state(predictor_val, idx[6:0]);

            // Send PCM=0 to get predictable output
            expected_samp = compute_expected_output(predictor_val, idx[6:0], 4'd0);
            send_sample(4'd0, samp, valid);
            if (samp !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] step_index_intermediate idx=%0d: Expected outSamp=%0d, got %0d",
                       idx, expected_samp, samp);
            end
        end

        $display("PASS: step_index_intermediate");
    endtask

    // Test: step size update after each sample (dynamic step index change)
    task automatic test_step_size_update_dynamic;
        logic [15:0] samp;
        logic        valid;
        logic [15:0] expected_samp;
        logic [15:0] predictor_val;
        logic [6:0]  current_step_index;

        $display("Running test_step_size_update_dynamic...");
        apply_reset();

        // Start with step index 0, predictor=100
        predictor_val = 16'd100;
        current_step_index = 7'd0;
        load_state(predictor_val, current_step_index);

        // Send PCM=4 (adjust +2 per standard IMA table)
        // Expected: stepIndex = 0 + 2 = 2, stepSize = get_step_size(2) = 9
        expected_samp = compute_expected_output(predictor_val, current_step_index, 4'd4);
        send_sample(4'd4, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] dynamic update PCM=4: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end
        // Update expected state: predictor becomes output, step index becomes 2
        predictor_val = expected_samp;
        current_step_index = 7'd2;

        // Send PCM=15 (adjust +8) -> stepIndex = 2+8=10, stepSize = get_step_size(10) = 50
        expected_samp = compute_expected_output(predictor_val, current_step_index, 4'd15);
        send_sample(4'd15, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] dynamic update PCM=15: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        $display("PASS: step_size_update_dynamic");
    endtask

    // Test: step index clamping at 0
    task automatic test_step_index_clamp_min;
        logic [15:0] samp;
        logic        valid;
        logic [15:0] expected_samp;
        logic [15:0] predictor_val;

        $display("Running test_step_index_clamp_min...");
        apply_reset();

        // Start with step index 0, predictor=50
        predictor_val = 16'd50;
        load_state(predictor_val, 7'd0);

        // Send PCM=0 (adjust -1) -> stepIndex stays 0, stepSize=7
        expected_samp = compute_expected_output(predictor_val, 7'd0, 4'd0);
        send_sample(4'd0, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp min 1: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        // Update predictor to output value, step index should still be 0
        predictor_val = expected_samp;

        // Send another PCM=0, should still use stepSize=7
        expected_samp = compute_expected_output(predictor_val, 7'd0, 4'd0);
        send_sample(4'd0, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp min 2: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        $display("PASS: step_index_clamp_min");
    endtask

    // Test: step index clamping at 88
    task automatic test_step_index_clamp_max;
        logic [15:0] samp;
        logic        valid;
        logic [15:0] expected_samp;
        logic [15:0] predictor_val;

        $display("Running test_step_index_clamp_max...");
        apply_reset();

        // Start with step index 88, predictor=1000
        predictor_val = 16'd1000;
        load_state(predictor_val, 7'd88);

        // Send PCM=15 (adjust +8) -> stepIndex stays 88, stepSize=32767
        expected_samp = compute_expected_output(predictor_val, 7'd88, 4'd15);
        send_sample(4'd15, samp, valid);
        if (samp !== expected_samp) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] clamp max 1: Expected outSamp=%0d, got %0d", expected_samp, samp);
        end

        // Update predictor to output value, step index should still be 88
        predictor_val = expected_samp;

        // Send PCM=15 again, should still use stepSize=32767
        expected_samp = compute_expected_output(predictor_val, 7'd88, 4'd15);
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
