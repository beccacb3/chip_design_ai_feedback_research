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
    
    // Test task to check outValid is low when predValid is not set
    task check_no_predictor_no_output;
        input [15:0] test_predict;
        input [6:0] test_step;
        begin
            // Initialize DUT with state load
            @(negedge clock);
            reset = 0;
            inStateLoad = 1;
            inPredictSamp = test_predict;
            inStepIndex = test_step;
            inPCM = 4'b0000;
            inValid = 0;
            @(negedge clock);
            inStateLoad = 0;
            
            // Wait for state load to take effect
            @(negedge clock);
            
            // Now check that outValid is low when no new input is processed
            // and predValid should be cleared after state load
            @(negedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when predValid is not set");
            end
            
            // Also verify after reset
            @(negedge clock);
            reset = 1;
            @(negedge clock);
            reset = 0;
            @(negedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Apply reset
        @(negedge clock);
        @(negedge clock);
        reset = 0;
        
        // Test case 1: Check outValid is low after reset
        @(negedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset");
        end
        
        // Test case 2: Check outValid is low after state load without input
        check_no_predictor_no_output(16'h1234, 7'h20);
        
        // Test case 3: Check outValid remains low after multiple clock cycles
        // without valid input
        repeat (5) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should remain 0 without valid input");
            end
        end
        
        // Test case 4: Verify outValid goes low after processing one sample
        // and then no more input
        @(negedge clock);
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'h10;
        @(negedge clock);
        inStateLoad = 0;
        
        // Process one valid input
        @(negedge clock);
        inValid = 1;
        inPCM = 4'b0101;
        @(negedge clock);
        inValid = 0;
        
        // Check that outValid was high for the processed sample
        @(negedge clock);
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after processing valid input");
        end
        
        // Now check that outValid goes low on next cycle without input
        @(negedge clock);
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after no new input");
        end
        
        // Test case 5: Verify outValid stays low with inValid low
        repeat (3) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should stay 0 with inValid low");
            end
        end
        
        // Test case 6: Check after state load with different values
        check_no_predictor_no_output(16'hFFFF, 7'h7F);
        check_no_predictor_no_output(16'h0000, 7'h00);
        check_no_predictor_no_output(16'h8000, 7'h3F);
        
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Test timeout");
    end
    
endmodule
