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

    // Step size table lookup function
    function automatic int get_step_size(input int idx);
        case (idx)
            0:  get_step_size = 7;
            1:  get_step_size = 8;
            2:  get_step_size = 9;
            3:  get_step_size = 10;
            4:  get_step_size = 11;
            5:  get_step_size = 12;
            6:  get_step_size = 13;
            7:  get_step_size = 14;
            8:  get_step_size = 16;
            9:  get_step_size = 17;
            10: get_step_size = 19;
            11: get_step_size = 21;
            12: get_step_size = 23;
            13: get_step_size = 25;
            14: get_step_size = 28;
            15: get_step_size = 31;
            16: get_step_size = 34;
            17: get_step_size = 37;
            18: get_step_size = 41;
            19: get_step_size = 45;
            20: get_step_size = 50;
            21: get_step_size = 55;
            22: get_step_size = 60;
            23: get_step_size = 66;
            24: get_step_size = 73;
            25: get_step_size = 80;
            26: get_step_size = 88;
            27: get_step_size = 97;
            28: get_step_size = 107;
            29: get_step_size = 118;
            30: get_step_size = 130;
            31: get_step_size = 143;
            32: get_step_size = 157;
            33: get_step_size = 173;
            34: get_step_size = 190;
            35: get_step_size = 209;
            36: get_step_size = 230;
            37: get_step_size = 253;
            38: get_step_size = 279;
            39: get_step_size = 307;
            40: get_step_size = 337;
            41: get_step_size = 371;
            42: get_step_size = 408;
            43: get_step_size = 449;
            44: get_step_size = 494;
            45: get_step_size = 544;
            46: get_step_size = 598;
            47: get_step_size = 658;
            48: get_step_size = 724;
            49: get_step_size = 796;
            50: get_step_size = 876;
            51: get_step_size = 963;
            52: get_step_size = 1060;
            53: get_step_size = 1166;
            54: get_step_size = 1282;
            55: get_step_size = 1411;
            56: get_step_size = 1552;
            57: get_step_size = 1707;
            58: get_step_size = 1878;
            59: get_step_size = 2066;
            60: get_step_size = 2272;
            61: get_step_size = 2499;
            62: get_step_size = 2749;
            63: get_step_size = 3024;
            64: get_step_size = 3327;
            65: get_step_size = 3660;
            66: get_step_size = 4026;
            67: get_step_size = 4428;
            68: get_step_size = 4871;
            69: get_step_size = 5358;
            70: get_step_size = 5894;
            71: get_step_size = 6484;
            72: get_step_size = 7132;
            73: get_step_size = 7845;
            74: get_step_size = 8630;
            75: get_step_size = 9493;
            76: get_step_size = 10442;
            77: get_step_size = 11487;
            78: get_step_size = 12635;
            79: get_step_size = 13899;
            80: get_step_size = 15289;
            81: get_step_size = 16818;
            82: get_step_size = 18500;
            83: get_step_size = 20350;
            84: get_step_size = 22385;
            85: get_step_size = 24623;
            86: get_step_size = 27086;
            87: get_step_size = 29794;
            88: get_step_size = 32767;
            default: get_step_size = 32767;
        endcase
    endfunction

    // Index adjustment lookup function
    function automatic int get_index_adjust(input int nibble);
        case (nibble)
            0:  get_index_adjust = -1;
            1:  get_index_adjust = -1;
            2:  get_index_adjust = -1;
            3:  get_index_adjust = -1;
            4:  get_index_adjust = 2;
            5:  get_index_adjust = 4;
            6:  get_index_adjust = 6;
            7:  get_index_adjust = 8;
            8:  get_index_adjust = -1;
            9:  get_index_adjust = -1;
            10: get_index_adjust = -1;
            11: get_index_adjust = -1;
            12: get_index_adjust = 2;
            13: get_index_adjust = 4;
            14: get_index_adjust = 6;
            15: get_index_adjust = 8;
            default: get_index_adjust = 0;
        endcase
    endfunction

    // Helper function: clamp step index to [0, 88]
    function automatic int clamp_step_index(input int idx);
        if (idx < 0)
            clamp_step_index = 0;
        else if (idx > 88)
            clamp_step_index = 88;
        else
            clamp_step_index = idx;
    endfunction

    // Helper function: compute expected output sample only
    function automatic logic [15:0] compute_expected_out(
        input logic [3:0]  nibble,
        input logic [18:0] current_predictor,
        input int          current_step_index
    );
        int step_size;
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [18:0] next_predictor;
        logic [16:0] pre_out;

        step_size = get_step_size(current_step_index);

        // Dequantization
        dequant = step_size >> 3;
        if (nibble[2])
            dequant = dequant + step_size;
        if (nibble[1])
            dequant = dequant + (step_size >> 1);
        if (nibble[0])
            dequant = dequant + (step_size >> 2);

        // Prediction correction
        if (nibble[3])
            pre_pred = {1'b0, current_predictor} - {1'b0, dequant};
        else
            pre_pred = {1'b0, current_predictor} + {1'b0, dequant};

        // Clamp predictor to 19-bit signed range
        if (pre_pred[19]) begin
            next_predictor = 19'h40000;
        end else if (pre_pred > 20'h1FFFF) begin
            next_predictor = 19'h1FFFF;
        end else begin
            next_predictor = pre_pred[18:0];
        end

        // Output generation: divide by 4 (shift right by 2)
        pre_out = next_predictor[18:2];

        // Saturate to 16-bit signed
        if (pre_out[16]) begin
            compute_expected_out = 16'h8000;
        end else if (pre_out > 17'h7FFF) begin
            compute_expected_out = 16'h7FFF;
        end else begin
            compute_expected_out = pre_out[15:0];
        end
    endfunction

    // Helper function: compute next predictor
    function automatic logic [18:0] compute_next_predictor(
        input logic [3:0]  nibble,
        input logic [18:0] current_predictor,
        input int          current_step_index
    );
        int step_size;
        logic [18:0] dequant;
        logic [19:0] pre_pred;

        step_size = get_step_size(current_step_index);

        dequant = step_size >> 3;
        if (nibble[2])
            dequant = dequant + step_size;
        if (nibble[1])
            dequant = dequant + (step_size >> 1);
        if (nibble[0])
            dequant = dequant + (step_size >> 2);

        if (nibble[3])
            pre_pred = {1'b0, current_predictor} - {1'b0, dequant};
        else
            pre_pred = {1'b0, current_predictor} + {1'b0, dequant};

        if (pre_pred[19]) begin
            compute_next_predictor = 19'h40000;
        end else if (pre_pred > 20'h1FFFF) begin
            compute_next_predictor = 19'h1FFFF;
        end else begin
            compute_next_predictor = pre_pred[18:0];
        end
    endfunction

    // Helper function: compute next step index
    function automatic int compute_next_step_index(
        input logic [3:0] nibble,
        input int         current_step_index
    );
        int step_delta;
        int pre_step_idx;

        step_delta = get_index_adjust(nibble);
        pre_step_idx = current_step_index + step_delta;
        compute_next_step_index = clamp_step_index(pre_step_idx);
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        inStateLoad <= 1'b0;
        @(negedge clock);
        reset <= 1'b0;
        @(negedge clock);
    endtask

    // Task: load initial state
    task automatic load_state(
        input logic [15:0] predict_samp,
        input logic [6:0]  step_idx
    );
        inStateLoad <= 1'b1;
        inPredictSamp <= predict_samp;
        inStepIndex <= step_idx;
        @(negedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(negedge clock);
    endtask

    // Task: send a single ADPCM nibble and check output
    task automatic send_nibble_and_check(
        input  logic [3:0]  nibble,
        input  logic [18:0] current_predictor,
        input  int          current_step_index,
        output logic [18:0] next_predictor,
        output int          next_step_index
    );
        logic [15:0] exp_out;
        logic [18:0] exp_next_pred;
        int          exp_next_step;

        // Compute expected values using separate functions
        exp_out = compute_expected_out(nibble, current_predictor, current_step_index);
        exp_next_pred = compute_next_predictor(nibble, current_predictor, current_step_index);
        exp_next_step = compute_next_step_index(nibble, current_step_index);

        // Wait for inReady
        while (!inReady) @(negedge clock);

        // Drive input on negedge to avoid race with DUT sampling on posedge
        inPCM <= nibble;
        inValid <= 1'b1;
        @(negedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for outValid
        while (!outValid) @(negedge clock);

        // Check output
        if (outSamp !== exp_out) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Output mismatch: got %h, expected %h (nibble=%h, pred=%h, step=%0d)",
                   outSamp, exp_out, nibble, current_predictor, current_step_index);
        end

        // Update expected state
        next_predictor = exp_next_pred;
        next_step_index = exp_next_step;

        @(negedge clock);
    endtask

    // Main test sequence
    initial begin
        logic [18:0] predictor;
        int          step_index;
        logic [18:0] next_pred;
        int          next_step;

        // Initialize all signals
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;

        // Hold reset for several cycles
        repeat(5) @(negedge clock);
        reset = 1'b0;
        @(negedge clock);

        // Test 1: output_normal
        $display("Starting output_normal tests...");
        load_state(16'h0000, 7'd0);
        predictor = 19'h00000;
        step_index = 0;

        // Send a sequence of nibbles that produce normal (non-overflow) outputs
        send_nibble_and_check(4'h0, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        send_nibble_and_check(4'h1, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        send_nibble_and_check(4'h8, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        send_nibble_and_check(4'h9, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        $display("PASS: output_normal checks passed");

        // Test 2: output_positive_overflow
        $display("Starting output_positive_overflow tests...");
        // Load state with predictor near positive saturation
        // predictor = 0x1FFF0 (close to max positive 19-bit)
        load_state(16'h7FFC, 7'd0);
        predictor = 19'h1FFF0;
        step_index = 0;

        // Send nibble 0x7 (largest positive delta) to cause overflow
        send_nibble_and_check(4'h7, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        $display("PASS: output_positive_overflow checks passed");

        // Test 3: output_negative_overflow
        $display("Starting output_negative_overflow tests...");
        // Load state with predictor near negative saturation
        // predictor = 19'h40000 (most negative 19-bit signed)
        load_state(16'h8000, 7'd0);
        predictor = 19'h40000;
        step_index = 0;

        // Send nibble 0xF (largest negative delta) to cause negative overflow
        send_nibble_and_check(4'hF, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        $display("PASS: output_negative_overflow checks passed");

        // Test 4: output_boundary - exact max positive without overflow
        $display("Starting output_boundary tests...");
        // predictor = 0x1FFFC gives pre_out = 0x7FFF exactly
        load_state(16'h7FFF, 7'd0);
        predictor = 19'h1FFFC;
        step_index = 0;

        // Send nibble 0x0 (smallest delta) to keep output near boundary
        send_nibble_and_check(4'h0, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        $display("PASS: output_boundary checks passed");

        // Test 5: output_boundary_negative - exact max negative without overflow
        $display("Starting output_boundary_negative tests...");
        // predictor = 0x40000 gives pre_out = 0x10000 (negative overflow in 17-bit)
        // We need predictor such that pre_out = 0x10000 exactly (most negative 16-bit)
        // pre_out = predictor[18:2], so predictor = 19'h40000 gives pre_out = 17'h10000
        load_state(16'h8000, 7'd0);
        predictor = 19'h40000;
        step_index = 0;

        // Send nibble 0x8 (smallest negative delta) to keep output at boundary
        send_nibble_and_check(4'h8, predictor, step_index, next_pred, next_step);
        predictor = next_pred;
        step_index = next_step;

        $display("PASS: output_boundary_negative checks passed");

        // Test 6: reset behavior during output generation
        $display("Starting reset_behavior tests...");
        load_state(16'h0000, 7'd0);
        predictor = 19'h00000;
        step_index = 0;

        // Wait for inReady
        while (!inReady) @(negedge clock);

        // Drive input
        inPCM <= 4'h5;
        inValid <= 1'b1;
        @(negedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Before outValid, assert reset
        reset <= 1'b1;
        @(negedge clock);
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
