`timescale 1ns/1ps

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
    
    // Test task to apply reset
    task apply_reset();
        reset = 1;
        inPCM = 4'd0;
        inValid = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Test task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Test task to send one valid input
    task send_input(input [3:0] pcm);
        inPCM = pcm;
        inValid = 1;
        @(posedge clock);
        #1;
        inValid = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Test: no_predictor_no_output
    // When predictor valid flag is not set (and reset is not asserted),
    // outValid should be cleared
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'd0;
        inValid = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        
        // Apply reset first
        apply_reset();
        
        // After reset, predictor valid should be set (reset initializes state)
        // Now test scenario: no predictor valid flag
        // We need to get into a state where predValid is not set
        // This happens after reset is deasserted but before any state load
        // or after certain operations
        
        // Test 1: After reset, check outValid is low initially
        // (reset should clear predictor valid)
        @(posedge clock);
        #1;
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset");
        end
        
        // Test 2: Load state to set predictor valid
        load_state(16'h1000, 7'd10);
        
        // After state load, predictor should be valid
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after state load");
        end
        
        // Test 3: Now we need to clear predictor valid
        // This can happen by sending an input that causes predValid to be cleared
        // or by some other mechanism. Based on spec, predValid indicates when
        // predictorSamp has been updated and is valid for generating output.
        // After processing an input, predValid should be set.
        // To get predValid = 0, we need to find a way to clear it.
        // One approach: after reset, before any state load, predValid should be 0
        // Let's test that scenario more thoroughly
        
        // Apply reset again
        apply_reset();
        
        // After reset, predValid should be 0, so outValid should be 0
        @(posedge clock);
        #1;
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset (no predictor valid)");
        end
        
        // Test 4: Send input without state load (should not produce output)
        send_input(4'd5);
        
        // Check outValid is still 0 (no predictor valid)
        @(posedge clock);
        #1;
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when no predictor valid flag is set");
        end
        
        // Test 5: Load state, then check output is valid
        load_state(16'h2000, 7'd20);
        
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after state load");
        end
        
        // Test 6: After processing input, predictor should still be valid
        send_input(4'd3);
        
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after processing input with valid predictor");
        end
        
        // Test 7: Reset again to clear predictor valid
        apply_reset();
        
        @(posedge clock);
        #1;
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset clears predictor valid");
        end
        
        // Test 8: Try sending input while inValid is high but no state loaded
        // This should not produce output
        inPCM = 4'd7;
        inValid = 1;
        @(posedge clock);
        #1;
        inValid = 0;
        
        @(posedge clock);
        #1;
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should remain 0 when no predictor valid flag");
        end
        
        // Test 9: Load state with different values and verify output becomes valid
        load_state(16'h3000, 7'd30);
        
        @(posedge clock);
        #1;
        if (outValid !== 1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after state load with new values");
        end
        
        // Test 10: Verify that after reset, even with inValid high, outValid stays low
        apply_reset();
        
        inPCM = 4'd1;
        inValid = 1;
        @(posedge clock);
        #1;
        inValid = 0;
        
        @(posedge clock);
        #1;
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset even with input valid");
        end
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Testbench timeout");
    end

endmodule
