module tb_REQ_STATE_LOAD;
    // DUT interface signals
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
    
    // IMA ADPCM step size table
    localparam int STEP_TABLE[0:88] = '{
        7, 8, 9, 10, 11, 12, 13, 14, 16, 17,
        19, 21, 23, 25, 28, 31, 34, 37, 41, 45,
        50, 55, 60, 66, 73, 80, 88, 97, 107, 118,
        130, 143, 157, 173, 190, 209, 230, 253, 279, 307,
        337, 371, 408, 449, 494, 544, 598, 658, 724, 796,
        876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066,
        2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358,
        5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899,
        15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767
    };
    
    // Index adjustment table
    localparam int INDEX_TABLE[0:15] = '{-1, -1, -1, -1, 2, 4, 6, 8, -1, -1, -1, -1, 2, 4, 6, 8};
    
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
    
    // Task to apply reset
    task apply_reset();
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        reset = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to perform state load
    task do_state_load(input [15:0] pred_samp, input [6:0] step_idx);
        inStateLoad = 1;
        inPredictSamp = pred_samp;
        inStepIndex = step_idx;
        inValid = 0;
        inPCM = 4'b0000;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        @(posedge clock);
        #1;
    endtask
    
    // Task to wait for DUT to become ready
    task wait_for_ready();
        integer wait_count;
        wait_count = 0;
        while (!inReady && wait_count < 20) begin
            @(posedge clock);
            #1;
            wait_count++;
        end
        if (!inReady) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] DUT not ready after state load");
        end
    endtask
    
    // Function to compute expected output for a given code
    function [15:0] compute_expected_output(
        input [15:0] predictor,
        input [6:0] step_index,
        input [3:0] code
    );
        int step_size;
        int diff;
        int pred;
        int new_pred;
        int new_index;
        int temp;
        
        // Get step size from table
        step_size = STEP_TABLE[step_index];
        
        // Compute difference based on code
        diff = 0;
        if (code[0]) diff += step_size >> 3;
        if (code[1]) diff += step_size >> 2;
        if (code[2]) diff += step_size >> 1;
        if (code[3]) diff += step_size;
        
        // Apply sign
        if (code[3]) diff = -diff;
        
        // Compute new predictor
        pred = predictor;
        new_pred = pred + diff;
        
        // Clamp to 16-bit range
        if (new_pred > 32767) new_pred = 32767;
        if (new_pred < -32768) new_pred = -32768;
        
        // Update step index
        new_index = step_index + INDEX_TABLE[code];
        if (new_index < 0) new_index = 0;
        if (new_index > 88) new_index = 88;
        
        return new_pred[15:0];
    endfunction
    
    // Task to check state load results
    task check_state_load(input [15:0] expected_pred, input [6:0] expected_step, 
                          input string scenario);
        logic [15:0] expected_out;
        
        // Wait for DUT to be ready
        wait_for_ready();
        
        // Send a valid input with code 0
        inValid = 1;
        inPCM = 4'b0000;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output
        @(posedge clock);
        #1;
        
        // Check output valid
        if (outValid !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - outValid not asserted after valid input", scenario);
        end
        
        // Compute expected output for code 0
        expected_out = compute_expected_output(expected_pred, expected_step, 4'b0000);
        
        // Check output matches expected
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - outSamp = %04h, expected %04h", 
                   scenario, outSamp, expected_out);
        end
        
        // Verify step index was loaded by sending another code
        wait_for_ready();
        
        inValid = 1;
        inPCM = 4'b0001; // Small positive code
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output
        @(posedge clock);
        #1;
        
        // Compute expected output for code 1
        expected_out = compute_expected_output(expected_pred, expected_step, 4'b0001);
        
        // Check output matches expected
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_STATE_LOAD] %s - step index not affecting output correctly", scenario);
        end
    endtask
    
    // Test 1: state_load_asserted - basic load functionality
    task test_state_load_asserted();
        string scenario = "state_load_asserted";
        apply_reset();
        
        // Load positive predictor and step index
        do_state_load(16'h1234, 7'h2A);
        check_state_load(16'h1234, 7'h2A, scenario);
    endtask
    
    // Test 2: load_positive_predictor
    task test_load_positive_predictor();
        string scenario = "load_positive_predictor";
        apply_reset();
        
        // Load maximum positive predictor
        do_state_load(16'h7FFF, 7'h3F);
        check_state_load(16'h7FFF, 7'h3F, scenario);
    endtask
    
    // Test 3: load_negative_predictor
    task test_load_negative_predictor();
        string scenario = "load_negative_predictor";
        apply_reset();
        
        // Load negative predictor (two's complement)
        do_state_load(16'h8000, 7'h00);
        check_state_load(16'h8000, 7'h00, scenario);
    endtask
    
    // Test 4: load_zero_predictor
    task test_load_zero_predictor();
        string scenario = "load_zero_predictor";
        apply_reset();
        
        // Load zero predictor
        do_state_load(16'h0000, 7'h20);
        check_state_load(16'h0000, 7'h20, scenario);
    endtask
    
    // Test 5: load_priority_over_valid
    task test_load_priority_over_valid();
        string scenario = "load_priority_over_valid";
        apply_reset();
        
        // Assert both inStateLoad and inValid simultaneously
        inStateLoad = 1;
        inValid = 1;
        inPCM = 4'b0101; // Some code
        inPredictSamp = 16'hABCD;
        inStepIndex = 7'h15;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        inValid = 0;
        @(posedge clock);
        #1;
        
        // Check that state load took priority
        check_state_load(16'hABCD, 7'h15, scenario);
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
        #10;
        
        // Run all tests
        test_state_load_asserted();
        test_load_positive_predictor();
        test_load_negative_predictor();
        test_load_zero_predictor();
        test_load_priority_over_valid();
        
        // All tests passed
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_STATE_LOAD] Testbench timeout");
    end

endmodule
