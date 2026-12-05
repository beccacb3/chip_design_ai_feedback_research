`timescale 1ns/1ps

module tb_REQ_PREDICTION_CORRECTION;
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
    
    // Testbench control
    integer errors = 0;
    
    // IMA ADPCM step size table (standard values)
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
    localparam int INDEX_TABLE[0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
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
    
    // Function to compute expected dequantized sample
    function automatic [18:0] compute_dequant(input [3:0] code, input [14:0] step);
        logic [18:0] mag;
        logic [18:0] dequant;
        logic [3:0] mag_code;
        
        // Extract magnitude (lower 3 bits)
        mag_code = code & 4'b0111;
        
        // Compute magnitude: (2*mag_code + 1) * step / 2
        mag = ((2 * mag_code + 1) * step) / 2;
        
        // Apply sign
        if (code[3]) begin
            dequant = -mag;
        end else begin
            dequant = mag;
        end
        
        return dequant;
    endfunction
    
    // Function to compute expected output sample
    function automatic [15:0] compute_expected(input [15:0] predictor, input [3:0] code, input [6:0] step_idx);
        logic [18:0] dequant;
        logic [19:0] pre_pred;
        logic [15:0] result;
        logic [14:0] step_size;
        
        // Get step size from table
        step_size = STEP_TABLE[step_idx];
        
        // Compute dequantized difference
        dequant = compute_dequant(code, step_size);
        
        // Compute corrected prediction
        pre_pred = predictor + dequant;
        
        // Clamp to 16-bit signed range
        if (pre_pred > 32767) begin
            result = 16'h7FFF;
        end else if (pre_pred < -32768) begin
            result = 16'h8000;
        end else begin
            result = pre_pred[15:0];
        end
        
        return result;
    endfunction
    
    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] code, input [15:0] predictor, input [6:0] step_idx);
        logic [15:0] expected;
        
        // Compute expected value
        expected = compute_expected(predictor, code, step_idx);
        
        // Send the sample
        inValid = 1;
        inPCM = code;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output valid
        wait(outValid == 1);
        #1;
        
        // Check output
        if (outSamp !== expected) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output mismatch: expected %0d, got %0d (code=%0d, pred=%0d, step_idx=%0d)", 
                   expected, outSamp, code, predictor, step_idx);
        end
        
        @(posedge clock);
        #1;
    endtask
    
    // Test 1: Subtract difference (sign bit = 1)
    initial begin
        // Initialize
        apply_reset();
        
        // Test case 1: code=1000, pred=1000, step_idx=0
        load_state(16'd1000, 7'd0);
        send_sample(4'b1000, 16'd1000, 7'd0);
        
        // Test case 2: code=1111, pred=500, step_idx=1
        load_state(16'd500, 7'd1);
        send_sample(4'b1111, 16'd500, 7'd1);
        
        // Test case 3: code=1001, pred=10, step_idx=2 (should clamp to 0)
        load_state(16'd10, 7'd2);
        send_sample(4'b1001, 16'd10, 7'd2);
        
        // Test case 4: code=1010, pred=100, step_idx=3
        load_state(16'd100, 7'd3);
        send_sample(4'b1010, 16'd100, 7'd3);
        
        // Test case 5: code=1100, pred=50, step_idx=4
        load_state(16'd50, 7'd4);
        send_sample(4'b1100, 16'd50, 7'd4);
        
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
    // Test 2: Add difference (sign bit = 0)
    initial begin
        // Wait for first test to complete
        #50;
        
        // Initialize
        apply_reset();
        
        // Test case 1: code=0000, pred=1000, step_idx=0
        load_state(16'd1000, 7'd0);
        send_sample(4'b0000, 16'd1000, 7'd0);
        
        // Test case 2: code=0111, pred=500, step_idx=1
        load_state(16'd500, 7'd1);
        send_sample(4'b0111, 16'd500, 7'd1);
        
        // Test case 3: code=0010, pred=32760, step_idx=2 (should clamp to 32767)
        load_state(16'd32760, 7'd2);
        send_sample(4'b0010, 16'd32760, 7'd2);
        
        // Test case 4: code=0100, pred=100, step_idx=3
        load_state(16'd100, 7'd3);
        send_sample(4'b0100, 16'd100, 7'd3);
        
        // Test case 5: code=0110, pred=50, step_idx=4
        load_state(16'd50, 7'd4);
        send_sample(4'b0110, 16'd50, 7'd4);
        
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Test timeout");
    end

endmodule
