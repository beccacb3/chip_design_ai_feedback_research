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
    integer STEP_TABLE [0:88];
    integer INDEX_TABLE [0:15];
    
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
    
    // Initialize tables
    initial begin
        STEP_TABLE[0] = 7;    STEP_TABLE[1] = 8;    STEP_TABLE[2] = 9;    STEP_TABLE[3] = 10;
        STEP_TABLE[4] = 11;   STEP_TABLE[5] = 12;   STEP_TABLE[6] = 13;   STEP_TABLE[7] = 14;
        STEP_TABLE[8] = 16;   STEP_TABLE[9] = 17;   STEP_TABLE[10] = 19;  STEP_TABLE[11] = 21;
        STEP_TABLE[12] = 23;  STEP_TABLE[13] = 25;  STEP_TABLE[14] = 28;  STEP_TABLE[15] = 31;
        STEP_TABLE[16] = 34;  STEP_TABLE[17] = 37;  STEP_TABLE[18] = 41;  STEP_TABLE[19] = 45;
        STEP_TABLE[20] = 50;  STEP_TABLE[21] = 55;  STEP_TABLE[22] = 60;  STEP_TABLE[23] = 66;
        STEP_TABLE[24] = 73;  STEP_TABLE[25] = 80;  STEP_TABLE[26] = 88;  STEP_TABLE[27] = 97;
        STEP_TABLE[28] = 107; STEP_TABLE[29] = 118; STEP_TABLE[30] = 130; STEP_TABLE[31] = 143;
        STEP_TABLE[32] = 157; STEP_TABLE[33] = 173; STEP_TABLE[34] = 190; STEP_TABLE[35] = 209;
        STEP_TABLE[36] = 230; STEP_TABLE[37] = 253; STEP_TABLE[38] = 279; STEP_TABLE[39] = 307;
        STEP_TABLE[40] = 337; STEP_TABLE[41] = 371; STEP_TABLE[42] = 408; STEP_TABLE[43] = 449;
        STEP_TABLE[44] = 494; STEP_TABLE[45] = 544; STEP_TABLE[46] = 598; STEP_TABLE[47] = 658;
        STEP_TABLE[48] = 724; STEP_TABLE[49] = 796; STEP_TABLE[50] = 876; STEP_TABLE[51] = 963;
        STEP_TABLE[52] = 1060; STEP_TABLE[53] = 1166; STEP_TABLE[54] = 1282; STEP_TABLE[55] = 1411;
        STEP_TABLE[56] = 1552; STEP_TABLE[57] = 1707; STEP_TABLE[58] = 1878; STEP_TABLE[59] = 2066;
        STEP_TABLE[60] = 2272; STEP_TABLE[61] = 2499; STEP_TABLE[62] = 2749; STEP_TABLE[63] = 3024;
        STEP_TABLE[64] = 3327; STEP_TABLE[65] = 3660; STEP_TABLE[66] = 4026; STEP_TABLE[67] = 4428;
        STEP_TABLE[68] = 4871; STEP_TABLE[69] = 5358; STEP_TABLE[70] = 5894; STEP_TABLE[71] = 6484;
        STEP_TABLE[72] = 7132; STEP_TABLE[73] = 7845; STEP_TABLE[74] = 8630; STEP_TABLE[75] = 9493;
        STEP_TABLE[76] = 10442; STEP_TABLE[77] = 11487; STEP_TABLE[78] = 12635; STEP_TABLE[79] = 13899;
        STEP_TABLE[80] = 15289; STEP_TABLE[81] = 16818; STEP_TABLE[82] = 18500; STEP_TABLE[83] = 20350;
        STEP_TABLE[84] = 22385; STEP_TABLE[85] = 24623; STEP_TABLE[86] = 27086; STEP_TABLE[87] = 29794;
        STEP_TABLE[88] = 32767;
        
        INDEX_TABLE[0] = -1;  INDEX_TABLE[1] = -1;  INDEX_TABLE[2] = -1;  INDEX_TABLE[3] = -1;
        INDEX_TABLE[4] = 2;   INDEX_TABLE[5] = 4;   INDEX_TABLE[6] = 6;   INDEX_TABLE[7] = 8;
        INDEX_TABLE[8] = -1;  INDEX_TABLE[9] = -1;  INDEX_TABLE[10] = -1; INDEX_TABLE[11] = -1;
        INDEX_TABLE[12] = 2;  INDEX_TABLE[13] = 4;  INDEX_TABLE[14] = 6;  INDEX_TABLE[15] = 8;
    end
    
    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end
    
    // Task to apply reset
    task apply_reset;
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
