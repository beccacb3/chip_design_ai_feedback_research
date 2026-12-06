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
        
        // Assert reset
        reset = 1;
        @(posedge clock);
        #1; // Wait for outputs to settle
        
        // Check all reset conditions
        if (outSamp !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared to zero during reset");
        if (outValid !== 0)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted during reset");
        
        // Deassert reset and check internal state via output behavior
        reset = 0;
        @(posedge clock);
        #1;
        
        // After reset deassertion, outValid should still be 0
        if (outValid !== 0)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset deassertion");
        
        // Check that predictor is cleared by loading a new state and verifying
        // the output matches the loaded state (not the previous state)
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Now send a valid input and check output
        inValid = 1;
        inPCM = 4'b0000;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // The output should be based on the reset state (predictor=0, stepIndex=0)
        // For code 0 with stepIndex 0, the dequantized value is 0
        // So output should be 0
        if (outValid !== 1)
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not asserted after processing input");
        if (outSamp !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET_INIT] output not based on reset state (predictor=0)");
        
        // Test with non-zero input to verify stepIndex was reset
        // Load a non-zero state first
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'b0001000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Now reset again
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
        
        // Send a non-zero code
        inValid = 1;
        inPCM = 4'b0100; // Code 4
        @(posedge clock);
        #1;
        inValid = 0;
        
        // With stepIndex=0, stepSize=7 (from IMA table)
        // For code 4 (0100), sign=0, magnitude=4
        // dequant = (2*4+1)*7/4 = 9*7/4 = 15 (integer division)
        // predictor = 0 + 15 = 15
        if (outSamp !== 16'h000F)
            $fatal(1, "FAIL: [REQ_RESET_INIT] stepIndex not reset to zero (expected output 15, got %0d)", outSamp);
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    endtask
    
    initial begin
        check_reset_asserted();
    end
    
endmodule
