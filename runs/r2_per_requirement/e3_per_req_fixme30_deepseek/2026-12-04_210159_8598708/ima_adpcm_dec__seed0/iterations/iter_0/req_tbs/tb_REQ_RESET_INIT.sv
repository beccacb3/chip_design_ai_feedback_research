module tb_REQ_RESET_INIT;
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
    
    // Test task
    task check_reset_asserted();
        // Initialize inputs
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'b0101010;
        inStateLoad = 0;
        
        // Apply reset
        reset = 1;
        @(posedge clock);
        #1; // Sample after clock edge
        
        // Check reset values
        if (outSamp !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared to zero after reset, got %h", outSamp);
        
        if (outValid !== 0)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset");
        
        // Check internal state via output behavior
        // predictorSamp should be zero, so first decode should reflect that
        // stepIndex should be zero, so stepSize should be from index 0
        
        // Release reset and verify state
        reset = 0;
        @(posedge clock);
        #1;
        
        // Now load state and check that it works (indirectly verifies reset cleared state)
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'b0001000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Send a valid input to see if state was properly loaded
        inValid = 1;
        inPCM = 4'b0000; // Zero code
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check that output is valid and not zero (since we loaded non-zero state)
        if (outValid !== 1)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not asserted after valid input");
        
        if (outSamp === 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] output is zero, indicating reset did not properly initialize state");
        
        // Now test reset again with different state
        inStateLoad = 1;
        inPredictSamp = 16'hFFFF;
        inStepIndex = 7'b1111111;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Apply reset
        reset = 1;
        @(posedge clock);
        #1;
        
        // Check reset values again
        if (outSamp !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared to zero after second reset, got %h", outSamp);
        
        if (outValid !== 0)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after second reset");
        
        // Release reset
        reset = 0;
        @(posedge clock);
        #1;
        
        // Verify that after reset, loading state works correctly
        inStateLoad = 1;
        inPredictSamp = 16'h2000;
        inStepIndex = 7'b0000010;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Send valid input
        inValid = 1;
        inPCM = 4'b0001;
        @(posedge clock);
        #1;
        inValid = 0;
        
        if (outValid !== 1)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not asserted after valid input post-reset");
        
        if (outSamp === 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] output is zero after loading state post-reset");
    endtask
    
    // Main test flow
    initial begin
        // Initialize all inputs
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;
        reset = 0;
        
        // Wait for initial clock
        @(posedge clock);
        #1;
        
        // Run the test
        check_reset_asserted();
        
        // All checks passed
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET_INIT] Test timeout");
    end

endmodule
