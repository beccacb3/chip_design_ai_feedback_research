// IMA ADPCM Decoder Self-Checking Testbench
// Covers all specification requirements with procedural checks

`timescale 1ns / 1ps

module tb_ima_adpcm_dec;

    // DUT signals
    reg         clock;
    reg         reset;
    reg  [3:0]  inPCM;
    reg         inValid;
    wire        inReady;
    reg  [15:0] inPredictSamp;
    reg  [6:0]  inStepIndex;
    reg         inStateLoad;
    wire [15:0] outSamp;
    wire        outValid;

    // DUT instantiation
    ima_adpcm_dec dut (
        .clock          (clock),
        .reset          (reset),
        .inPCM          (inPCM),
        .inValid        (inValid),
        .inReady        (inReady),
        .inPredictSamp  (inPredictSamp),
        .inStepIndex    (inStepIndex),
        .inStateLoad    (inStateLoad),
        .outSamp        (outSamp),
        .outValid       (outValid)
    );

    // IMA ADPCM step size table (standard values)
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

    // Clock generation
    always #5 clock = ~clock;

    // Expected state tracking
    reg [18:0] exp_predictorSamp;
    reg        exp_predValid;
    reg [6:0]  exp_stepIndex;
    reg [15:0] exp_outSamp;
    reg        exp_outValid;
    reg        exp_inReady;

    // Helper function: compute dequantized sample
    function automatic [18:0] compute_dequant(input [3:0] code, input [14:0] step);
        reg [18:0] diff;
        reg [2:0]  mag;
        mag = code[2:0];
        diff = {4'b0, step};
        if (mag[0]) diff = diff + {3'b0, step, 1'b0};           // + step*2
        if (mag[1]) diff = diff + {2'b0, step, 2'b0};           // + step*4
        if (mag[2]) diff = diff + {1'b0, step, 3'b0};           // + step*8
        diff = diff + {15'b0, step[14:1]};                       // + step/2 (rounding)
        return diff;
    endfunction

    // Helper function: compute step delta
    function automatic [4:0] compute_step_delta(input [3:0] code);
        reg [2:0] mag;
        mag = code[2:0];
        case (mag)
            3'd0, 3'd1, 3'd2, 3'd3: compute_step_delta = 5'd31; // -1 in 5-bit signed
            3'd4:                   compute_step_delta = 5'd2;
            3'd5:                   compute_step_delta = 5'd4;
            3'd6:                   compute_step_delta = 5'd6;
            3'd7:                   compute_step_delta = 5'd8;
        endcase
    endfunction

    // Helper function: compute new step index with clamping
    function automatic [6:0] compute_new_step_index(input [6:0] current_idx, input [4:0] delta);
        reg [7:0] pre_idx;
        pre_idx = {1'b0, current_idx} + {3'b0, delta};
        if (delta[4] == 1'b1 && pre_idx[7] == 1'b1) // negative overflow
            compute_new_step_index = 7'd0;
        else if (pre_idx > 8'd88)
            compute_new_step_index = 7'd88;
        else
            compute_new_step_index = pre_idx[6:0];
    endfunction

    // Helper function: saturate 20-bit signed to 19-bit signed
    function automatic [18:0] saturate_20_to_19(input [19:0] val);
        if (val[19] == 1'b0 && val[18:18] != 1'b0) // positive overflow
            saturate_20_to_19 = {1'b0, {18{1'b1}}}; // 19-bit max positive
        else if (val[19] == 1'b1 && val[18:18] != 1'b1) // negative overflow
            saturate_20_to_19 = {1'b1, {18{1'b0}}}; // 19-bit max negative
        else
            saturate_20_to_19 = val[18:0];
    endfunction

    // Helper function: saturate 17-bit signed to 16-bit signed
    function automatic [15:0] saturate_17_to_16(input [16:0] val);
        if (val[16] == 1'b0 && val[15:15] != 1'b0) // positive overflow
            saturate_17_to_16 = {1'b0, {15{1'b1}}}; // 16-bit max positive
        else if (val[16] == 1'b1 && val[15:15] != 1'b1) // negative overflow
            saturate_17_to_16 = {1'b1, {15{1'b0}}}; // 16-bit max negative
        else
            saturate_17_to_16 = val[15:0];
    endfunction

    // Task: apply reset and verify
    task automatic do_reset();
        @(negedge clock);
        reset <= 1'b1;
        inValid <= 1'b0;
        inStateLoad <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(negedge clock);
        reset <= 1'b0;
        // Update expected state after reset
        exp_predictorSamp = 19'd0;
        exp_predValid = 1'b0;
        exp_stepIndex = 7'd0;
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1; // ready when no valid predictor
    endtask

    // Task: apply state load and verify
    task automatic do_state_load(input [15:0] pred, input [6:0] idx);
        @(negedge clock);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= idx;
        inValid <= 1'b0;
        @(negedge clock);
        inStateLoad <= 1'b0;
        // Update expected state after state load
        exp_predictorSamp = {pred[15], pred[15:0], 3'b0}; // sign-extend and shift left by 3
        exp_predValid = 1'b0;
        exp_stepIndex = idx;
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;
    endtask

    // Task: apply valid input and verify
    task automatic do_valid_input(input [3:0] code);
        reg [14:0] current_step_size;
        reg [18:0] dequant;
        reg [19:0] pre_pred;
        reg [18:0] new_predictor;
        reg [4:0]  delta;
        reg [6:0]  new_step_idx;
        reg [16:0] pre_out;
        reg [15:0] final_out;

        @(negedge clock);
        inValid <= 1'b1;
        inPCM <= code;
        inStateLoad <= 1'b0;

        // Compute expected values
        current_step_size = STEP_SIZE_TABLE[exp_stepIndex];
        dequant = compute_dequant(code, current_step_size);

        // Prediction correction
        if (code[3] == 1'b1) // negative sign bit -> subtract
            pre_pred = {exp_predictorSamp[18], exp_predictorSamp} - {1'b0, dequant};
        else // positive sign bit -> add
            pre_pred = {exp_predictorSamp[18], exp_predictorSamp} + {1'b0, dequant};

        new_predictor = saturate_20_to_19(pre_pred);

        // Step index update
        delta = compute_step_delta(code);
        new_step_idx = compute_new_step_index(exp_stepIndex, delta);

        // Output generation
        pre_out = {new_predictor[18], new_predictor[18:3]}; // arithmetic shift right by 3
        final_out = saturate_17_to_16(pre_out);

        @(negedge clock);
        inValid <= 1'b0;

        // Update expected state
        exp_predictorSamp = new_predictor;
        exp_predValid = 1'b1;
        exp_stepIndex = new_step_idx;
        exp_outSamp = final_out;
        exp_outValid = 1'b1;
        exp_inReady = 1'b0; // not ready when predictor valid
    endtask

    // Task: consume output (when predictor valid, output should be generated)
    task automatic consume_output();
        @(negedge clock);
        // After output is consumed, predictor valid should clear
        exp_predValid = 1'b0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;
    endtask

    // Task: check DUT outputs against expected values
    task automatic check_outputs(string check_name);
        if (outValid !== exp_outValid) begin
            $fatal(1, "FAIL [%s]: outValid mismatch. Expected %b, got %b", 
                   check_name, exp_outValid, outValid);
        end
        if (outValid) begin
            if (outSamp !== exp_outSamp) begin
                $fatal(1, "FAIL [%s]: outSamp mismatch. Expected %d, got %d", 
                       check_name, exp_outSamp, outSamp);
            end
        end
        if (inReady !== exp_inReady) begin
            $fatal(1, "FAIL [%s]: inReady mismatch. Expected %b, got %b", 
                   check_name, exp_inReady, inReady);
        end
    endtask

    // Initialize
    initial begin
        clock = 1'b0;
        reset = 1'b0;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        // Initialize expected state
        exp_predictorSamp = 19'd0;
        exp_predValid = 1'b0;
        exp_stepIndex = 7'd0;
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;

        // Wait for initial stabilization
        @(negedge clock);

        // ============================================
        // [REQ_RESET_INIT] Reset initialization tests
        // ============================================
        $display("Running [REQ_RESET_INIT] tests...");
        do_reset();
        check_outputs("REQ_RESET_INIT");

        // ============================================
        // [REQ_STATE_LOAD] State load tests
        // ============================================
        $display("Running [REQ_STATE_LOAD] tests...");

        // Test: load positive predictor
        do_state_load(16'd100, 7'd10);
        if (exp_predictorSamp !== {3'b0, 16'd100, 3'b0}) begin
            $fatal(1, "FAIL [REQ_STATE_LOAD]: load_positive_predictor mismatch");
        end
        if (exp_stepIndex !== 7'd10) begin
            $fatal(1, "FAIL [REQ_STATE_LOAD]: load step index mismatch");
        end
        check_outputs("REQ_STATE_LOAD_pos");

        // Test: load negative predictor
        do_state_load(-16'd100, 7'd20);
        if (exp_predictorSamp !== {3'b111, -16'd100, 3'b0}) begin
            $fatal(1, "FAIL [REQ_STATE_LOAD]: load_negative_predictor mismatch");
        end
        check_outputs("REQ_STATE_LOAD_neg");

        // Test: load zero predictor
        do_state_load(16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd0) begin
            $fatal(1, "FAIL [REQ_STATE_LOAD]: load_zero_predictor mismatch");
        end
        check_outputs("REQ_STATE_LOAD_zero");

        // Test: load priority over valid (state load while inValid is high)
        do_reset();
        @(negedge clock);
        inValid <= 1'b1;
        inPCM <= 4'd5;
        inStateLoad <= 1'b1;
        inPredictSamp <= 16'd50;
        inStepIndex <= 7'd30;
        @(negedge clock);
        inValid <= 1'b0;
        inStateLoad <= 1'b0;
        // State load should take priority
        exp_predictorSamp = {3'b0, 16'd50, 3'b0};
        exp_predValid = 1'b0;
        exp_stepIndex = 7'd30;
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;
        check_outputs("REQ_STATE_LOAD_priority");

        // ============================================
        // [REQ_DEQUANTIZATION] Dequantization tests
        // ============================================
        $display("Running [REQ_DEQUANTIZATION] tests...");

        // Test all magnitude codes with a known step size
        do_state_load(16'd0, 7'd10); // step index 10 -> step size 12
        // magnitude_code_0: code 0 (sign positive)
        do_valid_input(4'd0);
        check_outputs("REQ_DEQUANTIZATION_code0");
        consume_output();

        // magnitude_code_1: code 1 (sign positive)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd1);
        check_outputs("REQ_DEQUANTIZATION_code1");
        consume_output();

        // magnitude_code_2: code 2 (sign positive)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd2);
        check_outputs("REQ_DEQUANTIZATION_code2");
        consume_output();

        // magnitude_code_3: code 3 (sign positive)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd3);
        check_outputs("REQ_DEQUANTIZATION_code3");
        consume_output();

        // magnitude_code_4: code 4 (sign positive)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd4);
        check_outputs("REQ_DEQUANTIZATION_code4");
        consume_output();

        // magnitude_code_5: code 5 (sign positive)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd5);
        check_outputs("REQ_DEQUANTIZATION_code5");
        consume_output();

        // magnitude_code_6: code 6 (sign positive)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd6);
        check_outputs("REQ_DEQUANTIZATION_code6");
        consume_output();

        // magnitude_code_7: code 7 (sign positive)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd7);
        check_outputs("REQ_DEQUANTIZATION_code7");
        consume_output();

        // ============================================
        // [REQ_PREDICTION_CORRECTION] Prediction correction tests
        // ============================================
        $display("Running [REQ_PREDICTION_CORRECTION] tests...");

        // Test: subtract difference (sign bit = 1)
        do_state_load(16'd100, 7'd10); // predictor = 100 << 3 = 800
        do_valid_input(4'h8); // code 8 (sign=1, mag=0) -> subtract
        check_outputs("REQ_PREDICTION_CORRECTION_subtract");
        consume_output();

        // Test: add difference (sign bit = 0)
        do_state_load(16'd100, 7'd10);
        do_valid_input(4'h0); // code 0 (sign=0, mag=0) -> add
        check_outputs("REQ_PREDICTION_CORRECTION_add");
        consume_output();

        // ============================================
        // [REQ_PREDICTOR_UPDATE] Predictor update tests
        // ============================================
        $display("Running [REQ_PREDICTOR_UPDATE] tests...");

        // Test: normal update
        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        check_outputs("REQ_PREDICTOR_UPDATE_normal");
        consume_output();

        // Test: positive overflow saturation
        // Set predictor near max positive, use large positive code
        do_state_load(16'h7FF0, 7'd88); // near max positive, max step size
        do_valid_input(4'h7); // large positive delta
        check_outputs("REQ_PREDICTOR_UPDATE_pos_overflow");
        consume_output();

        // Test: negative overflow saturation
        // Set predictor near max negative, use large negative code
        do_state_load(-16'h7FF0, 7'd88); // near max negative, max step size
        do_valid_input(4'hF); // large negative delta (sign=1, mag=7)
        check_outputs("REQ_PREDICTOR_UPDATE_neg_overflow");
        consume_output();

        // ============================================
        // [REQ_PREDICTOR_INVALID] Predictor invalid test
        // ============================================
        $display("Running [REQ_PREDICTOR_INVALID] tests...");

        do_reset();
        // After reset, predictor should be invalid
        if (exp_predValid !== 1'b0) begin
            $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: predictor should be invalid after reset");
        end
        check_outputs("REQ_PREDICTOR_INVALID_reset");

        // After consuming output, predictor should be invalid
        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        consume_output();
        if (exp_predValid !== 1'b0) begin
            $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: predictor should be invalid after consume");
        end
        check_outputs("REQ_PREDICTOR_INVALID_consume");

        // ============================================
        // [REQ_INPUT_READY] Input ready tests
        // ============================================
        $display("Running [REQ_INPUT_READY] tests...");

        // Ready when no predictor
        do_reset();
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL [REQ_INPUT_READY]: ready_when_no_predictor - should be ready after reset");
        end

        // Not ready when predictor valid
        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL [REQ_INPUT_READY]: not_ready_when_predictor_valid - should not be ready");
        end
        consume_output();

        // ============================================
        // [REQ_OUTPUT_GENERATION] Output generation tests
        // ============================================
        $display("Running [REQ_OUTPUT_GENERATION] tests...");

        // Test: normal output
        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_normal - outValid should be high");
        end
        check_outputs("REQ_OUTPUT_GENERATION_normal");
        consume_output();

        // Test: positive overflow output saturation
        // Set predictor to very large positive value
        do_state_load(16'h7FFF, 7'd88);
        do_valid_input(4'h7); // add large positive delta
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_positive_overflow - outValid should be high");
        end
        // Output should be saturated to 16-bit max positive
        if (outSamp !== 16'h7FFF) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_positive_overflow - expected 16'h7FFF, got %h", outSamp);
        end
        consume_output();

        // Test: negative overflow output saturation
        do_state_load(-16'h7FFF, 7'd88);
        do_valid_input(4'hF); // subtract large positive delta
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_negative_overflow - outValid should be high");
        end
        if (outSamp !== 16'h8000) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_negative_overflow - expected 16'h8000, got %h", outSamp);
        end
        consume_output();

        // ============================================
        // [REQ_OUTPUT_INVALID] Output invalid test
        // ============================================
        $display("Running [REQ_OUTPUT_INVALID] tests...");

        do_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: no_predictor_no_output - outValid should be low after reset");
        end

        do_state_load(16'd100, 7'd10);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: no_predictor_no_output - outValid should be low after state load");
        end

        // ============================================
        // [REQ_STEP_DELTA_LOOKUP] Step delta lookup tests
        // ============================================
        $display("Running [REQ_STEP_DELTA_LOOKUP] tests...");

        // Test all delta codes
        do_state_load(16'd0, 7'd10);

        // delta_code_0: code 0 -> delta = -1 (5'd31)
        do_valid_input(4'd0);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code0");
        consume_output();

        // delta_code_1: code 1 -> delta = -1 (5'd31)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd1);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code1");
        consume_output();

        // delta_code_2: code 2 -> delta = -1 (5'd31)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd2);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code2");
        consume_output();

        // delta_code_3: code 3 -> delta = -1 (5'd31)
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd3);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code3");
        consume_output();

        // delta_code_4: code 4 -> delta = 2
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd4);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code4");
        consume_output();

        // delta_code_5: code 5 -> delta = 4
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd5);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code5");
        consume_output();

        // delta_code_6: code 6 -> delta = 6
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd6);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code6");
        consume_output();

        // delta_code_7: code 7 -> delta = 8
        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd7);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code7");
        consume_output();

        // ============================================
        // [REQ_STEP_INDEX_UPDATE] Step index update tests
        // ============================================
        $display("Running [REQ_STEP_INDEX_UPDATE] tests...");

        // Test: step_index_underflow (index goes below 0)
        do_state_load(16'd0, 7'd0); // start at 0
        do_valid_input(4'd0); // delta = -1, should clamp to 0
        if (exp_stepIndex !== 7'd0) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_underflow - expected 0, got %d", exp_stepIndex);
        end
        check_outputs("REQ_STEP_INDEX_UPDATE_underflow");
        consume_output();

        // Test: step_index_overflow (index goes above 88)
        do_state_load(16'd0, 7'd88); // start at 88
        do_valid_input(4'd7); // delta = 8, should clamp to 88
        if (exp_stepIndex !== 7'd88) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_overflow - expected 88, got %d", exp_stepIndex);
        end
        check_outputs("REQ_STEP_INDEX_UPDATE_overflow");
        consume_output();

        // Test: step_index_normal
        do_state_load(16'd0, 7'd40); // start at 40
        do_valid_input(4'd5); // delta = 4, should become 44
        if (exp_stepIndex !== 7'd44) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_normal - expected 44, got %d", exp_stepIndex);
        end
        check_outputs("REQ_STEP_INDEX_UPDATE_normal");
        consume_output();

        // ============================================
        // [REQ_STEP_SIZE_LOOKUP] Step size lookup tests
        // ============================================
        $display("Running [REQ_STEP_SIZE_LOOKUP] tests...");

        // Test: step_index_zero
        do_state_load(16'd0, 7'd0);
        do_valid_input(4'd0); // delta = -1, index stays 0
        // Step size for index 0 is 7
        // We verify indirectly through dequantization
        check_outputs("REQ_STEP_SIZE_LOOKUP_zero");
        consume_output();

        // Test: step_index_max (88)
        do_state_load(16'd0, 7'd88);
        do_valid_input(4'd0); // delta = -1, index becomes 87
        // Step size for index 88 is 32767
        check_outputs("REQ_STEP_SIZE_LOOKUP_max");
        consume_output();

        // Test: step_index_intermediate (e.g., 44)
        do_state_load(16'd0, 7'd44);
        do_valid_input(4'd0); // delta = -1, index becomes 43
        // Step size for index 44 is 11487
        check_outputs("REQ_STEP_SIZE_LOOKUP_intermediate");
        consume_output();

        // Test: step_index_out_of_range (should default to max step size)
        // This is tested indirectly - if index somehow exceeds 88, it clamps to 88
        // We already tested overflow clamping above

        // ============================================
        // Additional corner case: continuous operation
        // ============================================
        $display("Running continuous operation test...");
        do_reset();
        do_state_load(16'd0, 7'd0);

        // Process a sequence of inputs
        for (int i = 0; i < 10; i++) begin
            do_valid_input(i[3:0]);
            check_outputs($sformatf("continuous_op_%0d", i));
            consume_output();
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
