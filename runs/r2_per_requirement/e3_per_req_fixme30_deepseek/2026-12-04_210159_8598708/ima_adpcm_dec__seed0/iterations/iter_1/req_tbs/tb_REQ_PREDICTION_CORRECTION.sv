module tb_REQ_PREDICTION_CORRECTION;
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
    
    // Testbench control
    int test_count = 0;
    
    // Step table constant
    const int step_table[89] = '{
        7,8,9,10,11,12,13,14,16,17,19,21,23,25,28,31,34,37,41,45,50,55,60,66,73,80,88,97,107,118,130,143,157,173,190,209,230,253,279,307,337,371,408,449,494,544,598,658,724,796,876,963,1060,1166,1282,1411,1552,1707,1878,2066,2272,2499,2749,3024,3327,3660,4026,4428,4871,5358,5894,6484,7132,7845,8630,9493,10442,11487,12635,13899,15289,16818,18500,20350,22385,24623,27086,29794,32767
    };
    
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
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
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
    
    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] code, input [15:0] expected_out);
        inValid = 1;
        inPCM = code;
        @(posedge clock);
        #1;
        inValid = 0;
        // Wait for output valid
        wait(outValid);
        #1;
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected %0d, got %0d (code=%0d)", 
                   expected_out, outSamp, code);
        end
        test_count++;
        @(posedge clock);
        #1;
    endtask
    
    // Helper function to compute expected output
    function automatic [15:0] compute_expected(
        input [15:0] predictor,
        input [6:0] step_index,
        input [3:0] code
    );
        int step_size;
        int diff;
        int pred;
        int expected;
        
        step_size = step_table[step_index];
        
        // Compute diff based on code
        diff = 0;
        if (code[2]) diff += step_size;
        if (code[1]) diff += step_size >> 1;
        if (code[0]) diff += step_size >> 2;
        diff += step_size >> 3;
        
        // Apply sign based on bit 3
        pred = predictor;
        if (code[3]) begin
            expected = pred - diff;
        end else begin
            expected = pred + diff;
        end
        
        // Clamp to 16-bit range
        if (expected > 32767) expected = 32767;
        if (expected < -32768) expected = -32768;
        
        return expected[15:0];
    endfunction
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: Subtract difference (sign bit = 1)
        load_state(16'd1000, 7'd10);
        send_sample(4'b1000, compute_expected(16'd1000, 7'd10, 4'b1000));
        send_sample(4'b1001, compute_expected(16'd1000, 7'd10, 4'b1001));
        send_sample(4'b1010, compute_expected(16'd1000, 7'd10, 4'b1010));
        send_sample(4'b1011, compute_expected(16'd1000, 7'd10, 4'b1011));
        send_sample(4'b1100, compute_expected(16'd1000, 7'd10, 4'b1100));
        send_sample(4'b1101, compute_expected(16'd1000, 7'd10, 4'b1101));
        send_sample(4'b1110, compute_expected(16'd1000, 7'd10, 4'b1110));
        send_sample(4'b1111, compute_expected(16'd1000, 7'd10, 4'b1111));
        
        // Test 2: Add difference (sign bit = 0)
        load_state(16'd2000, 7'd20);
        send_sample(4'b0000, compute_expected(16'd2000, 7'd20, 4'b0000));
        send_sample(4'b0001, compute_expected(16'd2000, 7'd20, 4'b0001));
        send_sample(4'b0010, compute_expected(16'd2000, 7'd20, 4'b0010));
        send_sample(4'b0011, compute_expected(16'd2000, 7'd20, 4'b0011));
        send_sample(4'b0100, compute_expected(16'd2000, 7'd20, 4'b0100));
        send_sample(4'b0101, compute_expected(16'd2000, 7'd20, 4'b0101));
        send_sample(4'b0110, compute_expected(16'd2000, 7'd20, 4'b0110));
        send_sample(4'b0111, compute_expected(16'd2000, 7'd20, 4'b0111));
        
        // Test 3: Edge cases - negative predictor with subtract
        load_state(16'h8000, 7'd0);
        send_sample(4'b1111, compute_expected(16'h8000, 7'd0, 4'b1111));
        
        // Test 4: Edge cases - positive predictor with add (overflow)
        load_state(16'h7FFF, 7'd88);
        send_sample(4'b0111, compute_expected(16'h7FFF, 7'd88, 4'b0111));
        
        // Test 5: Zero predictor
        load_state(16'd0, 7'd50);
        send_sample(4'b1000, compute_expected(16'd0, 7'd50, 4'b1000));
        send_sample(4'b0111, compute_expected(16'd0, 7'd50, 4'b0111));
        
        // Test 6: Small step index
        load_state(16'd500, 7'd1);
        send_sample(4'b1111, compute_expected(16'd500, 7'd1, 4'b1111));
        send_sample(4'b0111, compute_expected(16'd500, 7'd1, 4'b0111));
        
        // Test 7: Large step index
        load_state(16'd500, 7'd88);
        send_sample(4'b1111, compute_expected(16'd500, 7'd88, 4'b1111));
        send_sample(4'b0111, compute_expected(16'd500, 7'd88, 4'b0111));
        
        // Test 8: Negative predictor with add
        load_state(16'h8000, 7'd30);
        send_sample(4'b0111, compute_expected(16'h8000, 7'd30, 4'b0111));
        
        // Test 9: Positive predictor with subtract (underflow)
        load_state(16'h7FFF, 7'd30);
        send_sample(4'b1111, compute_expected(16'h7FFF, 7'd30, 4'b1111));
        
        // Test 10: Random values
        load_state(16'd12345, 7'd45);
        send_sample(4'b1010, compute_expected(16'd12345, 7'd45, 4'b1010));
        send_sample(4'b0101, compute_expected(16'd12345, 7'd45, 4'b0101));
        
        load_state(16'hA5A5, 7'd60);
        send_sample(4'b1100, compute_expected(16'hA5A5, 7'd60, 4'b1100));
        send_sample(4'b0011, compute_expected(16'hA5A5, 7'd60, 4'b0011));
        
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
endmodule
