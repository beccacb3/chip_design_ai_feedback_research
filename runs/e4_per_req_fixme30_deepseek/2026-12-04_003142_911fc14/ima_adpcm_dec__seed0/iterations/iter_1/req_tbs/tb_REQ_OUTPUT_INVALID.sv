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
    
    // Task to apply reset and wait for it to propagate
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
        // Wait for reset to propagate through sequential logic
        repeat (3) @(posedge clock);
        #1;
    endtask
    
    // Task to send one valid input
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
        
        // Test 1: After reset, predictor valid should be cleared
        // so outValid should be 0
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset (no predictor valid)");
        end
        
        // Test 2: Send input without state load (no predictor valid)
        send_input(4'd5);
        
        // Check outValid is still 0 (no predictor valid)
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when no predictor valid flag is set");
        end
        
        // Test 3: Send another input while inValid is high but no state loaded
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
        
        // Test 4: Apply reset again to ensure predictor valid is cleared
        apply_reset();
        
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset clears predictor valid");
        end
        
        // Test 5: Verify that after reset, even with inValid high, outValid stays low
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
        
        // Test 6: Apply reset one more time and check with multiple clock cycles
        apply_reset();
        
        // Check outValid remains 0 over multiple clock cycles
        repeat (3) begin
            @(posedge clock);
            #1;
            if (outValid !== 0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should remain 0 when no predictor valid");
            end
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
