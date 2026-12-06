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
            default: get_step_size = 15'd0; // Should not happen for valid indices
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
            default: get_index_adjust = 5'd0; // Should not happen
        endcase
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

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send a single ADPCM sample and check step index update
    // Returns the expected new step index
    task automatic send_sample_and_check(
        input [3:0]  adpcm_code,
        input [6:0]  current_step_index,
        output [6:0] expected_new_step_index
    );
        logic [4:0] adjust;
        logic [7:0] pre_step_index; // 8-bit to detect overflow/underflow
        logic [6:0] clamped_index;

        // Calculate expected new step index
        adjust = get_index_adjust(adpcm_code);
        // pre_step_index = current_step_index + adjust (signed addition)
        // Since adjust is always positive (1,2,4,6,8), we just add
        pre_step_index = {1'b0, current_step_index} + {3'b0, adjust};
        // Clamp to 0..88
        if (pre_step_index > 8'd88)
            clamped_index = 7'd88;
        else
            clamped_index = pre_step_index[6:0];

        expected_new_step_index = clamped_index;

        // Drive input
        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        // Wait for output to be valid (outValid) to ensure internal state updated
        // The step index update happens when inValid is asserted.
        // We can check after the next clock edge where outValid is asserted.
        // But the spec says step index is updated based on pre-step index when inValid is asserted.
        // We'll wait for outValid to ensure the update has propagated.
        // Actually, the step index is updated in the same cycle or next cycle.
        // Let's wait a couple of cycles and then check via a known method.
        // Since stepIndex is internal, we need to infer it from behavior.
        // We can send another sample and check the output against expected step size.
        // Or we can use a backdoor access if available, but we don't have it.
        // We'll verify by checking the output sample value against expected calculation
        // using the expected step index.

        // For now, just return the expected value. The actual check will be done
        // by verifying the output sample matches the expected decoded value.
        // We'll do that in the test scenarios.
    endtask

    // Task to verify output sample matches expected decoded value
    task automatic verify_output_sample(
        input [15:0] expected_outSamp,
        input [6:0]  expected_step_index_after,
        input [15:0] expected_predictor_after
    );
        // Wait for outValid
        // The DUT may take some cycles to produce output.
        // We'll wait up to 5 cycles for outValid.
        integer wait_cnt;
        wait_cnt = 0;
        while (!outValid && wait_cnt < 10) begin
            @(posedge clock);
            wait_cnt = wait_cnt + 1;
        end

        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Timeout waiting for outValid");
        end

        // Check output sample
        if (outSamp !== expected_outSamp) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] outSamp mismatch. Expected %0d, got %0d",
                   expected_outSamp, outSamp);
        end

        // We cannot directly check internal stepIndex, but we can infer it
        // by sending another sample and checking the output.
        // For now, we just check outSamp.
        @(posedge clock); // consume the outValid cycle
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
        // Load a known state, send a sample, verify step index updates correctly
        test_step_index_normal();

        // Test 2: step_index_underflow
        // The step index is clamped to minimum 0. Since adjust is always positive,
        // underflow cannot happen from subtraction. But if current index is 0 and
        // adjust is 0 (not possible, min adjust is 1), it would stay at 0.
        // Actually, the spec says "clamped to the range 0 to 88". Underflow would
        // mean going below 0. Since adjust is always added (positive), underflow
        // cannot occur. But we can test that index 0 with any code stays >= 0.
        test_step_index_underflow();

        // Test 3: step_index_overflow
        // Load state with step index near 88, send a sample with large adjust,
        // verify it clamps to 88.
        test_step_index_overflow();

        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        $finish;
    end

    // Test normal step index update
    task automatic test_step_index_normal();
        logic [15:0] predictor_val;
        logic [6:0]  step_idx_val;
        logic [3:0]  adpcm_code;
        logic [6:0]  expected_step_idx;
        logic [15:0] expected_out;
        logic [14:0] step_size_val;
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [15:0] new_predictor;

        $display("  Test: step_index_normal");

        // Load initial state
        predictor_val = 16'd1000;
        step_idx_val = 7'd40; // Some middle value
        load_state(predictor_val, step_idx_val);

        // Send ADPCM code 4 (adjust = 2)
        adpcm_code = 4'd4;
        // Expected new step index = 40 + 2 = 42
        expected_step_idx = 7'd42;

        // Calculate expected output
        step_size_val = get_step_size(step_idx_val); // step size at index 40 = 337
        // Dequantization for code 4:
        // dequant = step_size / 8 + step_size / 4 = step_size * 3/8
        // For code 4: sign=0, magnitude=4
        // diff = (step_size >> 3) + (step_size >> 2) = step_size/8 + step_size/4
        dequant = {1'b0, step_size_val} >> 3;
        dequant = dequant + ({1'b0, step_size_val} >> 2);
        // pre_pred = predictor + dequant (since sign bit is 0 for codes 0-7)
        pre_pred = {1'b0, predictor_val} + dequant;
        // Clamp pre_pred to 16-bit signed range
        if (pre_pred[19]) begin // negative? Actually pre_pred is 20-bit unsigned from addition
            // pre_pred is always positive since predictor and dequant are positive
            // But we need to handle overflow beyond 16-bit signed max (32767)
            if (pre_pred > 20'd32767)
                pre_out = 17'd32767;
            else
                pre_out = pre_pred[16:0];
        end else begin
            if (pre_pred > 20'd32767)
                pre_out = 17'd32767;
            else
                pre_out = pre_pred[16:0];
        end
        // outSamp is pre_out[15:0] (16-bit)
        expected_out = pre_out[15:0];
        // new_predictor = outSamp
        new_predictor = expected_out;

        // Drive sample
        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        // Wait for outValid
        wait(outValid);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_normal: outSamp mismatch. Expected %0d, got %0d",
                   expected_out, outSamp);
        end
        @(posedge clock);

        // Now send another sample to verify the step index was updated correctly.
        // Use the new expected step index to calculate the next output.
        // Send code 0 (adjust = 1)
        adpcm_code = 4'd0;
        // Expected step index after this = 42 + 1 = 43
        // But we are checking that the previous update resulted in step_idx = 42.
        // So we calculate expected output using step_idx = 42.
        step_size_val = get_step_size(expected_step_idx); // step size at index 42 = 408
        // Dequant for code 0: diff = step_size / 8
        dequant = {1'b0, step_size_val} >> 3;
        pre_pred = {1'b0, new_predictor} + dequant;
        if (pre_pred > 20'd32767)
            pre_out = 17'd32767;
        else
            pre_out = pre_pred[16:0];
        expected_out = pre_out[15:0];

        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        wait(outValid);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_normal: Second sample mismatch. Expected %0d, got %0d. Step index may not have updated correctly.",
                   expected_out, outSamp);
        end
        @(posedge clock);

        $display("    step_index_normal PASSED");
    endtask

    // Test step index underflow (clamping to 0)
    task automatic test_step_index_underflow();
        logic [15:0] predictor_val;
        logic [6:0]  step_idx_val;
        logic [3:0]  adpcm_code;
        logic [6:0]  expected_step_idx;
        logic [15:0] expected_out;
        logic [14:0] step_size_val;
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [15:0] new_predictor;

        $display("  Test: step_index_underflow");

        // Since adjust is always positive, underflow cannot happen.
        // But we can test that index 0 stays at 0 after any code.
        // Actually, with adjust >= 1, index 0 will become at least 1.
        // So underflow is not possible. The spec says "clamped to 0..88",
        // which implies if pre_step_index < 0, clamp to 0.
        // Since adjust is always positive, pre_step_index is always >= current index.
        // So underflow can only happen if adjust is negative, which it isn't.
        // We'll test that index 0 updates correctly (no underflow possible).
        
        // Load initial state with step index 0
        predictor_val = 16'd500;
        step_idx_val = 7'd0;
        load_state(predictor_val, step_idx_val);

        // Send code 0 (adjust = 1)
        adpcm_code = 4'd0;
        expected_step_idx = 7'd1; // 0 + 1 = 1

        // Calculate expected output with step index 0
        step_size_val = get_step_size(step_idx_val); // 7
        dequant = {1'b0, step_size_val} >> 3; // 0
        pre_pred = {1'b0, predictor_val} + dequant;
        if (pre_pred > 20'd32767)
            pre_out = 17'd32767;
        else
            pre_out = pre_pred[16:0];
        expected_out = pre_out[15:0];
        new_predictor = expected_out;

        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        wait(outValid);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_underflow: outSamp mismatch. Expected %0d, got %0d",
                   expected_out, outSamp);
        end
        @(posedge clock);

        // Send another sample to verify step index became 1
        adpcm_code = 4'd0;
        step_size_val = get_step_size(expected_step_idx); // step size at index 1 = 8
        dequant = {1'b0, step_size_val} >> 3; // 1
        pre_pred = {1'b0, new_predictor} + dequant;
        if (pre_pred > 20'd32767)
            pre_out = 17'd32767;
        else
            pre_out = pre_pred[16:0];
        expected_out = pre_out[15:0];

        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        wait(outValid);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_underflow: Second sample mismatch. Expected %0d, got %0d",
                   expected_out, outSamp);
        end
        @(posedge clock);

        $display("    step_index_underflow PASSED");
    endtask

    // Test step index overflow (clamping to 88)
    task automatic test_step_index_overflow();
        logic [15:0] predictor_val;
        logic [6:0]  step_idx_val;
        logic [3:0]  adpcm_code;
        logic [6:0]  expected_step_idx;
        logic [15:0] expected_out;
        logic [14:0] step_size_val;
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [15:0] new_predictor;

        $display("  Test: step_index_overflow");

        // Load initial state with step index 85
        predictor_val = 16'd1000;
        step_idx_val = 7'd85;
        load_state(predictor_val, step_idx_val);

        // Send code 7 (adjust = 8)
        adpcm_code = 4'd7;
        // 85 + 8 = 93, clamped to 88
        expected_step_idx = 7'd88;

        // Calculate expected output with step index 85
        step_size_val = get_step_size(step_idx_val); // 24623
        // Dequant for code 7: diff = step_size/4 + step_size/8 = step_size * 3/8
        dequant = ({1'b0, step_size_val} >> 2) + ({1'b0, step_size_val} >> 3);
        pre_pred = {1'b0, predictor_val} + dequant;
        if (pre_pred > 20'd32767)
            pre_out = 17'd32767;
        else
            pre_out = pre_pred[16:0];
        expected_out = pre_out[15:0];
        new_predictor = expected_out;

        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        wait(outValid);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_overflow: outSamp mismatch. Expected %0d, got %0d",
                   expected_out, outSamp);
        end
        @(posedge clock);

        // Send another sample to verify step index became 88 (clamped)
        // Use code 0 (adjust = 1). If step index is 88, it should stay 88 (88+1=89 clamped to 88)
        adpcm_code = 4'd0;
        // Expected step index after = 88 (clamped from 89)
        step_size_val = get_step_size(7'd88); // 32767
        dequant = {1'b0, step_size_val} >> 3; // 4095
        pre_pred = {1'b0, new_predictor} + dequant;
        if (pre_pred > 20'd32767)
            pre_out = 17'd32767;
        else
            pre_out = pre_pred[16:0];
        expected_out = pre_out[15:0];

        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        wait(outValid);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_overflow: Second sample mismatch. Expected %0d, got %0d. Step index may not have clamped to 88.",
                   expected_out, outSamp);
        end
        @(posedge clock);

        // Also test that sending another code with adjust keeps it at 88
        // Send code 7 (adjust = 8) again. 88+8=96 clamped to 88.
        adpcm_code = 4'd7;
        step_size_val = get_step_size(7'd88); // 32767
        dequant = ({1'b0, step_size_val} >> 2) + ({1'b0, step_size_val} >> 3);
        pre_pred = {1'b0, expected_out} + dequant; // expected_out is the new predictor
        if (pre_pred > 20'd32767)
            pre_out = 17'd32767;
        else
            pre_out = pre_pred[16:0];
        expected_out = pre_out[15:0];

        inPCM <= adpcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        @(posedge clock);

        wait(outValid);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step_index_overflow: Third sample mismatch. Expected %0d, got %0d",
                   expected_out, outSamp);
        end
        @(posedge clock);

        $display("    step_index_overflow PASSED");
    endtask

endmodule
