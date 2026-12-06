module tb_REQ_STEP_SIZE_LOOKUP;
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
    
    // IMA ADPCM step size table (standard values)
    // Using packed array for Icarus compatibility
    localparam [15:0] STEP_TABLE [0:88] = '{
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
    
    // Function to get expected step size
    function automatic [15:0] get_expected_step_size(input [6:0] idx);
        if (idx <= 88)
            get_expected_step_size = STEP_TABLE[idx];
        else
            get_expected_step_size = 32767;
    endfunction
    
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
    
    // Task to initialize and reset DUT
    task automatic reset_dut();
        begin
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
        end
    endtask
    
    // Task to load initial state and process one sample
    task automatic process_sample(
        input [6:0] step_idx,
        input [3:0] pcm_code,
        input [15:0] pred_samp
    );
        begin
            // Load initial state
            inStateLoad = 1;
            inStepIndex = step_idx;
            inPredictSamp = pred_samp;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            
            // Process sample
            inPCM = pcm_code;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            inPCM = 4'd0;
        end
    endtask
    
    // Task to check step size behavior
    task automatic check_step_size(
        input [6:0] step_idx,
        input [15:0] expected_step_size,
        input string scenario_name
    );
        logic [15:0] observed_step_size;
        logic [15:0] expected_out;
        logic [15:0] actual_out;
        
        begin
            // Process a sample with zero code to observe step size effect
            process_sample(step_idx, 4'd0, 16'd0);
            
            // Wait for output
            wait(outValid);
            #1;
            
            // For code 0, the dequantized value is -step_size
            // predictorSamp = 0 initially, so outSamp = -stepSize
            // But we need to handle 16-bit signed representation
            expected_out = ~expected_step_size + 1; // Two's complement of step_size
            actual_out = outSamp;
            
            // Check output matches expected
            if (actual_out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] %s: Expected output %0d (step %0d), got %0d", 
                       scenario_name, expected_out, expected_step_size, actual_out);
            end
            
            // Also verify step size indirectly through output
            observed_step_size = ~actual_out + 1; // Recover step size from output
            if (observed_step_size !== expected_step_size) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] %s: Expected step size %0d, got %0d", 
                       scenario_name, expected_step_size, observed_step_size);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'd0;
        inValid = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: step_index_zero
        check_step_size(7'd0, get_expected_step_size(7'd0), "step_index_zero");
        
        // Test 2: step_index_max (index 88)
        check_step_size(7'd88, get_expected_step_size(7'd88), "step_index_max");
        
        // Test 3: step_index_out_of_range (index 127)
        check_step_size(7'd127, get_expected_step_size(7'd127), "step_index_out_of_range");
        
        // Test 4: step_index_intermediate (index 44)
        check_step_size(7'd44, get_expected_step_size(7'd44), "step_index_intermediate");
        
        // Test 5: Another intermediate index (index 20)
        check_step_size(7'd20, get_expected_step_size(7'd20), "step_index_intermediate_20");
        
        // Test 6: Out of range low (index 89)
        check_step_size(7'd89, get_expected_step_size(7'd89), "step_index_out_of_range_low");
        
        // Test 7: Out of range high (index 100)
        check_step_size(7'd100, get_expected_step_size(7'd100), "step_index_out_of_range_high");
        
        // All tests passed
        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Simulation timeout");
    end

endmodule
