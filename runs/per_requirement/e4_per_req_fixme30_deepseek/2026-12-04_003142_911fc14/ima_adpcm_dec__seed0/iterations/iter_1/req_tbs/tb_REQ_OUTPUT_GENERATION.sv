`timescale 1ns/1ps

module tb_REQ_OUTPUT_GENERATION;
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
    
    // IMA ADPCM step size table (standard table)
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
    localparam int INDEX_ADJUST[0:7] = '{-1, -1, -1, -1, 2, 4, 6, 8};
    
    // Testbench control
    integer test_count;
    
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
    
    // Task to initialize/reset DUT
    task reset_dut();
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
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(posedge clock);
            #1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to send one ADPCM sample
    task send_sample(input [3:0] pcm_data);
        begin
            @(posedge clock);
            #1;
            inPCM = pcm_data;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Function to compute expected output based on IMA ADPCM algorithm
    function automatic [15:0] compute_expected_output(
        input [15:0] predictor,
        input [6:0] step_index,
        input [3:0] code
    );
        int step_size;
        int dequant_samp;
        int pre_pred;
        int pre_out;
        int new_index;
        logic [18:0] predictor_19;
        logic [19:0] pre_pred_20;
        logic [16:0] pre_out_17;
        
        begin
            // Get step size from table
            step_size = STEP_TABLE[step_index];
            
            // Dequantization
            dequant_samp = ((2 * code[2:0] + 1) * step_size) / 4;
            if (code[3]) begin
                dequant_samp = -dequant_samp;
            end
            
            // Predictor update (19-bit)
            predictor_19 = {3'b000, predictor};
            pre_pred_20 = predictor_19 + dequant_samp;
            
            // Saturate predictor to 19 bits
            if (pre_pred_20 > 19'h7FFFF) begin
                predictor_19 = 19'h7FFFF;
            end else if (pre_pred_20 < -19'h80000) begin
                predictor_19 = -19'h80000;
            end else begin
                predictor_19 = pre_pred_20[18:0];
            end
            
            // Output generation (17-bit pre-output)
            pre_out_17 = predictor_19[16:0];
            
            // Saturate to 16 bits
            if (pre_out_17 > 17'h07FFF) begin
                compute_expected_output = 16'h7FFF;
            end else if (pre_out_17 < -17'h08000) begin
                compute_expected_output = 16'h8000;
            end else begin
                compute_expected_output = pre_out_17[15:0];
            end
        end
    endfunction
    
    // Task to check output
    task check_output(input [15:0] expected_samp, input string test_name);
        begin
            // Wait for output valid
            wait(outValid == 1);
            #1;
            if (outSamp !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] %s: Expected outSamp=%0d, got %0d", 
                       test_name, expected_samp, outSamp);
            end
            // Wait for output valid to deassert
            @(posedge clock);
            #1;
        end
    endtask
    
    // Test 1: output_positive_overflow
    task test_positive_overflow();
        logic [15:0] expected;
        begin
            $display("Running test: output_positive_overflow");
            
            // Reset DUT
            reset_dut();
            
            // Load state with predictor near max positive (0x7FFF)
            load_state(16'h7FFF, 7'd0);
            
            // Send ADPCM code 0x7 (0111) - positive delta with max magnitude
            send_sample(4'h7);
            
            // Compute expected: predictor + delta, should overflow to 0x7FFF
            expected = compute_expected_output(16'h7FFF, 7'd0, 4'h7);
            check_output(expected, "output_positive_overflow");
            
            $display("PASS: output_positive_overflow test completed");
        end
    endtask
    
    // Test 2: output_normal
    task test_normal_output();
        logic [15:0] expected;
        begin
            $display("Running test: output_normal");
            
            // Reset DUT
            reset_dut();
            
            // Load state with predictor at 0x1000 and step index 0
            load_state(16'h1000, 7'd0);
            
            // Send ADPCM code 0x0 - produces small positive delta
            send_sample(4'h0);
            
            // Compute expected using IMA ADPCM algorithm
            expected = compute_expected_output(16'h1000, 7'd0, 4'h0);
            check_output(expected, "output_normal");
            
            $display("PASS: output_normal test completed");
        }
    endtask
    
    // Test 3: output_negative_overflow
    task test_negative_overflow();
        logic [15:0] expected;
        begin
            $display("Running test: output_negative_overflow");
            
            // Reset DUT
            reset_dut();
            
            // Load state with predictor at 0x8000 (max negative)
            load_state(16'h8000, 7'd0);
            
            // Send ADPCM code 0x8 (1000) - negative delta
            send_sample(4'h8);
            
            // Compute expected: should saturate to 0x8000
            expected = compute_expected_output(16'h8000, 7'd0, 4'h8);
            check_output(expected, "output_negative_overflow");
            
            $display("PASS: output_negative_overflow test completed");
        end
    endtask
    
    // Test 4: output_normal_negative_delta
    task test_normal_negative_delta();
        logic [15:0] expected;
        begin
            $display("Running test: output_normal_negative_delta");
            
            // Reset DUT
            reset_dut();
            
            // Load state with predictor at 0x2000 and step index 0
            load_state(16'h2000, 7'd0);
            
            // Send ADPCM code 0x8 (1000) - negative delta
            send_sample(4'h8);
            
            // Compute expected using IMA ADPCM algorithm
            expected = compute_expected_output(16'h2000, 7'd0, 4'h8);
            check_output(expected, "output_normal_negative_delta");
            
            $display("PASS: output_normal_negative_delta test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run all tests
        test_positive_overflow();
        test_count++;
        
        test_normal_output();
        test_count++;
        
        test_negative_overflow();
        test_count++;
        
        test_normal_negative_delta();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] Testbench timeout");
    end

endmodule
