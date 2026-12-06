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
    
    // Task to wait for outValid to be deasserted (with timeout)
    task wait_for_outValid_low;
        input string scenario;
        integer wait_count;
        begin
            wait_count = 0;
            // Wait up to 10 cycles for outValid to go low
            while (outValid !== 1'b0 && wait_count < 10) begin
                @(posedge clock);
                #1;
                wait_count = wait_count + 1;
            end
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid did not go low within 10 cycles in scenario: %s", scenario);
            end
        end
    endtask
    
    // Task to check outValid is low after waiting for processing to complete
    task check_no_valid_input;
        input string scenario;
        begin
            // Wait for any pending output to be generated and then cleared
            wait_for_outValid_low(scenario);
            // Verify outValid remains low for multiple cycles
            repeat (3) begin
                @(posedge clock);
                #1;
                if (outValid !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 when no valid input in scenario: %s", scenario);
                end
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
        inStepIndex = 7'b0000000;
        inStateLoad = 0;
        
        // Apply reset
        @(posedge clock);
        #1;
        reset = 0;
        
        // Test 1: No valid input, no reset, no state load
        // After reset deassertion, wait for initialization
        @(posedge clock);
        #1;
        
        // Scenario: no_valid_input - check outValid is low
        check_no_valid_input("no_valid_input_after_reset");
        
        // Test 2: After a valid input, then no valid input
        // First load state and process a valid input
        @(posedge clock);
        #1;
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'b0001000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Process one valid input
        @(posedge clock);
        #1;
        inValid = 1;
        inPCM = 4'b0101;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output to be generated and then cleared
        check_no_valid_input("no_valid_input_after_processing");
        
        // Test 3: Multiple cycles with no valid input
        repeat (5) begin
            @(posedge clock);
            #1;
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should remain 0 during consecutive no-valid-input cycles");
            end
        end
        
        // Test 4: Check that inReady is still high (module ready for new data)
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high when no valid input is present");
        end
        
        // Test 5: Verify outValid goes low after valid input deassertion
        // Process another valid input
        @(posedge clock);
        #1;
        inValid = 1;
        inPCM = 4'b1010;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output to be generated and then cleared
        check_no_valid_input("no_valid_input_after_second_processing");
        
        // Test 6: Verify behavior with state load but no valid input
        @(posedge clock);
        #1;
        inStateLoad = 1;
        inPredictSamp = 16'h2000;
        inStepIndex = 7'b0010000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        
        // Check outValid is still low (state load doesn't generate output)
        check_no_valid_input("no_valid_input_after_state_load");
        
        // Test 7: Verify reset clears outValid
        @(posedge clock);
        #1;
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        
        // Check outValid is low after reset
        check_no_valid_input("no_valid_input_after_reset_2");
        
        // All tests passed
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Testbench timeout");
    end
    
endmodule
