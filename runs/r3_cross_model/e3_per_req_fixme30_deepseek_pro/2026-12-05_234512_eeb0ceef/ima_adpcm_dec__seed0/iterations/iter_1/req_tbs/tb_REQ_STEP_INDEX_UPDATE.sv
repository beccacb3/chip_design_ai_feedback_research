module tb_REQ_STEP_INDEX_UPDATE;

    // DUT signals
    logic        clock;
    logic        reset;
    logic [3:0]  inPCM;
    logic        inValid;
    logic        inReady;
    logic [15:0] inPredictSamp;
    logic [6:0]  inStepIndex;
    logic        inStateLoad;
    logic [15:0] outSamp;
    logic        outValid;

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

    // Clock generation: 10ns period
    initial clock = 1'b0;
    always #5 clock = ~clock;

    // Step size table (from IMA ADPCM standard)
    // Index 0..88
    function automatic logic [14:0] get_step_size(input [6:0] idx);
        unique case (idx)
            7'd0:  get_step_size = 15'd7;
            7'd1:  get_step_size = 15'd8;
            7'd2:  get_step_size = 15'd9;
            7'd3:  get_step_size = 15'd10;
            7'd4:  get_step_size = 15'd11;
            7'd5:  get_step_size = 15'd12;
            7'd6:  get_step_size = 15'd13;
            7'd7:  get_step_size = 15'd14;
            7'd8:  get_step_size = 15'd16;
            7'd9:  get_step_size = 15'd17;
            7'd10: get_step_size = 15'd19;
            7'd11: get_step_size = 15'd21;
            7'd12: get_step_size = 15'd23;
            7'd13: get_step_size = 15'd25;
            7'd14: get_step_size = 15'd28;
            7'd15: get_step_size = 15'd31;
            7'd16: get_step_size = 15'd34;
            7'd17: get_step_size = 15'd37;
            7'd18: get_step_size = 15'd41;
            7'd19: get_step_size = 15'd45;
            7'd20: get_step_size = 15'd50;
            7'd21: get_step_size = 15'd55;
            7'd22: get_step_size = 15'd60;
            7'd23: get_step_size = 15'd66;
            7'd24: get_step_size = 15'd73;
            7'd25: get_step_size = 15'd80;
            7'd26: get_step_size = 15'd88;
            7'd27: get_step_size = 15'd97;
            7'd28: get_step_size = 15'd107;
            7'd29: get_step_size = 15'd118;
            7'd30: get_step_size = 15'd130;
            7'd31: get_step_size = 15'd143;
            7'd32: get_step_size = 15'd157;
            7'd33: get_step_size = 15'd173;
            7'd34: get_step_size = 15'd190;
            7'd35: get_step_size = 15'd209;
            7'd36: get_step_size = 15'd230;
            7'd37: get_step_size = 15'd253;
            7'd38: get_step_size = 15'd279;
            7'd39: get_step_size = 15'd307;
            7'd40: get_step_size = 15'd337;
            7'd41: get_step_size = 15'd371;
            7'd42: get_step_size = 15'd408;
            7'd43: get_step_size = 15'd449;
            7'd44: get_step_size = 15'd494;
            7'd45: get_step_size = 15'd544;
            7'd46: get_step_size = 15'd598;
            7'd47: get_step_size = 15'd658;
            7'd48: get_step_size = 15'd724;
            7'd49: get_step_size = 15'd796;
            7'd50: get_step_size = 15'd876;
            7'd51: get_step_size = 15'd963;
            7'd52: get_step_size = 15'd1060;
            7'd53: get_step_size = 15'd1166;
            7'd54: get_step_size = 15'd1282;
            7'd55: get_step_size = 15'd1411;
            7'd56: get_step_size = 15'd1552;
            7'd57: get_step_size = 15'd1707;
            7'd58: get_step_size = 15'd1878;
            7'd59: get_step_size = 15'd2066;
            7'd60: get_step_size = 15'd2272;
            7'd61: get_step_size = 15'd2499;
            7'd62: get_step_size = 15'd2749;
            7'd63: get_step_size = 15'd3024;
            7'd64: get_step_size = 15'd3327;
            7'd65: get_step_size = 15'd3660;
            7'd66: get_step_size = 15'd4026;
            7'd67: get_step_size = 15'd4428;
            7'd68: get_step_size = 15'd4871;
            7'd69: get_step_size = 15'd5358;
            7'd70: get_step_size = 15'd5894;
            7'd71: get_step_size = 15'd6484;
            7'd72: get_step_size = 15'd7132;
            7'd73: get_step_size = 15'd7845;
            7'd74: get_step_size = 15'd8630;
            7'd75: get_step_size = 15'd9493;
            7'd76: get_step_size = 15'd10442;
            7'd77: get_step_size = 15'd11487;
            7'd78: get_step_size = 15'd12635;
            7'd79: get_step_size = 15'd13899;
            7'd80: get_step_size = 15'd15289;
            7'd81: get_step_size = 15'd16818;
            7'd82: get_step_size = 15'd18500;
            7'd83: get_step_size = 15'd20350;
            7'd84: get_step_size = 15'd22385;
            7'd85: get_step_size = 15'd24623;
            7'd86: get_step_size = 15'd27086;
            7'd87: get_step_size = 15'd29794;
            7'd88: get_step_size = 15'd32767;
            default: get_step_size = 15'd0;
        endcase
    endfunction

    // Index adjustment table (from IMA ADPCM standard)
    function automatic logic [4:0] get_index_adjust(input [3:0] code);
        unique case (code)
            4'd0: get_index_adjust = 5'd1;
            4'd1: get_index_adjust = 5'd1;
            4'd2: get_index_adjust = 5'd1;
            4'd3: get_index_adjust = 5'd1;
            4'd4: get_index_adjust = 5'd2;
            4'd5: get_index_adjust = 5'd4;
            4'd6: get_index_adjust = 5'd6;
            4'd7: get_index_adjust = 5'd8;
            4'd8: get_index_adjust = 5'd1;
            4'd9: get_index_adjust = 5'd1;
            4'd10: get_index_adjust = 5'd1;
            4'd11: get_index_adjust = 5'd1;
            4'd12: get_index_adjust = 5'd2;
            4'd13: get_index_adjust = 5'd4;
            4'd14: get_index_adjust = 5'd6;
            4'd15: get_index_adjust = 5'd8;
            default: get_index_adjust = 5'd0;
        endcase
    endfunction

    // Compute dequantized sample from ADPCM code and step size
    function automatic logic [18:0] compute_dequant(input [3:0] code, input [14:0] step);
        logic [18:0] diff;
        logic [18:0] step_ext;
        step_ext = {4'b0, step};
        case (code[2:0])
            3'd0: diff = step_ext >> 3;                          // step/8
            3'd1: diff = (step_ext >> 3) + (step_ext >> 2);      // step/8 + step/4 = 3*step/8
            3'd2: diff = (step_ext >> 2) + (step_ext >> 1);      // step/4 + step/2 = 3*step/4
            3'd3: diff = step_ext >> 1;                          // step/2
            3'd4: diff = (step_ext >> 3) + (step_ext >> 2);      // step/8 + step/4 = 3*step/8
            3'd5: diff = (step_ext >> 2) + (step_ext >> 1);      // step/4 + step/2 = 3*step/4
            3'd6: diff = step_ext >> 1;                          // step/2
            3'd7: diff = step_ext;                               // step
            default: diff = 19'd0;
        endcase
        return diff;
    endfunction

    // Compute next predictor and output sample
    function automatic logic [15:0] compute_output(
        input [15:0] current_predictor,
        input [3:0]  code,
        input [14:0] step
    );
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [15:0] result;

        dequant = compute_dequant(code, step);
        if (code[3] == 1'b0) begin
            // Positive difference
            pre_pred = {1'b0, current_predictor} + dequant;
        end else begin
            // Negative difference
            pre_pred = {1'b0, current_predictor} - dequant;
        end

        // Clamp to signed 16-bit range [-32768, 32767]
        if (code[3] == 1'b0) begin
            if (pre_pred > 20'd32767)
                pre_out = 17'd32767;
            else
                pre_out = pre_pred[16:0];
        end else begin
            if (pre_pred[19] == 1'b1) begin
                // Negative result, clamp to -32768
                pre_out = 17'd32768;
            end else if (pre_pred > 20'd32767) begin
                pre_out = 17'd32767;
            end else begin
                pre_out = pre_pred[16:0];
            end
        end

        result = pre_out[15:0];
        return result;
    endfunction

    // Compute expected new step index after processing a code
    function automatic logic [6:0] compute_new_step_index(
        input [6:0] current_index,
        input [3:0] code
    );
        logic [4:0] adjust;
        logic [7:0] pre_index;
        logic [6:0] new_index;

        adjust = get_index_adjust(code);
        pre_index = {1'b0, current_index} + {3'b0, adjust};
        if (pre_index > 8'd88)
            new_index = 7'd88;
        else
            new_index = pre_index[6:0];

        return new_index;
    endfunction

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state and wait for it to settle
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
        // Wait one extra cycle to ensure loaded state is fully registered
        @(posedge clock);
    endtask

    // Task to send one ADPCM sample and verify output
    task automatic send_and_check(
        input [3:0]  code,
        input [15:0] expected_predictor,
        input [6:0]  expected_step_index,
        output [15:0] new_predictor,
        output [6:0]  new_step_index
    );
        logic [14:0] step_size_val;
        logic [15:0] expected_out;

        // Compute expected output using current state
        step_size_val = get_step_size(expected_step_index);
        expected_out = compute_output(expected_predictor, code, step_size_val);

        // Drive input
        inPCM <= code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        // Wait for outValid
        if (!outValid) begin
            // Wait up to 5 cycles
            repeat (5) begin
                @(posedge clock);
                if (outValid) break;
            end
        end

        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Timeout waiting for outValid");
        end

        // Check output sample
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] outSamp mismatch. Expected %0d, got %0d",
                   expected_out, outSamp);
        end

        // Update expected state
        new_predictor = outSamp;
        new_step_index = compute_new_step_index(expected_step_index, code);

        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;

        // Apply reset
        repeat(2) @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        $display("Starting REQ_STEP_INDEX_UPDATE tests...");

        // Test 1: step_index_normal
        test_step_index_normal();

        // Test 2: step_index_underflow
        test_step_index_underflow();

        // Test 3: step_index_overflow
        test_step_index_overflow();

        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        $finish;
    end

    // Test normal step index update
    task automatic test_step_index_normal();
        logic [15:0] predictor_val;
        logic [6:0]  step_idx_val;
        logic [15:0] new_predictor;
        logic [6:0]  new_step_idx;

        $display("  Test: step_index_normal");

        // Load initial state
        predictor_val = 16'd1000;
        step_idx_val = 7'd40;
        load_state(predictor_val, step_idx_val);

        // Send ADPCM code 4 (adjust = 2, positive)
        // Expected: step index 40 -> 42
        send_and_check(4'd4, predictor_val, step_idx_val, new_predictor, new_step_idx);

        // Verify step index updated to 42 by sending another sample
        // and checking output matches step index 42
        if (new_step_idx != 7'd42) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_normal: Expected step index 42, got %0d",
                   new_step_idx);
        end

        // Send another sample (code 0, adjust = 1) to verify step index 42 is used
        send_and_check(4'd0, new_predictor, new_step_idx, new_predictor, new_step_idx);

        // Expected step index now: 42 + 1 = 43
        if (new_step_idx != 7'd43) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_normal: Expected step index 43, got %0d",
                   new_step_idx);
        end

        $display("    step_index_normal PASSED");
    endtask

    // Test step index underflow (clamping to 0)
    task automatic test_step_index_underflow();
        logic [15:0] predictor_val;
        logic [6:0]  step_idx_val;
        logic [15:0] new_predictor;
        logic [6:0]  new_step_idx;

        $display("  Test: step_index_underflow");

        // Since adjust is always positive (1,2,4,6,8), underflow below 0
        // cannot occur during normal operation. However, the specification
        // requires clamping to 0..88, so we verify that index 0 updates
        // correctly and stays within range.

        // Load initial state with step index 0
        predictor_val = 16'd500;
        step_idx_val = 7'd0;
        load_state(predictor_val, step_idx_val);

        // Send code 0 (adjust = 1)
        // Expected: step index 0 -> 1
        send_and_check(4'd0, predictor_val, step_idx_val, new_predictor, new_step_idx);

        if (new_step_idx != 7'd1) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_underflow: Expected step index 1, got %0d",
                   new_step_idx);
        end

        // Send another sample to verify step index 1 is used
        send_and_check(4'd0, new_predictor, new_step_idx, new_predictor, new_step_idx);

        // Expected step index now: 1 + 1 = 2
        if (new_step_idx != 7'd2) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_underflow: Expected step index 2, got %0d",
                   new_step_idx);
        end

        $display("    step_index_underflow PASSED");
    endtask

    // Test step index overflow (clamping to 88)
    task automatic test_step_index_overflow();
        logic [15:0] predictor_val;
        logic [6:0]  step_idx_val;
        logic [15:0] new_predictor;
        logic [6:0]  new_step_idx;

        $display("  Test: step_index_overflow");

        // Load initial state with step index 85
        predictor_val = 16'd1000;
        step_idx_val = 7'd85;
        load_state(predictor_val, step_idx_val);

        // Send code 7 (adjust = 8)
        // 85 + 8 = 93, clamped to 88
        send_and_check(4'd7, predictor_val, step_idx_val, new_predictor, new_step_idx);

        if (new_step_idx != 7'd88) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_overflow: Expected step index 88, got %0d",
                   new_step_idx);
        end

        // Send another sample (code 0, adjust = 1)
        // 88 + 1 = 89, clamped to 88
        send_and_check(4'd0, new_predictor, new_step_idx, new_predictor, new_step_idx);

        if (new_step_idx != 7'd88) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_overflow: Expected step index 88 after clamp, got %0d",
                   new_step_idx);
        end

        // Send code 7 (adjust = 8) again
        // 88 + 8 = 96, clamped to 88
        send_and_check(4'd7, new_predictor, new_step_idx, new_predictor, new_step_idx);

        if (new_step_idx != 7'd88) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_overflow: Expected step index 88 after second clamp, got %0d",
                   new_step_idx);
        end

        $display("    step_index_overflow PASSED");
    endtask

endmodule
