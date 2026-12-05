module tb_REQ_OUTPUT_INVALID;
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
    
    // Task to apply reset
    task apply_reset();
        begin
            reset = 1;
            inPCM = 4'b0000;
            inValid = 0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
        end
    endtask
    
    // Task to wait for a few clock cycles
    task wait_cycles(input int cycles);
        begin
            repeat(cycles) @(posedge clock);
            #1;
        end
    endtask
    
    // Test: no_predictor_no_output
    // When predictor valid flag is not set (and reset is not asserted),
    // outValid should be cleared
    initial begin
        // Initialize signals
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Apply reset
        apply_reset();
        
        // Wait for reset to complete
        wait_cycles(2);
        
        // Check that outValid is low after reset
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset");
        end
        
        // Scenario: no_predictor_no_output
        // Without loading state and without valid input, outValid should remain low
        // Test multiple cycles without any state load or valid input
        for (int i = 0; i < 10; i++) begin
            // Drive no valid input, no state load
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'b0000;
            
            // Wait for clock edge
            @(posedge clock);
            #1;
            
            // Check outValid is low
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when no predictor is valid (cycle %0d)", i);
            end
        end
        
        // Test with inValid asserted but no state load
        // This should not produce output since predictor is not valid
        inValid = 1;
        inStateLoad = 0;
        inPCM = 4'b0101; // Some ADPCM code
        
        @(posedge clock);
        #1;
        
        // Check outValid is still low
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when inValid is asserted but no predictor state loaded");
        end
        
        // Test with inStateLoad but then no valid input
        // Load state first
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'h10;
        inValid = 0;
        
        @(posedge clock);
        #1;
        
        // After state load, check that outValid is still low (no input to process)
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after state load but before valid input");
        end
        
        // Now deassert state load and provide valid input
        inStateLoad = 0;
        inValid = 1;
        inPCM = 4'b0011;
        
        @(posedge clock);
        #1;
        
        // After processing valid input, outValid should be high
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after processing valid input with loaded state");
        end
        
        // Now deassert inValid and check that outValid goes low
        inValid = 0;
        
        @(posedge clock);
        #1;
        
        // Check outValid is low again (no new predictor valid)
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when no new input is processed");
        end
        
        // Test with reset asserted
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        
        // Check outValid is low after reset
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset");
        end
        
        // Final check: after reset, without state load, outValid remains low
        wait_cycles(3);
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should remain 0 after reset without state load");
        end
        
        // All checks passed
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Simulation timeout");
    end

endmodule
