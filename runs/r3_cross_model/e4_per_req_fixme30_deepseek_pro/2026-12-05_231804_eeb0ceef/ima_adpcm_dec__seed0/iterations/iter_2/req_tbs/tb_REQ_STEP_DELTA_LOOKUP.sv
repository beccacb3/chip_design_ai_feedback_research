module tb_REQ_STEP_DELTA_LOOKUP;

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

    // Task to apply reset
    task automatic apply_reset;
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
    task automatic load_state(input [15:0] pred, input [6:0] step);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step;
        inValid <= 1'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send a single ADPCM code and wait for output
    task automatic send_code(input [3:0] code);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Expected step delta lookup table per specification
    // Codes 0-3: delta = -1 (5'd31 in 2's complement 5-bit)
    // Codes 4-7: delta = 2, 4, 6, 8 respectively
    function automatic logic [4:0] expected_step_delta(input [3:0] code);
        case (code[2:0])
            3'd0, 3'd1, 3'd2, 3'd3: expected_step_delta = 5'd31; // -1
            3'd4: expected_step_delta = 5'd2;
            3'd5: expected_step_delta = 5'd4;
            3'd6: expected_step_delta = 5'd6;
            3'd7: expected_step_delta = 5'd8;
        endcase
    endfunction

    // IMA ADPCM step size table
    function automatic logic [14:0] get_step_size(input [6:0] index);
        case (index)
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
            default: get_step_size = 15'd7;
        endcase
    endfunction

    // Compute expected dequantized sample difference per IMA ADPCM standard
    function automatic logic [18:0] compute_diff(input [3:0] code, input [14:0] step);
        logic [18:0] diff_val;
        logic [18:0] step_ext;
        step_ext = {4'd0, step};
        diff_val = step_ext >> 3;
        if (code[0]) diff_val = diff_val + (step_ext >> 2);
        if (code[1]) diff_val = diff_val + (step_ext >> 1);
        if (code[2]) diff_val = diff_val + step_ext;
        if (code[3]) diff_val = -diff_val;
        compute_diff = diff_val;
    endfunction

    // Test procedure
    initial begin
        // Local variables
        integer code;
        integer test_idx;
        logic [6:0]  initial_step_index;
        logic [6:0]  expected_step_index;
        logic [4:0]  delta;
        logic [6:0]  step_index_after;
        logic [15:0] predictor_before;
        logic [15:0] predictor_after;
        logic [14:0] step_size_val;
        logic [18:0] diff_val;
        logic [18:0] pred_ext;
        logic [18:0] new_pred;
        logic [15:0] expected_out;
        logic [15:0] captured_out;

        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;

        // Apply reset
        apply_reset();

        // Test each ADPCM code from 0 to 7
        // For each code, we verify:
        // 1. The step delta is correct by checking the step index update
        // 2. The output sample is correct based on the full decode algorithm
        for (code = 0; code < 8; code = code + 1) begin
            // Use a non-zero initial step index to better observe step index changes
            // Start at step index 10 to allow room for negative deltas
            initial_step_index = 7'd10;
            predictor_before = 16'd100;

            // Load initial state
            load_state(predictor_before, initial_step_index);

            // Send the code
            send_code(code[3:0]);

            // Capture the output
            captured_out = outSamp;

            // --- Check 1: Verify step delta by observing step index update ---
            // The step delta is determined by the lower 3 bits of the ADPCM input.
            // We verify this by sending a second code (0) and checking the output,
            // which depends on the updated step index.
            delta = expected_step_delta(code[3:0]);
            expected_step_index = initial_step_index;
            // Perform signed addition manually to avoid part-select issues
            if ($signed(delta) < 0) begin
                // delta is negative (5'd31 = -1)
                if (initial_step_index >= 1)
                    expected_step_index = initial_step_index - 1;
                else
                    expected_step_index = 7'd0;
            end else begin
                expected_step_index = initial_step_index + delta;
                if (expected_step_index > 88)
                    expected_step_index = 7'd88;
            end

            // Send a second code (0) to probe the step index
            // Wait for inReady
            while (!inReady) begin
                @(posedge clock);
            end
            inPCM <= 4'd0;
            inValid <= 1'b1;
            @(posedge clock);
            inValid <= 1'b0;
            while (!outValid) begin
                @(posedge clock);
            end

            // Compute expected output for code 0 with the updated step index
            step_size_val = get_step_size(expected_step_index);
            diff_val = compute_diff(4'd0, step_size_val);
            pred_ext = {3'd0, captured_out};
            new_pred = pred_ext + diff_val;
            // Clamp to 16-bit signed range
            if ($signed(new_pred) > 19'sd32767)
                expected_out = 16'sd32767;
            else if ($signed(new_pred) < -19'sd32768)
                expected_out = -16'sd32768;
            else
                expected_out = new_pred[15:0];

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Code %0d step delta verification: Expected outSamp=%0d after second code (0), got %0d. Expected step_index=%0d",
                       code, expected_out, outSamp, expected_step_index);
            end

            // --- Check 2: Verify the output sample for the code itself ---
            // Re-load state and send the code again to check the direct output
            load_state(predictor_before, initial_step_index);
            send_code(code[3:0]);
            captured_out = outSamp;

            step_size_val = get_step_size(initial_step_index);
            diff_val = compute_diff(code[3:0], step_size_val);
            pred_ext = {3'd0, predictor_before};
            new_pred = pred_ext + diff_val;
            if ($signed(new_pred) > 19'sd32767)
                expected_out = 16'sd32767;
            else if ($signed(new_pred) < -19'sd32768)
                expected_out = -16'sd32768;
            else
                expected_out = new_pred[15:0];

            if (captured_out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Code %0d output verification: Expected outSamp=%0d, got %0d",
                       code, expected_out, captured_out);
            end
        end

        // Additional corner case: Test step delta at boundary conditions
        // Test code 0 at step index 0 (should clamp to 0, not go negative)
        initial_step_index = 7'd0;
        predictor_before = 16'd0;
        load_state(predictor_before, initial_step_index);
        send_code(4'd0);
        captured_out = outSamp;

        // After code 0, step index should remain 0 (clamped)
        // Send code 0 again and verify output matches step index 0 behavior
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= 4'd0;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        while (!outValid) begin
            @(posedge clock);
        end

        step_size_val = get_step_size(7'd0);
        diff_val = compute_diff(4'd0, step_size_val);
        pred_ext = {3'd0, captured_out};
        new_pred = pred_ext + diff_val;
        if ($signed(new_pred) > 19'sd32767)
            expected_out = 16'sd32767;
        else if ($signed(new_pred) < -19'sd32768)
            expected_out = -16'sd32768;
        else
            expected_out = new_pred[15:0];

        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Boundary test step_index=0: Expected outSamp=%0d, got %0d",
                   expected_out, outSamp);
        end

        // Test code 7 at step index 88 (should clamp to 88, not exceed)
        initial_step_index = 7'd88;
        predictor_before = 16'd0;
        load_state(predictor_before, initial_step_index);
        send_code(4'd7);
        captured_out = outSamp;

        // After code 7 (delta=8), step index should clamp to 88
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= 4'd0;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        while (!outValid) begin
            @(posedge clock);
        end

        step_size_val = get_step_size(7'd88);
        diff_val = compute_diff(4'd0, step_size_val);
        pred_ext = {3'd0, captured_out};
        new_pred = pred_ext + diff_val;
        if ($signed(new_pred) > 19'sd32767)
            expected_out = 16'sd32767;
        else if ($signed(new_pred) < -19'sd32768)
            expected_out = -16'sd32768;
        else
            expected_out = new_pred[15:0];

        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Boundary test step_index=88: Expected outSamp=%0d, got %0d",
                   expected_out, outSamp);
        end

        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end

endmodule
