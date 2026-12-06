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
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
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
    
    // Test task to check reset behavior
    task check_reset_state;
        input [15:0] expected_outSamp;
        input expected_outValid;
        input [6:0] expected_stepIndex;
        input expected_predValid;
        input [18:0] expected_predictorSamp;
        begin
            // Sample after clock edge
            @(negedge clock);
            if (outSamp !== expected_outSamp) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp mismatch. Expected %0d, got %0d", expected_outSamp, outSamp);
            end
            if (outValid !== expected_outValid) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outValid mismatch. Expected %0b, got %0b", expected_outValid, outValid);
            end
            // Check internal state via DUT outputs (predictorSamp and predValid are internal, 
            // but we can verify through behavior - outSamp should be 0 and outValid should be 0)
            // Since we can't directly access internal signals, we verify through observable behavior
            // The predictor sample is cleared to zero, which means outSamp should be 0
            // The predictor valid flag is deasserted, which means outValid should be 0
            // The step index is cleared to zero, which we can verify by loading a non-zero step index
            // and then resetting, then checking that subsequent decoding uses step index 0
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;
        reset = 0;
        
        // Wait for initial stabilization
        @(negedge clock);
        
        // Test 1: Assert reset and check outputs
        reset = 1;
        @(negedge clock);
        @(negedge clock); // Wait for reset to take effect
        
        // Check reset state
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared to zero after reset. Got %0d", outSamp);
        end
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset. Got %0b", outValid);
        end
        
        // Test 2: Load non-zero state, then reset, and verify state is cleared
        // First, load non-zero state
        reset = 0;
        @(negedge clock);
        inPredictSamp = 16'h1234;
        inStepIndex = 7'b0101010;
        inStateLoad = 1;
        @(negedge clock);
        inStateLoad = 0;
        @(negedge clock);
        
        // Now assert reset
        reset = 1;
        @(negedge clock);
        @(negedge clock);
        
        // Check that reset cleared the state
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared to zero after reset with prior state. Got %0d", outSamp);
        end
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset with prior state. Got %0b", outValid);
        end
        
        // Test 3: Verify step index is cleared by checking decoding behavior
        // After reset, feed a sample and verify it uses step index 0
        reset = 0;
        @(negedge clock);
        inPCM = 4'b0001; // Small positive delta
        inValid = 1;
        @(negedge clock);
        inValid = 0;
        @(negedge clock);
        
        // The output should be based on step index 0 (step size 7) and predictor 0
        // For code 0001: diff = stepSize/8 = 7/8 = 0 (integer division)
        // predictor = 0 + 0 = 0
        // So outSamp should be 0
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Decoding after reset does not use step index 0. Got outSamp=%0d", outSamp);
        end
        
        // Test 4: Verify predictor valid flag is cleared by checking no output is generated
        // without new input
        @(negedge clock);
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid should be 0 when no new input after reset. Got %0b", outValid);
        end
        
        // Test 5: Verify reset clears state even when inStateLoad is asserted
        reset = 1;
        inStateLoad = 1;
        inPredictSamp = 16'hFFFF;
        inStepIndex = 7'b1111111;
        @(negedge clock);
        @(negedge clock);
        
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared when reset and inStateLoad both asserted. Got %0d", outSamp);
        end
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted when reset and inStateLoad both asserted. Got %0b", outValid);
        end
        
        // Test 6: Verify reset takes priority over inValid
        reset = 1;
        inValid = 1;
        inPCM = 4'b1111;
        @(negedge clock);
        @(negedge clock);
        
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not cleared when reset and inValid both asserted. Got %0d", outSamp);
        end
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted when reset and inValid both asserted. Got %0b", outValid);
        end
        
        // Clean up
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0000;
        
        // Wait a few cycles to ensure no unexpected outputs
        repeat (3) @(negedge clock);
        
        // Final check that no output is generated after reset deasserted without input
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Unexpected outValid after reset deasserted without input. Got %0b", outValid);
        end
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge clock) begin
        if (reset && (outSamp !== 16'h0000 || outValid !== 0)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Outputs not in reset state while reset is asserted");
        end
    end
    
endmodule
