`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;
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
    
    // Task to check reset state (only checks outputs, no stimulus)
    task check_reset_state(input integer test_id);
        // Check output signals
        if (outSamp !== 16'h0000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test %0d: outSamp not cleared to zero, got %h", test_id, outSamp); end
        
        if (outValid !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test %0d: outValid not deasserted", test_id); end
    endtask
    
    // Task to load non-zero state
    task load_state(input [15:0] pred, input [6:0] step);
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step;
        @(posedge clock);
        #1;
        inStateLoad = 0;
    endtask
    
    // Task to apply reset
    task apply_reset;
        reset = 1;
        @(posedge clock);
        #1;
    endtask
    
    // Task to release reset
    task release_reset;
        reset = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Main test flow
    initial begin
        // Initialize all inputs
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;
        reset = 0;
        
        // Wait for initial clock
        @(posedge clock);
        #1;
        
        // Test 1: Reset with non-zero state loaded beforehand
        load_state(16'h1234, 7'b0101010);
        apply_reset;
        check_reset_state(1);
        release_reset;
        
        // Test 2: Reset with different non-zero state
        load_state(16'hFFFF, 7'b1111111);
        apply_reset;
        check_reset_state(2);
        release_reset;
        
        // Test 3: Reset when already in reset state
        apply_reset;
        check_reset_state(3);
        release_reset;
        
        // All checks passed
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_STATE_LOAD =====
module tb_REQ_STATE_LOAD;
    reg __req_done = 1'b0;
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
    
    // Test task to apply state load and check internal state
    task apply_state_load;
        input [15:0] predictor;
        input [6:0] step_idx;
        input [3:0] pcm_data;
        input valid_data;
        input string test_name;
        begin
            // Drive inputs away from clock edge
            @(negedge clock);
            inPredictSamp = predictor;
            inStepIndex = step_idx;
            inPCM = pcm_data;
            inValid = valid_data;
            inStateLoad = 1;
            @(posedge clock);
            @(negedge clock);
            inStateLoad = 0;
        end
    endtask
    
    // Task to check internal state after state load
    task check_state;
        input [15:0] expected_predictor;
        input [6:0] expected_step_index;
        input string test_name;
        begin
            // Check predictor sample (shifted left by 3)
            if (dut.predictorSamp !== {expected_predictor, 3'b000}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s: predictorSamp mismatch. Expected %0d, got %0d", 
                       test_name, {expected_predictor, 3'b000}, dut.predictorSamp); end
            end
            
            // Check predictor valid flag is cleared
            if (dut.predValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s: predValid should be 0 after state load, got %0d", 
                       test_name, dut.predValid); end
            end
            
            // Check step index
            if (dut.stepIndex !== expected_step_index) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] %s: stepIndex mismatch. Expected %0d, got %0d", 
                       test_name, expected_step_index, dut.stepIndex); end
            end
        end
    endtask
    
    // Test 1: state_load_asserted - basic state load functionality
    task test_state_load_asserted;
        begin
            // Reset first
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Apply state load with known values
            apply_state_load(16'h1234, 7'h2A, 4'b0000, 0, "state_load_asserted");
            check_state(16'h1234, 7'h2A, "state_load_asserted");
        end
    endtask
    
    // Test 2: load_positive_predictor - positive predictor value
    task test_load_positive_predictor;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Load positive predictor (max positive)
            apply_state_load(16'h7FFF, 7'h3F, 4'b0000, 0, "load_positive_predictor");
            check_state(16'h7FFF, 7'h3F, "load_positive_predictor");
        end
    endtask
    
    // Test 3: load_negative_predictor - negative predictor value
    task test_load_negative_predictor;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Load negative predictor (max negative)
            apply_state_load(16'h8000, 7'h00, 4'b0000, 0, "load_negative_predictor");
            check_state(16'h8000, 7'h00, "load_negative_predictor");
        end
    endtask
    
    // Test 4: load_zero_predictor - zero predictor value
    task test_load_zero_predictor;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Load zero predictor
            apply_state_load(16'h0000, 7'h1F, 4'b0000, 0, "load_zero_predictor");
            check_state(16'h0000, 7'h1F, "load_zero_predictor");
        end
    endtask
    
    // Test 5: load_priority_over_valid - state load takes priority over valid data
    task test_load_priority_over_valid;
        begin
            // Reset
            @(negedge clock);
            reset = 1;
            inStateLoad = 0;
            inValid = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(posedge clock);
            @(negedge clock);
            reset = 0;
            
            // Apply state load with valid data simultaneously
            // State load should take priority
            apply_state_load(16'hABCD, 7'h15, 4'b0111, 1, "load_priority_over_valid");
            check_state(16'hABCD, 7'h15, "load_priority_over_valid");
            
            // Verify that no output was generated (predValid should still be 0)
            if (dut.predValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] load_priority_over_valid: predValid should be 0, got %0d", dut.predValid); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        
        // Wait for initial reset
        @(negedge clock);
        reset = 1;
        @(posedge clock);
        @(negedge clock);
        reset = 0;
        
        // Run all tests
        test_state_load_asserted();
        test_load_positive_predictor();
        test_load_negative_predictor();
        test_load_zero_predictor();
        test_load_priority_over_valid();
        
        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATE_LOAD] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_PREDICTOR_INVALID =====
module tb_REQ_PREDICTOR_INVALID;
    reg __req_done = 1'b0;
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
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outSamp changed without valid input in scenario: %s", scenario); end
                end
                // outValid may stay high with same data, but no new sample should be generated
                if (outValid !== 1'b0 && outSamp !== expected_samp) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid high with changed data in scenario: %s", scenario); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_OUTPUT_GENERATION =====
module tb_REQ_OUTPUT_GENERATION;
    reg __req_done = 1'b0;
    // Clock and reset
    logic clock;
    logic reset;
    
    // DUT interface signals
    logic [3:0] inPCM;
    logic inValid;
    logic inReady;
    logic [15:0] inPredictSamp;
    logic [6:0] inStepIndex;
    logic inStateLoad;
    logic [15:0] outSamp;
    logic outValid;
    
    // Function to get step size from IMA ADPCM table
    function automatic int get_step_size(input [6:0] index);
        case (index)
            0: get_step_size = 7;
            1: get_step_size = 8;
            2: get_step_size = 9;
            3: get_step_size = 10;
            4: get_step_size = 11;
            5: get_step_size = 12;
            6: get_step_size = 13;
            7: get_step_size = 14;
            8: get_step_size = 16;
            9: get_step_size = 17;
            10: get_step_size = 19;
            11: get_step_size = 21;
            12: get_step_size = 23;
            13: get_step_size = 25;
            14: get_step_size = 28;
            15: get_step_size = 31;
            default: get_step_size = 7;
        endcase
    endfunction
    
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
    
    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(negedge clock);
            inStateLoad = 1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inValid = 0;
            inPCM = 4'b0000;
            @(negedge clock);
            inStateLoad = 0;
        end
    endtask
    
    // Task to send one ADPCM sample
    task automatic send_sample(input [3:0] pcm);
        begin
            @(negedge clock);
            inValid = 1;
            inPCM = pcm;
            @(negedge clock);
            inValid = 0;
        end
    endtask
    
    // Function to compute expected output for a given code and step index
    function automatic [15:0] compute_expected(input [3:0] code, input [6:0] step_idx, input [15:0] predictor);
        int step_size;
        int delta;
        int temp;
        int sign;
        int code_low;
        begin
            step_size = get_step_size(step_idx);
            sign = (code[3] == 1) ? -1 : 1;
            code_low = code[2:0];
            delta = ((2 * code_low + 1) * step_size) / 4;
            temp = predictor + sign * delta;
            // Saturate to 16-bit range
            if (temp > 32767)
                temp = 32767;
            else if (temp < -32768)
                temp = -32768;
            compute_expected = temp[15:0];
        end
    endfunction
    
    // Test sequence
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        
        // Release reset
        @(negedge clock);
        reset = 0;
        
        // Test 1: output_positive_overflow
        // Load state with predictor near max positive value
        load_state(16'h7FFF, 7'd0);
        
        // Send code 7 (0111) which should cause maximum positive adjustment
        send_sample(4'b0111);
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
        if (outSamp !== 16'h7FFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Positive overflow not saturated to 0x7FFF, got %04h", outSamp); end
        end
        
        // Test 2: output_normal
        // Load state with mid-range predictor
        load_state(16'h1000, 7'd0);
        
        // Send code 0 (0000) which should produce small positive delta
        send_sample(4'b0000);
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
        // Expected output: predictor + (2*0+1)*7/4 = 0x1000 + 1 = 0x1001
        if (outSamp !== 16'h1001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Normal output mismatch, expected 0x1001, got %04h", outSamp); end
        end
        
        // Test 3: negative overflow
        // Load state with predictor near min negative value
        load_state(16'h8000, 7'd0);
        
        // Send code 8 (1000) which should cause maximum negative adjustment
        send_sample(4'b1000);
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
        if (outSamp !== 16'h8000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Negative overflow not saturated to 0x8000, got %04h", outSamp); end
        end
        
        // Test 4: normal output with negative value
        load_state(16'hF000, 7'd0);
        
        // Send code 0 (0000) which should produce small positive delta
        send_sample(4'b0000);
        
        // Wait for output to be generated
        wait(outValid === 1);
        #1;
        // Expected output: 0xF000 + 1 = 0xF001 (no overflow)
        if (outSamp !== 16'hF001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Negative normal output mismatch, expected 0xF001, got %04h", outSamp); end
        end
        
        // Test 5: output_valid not set when reset is asserted
        reset = 1;
        @(negedge clock);
        #1;
        if (outValid !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] outValid should be 0 during reset"); end
        end
        reset = 0;
        
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_OUTPUT_INVALID =====
module tb_REQ_OUTPUT_INVALID;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 when predValid is not set"); end
            end
            
            // Also verify after reset
            @(negedge clock);
            reset = 1;
            @(negedge clock);
            reset = 0;
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after reset"); end
        end
        
        // Test case 2: Check outValid is low after state load without input
        check_no_predictor_no_output(16'h1234, 7'h20);
        
        // Test case 3: Check outValid remains low after multiple clock cycles
        // without valid input
        repeat (5) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should remain 0 without valid input"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 1 after processing valid input"); end
        end
        
        // Now check that outValid goes low on next cycle without input
        @(negedge clock);
        if (outValid !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be 0 after no new input"); end
        end
        
        // Test case 5: Verify outValid stays low with inValid low
        repeat (3) begin
            @(negedge clock);
            if (outValid !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should stay 0 with inValid low"); end
            end
        end
        
        // Test case 6: Check after state load with different values
        check_no_predictor_no_output(16'hFFFF, 7'h7F);
        check_no_predictor_no_output(16'h0000, 7'h00);
        check_no_predictor_no_output(16'h8000, 7'h3F);
        
        $display("PASS: [REQ_OUTPUT_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Test timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_STATE_LOAD u_REQ_STATE_LOAD();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_OUTPUT_GENERATION u_REQ_OUTPUT_GENERATION();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_STATE_LOAD.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_OUTPUT_GENERATION.__req_done && u_REQ_OUTPUT_INVALID.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
