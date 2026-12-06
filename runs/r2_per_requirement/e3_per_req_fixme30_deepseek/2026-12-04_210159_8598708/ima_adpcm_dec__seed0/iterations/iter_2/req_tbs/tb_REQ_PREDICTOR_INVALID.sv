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
    
    // Task to check that no new output is generated when no valid input
    task check_no_new_output;
        input string scenario;
        logic [15:0] expected_samp;
        integer cycle_count;
        begin
            // Capture current output state
            expected_samp = outSamp;
            
            // Check for 5 cycles that output doesn't change
            for (cycle_count = 0; cycle_count < 5; cycle_count++) begin
                @(posedge clock);
                #1;
                if (outSamp !== expected_samp) begin
                    $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outSamp changed without valid input in scenario: %s", scenario);
                end
                // outValid may stay high with same data, but no new sample should be generated
                if (outValid !== 1'b0 && outSamp !== expected_samp) begin
                    $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid high with changed data in scenario: %s", scenario);
                end
            end
        end
    endtask
    
    // Task to process a valid input and wait for output
    task process_valid_input;
        input [3:0] pcm_data;
        begin
            @(posedge clock);
            #1;
            inValid = 1;
            inPCM = pcm_data;
            @(posedge clock);
            #1;
            inValid = 0;
            // Wait for output to be generated
            @(posedge clock);
            #1;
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
        
        // Test 1: No valid input after reset
        @(posedge clock);
        #1;
        check_no_new_output("no_valid_input_after_reset");
        
        // Test 2: Load state, then no valid input
        @(posedge clock);
        #1;
        inStateLoad = 1;
        inPredictSamp = 16'h1000;
        inStepIndex = 7'b0001000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        check_no_new_output("no_valid_input_after_state_load");
        
        // Test 3: Process valid input, then check no new output
        process_valid_input(4'b0101);
        check_no_new_output("no_valid_input_after_processing");
        
        // Test 4: Multiple cycles with no valid input
        repeat (5) begin
            @(posedge clock);
            #1;
            // Output should remain stable
        end
        check_no_new_output("no_valid_input_multiple_cycles");
        
        // Test 5: Process another valid input, then check
        process_valid_input(4'b1010);
        check_no_new_output("no_valid_input_after_second_processing");
        
        // Test 6: State load with no valid input
        @(posedge clock);
        #1;
        inStateLoad = 1;
        inPredictSamp = 16'h2000;
        inStepIndex = 7'b0010000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        check_no_new_output("no_valid_input_after_state_load_2");
        
        // Test 7: Reset clears state
        @(posedge clock);
        #1;
        reset = 1;
        @(posedge clock);
        #1;
        reset = 0;
        check_no_new_output("no_valid_input_after_reset_2");
        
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
