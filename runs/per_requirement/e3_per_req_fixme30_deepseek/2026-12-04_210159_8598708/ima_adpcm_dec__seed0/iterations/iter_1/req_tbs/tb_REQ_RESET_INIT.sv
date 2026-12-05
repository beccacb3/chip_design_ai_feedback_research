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
    
    // Task to check reset state
    task check_reset_state(input string context);
        // Check output signals
        if (outSamp !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] %s: outSamp not cleared to zero, got %h", context, outSamp);
        
        if (outValid !== 1'b0)
            $fatal(1, "FAIL: [REQ_RESET_INIT] %s: outValid not deasserted", context);
        
        // Verify internal state indirectly by loading known values after reset
        // and checking that the first decoded output reflects the loaded state
        // (not the reset state)
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'b0001000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Send a valid input to trigger decoding
        inValid = 1;
        inPCM = 4'b0000; // Zero code
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output to be generated (allow pipeline delay)
        repeat (2) @(posedge clock);
        #1;
        
        // Check that output is valid and reflects loaded state (not reset state)
        if (outValid !== 1'b1)
            $fatal(1, "FAIL: [REQ_RESET_INIT] %s: outValid not asserted after valid input", context);
        
        if (outSamp === 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] %s: output is zero, indicating reset state was not properly overridden", context);
        
        // Clear input for next operation
        inPCM = 4'b0000;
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
        
        // Test 1: Reset with non-zero state loaded beforehand
        // Load non-zero state first
        inStateLoad = 1;
        inPredictSamp = 16'h1234;
        inStepIndex = 7'b0101010;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Apply reset
        reset = 1;
        @(posedge clock);
        #1;
        
        // Check reset state
        check_reset_state("after first reset");
        
        // Release reset
        reset = 0;
        @(posedge clock);
        #1;
        
        // Test 2: Reset with different non-zero state
        // Load different state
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
        
        // Check reset state
        check_reset_state("after second reset");
        
        // Release reset
        reset = 0;
        @(posedge clock);
        #1;
        
        // Test 3: Reset when already in reset state
        // Apply reset again
        reset = 1;
        @(posedge clock);
        #1;
        
        // Check reset state
        check_reset_state("after third reset (already in reset)");
        
        // Release reset
        reset = 0;
        @(posedge clock);
        #1;
        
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
