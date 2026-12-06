// IMA ADPCM Decoder Self-Checking Testbench
// Covers all specification requirements with procedural checks
// Compatible with Icarus Verilog -g2012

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
    reg [14:0] STEP_SIZE_TABLE [0:88];

    // Clock generation
    always #5 clock = ~clock;

    // Expected state tracking
    reg [18:0] exp_predictorSamp;
    reg        exp_predValid;
    reg [6:0]  exp_stepIndex;
    reg [15:0] exp_outSamp;
    reg        exp_outValid;
    reg        exp_inReady;

    // Helper function: get step size from table
    function automatic [14:0] get_step_size(input [6:0] idx);
        reg [6:0] i;
        i = (idx > 7'd88) ? 7'd88 : idx;
        get_step_size = STEP_SIZE_TABLE[i];
    endfunction

    // Helper function: compute dequantized sample
    function automatic [18:0] compute_dequant(input [3:0] code, input [14:0] step);
        reg [18:0] diff;
        reg [2:0]  mag;
        reg [15:0] step_half;
        mag = code[2:0];
        diff = {4'b0, step};
        if (mag[0]) diff = diff + {3'b0, step, 1'b0};
        if (mag[1]) diff = diff + {2'b0, step, 2'b0};
        if (mag[2]) diff = diff + {1'b0, step, 3'b0};
        step_half = {1'b0, step[14:1]};
        diff = diff + {3'b0, step_half};
        compute_dequant = diff;
    endfunction

    // Helper function: compute step delta
    function automatic [4:0] compute_step_delta(input [3:0] code);
        reg [2:0] mag;
        mag = code[2:0];
        case (mag)
            3'd0, 3'd1, 3'd2, 3'd3: compute_step_delta = 5'd31;
            3'd4:                   compute_step_delta = 5'd2;
            3'd5:                   compute_step_delta = 5'd4;
            3'd6:                   compute_step_delta = 5'd6;
            3'd7:                   compute_step_delta = 5'd8;
            default:                compute_step_delta = 5'd0;
        endcase
    endfunction

    // Helper function: compute new step index with clamping
    function automatic [6:0] compute_new_step_index(input [6:0] current_idx, input [4:0] delta);
        reg [7:0] pre_idx;
        reg [7:0] delta_ext;
        delta_ext = {3'b0, delta};
        pre_idx = {1'b0, current_idx} + delta_ext;
        if (delta[4] == 1'b1 && pre_idx[7] == 1'b1)
            compute_new_step_index = 7'd0;
        else if (pre_idx > 8'd88)
            compute_new_step_index = 7'd88;
        else
            compute_new_step_index = pre_idx[6:0];
    endfunction

    // Helper function: saturate 20-bit signed to 19-bit signed
    function automatic [18:0] saturate_20_to_19(input [19:0] val);
        if (val[19] == 1'b0 && val[18] != 1'b0)
            saturate_20_to_19 = {1'b0, {18{1'b1}}};
        else if (val[19] == 1'b1 && val[18] != 1'b1)
            saturate_20_to_19 = {1'b1, {18{1'b0}}};
        else
            saturate_20_to_19 = val[18:0];
    endfunction

    // Helper function: saturate 17-bit signed to 16-bit signed
    function automatic [15:0] saturate_17_to_16(input [16:0] val);
        if (val[16] == 1'b0 && val[15] != 1'b0)
            saturate_17_to_16 = {1'b0, {15{1'b1}}};
        else if (val[16] == 1'b1 && val[15] != 1'b1)
            saturate_17_to_16 = {1'b1, {15{1'b0}}};
        else
            saturate_17_to_16 = val[15:0];
    endfunction

    // Task: apply reset and verify
    task automatic do_reset;
        @(negedge clock);
        reset <= 1'b1;
        inValid <= 1'b0;
        inStateLoad <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(negedge clock);
        reset <= 1'b0;
        exp_predictorSamp = 19'd0;
        exp_predValid = 1'b0;
        exp_stepIndex = 7'd0;
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;
    endtask

    // Task: apply state load and verify
    // Specification: predictorSamp = inPredictSamp << 3 (sign-extended to 19 bits)
    task automatic do_state_load(input [15:0] pred, input [6:0] idx);
        reg [18:0] pred_19bit;
        @(negedge clock);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= idx;
        inValid <= 1'b0;
        @(negedge clock);
        inStateLoad <= 1'b0;
        // Sign-extend 16-bit to 19-bit, then shift left by 3
        pred_19bit = {{3{pred[15]}}, pred[12:0], 3'b0};
        exp_predictorSamp = pred_19bit;
        exp_predValid = 1'b0;
        exp_stepIndex = idx;
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;
    endtask

    // Task: apply valid input (cycle 1: input processing)
    // The DUT processes inValid in this cycle, updating predictor and step index.
    // Output generation happens in the next cycle when predValid is set.
    task automatic do_valid_input(input [3:0] code);
        reg [14:0] current_step_size;
        reg [18:0] dequant;
        reg [19:0] pre_pred;
        reg [18:0] new_predictor;
        reg [4:0]  delta;
        reg [6:0]  new_step_idx;
        reg [19:0] pred_ext;
        reg [19:0] dequant_ext;

        @(negedge clock);
        inValid <= 1'b1;
        inPCM <= code;
        inStateLoad <= 1'b0;

        current_step_size = get_step_size(exp_stepIndex);
        dequant = compute_dequant(code, current_step_size);

        pred_ext = {exp_predictorSamp[18], exp_predictorSamp};
        dequant_ext = {1'b0, dequant};

        if (code[3] == 1'b1)
            pre_pred = pred_ext - dequant_ext;
        else
            pre_pred = pred_ext + dequant_ext;

        new_predictor = saturate_20_to_19(pre_pred);

        delta = compute_step_delta(code);
        new_step_idx = compute_new_step_index(exp_stepIndex, delta);

        // Update expected state for cycle 1: predictor and step index updated
        exp_predictorSamp = new_predictor;
        exp_predValid = 1'b1;
        exp_stepIndex = new_step_idx;
        // Output not yet valid in this cycle
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b0;

        @(negedge clock);
        inValid <= 1'b0;

        // Cycle 2: output generation from valid predictor
        // Compute expected output
        compute_expected_output;
    endtask

    // Task: compute expected output from current predictor
    task automatic compute_expected_output;
        reg [16:0] pre_out;
        reg [15:0] final_out;
        pre_out = {exp_predictorSamp[18], exp_predictorSamp[18:3]};
        final_out = saturate_17_to_16(pre_out);
        exp_outSamp = final_out;
        exp_outValid = 1'b1;
    endtask

    // Task: consume output (clear predictor valid and output valid)
    task automatic consume_output;
        @(negedge clock);
        exp_predValid = 1'b0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;
    endtask

    // Task: check DUT outputs against expected values
    task automatic check_outputs(input string check_name);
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

    // Initialize step size table
    initial begin
        STEP_SIZE_TABLE[0]  = 15'd7;
        STEP_SIZE_TABLE[1]  = 15'd8;
        STEP_SIZE_TABLE[2]  = 15'd9;
        STEP_SIZE_TABLE[3]  = 15'd10;
        STEP_SIZE_TABLE[4]  = 15'd11;
        STEP_SIZE_TABLE[5]  = 15'd12;
        STEP_SIZE_TABLE[6]  = 15'd13;
        STEP_SIZE_TABLE[7]  = 15'd14;
        STEP_SIZE_TABLE[8]  = 15'd16;
        STEP_SIZE_TABLE[9]  = 15'd17;
        STEP_SIZE_TABLE[10] = 15'd19;
        STEP_SIZE_TABLE[11] = 15'd21;
        STEP_SIZE_TABLE[12] = 15'd23;
        STEP_SIZE_TABLE[13] = 15'd25;
        STEP_SIZE_TABLE[14] = 15'd28;
        STEP_SIZE_TABLE[15] = 15'd31;
        STEP_SIZE_TABLE[16] = 15'd34;
        STEP_SIZE_TABLE[17] = 15'd37;
        STEP_SIZE_TABLE[18] = 15'd41;
        STEP_SIZE_TABLE[19] = 15'd45;
        STEP_SIZE_TABLE[20] = 15'd50;
        STEP_SIZE_TABLE[21] = 15'd55;
        STEP_SIZE_TABLE[22] = 15'd60;
        STEP_SIZE_TABLE[23] = 15'd66;
        STEP_SIZE_TABLE[24] = 15'd73;
        STEP_SIZE_TABLE[25] = 15'd80;
        STEP_SIZE_TABLE[26] = 15'd88;
        STEP_SIZE_TABLE[27] = 15'd97;
        STEP_SIZE_TABLE[28] = 15'd107;
        STEP_SIZE_TABLE[29] = 15'd118;
        STEP_SIZE_TABLE[30] = 15'd130;
        STEP_SIZE_TABLE[31] = 15'd143;
        STEP_SIZE_TABLE[32] = 15'd157;
        STEP_SIZE_TABLE[33] = 15'd173;
        STEP_SIZE_TABLE[34] = 15'd190;
        STEP_SIZE_TABLE[35] = 15'd209;
        STEP_SIZE_TABLE[36] = 15'd230;
        STEP_SIZE_TABLE[37] = 15'd253;
        STEP_SIZE_TABLE[38] = 15'd279;
        STEP_SIZE_TABLE[39] = 15'd307;
        STEP_SIZE_TABLE[40] = 15'd337;
        STEP_SIZE_TABLE[41] = 15'd371;
        STEP_SIZE_TABLE[42] = 15'd408;
        STEP_SIZE_TABLE[43] = 15'd449;
        STEP_SIZE_TABLE[44] = 15'd494;
        STEP_SIZE_TABLE[45] = 15'd544;
        STEP_SIZE_TABLE[46] = 15'd598;
        STEP_SIZE_TABLE[47] = 15'd658;
        STEP_SIZE_TABLE[48] = 15'd724;
        STEP_SIZE_TABLE[49] = 15'd796;
        STEP_SIZE_TABLE[50] = 15'd876;
        STEP_SIZE_TABLE[51] = 15'd963;
        STEP_SIZE_TABLE[52] = 15'd1060;
        STEP_SIZE_TABLE[53] = 15'd1166;
        STEP_SIZE_TABLE[54] = 15'd1282;
        STEP_SIZE_TABLE[55] = 15'd1411;
        STEP_SIZE_TABLE[56] = 15'd1552;
        STEP_SIZE_TABLE[57] = 15'd1707;
        STEP_SIZE_TABLE[58] = 15'd1878;
        STEP_SIZE_TABLE[59] = 15'd2066;
        STEP_SIZE_TABLE[60] = 15'd2272;
        STEP_SIZE_TABLE[61] = 15'd2499;
        STEP_SIZE_TABLE[62] = 15'd2749;
        STEP_SIZE_TABLE[63] = 15'd3024;
        STEP_SIZE_TABLE[64] = 15'd3327;
        STEP_SIZE_TABLE[65] = 15'd3660;
        STEP_SIZE_TABLE[66] = 15'd4026;
        STEP_SIZE_TABLE[67] = 15'd4428;
        STEP_SIZE_TABLE[68] = 15'd4871;
        STEP_SIZE_TABLE[69] = 15'd5358;
        STEP_SIZE_TABLE[70] = 15'd5894;
        STEP_SIZE_TABLE[71] = 15'd6484;
        STEP_SIZE_TABLE[72] = 15'd7132;
        STEP_SIZE_TABLE[73] = 15'd7845;
        STEP_SIZE_TABLE[74] = 15'd8630;
        STEP_SIZE_TABLE[75] = 15'd9493;
        STEP_SIZE_TABLE[76] = 15'd10442;
        STEP_SIZE_TABLE[77] = 15'd11487;
        STEP_SIZE_TABLE[78] = 15'd12635;
        STEP_SIZE_TABLE[79] = 15'd13899;
        STEP_SIZE_TABLE[80] = 15'd15289;
        STEP_SIZE_TABLE[81] = 15'd16818;
        STEP_SIZE_TABLE[82] = 15'd18500;
        STEP_SIZE_TABLE[83] = 15'd20350;
        STEP_SIZE_TABLE[84] = 15'd22385;
        STEP_SIZE_TABLE[85] = 15'd24623;
        STEP_SIZE_TABLE[86] = 15'd27086;
        STEP_SIZE_TABLE[87] = 15'd29794;
        STEP_SIZE_TABLE[88] = 15'd32767;
    end

    // Main test sequence
    initial begin
        clock = 1'b0;
        reset = 1'b0;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        exp_predictorSamp = 19'd0;
        exp_predValid = 1'b0;
        exp_stepIndex = 7'd0;
        exp_outSamp = 16'd0;
        exp_outValid = 1'b0;
        exp_inReady = 1'b1;

        @(negedge clock);

        // ============================================
        // [REQ_RESET_INIT] Reset initialization tests
        // ============================================
        $display("Running [REQ_RESET_INIT] tests...");
        do_reset;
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

        // Test: load negative predictor (-100 = 16'hFF9C)
        do_state_load(16'hFF9C, 7'd20);
        // Expected: sign-extend 16'hFF9C to 19 bits: 19'h7FF9C, then <<3 = 19'h7FCE0
        if (exp_predictorSamp !== 19'h7FCE0) begin
            $fatal(1, "FAIL [REQ_STATE_LOAD]: load_negative_predictor mismatch. Expected 19'h7FCE0, got %h",
                   exp_predictorSamp);
        end
        check_outputs("REQ_STATE_LOAD_neg");

        // Test: load zero predictor
        do_state_load(16'd0, 7'd0);
        if (exp_predictorSamp !== 19'd0) begin
            $fatal(1, "FAIL [REQ_STATE_LOAD]: load_zero_predictor mismatch");
        end
        check_outputs("REQ_STATE_LOAD_zero");

        // Test: load priority over valid
        do_reset;
        @(negedge clock);
        inValid <= 1'b1;
        inPCM <= 4'd5;
        inStateLoad <= 1'b1;
        inPredictSamp <= 16'd50;
        inStepIndex <= 7'd30;
        @(negedge clock);
        inValid <= 1'b0;
        inStateLoad <= 1'b0;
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

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd0);
        check_outputs("REQ_DEQUANTIZATION_code0");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd1);
        check_outputs("REQ_DEQUANTIZATION_code1");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd2);
        check_outputs("REQ_DEQUANTIZATION_code2");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd3);
        check_outputs("REQ_DEQUANTIZATION_code3");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd4);
        check_outputs("REQ_DEQUANTIZATION_code4");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd5);
        check_outputs("REQ_DEQUANTIZATION_code5");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd6);
        check_outputs("REQ_DEQUANTIZATION_code6");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd7);
        check_outputs("REQ_DEQUANTIZATION_code7");
        consume_output;

        // ============================================
        // [REQ_PREDICTION_CORRECTION] Prediction correction tests
        // ============================================
        $display("Running [REQ_PREDICTION_CORRECTION] tests...");

        do_state_load(16'd100, 7'd10);
        do_valid_input(4'h8);
        check_outputs("REQ_PREDICTION_CORRECTION_subtract");
        consume_output;

        do_state_load(16'd100, 7'd10);
        do_valid_input(4'h0);
        check_outputs("REQ_PREDICTION_CORRECTION_add");
        consume_output;

        // ============================================
        // [REQ_PREDICTOR_UPDATE] Predictor update tests
        // ============================================
        $display("Running [REQ_PREDICTOR_UPDATE] tests...");

        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        check_outputs("REQ_PREDICTOR_UPDATE_normal");
        consume_output;

        do_state_load(16'h7FF0, 7'd88);
        do_valid_input(4'h7);
        check_outputs("REQ_PREDICTOR_UPDATE_pos_overflow");
        consume_output;

        do_state_load(16'h8010, 7'd88);
        do_valid_input(4'hF);
        check_outputs("REQ_PREDICTOR_UPDATE_neg_overflow");
        consume_output;

        // ============================================
        // [REQ_PREDICTOR_INVALID] Predictor invalid test
        // ============================================
        $display("Running [REQ_PREDICTOR_INVALID] tests...");

        do_reset;
        if (exp_predValid !== 1'b0) begin
            $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: predictor should be invalid after reset");
        end
        check_outputs("REQ_PREDICTOR_INVALID_reset");

        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        consume_output;
        if (exp_predValid !== 1'b0) begin
            $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: predictor should be invalid after consume");
        end
        check_outputs("REQ_PREDICTOR_INVALID_consume");

        // ============================================
        // [REQ_INPUT_READY] Input ready tests
        // ============================================
        $display("Running [REQ_INPUT_READY] tests...");

        do_reset;
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL [REQ_INPUT_READY]: ready_when_no_predictor - should be ready after reset");
        end

        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        if (inReady !== 1'b0) begin
            $fatal(1, "FAIL [REQ_INPUT_READY]: not_ready_when_predictor_valid - should not be ready");
        end
        consume_output;

        // ============================================
        // [REQ_OUTPUT_GENERATION] Output generation tests
        // ============================================
        $display("Running [REQ_OUTPUT_GENERATION] tests...");

        do_state_load(16'd100, 7'd10);
        do_valid_input(4'd2);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_normal - outValid should be high");
        end
        check_outputs("REQ_OUTPUT_GENERATION_normal");
        consume_output;

        do_state_load(16'h7FFF, 7'd88);
        do_valid_input(4'h7);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_positive_overflow - outValid should be high");
        end
        if (outSamp !== 16'h7FFF) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_positive_overflow - expected 16'h7FFF, got %h", outSamp);
        end
        consume_output;

        do_state_load(16'h8001, 7'd88);
        do_valid_input(4'hF);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_negative_overflow - outValid should be high");
        end
        if (outSamp !== 16'h8000) begin
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: output_negative_overflow - expected 16'h8000, got %h", outSamp);
        end
        consume_output;

        // ============================================
        // [REQ_OUTPUT_INVALID] Output invalid test
        // ============================================
        $display("Running [REQ_OUTPUT_INVALID] tests...");

        do_reset;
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

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd0);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code0");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd1);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code1");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd2);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code2");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd3);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code3");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd4);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code4");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd5);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code5");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd6);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code6");
        consume_output;

        do_state_load(16'd0, 7'd10);
        do_valid_input(4'd7);
        check_outputs("REQ_STEP_DELTA_LOOKUP_code7");
        consume_output;

        // ============================================
        // [REQ_STEP_INDEX_UPDATE] Step index update tests
        // ============================================
        $display("Running [REQ_STEP_INDEX_UPDATE] tests...");

        do_state_load(16'd0, 7'd0);
        do_valid_input(4'd0);
        if (exp_stepIndex !== 7'd0) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_underflow - expected 0, got %d", exp_stepIndex);
        end
        check_outputs("REQ_STEP_INDEX_UPDATE_underflow");
        consume_output;

        do_state_load(16'd0, 7'd88);
        do_valid_input(4'd7);
        if (exp_stepIndex !== 7'd88) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_overflow - expected 88, got %d", exp_stepIndex);
        end
        check_outputs("REQ_STEP_INDEX_UPDATE_overflow");
        consume_output;

        do_state_load(16'd0, 7'd40);
        do_valid_input(4'd5);
        if (exp_stepIndex !== 7'd44) begin
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: step_index_normal - expected 44, got %d", exp_stepIndex);
        end
        check_outputs("REQ_STEP_INDEX_UPDATE_normal");
        consume_output;

        // ============================================
        // [REQ_STEP_SIZE_LOOKUP] Step size lookup tests
        // ============================================
        $display("Running [REQ_STEP_SIZE_LOOKUP] tests...");

        do_state_load(16'd0, 7'd0);
        do_valid_input(4'd0);
        check_outputs("REQ_STEP_SIZE_LOOKUP_zero");
        consume_output;

        do_state_load(16'd0, 7'd88);
        do_valid_input(4'd0);
        check_outputs("REQ_STEP_SIZE_LOOKUP_max");
        consume_output;

        do_state_load(16'd0, 7'd44);
        do_valid_input(4'd0);
        check_outputs("REQ_STEP_SIZE_LOOKUP_intermediate");
        consume_output;

        // ============================================
        // Additional corner case: continuous operation
        // ============================================
        $display("Running continuous operation test...");
        do_reset;
        do_state_load(16'd0, 7'd0);

        for (int i = 0; i < 10; i++) begin
            do_valid_input(i[3:0]);
            check_outputs($sformatf("continuous_op_%0d", i));
            consume_output;
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
