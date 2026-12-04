module tb_REQ_PREDICTOR_UPDATE;

    // DUT interface signals
    logic clock;
    logic reset;
    logic [3:0] inPCM;
    logic inValid;
    logic inReady;
    logic [15:0] inPredictSamp;
    logic [6:0] inStepIndex;
    logic inStateLoad;
    logic [15:0] outSamp;
    logic outValid;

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
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end

    // Testbench local constants
    localparam int MAX_POS = 32767;  // 16-bit signed max
    localparam int MAX_NEG = -32768; // 16-bit signed min

    // Task to apply reset
    task apply_reset();
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
    endtask

    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        inValid = 0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask

    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] pcm_code, input [15:0] expected_out, input string scenario);
        inValid = 1;
        inPCM = pcm_code;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check output valid
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outValid not asserted after valid input", scenario);
        end
        
        // Check output sample
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outSamp = %0d, expected %0d", scenario, outSamp, expected_out);
        end
        
        // Wait for next clock edge to settle
        @(posedge clock);
        #1;
    endtask

    // Helper function to compute expected predictor for normal case
    // For IMA ADPCM, the dequantized value is computed from step table
    // We'll use a simplified model for testing specific scenarios
    function automatic [15:0] compute_expected_predictor(
        input [3:0] code,
        input [15:0] current_pred,
        input [6:0] step_idx
    );
        // Simplified: for test scenarios we'll use known step sizes
        // Step table index 0 = 7, index 1 = 8, etc.
        int step_size;
        int diff;
        int new_pred;
        
        // Get step size from table (simplified for test)
        case (step_idx)
            7'd0: step_size = 7;
            7'd1: step_size = 8;
            7'd2: step_size = 9;
            7'd3: step_size = 10;
            7'd4: step_size = 11;
            7'd5: step_size = 12;
            7'd6: step_size = 13;
            7'd7: step_size = 14;
            7'd8: step_size = 16;
            7'd9: step_size = 17;
            7'd10: step_size = 19;
            7'd11: step_size = 21;
            7'd12: step_size = 23;
            7'd13: step_size = 25;
            7'd14: step_size = 28;
            7'd15: step_size = 31;
            default: step_size = 7;
        endcase
        
        // Compute dequantized difference
        diff = 0;
        if (code[2]) diff += step_size;
        if (code[1]) diff += step_size >> 1;
        if (code[0]) diff += step_size >> 2;
        diff += step_size >> 3;
        
        if (code[3]) begin
            new_pred = current_pred - diff;
        end else begin
            new_pred = current_pred + diff;
        end
        
        // Saturate
        if (new_pred > MAX_POS) new_pred = MAX_POS;
        if (new_pred < MAX_NEG) new_pred = MAX_NEG;
        
        return new_pred;
    endfunction

    // Main test sequence
    initial begin
        // Initialize signals
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: valid_input_positive_overflow
        // Load state with predictor near max positive
        load_state(16'h7FF0, 7'd0);  // 32752, step index 0 (step size 7)
        
        // Send code that will cause overflow (code 7 = 0111, positive, max diff)
        // diff = 7 + 3 + 1 + 0 = 11, new_pred = 32752 + 11 = 32763 (no overflow)
        // Use code 7 with larger step to cause overflow
        // Load with step index 15 (step size 31)
        load_state(16'h7FF0, 7'd15);  // 32752, step index 15 (step size 31)
        // diff = 31 + 15 + 7 + 3 = 56, new_pred = 32752 + 56 = 32808 -> saturate to 32767
        send_sample(4'b0111, 16'h7FFF, "valid_input_positive_overflow");
        
        // Test 2: valid_input_negative_overflow
        // Load state with predictor near max negative
        load_state(16'h8000, 7'd15);  // -32768, step index 15 (step size 31)
        // Send code 15 (1111) negative, diff = 31 + 15 + 7 + 3 = 56
        // new_pred = -32768 - 56 = -32824 -> saturate to -32768
        send_sample(4'b1111, 16'h8000, "valid_input_negative_overflow");
        
        // Test 3: valid_input_normal
        // Load state with mid-range predictor
        load_state(16'h1000, 7'd0);  // 4096, step index 0 (step size 7)
        // Send code 0 (0000) positive, diff = 0 + 0 + 0 + 0 = 0
        // new_pred = 4096 + 0 = 4096
        send_sample(4'b0000, 16'h1000, "valid_input_normal");
        
        // Test 4: Another normal case with actual difference
        load_state(16'h1000, 7'd0);  // 4096, step index 0 (step size 7)
        // Send code 1 (0001) positive, diff = 0 + 0 + 1 + 0 = 1
        // new_pred = 4096 + 1 = 4097
        send_sample(4'b0001, 16'h1001, "valid_input_normal_diff");
        
        // Test 5: Negative normal case
        load_state(16'h1000, 7'd0);  // 4096, step index 0 (step size 7)
        // Send code 8 (1000) negative, diff = 0 + 0 + 0 + 0 = 0
        // new_pred = 4096 - 0 = 4096
        send_sample(4'b1000, 16'h1000, "valid_input_normal_neg");
        
        // Test 6: Negative with difference
        load_state(16'h1000, 7'd0);  // 4096, step index 0 (step size 7)
        // Send code 9 (1001) negative, diff = 0 + 0 + 1 + 0 = 1
        // new_pred = 4096 - 1 = 4095
        send_sample(4'b1001, 16'h0FFF, "valid_input_normal_neg_diff");
        
        // Test 7: Check inReady is asserted when not processing
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] inReady not asserted when idle");
        end
        
        // Test 8: Verify no update when inValid is low
        load_state(16'h1000, 7'd0);
        inValid = 0;
        @(posedge clock);
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid asserted without valid input");
        end
        
        // Test 9: Verify state load doesn't update predictor
        load_state(16'h2000, 7'd0);
        @(posedge clock);
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid asserted during state load");
        end
        
        // Test 10: Verify reset clears state
        apply_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid asserted after reset");
        end
        
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
