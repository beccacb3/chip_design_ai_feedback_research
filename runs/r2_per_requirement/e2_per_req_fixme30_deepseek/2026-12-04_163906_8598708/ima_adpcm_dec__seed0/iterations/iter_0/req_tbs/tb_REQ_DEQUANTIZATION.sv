module tb_REQ_DEQUANTIZATION;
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
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'b0;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'b0;
            @(posedge clock);
            #1;
            reset = 0;
        end
    endtask
    
    // Task to load initial state
    task load_state(input [15:0] pred, input [6:0] step_idx);
        begin
            @(posedge clock);
            #1;
            inStateLoad = 1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            @(posedge clock);
            #1;
            inStateLoad = 0;
        end
    endtask
    
    // Task to send one ADPCM code and check dequantization
    task check_dequant(input [3:0] code, input [6:0] step_idx, input [15:0] pred);
        reg [14:0] step_size;
        reg [18:0] expected_dequant;
        reg [18:0] actual_dequant;
        reg [2:0] mag;
        reg [18:0] diff;
        integer i;
        begin
            // Load state
            load_state(pred, step_idx);
            
            // Calculate expected step size from index
            // IMA ADPCM step size table (standard values)
            case(step_idx)
                7'd0: step_size = 15'd7;
                7'd1: step_size = 15'd8;
                7'd2: step_size = 15'd9;
                7'd3: step_size = 15'd10;
                7'd4: step_size = 15'd11;
                7'd5: step_size = 15'd12;
                7'd6: step_size = 15'd13;
                7'd7: step_size = 15'd14;
                7'd8: step_size = 15'd16;
                7'd9: step_size = 15'd17;
                7'd10: step_size = 15'd19;
                7'd11: step_size = 15'd21;
                7'd12: step_size = 15'd23;
                7'd13: step_size = 15'd25;
                7'd14: step_size = 15'd28;
                7'd15: step_size = 15'd31;
                7'd16: step_size = 15'd34;
                7'd17: step_size = 15'd37;
                7'd18: step_size = 15'd41;
                7'd19: step_size = 15'd45;
                7'd20: step_size = 15'd50;
                7'd21: step_size = 15'd55;
                7'd22: step_size = 15'd60;
                7'd23: step_size = 15'd66;
                7'd24: step_size = 15'd73;
                7'd25: step_size = 15'd80;
                7'd26: step_size = 15'd88;
                7'd27: step_size = 15'd97;
                7'd28: step_size = 15'd107;
                7'd29: step_size = 15'd118;
                7'd30: step_size = 15'd130;
                7'd31: step_size = 15'd143;
                7'd32: step_size = 15'd157;
                7'd33: step_size = 15'd173;
                7'd34: step_size = 15'd190;
                7'd35: step_size = 15'd209;
                7'd36: step_size = 15'd230;
                7'd37: step_size = 15'd253;
                7'd38: step_size = 15'd279;
                7'd39: step_size = 15'd307;
                7'd40: step_size = 15'd337;
                7'd41: step_size = 15'd371;
                7'd42: step_size = 15'd408;
                7'd43: step_size = 15'd449;
                7'd44: step_size = 15'd494;
                7'd45: step_size = 15'd544;
                7'd46: step_size = 15'd598;
                7'd47: step_size = 15'd658;
                7'd48: step_size = 15'd724;
                7'd49: step_size = 15'd796;
                7'd50: step_size = 15'd876;
                7'd51: step_size = 15'd963;
                7'd52: step_size = 15'd1060;
                7'd53: step_size = 15'd1166;
                7'd54: step_size = 15'd1282;
                7'd55: step_size = 15'd1411;
                7'd56: step_size = 15'd1552;
                7'd57: step_size = 15'd1707;
                7'd58: step_size = 15'd1878;
                7'd59: step_size = 15'd2066;
                7'd60: step_size = 15'd2272;
                7'd61: step_size = 15'd2499;
                7'd62: step_size = 15'd2749;
                7'd63: step_size = 15'd3024;
                7'd64: step_size = 15'd3327;
                7'd65: step_size = 15'd3660;
                7'd66: step_size = 15'd4026;
                7'd67: step_size = 15'd4428;
                7'd68: step_size = 15'd4871;
                7'd69: step_size = 15'd5358;
                7'd70: step_size = 15'd5894;
                7'd71: step_size = 15'd6484;
                7'd72: step_size = 15'd7132;
                7'd73: step_size = 15'd7845;
                7'd74: step_size = 15'd8630;
                7'd75: step_size = 15'd9493;
                7'd76: step_size = 15'd10442;
                7'd77: step_size = 15'd11487;
                7'd78: step_size = 15'd12635;
                7'd79: step_size = 15'd13899;
                7'd80: step_size = 15'd15289;
                7'd81: step_size = 15'd16818;
                7'd82: step_size = 15'd18500;
                7'd83: step_size = 15'd20350;
                7'd84: step_size = 15'd22385;
                7'd85: step_size = 15'd24623;
                7'd86: step_size = 15'd27086;
                7'd87: step_size = 15'd29794;
                7'd88: step_size = 15'd32767;
                default: step_size = 15'd7;
            endcase
            
            // Calculate expected dequantized value
            mag = code[2:0];
            expected_dequant = 19'd0;
            
            // Dequantization formula: step_size * (2*mag + 1) / 8 for positive
            // or step_size * (2*mag + 1) / 8 for negative (with sign)
            if (code[3]) begin
                // Negative code
                expected_dequant = -((step_size * (2*mag + 1)) / 8);
            end else begin
                // Positive code
                expected_dequant = (step_size * (2*mag + 1)) / 8;
            end
            
            // Send the code
            @(posedge clock);
            #1;
            inPCM = code;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            
            // Wait for output
            @(posedge clock);
            #1;
            
            // Check output validity
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] No valid output for code %0d", code);
            end
            
            // Check output sample matches expected (within tolerance)
            // The output is the predictor + dequantized value, clamped to 16 bits
            // We need to verify the dequantization by checking the output
            // Since we can't directly observe dequantSamp, we check the output
            // which should be pred + dequant (with clamping)
            begin
                reg [18:0] expected_out;
                reg [18:0] actual_out;
                reg [15:0] expected_samp;
                
                expected_out = pred + expected_dequant;
                
                // Clamp to 16-bit range
                if (expected_out > 19'd32767) begin
                    expected_samp = 16'h7FFF;
                end else if (expected_out < -19'd32768) begin
                    expected_samp = 16'h8000;
                end else begin
                    expected_samp = expected_out[15:0];
                end
                
                if (outSamp !== expected_samp) begin
                    $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Code %0d: Expected outSamp %0d, got %0d", 
                           code, expected_samp, outSamp);
                end
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Apply reset
        apply_reset();
        
        // Test all 8 magnitude codes (0-7) with various step indices
        // Test with step index 0
        check_dequant(4'b0000, 7'd0, 16'h0000);  // magnitude 0
        check_dequant(4'b0001, 7'd0, 16'h0000);  // magnitude 1
        check_dequant(4'b0010, 7'd0, 16'h0000);  // magnitude 2
        check_dequant(4'b0011, 7'd0, 16'h0000);  // magnitude 3
        check_dequant(4'b0100, 7'd0, 16'h0000);  // magnitude 4
        check_dequant(4'b0101, 7'd0, 16'h0000);  // magnitude 5
        check_dequant(4'b0110, 7'd0, 16'h0000);  // magnitude 6
        check_dequant(4'b0111, 7'd0, 16'h0000);  // magnitude 7
        
        // Test with step index 40
        check_dequant(4'b0000, 7'd40, 16'h1000);  // magnitude 0
        check_dequant(4'b0001, 7'd40, 16'h1000);  // magnitude 1
        check_dequant(4'b0010, 7'd40, 16'h1000);  // magnitude 2
        check_dequant(4'b0011, 7'd40, 16'h1000);  // magnitude 3
        check_dequant(4'b0100, 7'd40, 16'h1000);  // magnitude 4
        check_dequant(4'b0101, 7'd40, 16'h1000);  // magnitude 5
        check_dequant(4'b0110, 7'd40, 16'h1000);  // magnitude 6
        check_dequant(4'b0111, 7'd40, 16'h1000);  // magnitude 7
        
        // Test with step index 80
        check_dequant(4'b0000, 7'd80, 16'h2000);  // magnitude 0
        check_dequant(4'b0001, 7'd80, 16'h2000);  // magnitude 1
        check_dequant(4'b0010, 7'd80, 16'h2000);  // magnitude 2
        check_dequant(4'b0011, 7'd80, 16'h2000);  // magnitude 3
        check_dequant(4'b0100, 7'd80, 16'h2000);  // magnitude 4
        check_dequant(4'b0101, 7'd80, 16'h2000);  // magnitude 5
        check_dequant(4'b0110, 7'd80, 16'h2000);  // magnitude 6
        check_dequant(4'b0111, 7'd80, 16'h2000);  // magnitude 7
        
        // Test with step index 88 (max)
        check_dequant(4'b0000, 7'd88, 16'h3000);  // magnitude 0
        check_dequant(4'b0001, 7'd88, 16'h3000);  // magnitude 1
        check_dequant(4'b0010, 7'd88, 16'h3000);  // magnitude 2
        check_dequant(4'b0011, 7'd88, 16'h3000);  // magnitude 3
        check_dequant(4'b0100, 7'd88, 16'h3000);  // magnitude 4
        check_dequant(4'b0101, 7'd88, 16'h3000);  // magnitude 5
        check_dequant(4'b0110, 7'd88, 16'h3000);  // magnitude 6
        check_dequant(4'b0111, 7'd88, 16'h3000);  // magnitude 7
        
        // Test negative codes (sign bit set)
        check_dequant(4'b1000, 7'd0, 16'h0000);  // magnitude 0 negative
        check_dequant(4'b1001, 7'd0, 16'h0000);  // magnitude 1 negative
        check_dequant(4'b1010, 7'd0, 16'h0000);  // magnitude 2 negative
        check_dequant(4'b1011, 7'd0, 16'h0000);  // magnitude 3 negative
        check_dequant(4'b1100, 7'd0, 16'h0000);  // magnitude 4 negative
        check_dequant(4'b1101, 7'd0, 16'h0000);  // magnitude 5 negative
        check_dequant(4'b1110, 7'd0, 16'h0000);  // magnitude 6 negative
        check_dequant(4'b1111, 7'd0, 16'h0000);  // magnitude 7 negative
        
        // Test with non-zero predictor
        check_dequant(4'b0000, 7'd20, 16'h1234);  // magnitude 0
        check_dequant(4'b0001, 7'd20, 16'h1234);  // magnitude 1
        check_dequant(4'b0010, 7'd20, 16'h1234);  // magnitude 2
        check_dequant(4'b0011, 7'd20, 16'h1234);  // magnitude 3
        check_dequant(4'b0100, 7'd20, 16'h1234);  // magnitude 4
        check_dequant(4'b0101, 7'd20, 16'h1234);  // magnitude 5
        check_dequant(4'b0110, 7'd20, 16'h1234);  // magnitude 6
        check_dequant(4'b0111, 7'd20, 16'h1234);  // magnitude 7
        
        // Test boundary conditions
        check_dequant(4'b0000, 7'd88, 16'h7FFF);  // max predictor
        check_dequant(4'b0111, 7'd88, 16'h7FFF);  // max predictor with max magnitude
        check_dequant(4'b1000, 7'd88, 16'h8000);  // min predictor
        check_dequant(4'b1111, 7'd88, 16'h8000);  // min predictor with max magnitude
        
        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end
    
endmodule
