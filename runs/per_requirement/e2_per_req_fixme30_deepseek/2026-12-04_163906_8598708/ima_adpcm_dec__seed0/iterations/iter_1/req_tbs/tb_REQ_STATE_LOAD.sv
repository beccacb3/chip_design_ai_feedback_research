module tb_REQ_STATE_LOAD;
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
    
    // Testbench control
    integer test_count = 0;
    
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
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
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
        inPCM = 4'b0000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to wait for DUT to become ready
    task wait_for_ready();
        // Wait for inReady to be asserted
        // The DUT may need time to establish predValid after state load
        // We'll wait up to 10 clock cycles
        integer wait_count;
        wait_count = 0;
        while (!inReady && wait_count < 10) begin
            @(posedge clock);
            #1;
            wait_count++;
        end
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] DUT not ready after state load");
        end
    endtask
    
    // Task to check state load results
    task check_state_load(input [15:0] expected_pred, input [6:0] expected_step, 
                          input string scenario);
        // Wait for DUT to be ready to accept new data
        wait_for_ready();
        
        // Send a valid input to trigger output
        inValid = 1;
        inPCM = 4'b0000; // Zero code
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output to be valid
        // The output may take a cycle to appear
        @(posedge clock);
        #1;
        
        // Check output valid
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - outValid not asserted after valid input", scenario);
        end
        
        // Check output sample matches expected predictor
        // For zero code, output should be the loaded predictor value
        // (since predictorSamp = inPredictSamp << 3, and output is predictorSamp >> 3)
        if (outSamp !== expected_pred) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - outSamp = %04h, expected %04h", 
                   scenario, outSamp, expected_pred);
        end
        
        // Check step index was loaded by sending another valid input
        // and verifying the output changes appropriately
        // Wait for DUT to be ready again
        wait_for_ready();
        
        inValid = 1;
        inPCM = 4'b0001; // Small positive code
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output
        @(posedge clock);
        #1;
        
        // The output should be different from the initial predictor
        // indicating the step index was used
        if (outSamp === expected_pred) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - step index not affecting output", scenario);
        end
        
        test_count++;
    endtask
    
    // Test 1: state_load_asserted - basic load functionality
    task test_state_load_asserted();
        string scenario = "state_load_asserted";
        apply_reset();
        
        // Load positive predictor and step index
        do_state_load(16'h1234, 7'h2A);
        check_state_load(16'h1234, 7'h2A, scenario);
    endtask
    
    // Test 2: load_positive_predictor
    task test_load_positive_predictor();
        string scenario = "load_positive_predictor";
        apply_reset();
        
        // Load maximum positive predictor
        do_state_load(16'h7FFF, 7'h3F);
        check_state_load(16'h7FFF, 7'h3F, scenario);
    endtask
    
    // Test 3: load_negative_predictor
    task test_load_negative_predictor();
        string scenario = "load_negative_predictor";
        apply_reset();
        
        // Load negative predictor (two's complement)
        do_state_load(16'h8000, 7'h00);
        check_state_load(16'h8000, 7'h00, scenario);
    endtask
    
    // Test 4: load_zero_predictor
    task test_load_zero_predictor();
        string scenario = "load_zero_predictor";
        apply_reset();
        
        // Load zero predictor
        do_state_load(16'h0000, 7'h20);
        check_state_load(16'h0000, 7'h20, scenario);
    endtask
    
    // Test 5: load_priority_over_valid
    task test_load_priority_over_valid();
        string scenario = "load_priority_over_valid";
        apply_reset();
        
        // Assert both inStateLoad and inValid simultaneously
        inStateLoad = 1;
        inValid = 1;
        inPCM = 4'b0101; // Some code
        inPredictSamp = 16'hABCD;
        inStepIndex = 7'h15;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inValid = 0;
        @(posedge clock);
        #1;
        
        // Check that state load took priority
        check_state_load(16'hABCD, 7'h15, scenario);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Wait for initial reset
        #10;
        
        // Run all tests
        test_state_load_asserted();
        test_load_positive_predictor();
        test_load_negative_predictor();
        test_load_zero_predictor();
        test_load_priority_over_valid();
        
        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_STATE_LOAD] Testbench timeout");
    end

endmodule
