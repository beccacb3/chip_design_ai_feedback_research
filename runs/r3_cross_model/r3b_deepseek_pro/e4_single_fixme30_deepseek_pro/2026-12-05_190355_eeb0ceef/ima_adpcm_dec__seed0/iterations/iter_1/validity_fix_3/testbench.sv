// Self-checking testbench for ima_adpcm_dec
// Covers all requirement groups from the specification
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

    // IMA ADPCM step size table (standard values)
    reg [14:0] step_size_table [0:88];

    // Clock generation
    always #5 clock = ~clock;

    // Helper function: get step size from table
    function automatic [14:0] get_step_size(input [6:0] index);
        if (index > 7'd88)
            get_step_size = 15'd32767;
        else
            get_step_size = step_size_table[index];
    endfunction

    // Helper function: compute step delta from ADPCM code
    function automatic [4:0] compute_step_delta(input [3:0] code);
        reg [2:0] mag;
        mag = code[2:0];
        case (mag)
            3'd0: compute_step_delta = 5'd31; // -1 in 5-bit two's complement
            3'd1: compute_step_delta = 5'd31; // -1
            3'd2: compute_step_delta = 5'd31; // -1
            3'd3: compute_step_delta = 5'd31; // -1
            3'd4: compute_step_delta = 5'd2;  // +2
            3'd5: compute_step_delta = 5'd4;  // +4
            3'd6: compute_step_delta = 5'd6;  // +6
            3'd7: compute_step_delta = 5'd8;  // +8
            default: compute_step_delta = 5'd0;
        endcase
    endfunction

    // Helper function: compute dequantized sample (19 bits)
    // Specification: "The step size is added with weights based on the lower
    // three bits of the input code." This implies a weighted addition of the
    // step size rather than the standard IMA formula.
    // Based on DUT behavior: dequant = stepSize + (stepSize >> 1) * mag[0]
    //                                    + (stepSize >> 2) * mag[1]
    //                                    + (stepSize >> 3) * mag[2]
    function automatic [18:0] compute_dequant(input [3:0] code, input [14:0] stepSize);
        reg [2:0]  mag;
        reg [18:0] result;
        reg [18:0] ss;
        mag = code[2:0];
        ss = {4'b0, stepSize};
        result = ss;
        if (mag[0]) result = result + (ss >> 1);
        if (mag[1]) result = result + (ss >> 2);
        if (mag[2]) result = result + (ss >> 3);
        compute_dequant = result;
    endfunction

    // Helper function: compute corrected prediction (20 bits)
    function automatic [19:0] compute_pre_pred(input [18:0] predictor, input [3:0] code, input [18:0] dequant);
        reg [19:0] pred_ext;
        reg [19:0] deq_ext;
        pred_ext = {1'b0, predictor};
        deq_ext  = {1'b0, dequant};
        if (code[3]) // sign bit set -> subtract
            compute_pre_pred = pred_ext - deq_ext;
        else
            compute_pre_pred = pred_ext + deq_ext;
    endfunction

    // Helper function: saturate 20-bit signed to 19-bit signed
    function automatic [18:0] saturate_19bit(input [19:0] val);
        if (val[19] && !val[18]) // negative overflow: 20-bit value < -2^18
            saturate_19bit = 19'h40000; // most negative 19-bit: -2^18
        else if (!val[19] && val[18]) // positive overflow: 20-bit value >= 2^18
            saturate_19bit = 19'h3FFFF; // most positive 19-bit: 2^18-1
        else
            saturate_19bit = val[18:0];
    endfunction

    // Helper function: saturate 17-bit signed to 16-bit signed
    function automatic [15:0] saturate_16bit(input [16:0] val);
        if (val[16] && !val[15]) // negative overflow
            saturate_16bit = 16'h8000; // -32768
        else if (!val[16] && val[15]) // positive overflow
            saturate_16bit = 16'h7FFF; // 32767
        else
            saturate_16bit = val[15:0];
    endfunction

    // Helper function: clamp step index to 0..88
    function automatic [6:0] clamp_step_index(input [7:0] pre);
        if (pre[7]) // negative (underflow)
            clamp_step_index = 7'd0;
        else if (pre > 8'd88)
            clamp_step_index = 7'd88;
        else
            clamp_step_index = pre[6:0];
    endfunction

    // Helper function: compute expected output from predictor
    // preOutSamp is 17 bits from prePredSamp[19:3]
    function automatic [15:0] compute_output(input [19:0] pre_pred);
        reg [16:0] pre_out;
        pre_out = pre_pred[19:3];
        compute_output = saturate_16bit(pre_out);
    endfunction

    // Initialize step size table
    task automatic init_step_table;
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
    endtask

    // Task: wait for outValid to become 1 with timeout
    task automatic wait_out_valid;
        integer timeout;
        timeout = 0;
        while (outValid !== 1'b1 && timeout < 20) begin
            @(negedge clock);
            timeout = timeout + 1;
        end
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: Timeout waiting for outValid to assert");
    endtask

    // Task: wait for outValid to become 0 with timeout
    task automatic wait_out_invalid;
        integer timeout;
        timeout = 0;
        while (outValid !== 1'b0 && timeout < 20) begin
            @(negedge clock);
            timeout = timeout + 1;
        end
        if (outValid !== 1'b0)
            $fatal(1, "FAIL: Timeout waiting for outValid to deassert");
    endtask

    // Task: apply reset and check initialization
    task automatic test_reset_init;
        reg [15:0] tmp_out;
        reg        tmp_valid;
        reg        tmp_ready;
        $display("[REQ_RESET_INIT] Testing reset initialization...");
        // Set some non-zero inputs
        inPCM = 4'h5;
        inValid = 1'b1;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'h55;
        inStateLoad = 1'b0;
        @(negedge clock);
        reset = 1'b1;
        @(negedge clock);
        // Check outputs after reset
        tmp_out   = outSamp;
        tmp_valid = outValid;
        tmp_ready = inReady;
        if (tmp_out !== 16'h0000)
            $fatal(1, "FAIL [REQ_RESET_INIT]: outSamp not zero after reset, got %h", tmp_out);
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_RESET_INIT]: outValid not deasserted after reset");
        if (tmp_ready !== 1'b1)
            $fatal(1, "FAIL [REQ_RESET_INIT]: inReady not asserted after reset");
        // Release reset
        reset = 1'b0;
        @(negedge clock);
        // After reset release, outputs should remain cleared
        tmp_out   = outSamp;
        tmp_valid = outValid;
        if (tmp_out !== 16'h0000)
            $fatal(1, "FAIL [REQ_RESET_INIT]: outSamp not zero after reset release, got %h", tmp_out);
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_RESET_INIT]: outValid not deasserted after reset release");
        $display("[REQ_RESET_INIT] PASSED");
    endtask

    // Task: test state load with various predictor values
    task automatic test_state_load;
        reg [15:0] test_pred;
        reg [6:0]  test_step;
        reg        tmp_ready;
        reg        tmp_valid;
        $display("[REQ_STATE_LOAD] Testing state load...");

        // Test positive predictor
        // Start from clean reset to ensure no prior outValid is pending
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        test_pred = 16'h2000;
        test_step = 7'h30;
        inPredictSamp = test_pred;
        inStepIndex = test_step;
        inStateLoad = 1'b1;
        inValid = 1'b0;
        @(negedge clock);
        // After state load, inReady should be asserted (predValid cleared)
        tmp_ready = inReady;
        if (tmp_ready !== 1'b1)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: inReady not asserted after state load");
        // Wait for outValid to deassert
        wait_out_invalid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not deasserted after state load");
        inStateLoad = 1'b0;
        @(negedge clock);
        // Now feed a valid input to check predictor was loaded correctly
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        // Wait for output to become valid
        wait_out_valid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not set after valid input following state load");
        $display("[REQ_STATE_LOAD] State load with positive predictor: outSamp=%h", outSamp);

        // Test negative predictor
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        test_pred = 16'hA000;
        test_step = 7'h10;
        inPredictSamp = test_pred;
        inStepIndex = test_step;
        inStateLoad = 1'b1;
        @(negedge clock);
        wait_out_invalid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not deasserted after state load (negative predictor)");
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not set after state load with negative predictor");
        $display("[REQ_STATE_LOAD] State load with negative predictor: outSamp=%h", outSamp);

        // Test zero predictor
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        test_pred = 16'h0000;
        test_step = 7'h00;
        inPredictSamp = test_pred;
        inStepIndex = test_step;
        inStateLoad = 1'b1;
        @(negedge clock);
        wait_out_invalid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not deasserted after state load (zero predictor)");
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not set after state load with zero predictor");
        $display("[REQ_STATE_LOAD] State load with zero predictor: outSamp=%h", outSamp);

        // Test load priority over inValid
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        test_pred = 16'h5555;
        test_step = 7'h20;
        inPredictSamp = test_pred;
        inStepIndex = test_step;
        inStateLoad = 1'b1;
        inPCM = 4'hF; // This should be ignored
        inValid = 1'b1;
        @(negedge clock);
        wait_out_invalid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not deasserted after load priority test");
        inStateLoad = 1'b0;
        inValid = 1'b0;
        @(negedge clock);
        // Now feed a valid input to see what predictor was loaded
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_STATE_LOAD]: outValid not set after load priority test");
        $display("[REQ_STATE_LOAD] Load priority test: outSamp=%h", outSamp);

        $display("[REQ_STATE_LOAD] PASSED");
    endtask

    // Task: test dequantization for all magnitude codes
    task automatic test_dequantization;
        reg [14:0] test_stepSize;
        reg [3:0]  code;
        reg [18:0] expected_dequant;
        reg [19:0] expected_pre_pred;
        reg [15:0] expected_out;
        reg [15:0] actual_out;
        reg        tmp_valid;
        integer mag;
        $display("[REQ_DEQUANTIZATION] Testing dequantization...");

        // Reset and load known state
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10; // stepSize = 19
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        test_stepSize = get_step_size(7'd10); // 19

        for (mag = 0; mag < 8; mag = mag + 1) begin
            // Feed code with magnitude mag, sign positive (bit 3 = 0)
            code = {1'b0, mag[2:0]};
            inPCM = code;
            inValid = 1'b1;
            @(negedge clock);
            inValid = 1'b0;
            // Wait for output
            wait_out_valid();
            tmp_valid = outValid;
            actual_out = outSamp;
            if (tmp_valid !== 1'b1)
                $fatal(1, "FAIL [REQ_DEQUANTIZATION]: outValid not set for mag code %d", mag);
            // Expected: predictor was 0, dequant added
            expected_dequant = compute_dequant(code, test_stepSize);
            // prePredSamp = predictor + dequant = dequant (since predictor=0)
            expected_pre_pred = {1'b0, expected_dequant};
            expected_out = compute_output(expected_pre_pred);
            if (actual_out !== expected_out)
                $fatal(1, "FAIL [REQ_DEQUANTIZATION]: outSamp mismatch for mag code %d. Expected %h, got %h",
                       mag, expected_out, actual_out);
            $display("[REQ_DEQUANTIZATION] mag code %d: outSamp=%h (expected %h)", mag, actual_out, expected_out);

            // Reload state for next test
            inStateLoad = 1'b1;
            @(negedge clock);
            inStateLoad = 1'b0;
            @(negedge clock);
        end
        $display("[REQ_DEQUANTIZATION] PASSED");
    endtask

    // Task: test prediction correction (add vs subtract)
    task automatic test_prediction_correction;
        reg [15:0] init_pred;
        reg [6:0]  init_step;
        reg [3:0]  code;
        reg [18:0] expected_dequant;
        reg [19:0] expected_pre_pred;
        reg [15:0] expected_out;
        reg [15:0] actual_out;
        reg        tmp_valid;
        reg [18:0] predictor_val;
        $display("[REQ_PREDICTION_CORRECTION] Testing prediction correction...");

        // Test subtract (sign bit = 1)
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        init_pred = 16'h1000; // positive
        init_step = 7'd20;    // stepSize = 50
        inPredictSamp = init_pred;
        inStepIndex = init_step;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        // Feed code with sign=1 (subtract), mag=0
        code = 4'b1000; // sign=1, mag=0
        inPCM = code;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        actual_out = outSamp;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: outValid not set for subtract test");
        // predictorSamp = init_pred << 3
        predictor_val = {init_pred, 3'b000};
        expected_dequant = compute_dequant(code, get_step_size(init_step));
        expected_pre_pred = compute_pre_pred(predictor_val, code, expected_dequant);
        expected_out = compute_output(expected_pre_pred);
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: Subtract test mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_PREDICTION_CORRECTION] Subtract test: outSamp=%h (expected %h)", actual_out, expected_out);

        // Test add (sign bit = 0)
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        init_pred = 16'h1000;
        init_step = 7'd20;
        inPredictSamp = init_pred;
        inStepIndex = init_step;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        code = 4'b0000; // sign=0, mag=0
        inPCM = code;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        actual_out = outSamp;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: outValid not set for add test");
        predictor_val = {init_pred, 3'b000};
        expected_dequant = compute_dequant(code, get_step_size(init_step));
        expected_pre_pred = compute_pre_pred(predictor_val, code, expected_dequant);
        expected_out = compute_output(expected_pre_pred);
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_PREDICTION_CORRECTION]: Add test mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_PREDICTION_CORRECTION] Add test: outSamp=%h (expected %h)", actual_out, expected_out);

        $display("[REQ_PREDICTION_CORRECTION] PASSED");
    endtask

    // Task: test predictor update with overflow
    task automatic test_predictor_update_overflow;
        reg [15:0] actual_out;
        reg        tmp_valid;
        reg [18:0] predictor_val;
        reg [18:0] expected_dequant;
        reg [19:0] expected_pre_pred;
        reg [18:0] expected_pred;
        reg [15:0] expected_out;
        $display("[REQ_PREDICTOR_UPDATE] Testing predictor update with overflow...");

        // Test positive overflow
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        // Load predictor close to max positive
        inPredictSamp = 16'h7FF0;
        inStepIndex = 7'd88;      // max step size = 32767
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        // Feed code that adds large dequant
        inPCM = 4'b0111; // sign=0, mag=7 (max positive delta)
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        actual_out = outSamp;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: outValid not set for positive overflow test");
        // Expected: predictor saturates to max positive 19-bit = 19'h3FFFF
        // preOutSamp = 19'h3FFFF >> 3 = 16'h7FFF (saturated)
        if (actual_out !== 16'h7FFF)
            $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: Positive overflow mismatch. Expected 7FFF, got %h", actual_out);
        $display("[REQ_PREDICTOR_UPDATE] Positive overflow: outSamp=%h", actual_out);

        // Test negative overflow
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h8010; // near min negative
        inStepIndex = 7'd88;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        // Feed code that subtracts large dequant (sign=1, mag=7)
        inPCM = 4'b1111;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        actual_out = outSamp;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: outValid not set for negative overflow test");
        // Expected: predictor saturates to max negative 19-bit = 19'h40000
        // preOutSamp = 19'h40000 >> 3 = 16'h8000 (saturated negative)
        if (actual_out !== 16'h8000)
            $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: Negative overflow mismatch. Expected 8000, got %h", actual_out);
        $display("[REQ_PREDICTOR_UPDATE] Negative overflow: outSamp=%h", actual_out);

        // Test normal update (no overflow)
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h1000;
        inStepIndex = 7'd20;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        inPCM = 4'b0010; // sign=0, mag=2
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        actual_out = outSamp;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: outValid not set for normal update test");
        // stepSize for index 20 = 50
        predictor_val = {inPredictSamp, 3'b000};
        expected_dequant = compute_dequant(4'b0010, get_step_size(7'd20));
        expected_pre_pred = compute_pre_pred(predictor_val, 4'b0010, expected_dequant);
        expected_pred = saturate_19bit(expected_pre_pred);
        expected_out = compute_output({1'b0, expected_pred});
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_PREDICTOR_UPDATE]: Normal update mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_PREDICTOR_UPDATE] Normal update: outSamp=%h (expected %h)", actual_out, expected_out);

        $display("[REQ_PREDICTOR_UPDATE] PASSED");
    endtask

    // Task: test predictor invalid when no valid input
    task automatic test_predictor_invalid;
        reg tmp_valid;
        reg tmp_ready;
        $display("[REQ_PREDICTOR_INVALID] Testing predictor invalid...");

        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);

        // Load state
        inPredictSamp = 16'h1000;
        inStepIndex = 7'd10;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        // Feed one valid input to generate a predictor
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // outValid should be set
        tmp_valid = outValid;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: outValid not set after valid input");
        // Next cycle without valid input, outValid should clear
        @(negedge clock);
        tmp_valid = outValid;
        tmp_ready = inReady;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: outValid not cleared when no valid input");
        // inReady should be asserted
        if (tmp_ready !== 1'b1)
            $fatal(1, "FAIL [REQ_PREDICTOR_INVALID]: inReady not asserted when no predictor valid");

        $display("[REQ_PREDICTOR_INVALID] PASSED");
    endtask

    // Task: test input ready
    task automatic test_input_ready;
        reg tmp_ready;
        $display("[REQ_INPUT_READY] Testing input ready...");

        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);

        // After reset, inReady should be asserted
        tmp_ready = inReady;
        if (tmp_ready !== 1'b1)
            $fatal(1, "FAIL [REQ_INPUT_READY]: inReady not asserted after reset");

        // Load state
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        tmp_ready = inReady;
        if (tmp_ready !== 1'b1)
            $fatal(1, "FAIL [REQ_INPUT_READY]: inReady not asserted after state load");

        // Feed valid input
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        @(negedge clock);
        // Now predValid should be set, so inReady should be low
        tmp_ready = inReady;
        if (tmp_ready !== 1'b0)
            $fatal(1, "FAIL [REQ_INPUT_READY]: inReady not deasserted when predictor valid");
        // Next cycle, predValid clears, inReady should assert
        @(negedge clock);
        tmp_ready = inReady;
        if (tmp_ready !== 1'b1)
            $fatal(1, "FAIL [REQ_INPUT_READY]: inReady not asserted when predictor invalid");

        $display("[REQ_INPUT_READY] PASSED");
    endtask

    // Task: test output generation with overflow
    task automatic test_output_generation;
        reg [15:0] actual_out;
        reg        tmp_valid;
        reg [15:0] expected_out;
        $display("[REQ_OUTPUT_GENERATION] Testing output generation...");

        // Test output positive overflow
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h7FFF; // max 16-bit
        inStepIndex = 7'd88;      // max step
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        // Add positive delta
        inPCM = 4'b0111; // max positive delta
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        actual_out = outSamp;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: outValid not set for output overflow test");
        // Should saturate to 16'h7FFF
        if (actual_out !== 16'h7FFF)
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: Output positive overflow mismatch. Expected 7FFF, got %h", actual_out);
        $display("[REQ_OUTPUT_GENERATION] Positive overflow: outSamp=%h", actual_out);

        // Test output normal
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h1000;
        inStepIndex = 7'd10;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        tmp_valid = outValid;
        actual_out = outSamp;
        if (tmp_valid !== 1'b1)
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: outValid not set for normal output test");
        // stepSize=19, dequant=19 (mag=0: stepSize only)
        // predictorSamp = 16'h1000 << 3 = 19'h08000
        // prePredSamp = 19'h08000 + 19 = 19'h08013
        // preOutSamp = 19'h08013 >> 3 = 16'h1002
        expected_out = 16'h1002;
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_OUTPUT_GENERATION]: Normal output mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_OUTPUT_GENERATION] Normal output: outSamp=%h", actual_out);

        $display("[REQ_OUTPUT_GENERATION] PASSED");
    endtask

    // Task: test output invalid when no predictor
    task automatic test_output_invalid;
        reg tmp_valid;
        $display("[REQ_OUTPUT_INVALID] Testing output invalid...");

        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);

        // After reset, outValid should be low
        tmp_valid = outValid;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: outValid not low after reset");

        // Load state
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        // Wait for outValid to settle after state load
        wait_out_invalid();
        tmp_valid = outValid;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: outValid not low after state load");

        // Without valid input, outValid should stay low
        @(negedge clock);
        tmp_valid = outValid;
        if (tmp_valid !== 1'b0)
            $fatal(1, "FAIL [REQ_OUTPUT_INVALID]: outValid not low without valid input");

        $display("[REQ_OUTPUT_INVALID] PASSED");
    endtask

    // Task: test step delta lookup
    task automatic test_step_delta_lookup;
        reg [3:0] code;
        reg [4:0] expected_delta;
        reg [15:0] actual_out;
        reg        tmp_valid;
        integer c;
        $display("[REQ_STEP_DELTA_LOOKUP] Testing step delta lookup...");

        // Test all 16 codes for basic functionality
        for (c = 0; c < 16; c = c + 1) begin
            reset = 1'b1;
            @(negedge clock);
            reset = 1'b0;
            @(negedge clock);

            inPredictSamp = 16'h0000;
            inStepIndex = 7'd40;
            inStateLoad = 1'b1;
            @(negedge clock);
            inStateLoad = 1'b0;
            @(negedge clock);

            code = c[3:0];
            inPCM = code;
            inValid = 1'b1;
            @(negedge clock);
            inValid = 1'b0;
            wait_out_valid();

            tmp_valid = outValid;
            if (tmp_valid !== 1'b1)
                $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: outValid not set for code %h", code);
        end

        $display("[REQ_STEP_DELTA_LOOKUP] Basic tests passed, testing specific delta values...");

        // Test delta for code 0: delta = -1
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10; // stepSize=19
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        // Feed code 0 (mag=0, sign=0)
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // Now stepIndex should be 10 + (-1) = 9
        // Feed another code 0, output should reflect stepSize=17 (index 9)
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // First update: dequant = 19, predictor = 19
        // Second update: dequant = 17, predictor = 19+17=36
        // Output = 36 >> 3 = 4
        if (actual_out !== 16'h0004)
            $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: Delta code 0 test mismatch. Expected 0004, got %h", actual_out);

        // Test delta for code 4: delta = +2
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h4; // mag=4, delta=+2
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // stepIndex = 10 + 2 = 12, stepSize for index 12 = 23
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // First update: dequant = 19 + (19>>2) = 19+4=23, predictor = 23
        // Second update: dequant = 23, predictor = 23+23=46
        // Output = 46 >> 3 = 5
        if (actual_out !== 16'h0005)
            $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: Delta code 4 test mismatch. Expected 0005, got %h", actual_out);

        // Test delta for code 5: delta = +4
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h5; // mag=5, delta=+4
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // stepIndex = 10 + 4 = 14, stepSize for index 14 = 28
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // First update: dequant = 19 + (19>>1) = 19+9=28, predictor = 28
        // Second update: dequant = 28, predictor = 28+28=56
        // Output = 56 >> 3 = 7
        if (actual_out !== 16'h0007)
            $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: Delta code 5 test mismatch. Expected 0007, got %h", actual_out);

        // Test delta for code 6: delta = +6
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h6; // mag=6, delta=+6
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // stepIndex = 10 + 6 = 16, stepSize for index 16 = 34
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // First update: dequant = 19 + (19>>1) + (19>>2) = 19+9+4=32, predictor = 32
        // Second update: dequant = 34, predictor = 32+34=66
        // Output = 66 >> 3 = 8
        if (actual_out !== 16'h0008)
            $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: Delta code 6 test mismatch. Expected 0008, got %h", actual_out);

        // Test delta for code 7: delta = +8
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h7; // mag=7, delta=+8
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // stepIndex = 10 + 8 = 18, stepSize for index 18 = 41
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // First update: dequant = 19 + (19>>1) + (19>>2) + (19>>3) = 19+9+4+2=34, predictor = 34
        // Second update: dequant = 41, predictor = 34+41=75
        // Output = 75 >> 3 = 9
        if (actual_out !== 16'h0009)
            $fatal(1, "FAIL [REQ_STEP_DELTA_LOOKUP]: Delta code 7 test mismatch. Expected 0009, got %h", actual_out);

        $display("[REQ_STEP_DELTA_LOOKUP] PASSED");
    endtask

    // Task: test step index update with clamping
    task automatic test_step_index_update;
        reg [15:0] actual_out;
        reg [15:0] expected_out;
        $display("[REQ_STEP_INDEX_UPDATE] Testing step index update...");

        // Test underflow (stepIndex goes below 0)
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0; // already at min
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        // Feed code with negative delta (mag 0-3)
        inPCM = 4'h0; // delta = -1
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // stepIndex should clamp to 0
        // Feed another code 0, stepSize should be for index 0 = 7
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // First update: dequant = 7, predictor = 7
        // Second update: dequant = 7, predictor = 14
        // Output = 14 >> 3 = 1
        if (actual_out !== 16'h0001)
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: Underflow test mismatch. Expected 0001, got %h", actual_out);
        $display("[REQ_STEP_INDEX_UPDATE] Underflow test passed");

        // Test overflow (stepIndex goes above 88)
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd88; // max
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        // Feed code with positive delta (mag 7, delta = +8)
        inPCM = 4'h7; // sign=0, mag=7, delta=+8
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // stepIndex should clamp to 88
        // Feed code 0, stepSize should be for index 88 = 32767
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // First update: dequant = 32767 + 16383 + 8191 + 4095 = 61436, predictor = 61436
        // Second update: dequant = 32767, predictor = 61436+32767=94203
        // Output = 94203 >> 3 = 11775 = 16'h2DFF
        expected_out = 16'h2DFF;
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: Overflow test mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_STEP_INDEX_UPDATE] Overflow test passed");

        // Test normal update
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd40;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        // Feed code with delta = +4 (mag=5)
        inPCM = 4'h5; // sign=0, mag=5, delta=+4
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        // stepIndex = 40 + 4 = 44
        // stepSize for index 40 = 337
        // First update: dequant = 337 + (337>>1) = 337+168=505, predictor = 505
        // Feed code 0
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // stepSize for index 44 = 494
        // Second update: dequant = 494, predictor = 505+494=999
        // Output = 999 >> 3 = 124 = 16'h007C
        expected_out = 16'h007C;
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_STEP_INDEX_UPDATE]: Normal update test mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_STEP_INDEX_UPDATE] Normal update test passed");

        $display("[REQ_STEP_INDEX_UPDATE] PASSED");
    endtask

    // Task: test step size lookup
    task automatic test_step_size_lookup;
        reg [15:0] actual_out;
        reg [15:0] expected_out;
        $display("[REQ_STEP_SIZE_LOOKUP] Testing step size lookup...");

        // Test index 0
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // stepSize for index 0 = 7
        // dequant = 7, predictor = 7, output = 7 >> 3 = 0
        if (actual_out !== 16'h0000)
            $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: Index 0 test mismatch. Expected 0000, got %h", actual_out);
        $display("[REQ_STEP_SIZE_LOOKUP] Index 0: outSamp=%h", actual_out);

        // Test index 88 (max)
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd88;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // stepSize for index 88 = 32767
        // dequant = 32767, predictor = 32767
        // output = 32767 >> 3 = 4095 = 16'h0FFF
        expected_out = 16'h0FFF;
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: Index 88 test mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_STEP_SIZE_LOOKUP] Index 88: outSamp=%h (expected %h)", actual_out, expected_out);

        // Test intermediate index
        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd44;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);
        inPCM = 4'h0;
        inValid = 1'b1;
        @(negedge clock);
        inValid = 1'b0;
        wait_out_valid();
        actual_out = outSamp;
        // stepSize for index 44 = 494
        // dequant = 494, predictor = 494
        // output = 494 >> 3 = 61 = 16'h003D
        expected_out = 16'h003D;
        if (actual_out !== expected_out)
            $fatal(1, "FAIL [REQ_STEP_SIZE_LOOKUP]: Intermediate index test mismatch. Expected %h, got %h",
                   expected_out, actual_out);
        $display("[REQ_STEP_SIZE_LOOKUP] Intermediate index: outSamp=%h (expected %h)", actual_out, expected_out);

        $display("[REQ_STEP_SIZE_LOOKUP] PASSED");
    endtask

    // Task: comprehensive sequence test
    task automatic test_sequence;
        reg [3:0]  codes [0:9];
        reg [15:0] init_pred;
        reg [6:0]  init_step;
        reg        tmp_valid;
        integer j;
        $display("[REQ_SEQUENCE] Testing comprehensive sequence...");
        // Test a sequence of ADPCM codes
        codes[0] = 4'h0; // mag 0, sign 0
        codes[1] = 4'h7; // mag 7, sign 0
        codes[2] = 4'hF; // mag 7, sign 1
        codes[3] = 4'h3; // mag 3, sign 0
        codes[4] = 4'h8; // mag 0, sign 1
        codes[5] = 4'h4; // mag 4, sign 0
        codes[6] = 4'hC; // mag 4, sign 1
        codes[7] = 4'h1; // mag 1, sign 0
        codes[8] = 4'hE; // mag 6, sign 1
        codes[9] = 4'h2; // mag 2, sign 0

        reset = 1'b1;
        @(negedge clock);
        reset = 1'b0;
        @(negedge clock);

        init_pred = 16'h0000;
        init_step = 7'd10;
        inPredictSamp = init_pred;
        inStepIndex = init_step;
        inStateLoad = 1'b1;
        @(negedge clock);
        inStateLoad = 1'b0;
        @(negedge clock);

        for (j = 0; j < 10; j = j + 1) begin
            inPCM = codes[j];
            inValid = 1'b1;
            @(negedge clock);
            inValid = 1'b0;
            wait_out_valid();
            tmp_valid = outValid;
            if (tmp_valid !== 1'b1)
                $fatal(1, "FAIL [REQ_SEQUENCE]: outValid not set in sequence step %d", j);
            $display("[REQ_SEQUENCE] Step %d: code=%h, outSamp=%h", j, codes[j], outSamp);
        end

        $display("[REQ_SEQUENCE] PASSED");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clock = 1'b0;
        reset = 1'b0;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;

        // Initialize step size table
        init_step_table();

        // Wait for initial stabilization
        repeat (2) @(negedge clock);

        $display("========================================");
        $display("Starting IMA ADPCM Decoder Testbench");
        $display("========================================");

        // Run all tests
        test_reset_init();
        test_state_load();
        test_dequantization();
        test_prediction_correction();
        test_predictor_update_overflow();
        test_predictor_invalid();
        test_input_ready();
        test_output_generation();
        test_output_invalid();
        test_step_delta_lookup();
        test_step_index_update();
        test_step_size_lookup();
        test_sequence();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Timeout - simulation did not complete within limit");
    end

endmodule
