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
    
    // IMA ADPCM step size table (standard 89-entry table)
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
    
    // Index adjustment table for IMA ADPCM
    localparam int INDEX_TABLE[0:7] = '{-1, -1, -1, -1, 2, 4, 6, 8};
    
    // Testbench control
    integer test_count;
    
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
        begin
            reset = 1;
            inPCM = 4'b0000;
            inValid = 0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred_samp, input [6:0] step_idx);
        begin
            @(posedge clock);
            #1;
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
        end
    endtask
    
    // Function to compute expected dequantized sample
    function automatic [18:0] compute_dequant(input [3:0] code, input [14:0] step_size);
        logic [3:0] code_mag;
        logic [18:0] diff;
        begin
            code_mag = code & 4'h7;
            // IMA ADPCM dequantization: diff = ((2*code_mag + 1) * step_size) / 8
            diff = ((2 * code_mag + 1) * step_size) / 8;
            compute_dequant = diff;
        end
    endfunction
    
    // Function to compute expected output sample
    function automatic [15:0] compute_expected(input [3:0] code, input [15:0] predictor, input [6:0] step_idx);
        logic [14:0] step_size;
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [15:0] result;
        begin
            step_size = STEP_TABLE[step_idx];
            dequant = compute_dequant(code, step_size);
            
            if (code[3]) begin
                // Subtract difference
                pre_pred = predictor - dequant;
            end else begin
                // Add difference
                pre_pred = predictor + dequant;
            end
            
            // Clamp to 16-bit signed range
            if (pre_pred > 32767)
                result = 16'h7FFF;
            else if (pre_pred < -32768)
                result = 16'h8000;
            else
                result = pre_pred[15:0];
            
            compute_expected = result;
        end
    endfunction
    
    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] adpcm_code, input [15:0] expected_out);
        begin
            @(posedge clock);
            #1;
            inPCM = adpcm_code;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Wait for output valid
            wait(outValid);
            #1;
            
            // Check output
            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected %04h, got %04h", expected_out, outSamp);
            end
        end
    endtask
    
    // Test 1: Subtract difference (sign bit = 1)
    task test_subtract_difference();
        logic [15:0] expected;
        begin
            $display("Testing subtract difference scenario...");
            
            // Reset and load initial state
            apply_reset();
            load_state(16'h1000, 7'h10);
            
            // Send ADPCM code with sign bit set (e.g., 4'b1000)
            expected = compute_expected(4'b1000, 16'h1000, 7'h10);
            send_sample(4'b1000, expected);
            
            // Test another value with sign bit set
            expected = compute_expected(4'b1111, 16'h1000, 7'h10);
            send_sample(4'b1111, expected);
            
            // Test with different step index
            apply_reset();
            load_state(16'h2000, 7'h20);
            expected = compute_expected(4'b1010, 16'h2000, 7'h20);
            send_sample(4'b1010, expected);
        end
    endtask
    
    // Test 2: Add difference (sign bit = 0)
    task test_add_difference();
        logic [15:0] expected;
        begin
            $display("Testing add difference scenario...");
            
            // Reset and load initial state
            apply_reset();
            load_state(16'h0800, 7'h20);
            
            // Send ADPCM code with sign bit clear (e.g., 4'b0000)
            expected = compute_expected(4'b0000, 16'h0800, 7'h20);
            send_sample(4'b0000, expected);
            
            // Test another value with sign bit clear
            expected = compute_expected(4'b0111, 16'h0800, 7'h20);
            send_sample(4'b0111, expected);
            
            // Test with different step index
            apply_reset();
            load_state(16'h1000, 7'h10);
            expected = compute_expected(4'b0101, 16'h1000, 7'h10);
            send_sample(4'b0101, expected);
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run tests
        test_subtract_difference();
        test_add_difference();
        
        // All tests passed
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Test timeout");
    end

endmodule
