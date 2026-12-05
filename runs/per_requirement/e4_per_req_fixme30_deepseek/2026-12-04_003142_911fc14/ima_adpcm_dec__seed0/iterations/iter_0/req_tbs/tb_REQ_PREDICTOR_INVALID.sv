module tb_REQ_PREDICTOR_INVALID;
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
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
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
    
    // Task to send valid input
    task send_input(input [3:0] pcm);
        inValid = 1;
        inPCM = pcm;
        @(posedge clock);
        #1;
        inValid = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Apply reset
        apply_reset();
        
        // Load initial state
        load_state(16'h1000, 7'h20);
        
        // Test scenario: no_valid_input
        // After loading state, wait for output valid to be asserted
        // Then deassert all inputs and check that outValid goes low
        
        // First, send a valid input to generate an output
        send_input(4'b0101);
        
        // Check that outValid is high after valid input
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be high after valid input");
        end
        
        // Now deassert all inputs (no valid input, no reset, no state load)
        inValid = 0;
        inStateLoad = 0;
        reset = 0;
        
        // Wait for a few clock cycles
        repeat (3) @(posedge clock);
        #1;
        
        // Check that outValid is low (predictor valid flag cleared)
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low when no valid input, reset, or state load");
        end
        
        // Additional check: outValid should remain low with continued no input
        repeat (2) @(posedge clock);
        #1;
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should remain low with continued no input");
        end
        
        // Verify that sending another valid input restores output
        send_input(4'b1010);
        
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be high again after new valid input");
        end
        
        // Test with reset asserted (should also clear outValid)
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low after reset");
        end
        
        reset = 0;
        @(posedge clock);
        #1;
        
        // Test with state load (should also clear outValid)
        load_state(16'h2000, 7'h10);
        
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low after state load");
        end
        
        // All checks passed
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Test timeout");
    end

endmodule
