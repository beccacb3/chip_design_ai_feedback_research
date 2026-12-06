`timescale 1ns/1ps

module tb_REQ_DEQUANTIZATION;
    // DUT interface signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    wire inReady;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire [15:0] outSamp;
    wire outValid;
    
    // Testbench control
    integer test_count;
    integer errors;
    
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
    
    // Task to initialize and reset DUT
    task reset_dut;
        begin
            reset = 1;
            inPCM = 4'b0000;
            inValid = 0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'b0000000;
            inStateLoad = 0;
            @(posedge clock);
            #1;
            reset = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to load initial state
    task load_state;
        input [15:0] pred_samp;
        input [6:0] step_idx;
        begin
            inPredictSamp = pred_samp;
            inStepIndex = step_idx;
            inStateLoad = 1;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Task to send one ADPCM code and check dequantization
    task check_dequant;
        input [3:0] code;
        input [15:0] pred_samp;
        input [6:0] step_idx;
        input [18:0] expected_dequant;
        integer i;
        reg [18:0] observed_dequant;
        reg [15:0] observed_out;
        reg observed_valid;
        begin
            // Set up input
            inPCM = code;
            inValid = 1;
            
            // Wait for processing
            @(posedge clock);
            #1;
            
            // Capture outputs
            observed_out = outSamp;
            observed_valid = outValid;
            
            // Calculate expected output sample (predictor + dequantized value)
            // The dequantized value is added to predictor to get output
            // For this test, we verify the dequantization by checking the output
            // against predictor + expected_dequant (with sign handling)
            
            // Check output valid
            if (!observed_valid) begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Output not valid for code %0d", code);
            end
            
            // Check output sample matches expected
            // The output should be predictor + dequantized value (with sign)
            // For positive codes (bit3=0), add dequant; for negative (bit3=1), subtract
            if (code[3] == 0) begin
                // Positive code
                if (observed_out !== (pred_samp + expected_dequant)) begin
                    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Code %0d: Expected output %0d, got %0d", 
                           code, pred_samp + expected_dequant, observed_out);
                end
            end else begin
                // Negative code
                if (observed_out !== (pred_samp - expected_dequant)) begin
                    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Code %0d: Expected output %0d, got %0d", 
                           code, pred_samp - expected_dequant, observed_out);
                end
            end
            
            // Clear valid
            inValid = 0;
            @(posedge clock);
            #1;
        end
    endtask
    
    // Function to calculate expected dequantized value
    function [18:0] calc_expected_dequant;
        input [3:0] code;
        input [14:0] step_size;
        integer i;
        reg [18:0] result;
        begin
            result = 0;
            // Lower 3 bits determine weights
            // bit0: step_size/8
            // bit1: step_size/4
            // bit2: step_size/2
            // bit3: sign (handled separately)
            if (code[0]) result = result + (step_size >> 3);
            if (code[1]) result = result + (step_size >> 2);
            if (code[2]) result = result + (step_size >> 1);
            calc_expected_dequant = result;
        end
    endfunction
    
    // Main test sequence
    initial begin
        // Initialize
        test_count = 0;
        errors = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test all 8 magnitude codes (0-7)
        // Use a fixed step size and predictor for deterministic testing
        // Step index 0 gives step size 7 (from IMA table)
        // We'll use step index 0 and predictor 1000
        
        // Load initial state
        load_state(16'd1000, 7'd0);
        
        // Test code 0 (magnitude 0)
        check_dequant(4'b0000, 16'd1000, 7'd0, 19'd0);
        test_count = test_count + 1;
        
        // Test code 1 (magnitude 1)
        check_dequant(4'b0001, 16'd1000, 7'd0, 19'd0); // step_size=7, 7>>3=0
        test_count = test_count + 1;
        
        // Test code 2 (magnitude 2)
        check_dequant(4'b0010, 16'd1000, 7'd0, 19'd1); // 7>>2=1
        test_count = test_count + 1;
        
        // Test code 3 (magnitude 3)
        check_dequant(4'b0011, 16'd1000, 7'd0, 19'd1); // 7>>3=0 + 7>>2=1
        test_count = test_count + 1;
        
        // Test code 4 (magnitude 4)
        check_dequant(4'b0100, 16'd1000, 7'd0, 19'd3); // 7>>1=3
        test_count = test_count + 1;
        
        // Test code 5 (magnitude 5)
        check_dequant(4'b0101, 16'd1000, 7'd0, 19'd3); // 7>>3=0 + 7>>1=3
        test_count = test_count + 1;
        
        // Test code 6 (magnitude 6)
        check_dequant(4'b0110, 16'd1000, 7'd0, 19'd4); // 7>>2=1 + 7>>1=3
        test_count = test_count + 1;
        
        // Test code 7 (magnitude 7)
        check_dequant(4'b0111, 16'd1000, 7'd0, 19'd4); // 7>>3=0 + 7>>2=1 + 7>>1=3
        test_count = test_count + 1;
        
        // Test with different step size (step index 10 gives step size 40)
        load_state(16'd2000, 7'd10);
        
        // Test code 0
        check_dequant(4'b0000, 16'd2000, 7'd10, 19'd0);
        test_count = test_count + 1;
        
        // Test code 1
        check_dequant(4'b0001, 16'd2000, 7'd10, 19'd5); // 40>>3=5
        test_count = test_count + 1;
        
        // Test code 2
        check_dequant(4'b0010, 16'd2000, 7'd10, 19'd10); // 40>>2=10
        test_count = test_count + 1;
        
        // Test code 3
        check_dequant(4'b0011, 16'd2000, 7'd10, 19'd15); // 5+10=15
        test_count = test_count + 1;
        
        // Test code 4
        check_dequant(4'b0100, 16'd2000, 7'd10, 19'd20); // 40>>1=20
        test_count = test_count + 1;
        
        // Test code 5
        check_dequant(4'b0101, 16'd2000, 7'd10, 19'd25); // 5+20=25
        test_count = test_count + 1;
        
        // Test code 6
        check_dequant(4'b0110, 16'd2000, 7'd10, 19'd30); // 10+20=30
        test_count = test_count + 1;
        
        // Test code 7
        check_dequant(4'b0111, 16'd2000, 7'd10, 19'd35); // 5+10+20=35
        test_count = test_count + 1;
        
        // Test with negative codes (sign bit set)
        load_state(16'd3000, 7'd20); // step index 20 gives step size 89
        
        // Test negative code 0 (code 8)
        check_dequant(4'b1000, 16'd3000, 7'd20, 19'd0);
        test_count = test_count + 1;
        
        // Test negative code 1 (code 9)
        check_dequant(4'b1001, 16'd3000, 7'd20, 19'd11); // 89>>3=11
        test_count = test_count + 1;
        
        // Test negative code 2 (code 10)
        check_dequant(4'b1010, 16'd3000, 7'd20, 19'd22); // 89>>2=22
        test_count = test_count + 1;
        
        // Test negative code 3 (code 11)
        check_dequant(4'b1011, 16'd3000, 7'd20, 19'd33); // 11+22=33
        test_count = test_count + 1;
        
        // Test negative code 4 (code 12)
        check_dequant(4'b1100, 16'd3000, 7'd20, 19'd44); // 89>>1=44
        test_count = test_count + 1;
        
        // Test negative code 5 (code 13)
        check_dequant(4'b1101, 16'd3000, 7'd20, 19'd55); // 11+44=55
        test_count = test_count + 1;
        
        // Test negative code 6 (code 14)
        check_dequant(4'b1110, 16'd3000, 7'd20, 19'd66); // 22+44=66
        test_count = test_count + 1;
        
        // Test negative code 7 (code 15)
        check_dequant(4'b1111, 16'd3000, 7'd20, 19'd77); // 11+22+44=77
        test_count = test_count + 1;
        
        // Test with maximum step size (step index 88 gives step size 32767)
        load_state(16'd100, 7'd88);
        
        // Test code 7 with max step
        check_dequant(4'b0111, 16'd100, 7'd88, 19'd28671); // 32767>>3=4095 + 32767>>2=8191 + 32767>>1=16383 = 28669
        test_count = test_count + 1;
        
        // Test code 0 with max step
        check_dequant(4'b0000, 16'd100, 7'd88, 19'd0);
        test_count = test_count + 1;
        
        // Test with minimum step size (step index 0 gives step size 7)
        load_state(16'h7FFF, 7'd0);
        
        // Test code 7 with min step
        check_dequant(4'b0111, 16'h7FFF, 7'd0, 19'd4); // 7>>3=0 + 7>>2=1 + 7>>1=3 = 4
        test_count = test_count + 1;
        
        // Test code 0 with min step
        check_dequant(4'b0000, 16'h7FFF, 7'd0, 19'd0);
        test_count = test_count + 1;
        
        // Test with negative predictor
        load_state(16'h8000, 7'd30); // step index 30 gives step size 153
        
        // Test code 7 with negative predictor
        check_dequant(4'b0111, 16'h8000, 7'd30, 19'd133); // 153>>3=19 + 153>>2=38 + 153>>1=76 = 133
        test_count = test_count + 1;
        
        // Test code 0 with negative predictor
        check_dequant(4'b0000, 16'h8000, 7'd30, 19'd0);
        test_count = test_count + 1;
        
        // Test with extreme predictor values
        load_state(16'h7FFF, 7'd88);
        
        // Test code 7 with max predictor and max step
        check_dequant(4'b0111, 16'h7FFF, 7'd88, 19'd28669);
        test_count = test_count + 1;
        
        // Test code 0 with max predictor and max step
        check_dequant(4'b0000, 16'h7FFF, 7'd88, 19'd0);
        test_count = test_count + 1;
        
        // Test with minimum predictor
        load_state(16'h8000, 7'd88);
        
        // Test code 7 with min predictor and max step
        check_dequant(4'b0111, 16'h8000, 7'd88, 19'd28669);
        test_count = test_count + 1;
        
        // Test code 0 with min predictor and max step
        check_dequant(4'b0000, 16'h8000, 7'd88, 19'd0);
        test_count = test_count + 1;
        
        // All tests passed
        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end
    
endmodule
