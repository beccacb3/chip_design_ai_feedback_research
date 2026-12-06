module tb_REQ_STATE_LOAD;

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
    task apply_reset();
        reset <= 1'b1;
        inPCM <= 4'h0;
        inValid <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex <= 7'h00;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to wait for a specified number of clock cycles
    task wait_cycles(int n);
        repeat (n) @(posedge clock);
    endtask

    // Task to load state via inStateLoad
    task load_state(logic [15:0] pred, logic [6:0] step);
        inPredictSamp <= pred;
        inStepIndex   <= step;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;
    endtask

    // Task to check that predictorSamp and stepIndex are loaded correctly
    // We cannot directly observe internal signals, so we infer state by
    // providing a known inPCM and checking the resulting outSamp.
    // However, for REQ_STATE_LOAD, the spec says:
    //   - predictorSamp = inPredictSamp << 3
    //   - predValid = 0
    //   - stepIndex = inStepIndex
    // We verify by checking that after load, the next valid output
    // reflects the loaded state. We also check that outValid is low
    // immediately after load (predValid cleared).
    task check_state_load(logic [15:0] expected_pred, logic [6:0] expected_step);
        // After state load, predValid should be 0, so outValid should be 0
        // Wait one cycle after load to let signals settle
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] After state load, outValid expected 0, got %b", outValid);
        end

        // Now provide a known inPCM to produce an output and verify
        // the internal state was loaded correctly.
        // We use inPCM = 0 (which should produce a specific output based on step size)
        // The expected output depends on the loaded stepIndex and predictorSamp.
        // We compute expected output using the IMA ADPCM algorithm.
        // For inPCM = 0:
        //   stepSize = stepSizeTable[stepIndex]
        //   diff = stepSize >> 3
        //   if (inPCM[3] == 0) prePredSamp = predictorSamp + diff
        //   else prePredSamp = predictorSamp - diff
        //   outSamp = clamp(prePredSamp >> 3)
        // We need the step size table. From IMA ADPCM standard:
        //   stepSizeTable[0..88] = {7,8,9,10,11,12,13,14,16,17,19,21,23,25,28,31,34,37,41,45,50,55,60,66,73,80,88,97,107,118,130,143,157,173,190,209,230,253,279,307,337,371,408,449,494,544,598,658,724,796,876,963,1060,1166,1282,1411,1552,1707,1878,2066,2272,2499,2749,3024,3327,3660,4026,4428,4871,5358,5894,6484,7132,7845,8630,9493,10442,11487,12635,13899,15289,16818,18500,20350,22385,24623,27086,29794,32767}
        // We'll implement a function to get step size.

        // Wait for inReady
        wait (inReady == 1'b1);

        // Drive inPCM = 0 with inValid
        inPCM <= 4'h0;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;

        // Wait for outValid
        wait (outValid == 1'b1);

        // Compute expected outSamp
        // predictorSamp after load = expected_pred << 3
        // stepIndex after load = expected_step
        // stepSize = stepSizeTable[expected_step]
        // diff = stepSize >> 3
        // prePredSamp = predictorSamp + diff (since inPCM[3]=0)
        // preOutSamp = prePredSamp >> 3 (with rounding? spec says adjust for overflow)
        // outSamp = clamp to 16-bit signed
        // We'll compute exactly as per spec.

        automatic logic [18:0] predictorSamp = {expected_pred, 3'b000}; // << 3
        automatic logic [14:0] stepSize = get_step_size(expected_step);
        automatic logic [18:0] diff = {1'b0, stepSize} >> 3; // 19 bits
        automatic logic [19:0] prePredSamp = predictorSamp + diff; // 20 bits
        automatic logic [16:0] preOutSamp;
        automatic logic [15:0] expected_out;

        // preOutSamp = prePredSamp >> 3, but handle sign extension
        // prePredSamp is 20 bits signed? Actually predictorSamp is 19 bits, diff is 19 bits, sum is 20 bits.
        // The spec says prePredSamp is 20 bits. We'll treat as signed.
        preOutSamp = prePredSamp >>> 3; // arithmetic shift

        // Clamp to 16-bit signed range
        if ($signed(preOutSamp) > 32767)
            expected_out = 16'h7FFF;
        else if ($signed(preOutSamp) < -32768)
            expected_out = 16'h8000;
        else
            expected_out = preOutSamp[15:0];

        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] For predictor=%h step=%d, expected outSamp=%h, got %h",
                   expected_pred, expected_step, expected_out, outSamp);
        end

        // Also check that after this output, predValid is set (outValid high for one cycle)
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid expected low after output, got %b", outValid);
        end
    endtask

    // Function to get step size from index
    function automatic logic [14:0] get_step_size(input [6:0] idx);
        // IMA ADPCM step size table (89 entries, 0..88)
        // We'll use a case statement or lookup table
        // Since Icarus may not support large const arrays in functions easily,
        // we'll use a case inside.
        case (idx)
            7'd0: get_step_size = 15'd7;
            7'd1: get_step_size = 15'd8;
            7'd2: get_step_size = 15'd9;
            7'd3: get_step_size = 15'd10;
            7'd4: get_step_size = 15'd11;
            7'd5: get_step_size = 15'd12;
            7'd6: get_step_size = 15'd13;
            7'd7: get_step_size = 15'd14;
            7'd8: get_step_size = 15'd16;
            7'd9: get_step_size = 15'd17;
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
            default: get_step_size = 15'd7; // clamp to min if out of range
        endcase
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inPCM = 4'h0;
        inValid = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: state_load_asserted
        // Description: When inStateLoad is asserted (and reset is not asserted),
        // the decoder loads the initial predictor sample and step index.
        // ============================================
        $display("Test 1: state_load_asserted");
        // Load state with predictor=16'h1234, stepIndex=7'd10
        load_state(16'h1234, 7'd10);
        // Check that state was loaded by verifying output with inPCM=0
        check_state_load(16'h1234, 7'd10);

        // ============================================
        // Test 2: load_positive_predictor
        // Description: Load a positive predictor value.
        // ============================================
        $display("Test 2: load_positive_predictor");
        // Reset to clear state
        apply_reset();
        // Load state with predictor=16'h7FFF (max positive), stepIndex=7'd20
        load_state(16'h7FFF, 7'd20);
        check_state_load(16'h7FFF, 7'd20);

        // ============================================
        // Test 3: load_negative_predictor
        // Description: Load a negative predictor value (two's complement).
        // ============================================
        $display("Test 3: load_negative_predictor");
        apply_reset();
        // Load state with predictor=16'h8000 (most negative), stepIndex=7'd30
        load_state(16'h8000, 7'd30);
        check_state_load(16'h8000, 7'd30);

        // ============================================
        // Test 4: load_zero_predictor
        // Description: Load a zero predictor value.
        // ============================================
        $display("Test 4: load_zero_predictor");
        apply_reset();
        // Load state with predictor=16'h0000, stepIndex=7'd0
        load_state(16'h0000, 7'd0);
        check_state_load(16'h0000, 7'd0);

        // ============================================
        // Test 5: load_priority_over_valid
        // Description: When inStateLoad is asserted simultaneously with inValid,
        // the state load takes priority. The inValid data should be ignored
        // for that cycle, and the state should be loaded.
        // ============================================
        $display("Test 5: load_priority_over_valid");
        apply_reset();
        // Set up inValid with some data, then assert inStateLoad in same cycle
        inPredictSamp <= 16'h5555;
        inStepIndex   <= 7'd40;
        inPCM         <= 4'hF;  // some data
        inValid       <= 1'b1;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inValid       <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;
        inPCM         <= 4'h0;

        // Now check that state was loaded with 16'h5555 and 7'd40,
        // not processed the inPCM=0xF.
        check_state_load(16'h5555, 7'd40);

        // ============================================
        // Test 6: Load with maximum step index
        // ============================================
        $display("Test 6: load_max_step_index");
        apply_reset();
        load_state(16'h1234, 7'd88); // max step index
        check_state_load(16'h1234, 7'd88);

        // ============================================
        // Test 7: Load with minimum step index
        // ============================================
        $display("Test 7: load_min_step_index");
        apply_reset();
        load_state(16'h5678, 7'd0); // min step index
        check_state_load(16'h5678, 7'd0);

        // ============================================
        // Test 8: Load during reset (should be ignored)
        // ============================================
        $display("Test 8: load_during_reset");
        // Apply reset and hold it
        reset <= 1'b1;
        inPredictSamp <= 16'hAAAA;
        inStepIndex   <= 7'd50;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        reset <= 1'b0;
        @(posedge clock);

        // After reset, the internal state should be reset values, not loaded.
        // We can check by seeing if outValid is low and then providing inPCM=0
        // and checking output corresponds to reset state (predictor=0, stepIndex=0).
        // Actually, spec says reset initializes internal states. We assume
        // predictorSamp=0, stepIndex=0 after reset.
        // So we check that the loaded values were ignored.
        check_state_load(16'h0000, 7'd0); // reset state

        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end

endmodule
