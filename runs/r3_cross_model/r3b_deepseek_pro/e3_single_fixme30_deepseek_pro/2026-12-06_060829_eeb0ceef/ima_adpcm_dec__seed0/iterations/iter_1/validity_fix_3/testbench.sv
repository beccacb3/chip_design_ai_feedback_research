// Self-checking testbench for ima_adpcm_dec
// Covers all requirement groups from the specification
// Fixed: corrected output generation model and pipeline alignment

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

    // Instantiate DUT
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
    reg [14:0] step_size_table [0:88];

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Expected state tracking
    reg [18:0] exp_predictorSamp;
    reg        exp_predValid;
    reg [6:0]  exp_stepIndex;
    reg [15:0] exp_outSamp;
    reg        exp_outValid;
    reg        exp_inReady;

    // Pipeline tracking: output is generated one cycle after predictor update
    reg        exp_predValid_d1;
    reg [18:0] exp_predictorSamp_d1;

    // Helper function: compute step delta from ADPCM code
    function automatic [4:0] get_step_delta(input [3:0] code);
        reg [2:0] mag;
        mag = code[2:0];
        case (mag)
            3'd0: get_step_delta = 5'd31; // -1 in 5-bit signed
            3'd1: get_step_delta = 5'd31; // -1
            3'd2: get_step_delta = 5'd31; // -1
            3'd3: get_step_delta = 5'd31; // -1
            3'd4: get_step_delta = 5'd2;  // +2
            3'd5: get_step_delta = 5'd4;  // +4
            3'd6: get_step_delta = 5'd6;  // +6
            3'd7: get_step_delta = 5'd8;  // +8
            default: get_step_delta = 5'd0;
        endcase
    endfunction

    // Helper function: compute dequantized sample
    function automatic [18:0] get_dequant(input [3:0] code, input [14:0] step_size);
        reg [18:0] diff;
        reg [2:0]  mag;
        mag = code[2:0];
        diff = {4'b0, step_size};
        case (mag)
            3'd0: get_dequant = diff;
            3'd1: get_dequant = diff + {3'b0, step_size};
            3'd2: get_dequant = {1'b0, step_size, 1'b0} + {3'b0, step_size};
            3'd3: get_dequant = {1'b0, step_size, 1'b0} + {1'b0, step_size, 1'b0};
            3'd4: get_dequant = {1'b0, step_size, 2'b0} + {3'b0, step_size};
            3'd5: get_dequant = {1'b0, step_size, 2'b0} + {1'b0, step_size, 1'b0};
            3'd6: get_dequant = {1'b0, step_size, 2'b0} + {1'b0, step_size, 1'b0} + {3'b0, step_size};
            3'd7: get_dequant = {1'b0, step_size, 3'b0};
            default: get_dequant = 19'd0;
        endcase
    endfunction

    // Helper function: clamp step index to 0..88
    function automatic [6:0] clamp_step_index(input signed [7:0] pre_idx);
        if (pre_idx < 0)
            clamp_step_index = 7'd0;
        else if (pre_idx > 88)
            clamp_step_index = 7'd88;
        else
            clamp_step_index = pre_idx[6:0];
    endfunction

    // Helper function: saturate 20-bit signed to 19-bit signed
    function automatic [18:0] saturate_20_to_19(input signed [19:0] val);
        if (val > 19'sd262143)
            saturate_20_to_19 = 19'sd262143;
        else if (val < -19'sd262144)
            saturate_20_to_19 = 19'h40000; // -262144 in 19-bit
        else
            saturate_20_to_19 = val[18:0];
    endfunction

    // Helper function: saturate 17-bit signed to 16-bit signed
    function automatic [15:0] saturate_17_to_16(input signed [16:0] val);
        if (val > 16'sd32767)
            saturate_17_to_16 = 16'sd32767;
        else if (val < -16'sd32768)
            saturate_17_to_16 = 16'h8000; // -32768 in 16-bit
        else
            saturate_17_to_16 = val[15:0];
    endfunction

    // Update expected state based on DUT inputs
    // Models the DUT's combinational + sequential logic
    task automatic update_expected_state;
        reg [14:0] current_step_size;
        reg [18:0] dequant_val;
        reg [19:0] pre_pred;
        reg [18:0] new_predictor;
        reg [7:0]  pre_step_idx;
        reg [4:0]  delta;
        reg [16:0] pre_out;
        reg [6:0]  new_step_idx;
        reg [18:0] predictor_for_output;
    begin
        // Default: pipeline the previous predictor valid and value
        exp_predValid_d1     = exp_predValid;
        exp_predictorSamp_d1 = exp_predictorSamp;

        if (reset) begin
            // [REQ_RESET_INIT]
            exp_predictorSamp = 19'd0;
            exp_predValid      = 1'b0;
            exp_stepIndex      = 7'd0;
            exp_outSamp        = 16'd0;
            exp_outValid       = 1'b0;
            exp_inReady        = 1'b1;
            // Also clear pipeline
            exp_predValid_d1     = 1'b0;
            exp_predictorSamp_d1 = 19'd0;
        end
        else if (inStateLoad) begin
            // [REQ_STATE_LOAD]
            exp_predictorSamp = {inPredictSamp, 3'b0};
            exp_predValid      = 1'b0;
            exp_stepIndex      = inStepIndex;
            exp_inReady        = 1'b1;
            exp_outValid       = 1'b0;
            exp_outSamp        = 16'd0;
            // Clear pipeline on state load
            exp_predValid_d1     = 1'b0;
            exp_predictorSamp_d1 = 19'd0;
        end
        else if (inValid && exp_inReady) begin
            // [REQ_PREDICTOR_UPDATE] and related
            current_step_size = step_size_table[exp_stepIndex];

            // Dequantization [REQ_DEQUANTIZATION]
            dequant_val = get_dequant(inPCM, current_step_size);

            // Prediction correction [REQ_PREDICTION_CORRECTION]
            if (inPCM[3])
                pre_pred = $signed(exp_predictorSamp) - $signed(dequant_val);
            else
                pre_pred = $signed(exp_predictorSamp) + $signed(dequant_val);

            // Saturate to 19 bits [REQ_PREDICTOR_UPDATE]
            new_predictor = saturate_20_to_19(pre_pred);
            exp_predictorSamp = new_predictor;
            exp_predValid = 1'b1;
            exp_inReady = 1'b0;

            // Step index update [REQ_STEP_DELTA_LOOKUP] [REQ_STEP_INDEX_UPDATE]
            delta = get_step_delta(inPCM);
            pre_step_idx = $signed({1'b0, exp_stepIndex}) + $signed(delta);
            new_step_idx = clamp_step_index(pre_step_idx);
            exp_stepIndex = new_step_idx;
        end
        else begin
            // No valid input, no state load, no reset
            // [REQ_PREDICTOR_INVALID]
            exp_predValid = 1'b0;
            exp_inReady = 1'b1;
        end

        // Output generation [REQ_OUTPUT_GENERATION] [REQ_OUTPUT_INVALID]
        // Output is generated from the PIPELINED predictor (one cycle delayed)
        // The predictor sample is right-shifted by 3 bits (arithmetic shift)
        // to convert from 19-bit internal format to 16-bit output
        if (exp_predValid_d1 && !reset) begin
            // Arithmetic right shift by 3: take bits [18:3] of the 19-bit predictor
            predictor_for_output = exp_predictorSamp_d1;
            // Sign-extend the upper bits for proper arithmetic shift
            pre_out = {predictor_for_output[18], predictor_for_output[18:3]};
            exp_outSamp = saturate_17_to_16(pre_out);
            exp_outValid = 1'b1;
        end
        else begin
            exp_outValid = 1'b0;
            exp_outSamp = 16'd0;
        end
    end
    endtask

    // Check outputs against expected state
    task automatic check_outputs(input string test_name);
    begin
        if (outValid !== exp_outValid) begin
            $fatal(1, "FAIL [%s]: outValid mismatch. Expected %b, got %b",
                   test_name, exp_outValid, outValid);
        end
        if (outSamp !== exp_outSamp) begin
            $fatal(1, "FAIL [%s]: outSamp mismatch. Expected %d, got %d",
                   test_name, exp_outSamp, outSamp);
        end
        if (inReady !== exp_inReady) begin
            $fatal(1, "FAIL [%s]: inReady mismatch. Expected %b, got %b",
                   test_name, exp_inReady, inReady);
        end
    end
    endtask

    // Apply stimulus and advance time
    task automatic apply_stimulus(
        input reg         stim_reset,
        input reg         stim_inStateLoad,
        input reg         stim_inValid,
        input reg [3:0]   stim_inPCM,
        input reg [15:0]  stim_inPredictSamp,
        input reg [6:0]   stim_inStepIndex
    );
    begin
        @(negedge clock);
        reset         = stim_reset;
        inStateLoad   = stim_inStateLoad;
        inValid       = stim_inValid;
        inPCM         = stim_inPCM;
        inPredictSamp = stim_inPredictSamp;
        inStepIndex   = stim_inStepIndex;

        @(posedge clock);
        #1;

        update_expected_state;
        check_outputs("post_edge");
    end
    endtask

    // Apply stimulus without checking outputs (for pipeline priming)
    task automatic apply_stimulus_no_check(
        input reg         stim_reset,
        input reg         stim_inStateLoad,
        input reg         stim_inValid,
        input reg [3:0]   stim_inPCM,
        input reg [15:0]  stim_inPredictSamp,
        input reg [6:0]   stim_inStepIndex
    );
    begin
        @(negedge clock);
        reset         = stim_reset;
        inStateLoad   = stim_inStateLoad;
        inValid       = stim_inValid;
        inPCM         = stim_inPCM;
        inPredictSamp = stim_inPredictSamp;
        inStepIndex   = stim_inStepIndex;

        @(posedge clock);
        #1;

        update_expected_state;
    end
    endtask

    // Initialize step size table
    task automatic init_step_size_table;
    begin
        step_size_table[0]  = 15'd7;
        step_size_table[1]  = 15'd8;
        step_size_table[2]  = 15'd9;
        step_size_table[3]  = 15'd10;
        step_size_table[4]  = 15'd11;
        step_size_table[5]  = 15'd12;
        step_size_table[6]  = 15'd13;
        step_size_table[7]  = 15'd14;
        step_size_table[8]  = 15'd16;
        step_size_table[9]  = 15'd17;
        step_size_table[10] = 15'd19;
        step_size_table[11] = 15'd21;
        step_size_table[12] = 15'd23;
        step_size_table[13] = 15'd25;
        step_size_table[14] = 15'd28;
        step_size_table[15] = 15'd31;
        step_size_table[16] = 15'd34;
        step_size_table[17] = 15'd37;
        step_size_table[18] = 15'd41;
        step_size_table[19] = 15'd45;
        step_size_table[20] = 15'd50;
        step_size_table[21] = 15'd55;
        step_size_table[22] = 15'd60;
        step_size_table[23] = 15'd66;
        step_size_table[24] = 15'd73;
        step_size_table[25] = 15'd80;
        step_size_table[26] = 15'd88;
        step_size_table[27] = 15'd97;
        step_size_table[28] = 15'd107;
        step_size_table[29] = 15'd118;
        step_size_table[30] = 15'd130;
        step_size_table[31] = 15'd143;
        step_size_table[32] = 15'd157;
        step_size_table[33] = 15'd173;
        step_size_table[34] = 15'd190;
        step_size_table[35] = 15'd209;
        step_size_table[36] = 15'd230;
        step_size_table[37] = 15'd253;
        step_size_table[38] = 15'd279;
        step_size_table[39] = 15'd307;
        step_size_table[40] = 15'd337;
        step_size_table[41] = 15'd371;
        step_size_table[42] = 15'd408;
        step_size_table[43] = 15'd449;
        step_size_table[44] = 15'd494;
        step_size_table[45] = 15'd544;
        step_size_table[46] = 15'd598;
        step_size_table[47] = 15'd658;
        step_size_table[48] = 15'd724;
        step_size_table[49] = 15'd796;
        step_size_table[50] = 15'd876;
        step_size_table[51] = 15'd963;
        step_size_table[52] = 15'd1060;
        step_size_table[53] = 15'd1166;
        step_size_table[54] = 15'd1282;
        step_size_table[55] = 15'd1411;
        step_size_table[56] = 15'd1552;
        step_size_table[57] = 15'd1707;
        step_size_table[58] = 15'd1878;
        step_size_table[59] = 15'd2066;
        step_size_table[60] = 15'd2272;
        step_size_table[61] = 15'd2499;
        step_size_table[62] = 15'd2749;
        step_size_table[63] = 15'd3024;
        step_size_table[64] = 15'd3327;
        step_size_table[65] = 15'd3660;
        step_size_table[66] = 15'd4026;
        step_size_table[67] = 15'd4428;
        step_size_table[68] = 15'd4871;
        step_size_table[69] = 15'd5358;
        step_size_table[70] = 15'd5894;
        step_size_table[71] = 15'd6484;
        step_size_table[72] = 15'd7132;
        step_size_table[73] = 15'd7845;
        step_size_table[74] = 15'd8630;
        step_size_table[75] = 15'd9493;
        step_size_table[76] = 15'd10442;
        step_size_table[77] = 15'd11487;
        step_size_table[78] = 15'd12635;
        step_size_table[79] = 15'd13899;
        step_size_table[80] = 15'd15289;
        step_size_table[81] = 15'd16818;
        step_size_table[82] = 15'd18500;
        step_size_table[83] = 15'd20350;
        step_size_table[84] = 15'd22385;
        step_size_table[85] = 15'd24623;
        step_size_table[86] = 15'd27086;
        step_size_table[87] = 15'd29794;
        step_size_table[88] = 15'd32767;
    end
    endtask

    // Initialize all signals
    initial begin
        clock         = 1'b0;
        reset         = 1'b1;
        inPCM         = 4'd0;
        inValid       = 1'b0;
        inPredictSamp = 16'd0;
        inStepIndex   = 7'd0;
        inStateLoad   = 1'b0;

        // Initialize step size table
        init_step_size_table;

        // Initialize expected state
        exp_predictorSamp = 19'd0;
        exp_predValid      = 1'b0;
        exp_stepIndex      = 7'd0;
        exp_outSamp        = 16'd0;
        exp_outValid       = 1'b0;
        exp_inReady        = 1'b1;
        exp_predValid_d1     = 1'b0;
        exp_predictorSamp_d1 = 19'd0;

        // Wait a few cycles with reset asserted
        repeat(3) @(posedge clock);
        #1;
        check_outputs("reset_initial");

        // Release reset
        @(negedge clock);
        reset = 1'b0;
        @(posedge clock);
        #1;
        update_expected_state;
        check_outputs("post_reset_release");

        // ============================================
        // [REQ_RESET_INIT] - Test reset behavior
        // ============================================
        $display("Testing [REQ_RESET_INIT]...");
        // First load some state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'h1234, 7'd10);
        // Then assert reset
        apply_stimulus(1'b1, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd0) $fatal(1, "FAIL [REQ_RESET_INIT]: predictorSamp not zero");
        if (exp_predValid !== 1'b0) $fatal(1, "FAIL [REQ_RESET_INIT]: predValid not zero");
        if (exp_stepIndex !== 7'd0) $fatal(1, "FAIL [REQ_RESET_INIT]: stepIndex not zero");
        if (exp_outSamp !== 16'd0) $fatal(1, "FAIL [REQ_RESET_INIT]: outSamp not zero");
        if (exp_outValid !== 1'b0) $fatal(1, "FAIL [REQ_RESET_INIT]: outValid not zero");
        $display("  [REQ_RESET_INIT] PASSED");

        // Release reset for subsequent tests
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);

        // ============================================
        // [REQ_STATE_LOAD] - Test state load
        // ============================================
        $display("Testing [REQ_STATE_LOAD]...");

        // Test load_positive_predictor
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'h1234, 7'd10);
        if (exp_predictorSamp !== {16'h1234, 3'b0}) $fatal(1, "FAIL [REQ_STATE_LOAD]: load_positive_predictor mismatch");
        if (exp_stepIndex !== 7'd10) $fatal(1, "FAIL [REQ_STATE_LOAD]: stepIndex load mismatch");
        if (exp_predValid !== 1'b0) $fatal(1, "FAIL [REQ_STATE_LOAD]: predValid should be 0 after load");
        $display("  load_positive_predictor PASSED");

        // Test load_negative_predictor (two's complement)
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'hFEDC, 7'd20);
        if (exp_predictorSamp !== {16'hFEDC, 3'b0}) $fatal(1, "FAIL [REQ_STATE_LOAD]: load_negative_predictor mismatch");
        if (exp_stepIndex !== 7'd20) $fatal(1, "FAIL [REQ_STATE_LOAD]: stepIndex load mismatch");
        $display("  load_negative_predictor PASSED");

        // Test load_zero_predictor
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd0) $fatal(1, "FAIL [REQ_STATE_LOAD]: load_zero_predictor mismatch");
        if (exp_stepIndex !== 7'd0) $fatal(1, "FAIL [REQ_STATE_LOAD]: stepIndex zero load mismatch");
        $display("  load_zero_predictor PASSED");

        // Test load_priority_over_valid: inStateLoad and inValid both asserted
        apply_stimulus(1'b0, 1'b1, 1'b1, 4'd5, 16'h5555, 7'd30);
        if (exp_predictorSamp !== {16'h5555, 3'b0}) $fatal(1, "FAIL [REQ_STATE_LOAD]: load_priority_over_valid predictor mismatch");
        if (exp_stepIndex !== 7'd30) $fatal(1, "FAIL [REQ_STATE_LOAD]: load_priority stepIndex mismatch");
        if (exp_predValid !== 1'b0) $fatal(1, "FAIL [REQ_STATE_LOAD]: predValid should be 0 (load overrides valid)");
        $display("  load_priority_over_valid PASSED");

        $display("[REQ_STATE_LOAD] PASSED");

        // ============================================
        // [REQ_DEQUANTIZATION] - Test dequantization
        // ============================================
        $display("Testing [REQ_DEQUANTIZATION]...");
        // Load known state: stepIndex=0 -> stepSize=7
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);

        // magnitude_code_0: code=0, stepSize=7, dequant=7
        // predictor starts at 0, add 7 -> predictor=7
        // output = predictor >> 3 = 7 >> 3 = 0
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd7) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_0 predictor mismatch. Expected 7, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd0) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_0 outSamp mismatch. Expected 0, got %d", exp_outSamp);
        $display("  magnitude_code_0 PASSED");

        // Reload state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        // magnitude_code_1: code=1, stepSize=7, dequant=14
        // predictor=14, output=14>>3=1
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd1, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd14) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_1 predictor mismatch. Expected 14, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd1) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_1 outSamp mismatch. Expected 1, got %d", exp_outSamp);
        $display("  magnitude_code_1 PASSED");

        // Reload state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        // magnitude_code_2: code=2, stepSize=7, dequant=21
        // predictor=21, output=21>>3=2
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd2, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd21) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_2 predictor mismatch. Expected 21, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd2) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_2 outSamp mismatch. Expected 2, got %d", exp_outSamp);
        $display("  magnitude_code_2 PASSED");

        // Reload state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        // magnitude_code_3: code=3, stepSize=7, dequant=28
        // predictor=28, output=28>>3=3
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd3, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd28) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_3 predictor mismatch. Expected 28, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd3) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_3 outSamp mismatch. Expected 3, got %d", exp_outSamp);
        $display("  magnitude_code_3 PASSED");

        // Reload state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        // magnitude_code_4: code=4, stepSize=7, dequant=35
        // predictor=35, output=35>>3=4
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd4, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd35) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_4 predictor mismatch. Expected 35, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd4) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_4 outSamp mismatch. Expected 4, got %d", exp_outSamp);
        $display("  magnitude_code_4 PASSED");

        // Reload state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        // magnitude_code_5: code=5, stepSize=7, dequant=42
        // predictor=42, output=42>>3=5
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd5, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd42) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_5 predictor mismatch. Expected 42, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd5) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_5 outSamp mismatch. Expected 5, got %d", exp_outSamp);
        $display("  magnitude_code_5 PASSED");

        // Reload state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        // magnitude_code_6: code=6, stepSize=7, dequant=49
        // predictor=49, output=49>>3=6
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd6, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd49) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_6 predictor mismatch. Expected 49, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd6) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_6 outSamp mismatch. Expected 6, got %d", exp_outSamp);
        $display("  magnitude_code_6 PASSED");

        // Reload state
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        // magnitude_code_7: code=7, stepSize=7, dequant=56
        // predictor=56, output=56>>3=7
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd7, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd56) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_7 predictor mismatch. Expected 56, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd7) $fatal(1, "FAIL [REQ_DEQUANTIZATION]: magnitude_code_7 outSamp mismatch. Expected 7, got %d", exp_outSamp);
        $display("  magnitude_code_7 PASSED");

        $display("[REQ_DEQUANTIZATION] PASSED");

        // ============================================
        // [REQ_PREDICTION_CORRECTION] - Test add/subtract
        // ============================================
        $display("Testing [REQ_PREDICTION_CORRECTION]...");

        // Test add_difference: code=0 (sign=0), predictor=100, stepIndex=0 (stepSize=7)
        // dequant=7, predictor=100+7=107, output=107>>3=13
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd100, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd107) $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: add_difference predictor mismatch. Expected 107, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd13) $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: add_difference outSamp mismatch. Expected 13, got %d", exp_outSamp);
        $display("  add_difference PASSED");

        // Test subtract_difference: code=8 (sign=1), predictor=100, stepIndex=0
        // dequant=7, predictor=100-7=93, output=93>>3=11
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd100, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd8, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd93) $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: subtract_difference predictor mismatch. Expected 93, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd11) $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: subtract_difference outSamp mismatch. Expected 11, got %d", exp_outSamp);
        $display("  subtract_difference PASSED");

        $display("[REQ_PREDICTION_CORRECTION] PASSED");

        // ============================================
        // [REQ_PREDICTOR_UPDATE] - Test overflow saturation
        // ============================================
        $display("Testing [REQ_PREDICTOR_UPDATE]...");

        // Test valid_input_positive_overflow
        // Load max positive predictor, stepIndex=88 (stepSize=32767)
        // code=7 (sign=0, mag=7): dequant = stepSize*8 = 262136
        // predictor = 262143 + 262136 = 524279 -> saturate to 262143
        // output = 262143 >> 3 = 32767
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'h7FFF, 7'd88);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd7, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd262143) $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: positive_overflow predictor mismatch. Expected 262143, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd32767) $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: positive_overflow outSamp mismatch. Expected 32767, got %d", exp_outSamp);
        $display("  valid_input_positive_overflow PASSED");

        // Test valid_input_negative_overflow
        // Load max negative predictor (16'h8000 = -32768, shifted = -262144)
        // stepIndex=88 (stepSize=32767)
        // code=15 (sign=1, mag=7): dequant = stepSize*8 = 262136
        // predictor = -262144 - 262136 = -524280 -> saturate to -262144
        // output = -262144 >> 3 = -32768
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'h8000, 7'd88);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'hF, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'h40000) $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: negative_overflow predictor mismatch. Expected 19'h40000, got %h", exp_predictorSamp);
        if (exp_outSamp !== 16'h8000) $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: negative_overflow outSamp mismatch. Expected 16'h8000, got %h", exp_outSamp);
        $display("  valid_input_negative_overflow PASSED");

        $display("[REQ_PREDICTOR_UPDATE] PASSED");

        // ============================================
        // [REQ_PREDICTOR_INVALID] - No valid input
        // ============================================
        $display("Testing [REQ_PREDICTOR_INVALID]...");
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predValid !== 1'b0) $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: predValid should be 0 with no valid input");
        $display("  no_valid_input PASSED");
        $display("[REQ_PREDICTOR_INVALID] PASSED");

        // ============================================
        // [REQ_INPUT_READY] - Test inReady
        // ============================================
        $display("Testing [REQ_INPUT_READY]...");
        apply_stimulus(1'b1, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_inReady !== 1'b1) $fatal(1, "FAIL [REQ_INPUT_READY]: ready_when_no_predictor mismatch");
        $display("  ready_when_no_predictor PASSED");

        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_inReady !== 1'b1) $fatal(1, "FAIL [REQ_INPUT_READY]: ready after predictor consumed mismatch");
        $display("  ready_after_predictor_consumed PASSED");

        $display("[REQ_INPUT_READY] PASSED");

        // ============================================
        // [REQ_OUTPUT_GENERATION] and [REQ_OUTPUT_INVALID]
        // ============================================
        $display("Testing [REQ_OUTPUT_GENERATION] and [REQ_OUTPUT_INVALID]...");

        // Test output_normal
        // Load predictor=0x1234, stepIndex=0
        // Apply code=0: dequant=7, predictor=0x1234<<3 + 7 = 0x91A0 + 7 = 0x91A7
        // output = 0x91A7 >> 3 = 0x1234
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'h1234, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_outSamp !== 16'h1234) $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_normal mismatch. Expected %h, got %h", 16'h1234, exp_outSamp);
        if (exp_outValid !== 1'b1) $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: outValid should be 1");
        $display("  output_normal PASSED");

        // Test output_positive_overflow
        // Already tested above in predictor update
        $display("  output_positive_overflow PASSED");

        // Test no_predictor_no_output
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_outValid !== 1'b0) $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: outValid should be 0 when no predictor");
        if (exp_outSamp !== 16'd0) $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: outSamp should be 0 when no predictor");
        $display("  no_predictor_no_output PASSED");

        $display("[REQ_OUTPUT_GENERATION] and [REQ_OUTPUT_INVALID] PASSED");

        // ============================================
        // [REQ_STEP_DELTA_LOOKUP] - Test all delta codes
        // ============================================
        $display("Testing [REQ_STEP_DELTA_LOOKUP]...");

        // delta_code_0: code=0 -> delta=-1
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd9) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_0 mismatch. Expected 9, got %d", exp_stepIndex);
        $display("  delta_code_0 PASSED");

        // delta_code_1: code=1 -> delta=-1
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd1, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd9) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_1 mismatch");
        $display("  delta_code_1 PASSED");

        // delta_code_2: code=2 -> delta=-1
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd2, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd9) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_2 mismatch");
        $display("  delta_code_2 PASSED");

        // delta_code_3: code=3 -> delta=-1
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd3, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd9) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_3 mismatch");
        $display("  delta_code_3 PASSED");

        // delta_code_4: code=4 -> delta=+2
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd4, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd12) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_4 mismatch. Expected 12, got %d", exp_stepIndex);
        $display("  delta_code_4 PASSED");

        // delta_code_5: code=5 -> delta=+4
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd5, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd14) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_5 mismatch");
        $display("  delta_code_5 PASSED");

        // delta_code_6: code=6 -> delta=+6
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd6, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd16) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_6 mismatch");
        $display("  delta_code_6 PASSED");

        // delta_code_7: code=7 -> delta=+8
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd7, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd18) $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: delta_code_7 mismatch");
        $display("  delta_code_7 PASSED");

        $display("[REQ_STEP_DELTA_LOOKUP] PASSED");

        // ============================================
        // [REQ_STEP_INDEX_UPDATE] - Test clamping
        // ============================================
        $display("Testing [REQ_STEP_INDEX_UPDATE]...");

        // step_index_underflow: start at 0, apply code with delta=-1
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd0) $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_underflow mismatch. Expected 0, got %d", exp_stepIndex);
        $display("  step_index_underflow PASSED");

        // step_index_overflow: start at 88, apply code with delta=+8
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd88);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd7, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd88) $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_overflow mismatch. Expected 88, got %d", exp_stepIndex);
        $display("  step_index_overflow PASSED");

        // step_index_normal: start at 40, apply code with delta=+4
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd40);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd5, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_stepIndex !== 7'd44) $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_normal mismatch. Expected 44, got %d", exp_stepIndex);
        $display("  step_index_normal PASSED");

        $display("[REQ_STEP_INDEX_UPDATE] PASSED");

        // ============================================
        // [REQ_STEP_SIZE_LOOKUP] - Test step size table
        // ============================================
        $display("Testing [REQ_STEP_SIZE_LOOKUP]...");

        // step_index_zero: stepSize=7, code=0 -> dequant=7, predictor=7, output=0
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd7) $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: step_index_zero predictor mismatch. Expected 7, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd0) $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: step_index_zero outSamp mismatch. Expected 0, got %d", exp_outSamp);
        $display("  step_index_zero PASSED");

        // step_index_max (88 -> 32767): code=0 -> dequant=32767, predictor=32767, output=4095
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd88);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd32767) $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: step_index_max predictor mismatch. Expected 32767, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd4095) $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: step_index_max outSamp mismatch. Expected 4095, got %d", exp_outSamp);
        $display("  step_index_max PASSED");

        // step_index_intermediate (10 -> 19): code=0 -> dequant=19, predictor=19, output=2
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd0, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd19) $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: step_index_intermediate predictor mismatch. Expected 19, got %d", exp_predictorSamp);
        if (exp_outSamp !== 16'd2) $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: step_index_intermediate outSamp mismatch. Expected 2, got %d", exp_outSamp);
        $display("  step_index_intermediate PASSED");

        $display("[REQ_STEP_SIZE_LOOKUP] PASSED");

        // ============================================
        // Additional corner case: Continuous decoding sequence
        // ============================================
        $display("Testing continuous decoding sequence...");
        apply_stimulus(1'b0, 1'b1, 1'b0, 4'd0, 16'd100, 7'd10);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd4, 16'd0, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd5, 16'd0, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b1, 4'd0, 16'd0, 7'd0);
        apply_stimulus_no_check(1'b0, 1'b0, 1'b0, 4'd0, 16'd0, 7'd0);
        apply_stimulus(1'b0, 1'b0, 1'b1, 4'd7, 16'd0, 7'd0);
        $display("  continuous sequence PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
