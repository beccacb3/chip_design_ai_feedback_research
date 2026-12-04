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
    
    // Task to check outValid is 0
    task check_outValid_zero(input string context);
        if (outValid !== 0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 %s", context);
        end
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
        check_outValid_zero("after reset");
        
        // Test 2: Keep inputs idle (no inValid, no inStateLoad)
        // and verify outValid remains 0 over multiple clock cycles
        repeat (5) begin
            @(posedge clock);
            #1;
            check_outValid_zero("during idle after reset");
        end
        
        // Test 3: Apply reset again and verify outValid is cleared
        apply_reset();
        check_outValid_zero("after second reset");
        
        // Test 4: Verify outValid stays 0 with no input activity
        repeat (3) begin
            @(posedge clock);
            #1;
            check_outValid_zero("during idle after second reset");
        end
        
        // Test 5: Apply reset one more time and check with multiple clock cycles
        apply_reset();
        
        // Check outValid remains 0 over multiple clock cycles
        repeat (3) begin
            @(posedge clock);
            #1;
            check_outValid_zero("during idle after third reset");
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
