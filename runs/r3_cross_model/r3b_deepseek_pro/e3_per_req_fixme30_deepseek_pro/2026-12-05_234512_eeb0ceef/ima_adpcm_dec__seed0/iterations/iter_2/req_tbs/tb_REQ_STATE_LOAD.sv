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
    task apply_reset;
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
    task wait_cycles(input int n);
        repeat (n) @(posedge clock);
    endtask

    // Task to load state via inStateLoad
    task load_state(input logic [15:0] pred, input logic [6:0] step);
        inPredictSamp <= pred;
        inStepIndex   <= step;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;
    endtask

    // Function to get step size from index
    function automatic logic [14:0] get_step_size(input [6:0] idx);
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
            default: get_step_size = 15'd7;
        endcase
    endfunction

    // Function to compute expected outSamp for inPCM=0 given predictor and step index
    function automatic logic [15:0] compute_expected_out(input logic [15:0] pred, input logic [6:0] step_idx);
        logic [18:0] predictorSamp;
        logic [14:0] stepSize;
        logic [18:0] diff;
        logic [19:0] prePredSamp;
        logic [16:0] preOutSamp;
        logic [15:0] result;

        // predictorSamp = inPredictSamp << 3
        predictorSamp = {pred, 3'b000};
        // stepSize from table
        stepSize = get_step_size(step_idx);
        // diff = stepSize >> 3 (for inPCM=0, the dequantized difference is stepSize/8)
        diff = {1'b0, stepSize} >> 3;
        // prePredSamp = predictorSamp + diff
        prePredSamp = {1'b0, predictorSamp} + {1'b0, diff};
        // preOutSamp = prePredSamp[19:3]
        preOutSamp = prePredSamp[19:3];

        // Clamp to 16-bit signed range
        if ($signed(preOutSamp) > 32767)
            result = 16'h7FFF;
        else if ($signed(preOutSamp) < -32768)
            result = 16'h8000;
        else
            result = preOutSamp[15:0];

        return result;
    endfunction

    // Task to verify state load by checking outValid=0 after load,
    // then driving inPCM=0 and verifying the output matches expected decode
    task check_state_load(input logic [15:0] expected_pred, input logic [6:0] expected_step);
        logic [15:0] expected_out;

        // After state load, predValid should be 0, so outValid should be 0
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] After state load, outValid expected 0, got %b", outValid);
        end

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

        // Compute expected outSamp based on loaded state and inPCM=0
        expected_out = compute_expected_out(expected_pred, expected_step);

        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] For predictor=%h step=%d, expected outSamp=%h, got %h",
                   expected_pred, expected_step, expected_out, outSamp);
        end

        // After output, outValid should go low
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] outValid expected low after output, got %b", outValid);
        end
    endtask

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
        // ============================================
        $display("Test 1: state_load_asserted");
        load_state(16'h1234, 7'd10);
        check_state_load(16'h1234, 7'd10);

        // ============================================
        // Test 2: load_positive_predictor
        // ============================================
        $display("Test 2: load_positive_predictor");
        apply_reset();
        load_state(16'h7FFF, 7'd20);
        check_state_load(16'h7FFF, 7'd20);

        // ============================================
        // Test 3: load_negative_predictor
        // ============================================
        $display("Test 3: load_negative_predictor");
        apply_reset();
        load_state(16'h8000, 7'd30);
        check_state_load(16'h8000, 7'd30);

        // ============================================
        // Test 4: load_zero_predictor
        // ============================================
        $display("Test 4: load_zero_predictor");
        apply_reset();
        load_state(16'h0000, 7'd0);
        check_state_load(16'h0000, 7'd0);

        // ============================================
        // Test 5: load_priority_over_valid
        // ============================================
        $display("Test 5: load_priority_over_valid");
        apply_reset();
        // Assert inStateLoad and inValid simultaneously
        inPredictSamp <= 16'h5555;
        inStepIndex   <= 7'd40;
        inPCM         <= 4'hF;
        inValid       <= 1'b1;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        inValid       <= 1'b0;
        inPredictSamp <= 16'h0000;
        inStepIndex   <= 7'h00;
        inPCM         <= 4'h0;

        // After state load with priority, outValid should be 0
        @(posedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] After priority load, outValid expected 0, got %b", outValid);
        end

        // Now drive inPCM=0 and verify output matches loaded state
        wait (inReady == 1'b1);
        inPCM <= 4'h0;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'h0;

        wait (outValid == 1'b1);
        expected_out = compute_expected_out(16'h5555, 7'd40);
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] Priority load: expected outSamp=%h, got %h", expected_out, outSamp);
        end

        // ============================================
        // Test 6: Load with maximum step index
        // ============================================
        $display("Test 6: load_max_step_index");
        apply_reset();
        load_state(16'h1234, 7'd88);
        check_state_load(16'h1234, 7'd88);

        // ============================================
        // Test 7: Load with minimum step index
        // ============================================
        $display("Test 7: load_min_step_index");
        apply_reset();
        load_state(16'h5678, 7'd0);
        check_state_load(16'h5678, 7'd0);

        // ============================================
        // Test 8: State load ignored during reset
        // ============================================
        $display("Test 8: state_load_ignored_during_reset");
        // Assert reset and inStateLoad simultaneously
        reset <= 1'b1;
        inPredictSamp <= 16'hAAAA;
        inStepIndex   <= 7'd50;
        inStateLoad   <= 1'b1;
        @(posedge clock);
        inStateLoad   <= 1'b0;
        reset <= 1'b0;
        @(posedge clock);

        // After reset, internal state should be reset values (predictor=0, stepIndex=0)
        check_state_load(16'h0000, 7'd0);

        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end

endmodule
