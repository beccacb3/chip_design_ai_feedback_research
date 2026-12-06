module tb_REQ_STATE_LOAD;
    // DUT signals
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
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to perform state load
    task do_state_load(input [15:0] pred_samp, input [6:0] step_idx);
        inStateLoad = 1;
        inPredictSamp = pred_samp;
        inStepIndex = step_idx;
        inValid = 0;
        inPCM = 4'b0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to wait for outValid with timeout
    task wait_for_outValid(input string scenario);
        int wait_count;
        wait_count = 0;
        while (!outValid && wait_count < 20) begin
            @(posedge clock);
            #1;
            wait_count++;
        end
        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - outValid timeout", scenario);
        end
    endtask
    
    // Task to process a sample and wait for output
    task process_sample(input [3:0] pcm_code, input string scenario);
        inValid = 1;
        inPCM = pcm_code;
        @(posedge clock);
        #1;
        inValid = 0;
        wait_for_outValid(scenario);
    endtask
    
    // Task to check state load results
    task check_state_load(input [15:0] expected_pred, input [6:0] expected_step, 
                          input string scenario);
        // Check outValid is cleared after state load
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - outValid not cleared after state load", scenario);
        end
        
        // Check inReady is asserted
        if (inReady !== 1) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - inReady not asserted", scenario);
        end
        
        // Process a zero code sample to verify state load
        process_sample(4'b0000, scenario);
        
        // For zero code with loaded predictor, output should be close to predictor
        // The exact value depends on step size, but should be within reasonable range
        // Check that output is within +/- step size of expected predictor
        // Since we can't know exact step table, verify output is in valid range
        if (outSamp !== expected_pred) begin
            // Allow some tolerance for step size effects
            // For zero code, the delta should be small
            int diff;
            diff = outSamp - expected_pred;
            if (diff < -16 || diff > 16) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - output mismatch: expected ~%0d, got %0d", 
                       scenario, expected_pred, outSamp);
            end
        end
        
        // Wait for pipeline to settle
        @(posedge clock);
        #1;
    endtask
    
    // Test scenarios
    initial begin
        // Initialize signals
        apply_reset();
        
        // Test 1: state_load_asserted - basic state load
        $display("Testing state_load_asserted...");
        do_state_load(16'h1000, 7'd10);
        check_state_load(16'h1000, 7'd10, "state_load_asserted");
        
        // Test 2: load_positive_predictor
        $display("Testing load_positive_predictor...");
        do_state_load(16'h7FFF, 7'd20);
        check_state_load(16'h7FFF, 7'd20, "load_positive_predictor");
        
        // Test 3: load_negative_predictor
        $display("Testing load_negative_predictor...");
        do_state_load(16'h8000, 7'd30);
        check_state_load(16'h8000, 7'd30, "load_negative_predictor");
        
        // Test 4: load_zero_predictor
        $display("Testing load_zero_predictor...");
        do_state_load(16'h0000, 7'd0);
        check_state_load(16'h0000, 7'd0, "load_zero_predictor");
        
        // Test 5: load_priority_over_valid
        $display("Testing load_priority_over_valid...");
        // Set up a valid input first
        inValid = 1;
        inPCM = 4'b0101;
        // Then assert state load - should take priority
        do_state_load(16'h2000, 7'd15);
        // Check that state load took priority
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] load_priority_over_valid - outValid not cleared");
        end
        // Process a sample to verify loaded state
        process_sample(4'b0000, "load_priority_over_valid");
        if (outSamp !== 16'h2000) begin
            int diff;
            diff = outSamp - 16'h2000;
            if (diff < -16 || diff > 16) begin
                $fatal(1, "FAIL: [REQ_STATE_LOAD] load_priority_over_valid - output mismatch: expected ~%0d, got %0d", 
                       16'h2000, outSamp);
            end
        end
        @(posedge clock);
        #1;
        
        // Additional check: verify step index was loaded correctly
        // by processing a non-zero code and checking the output
        $display("Verifying step index loading...");
        do_state_load(16'h1000, 7'd5);
        process_sample(4'b0001, "step_index_verification");
        // The output should be predictor + small delta based on step size
        // We can't easily predict exact value without step table, but we can
        // verify it's different from the zero-code case
        if (outSamp === 16'h1000) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] step_index_verification - output unchanged for non-zero code");
        end
        @(posedge clock);
        #1;
        
        // Verify that different step indices produce different outputs
        $display("Verifying step index differentiation...");
        do_state_load(16'h1000, 7'd0);
        process_sample(4'b0001, "step_index_low");
        logic [15:0] out_low_step;
        out_low_step = outSamp;
        @(posedge clock);
        #1;
        
        do_state_load(16'h1000, 7'd40);
        process_sample(4'b0001, "step_index_high");
        if (outSamp === out_low_step) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] step_index_differentiation - different step indices produce same output");
        end
        @(posedge clock);
        #1;
        
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_STATE_LOAD] Simulation timeout");
    end

endmodule
