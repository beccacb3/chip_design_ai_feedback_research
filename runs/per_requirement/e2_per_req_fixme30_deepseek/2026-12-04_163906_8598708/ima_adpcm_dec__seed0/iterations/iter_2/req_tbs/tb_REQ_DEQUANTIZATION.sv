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
    
    // Function to get step size from index
    function [14:0] get_step_size(input [6:0] idx);
        begin
            case(idx)
                7'd0: get_step_size = 15'd7;
                7'd1: get_step_size = 15'd8;
                7'd2: get_step_size = 15'd9;
                7'd3: get_step_size = 15'd10;
                7'd4: get_step_size = 15'd11;
                7'd5: get_step_size = 15'd12;
                7'd6: get_step_size = 15'd13;
                7'd7: get_step_size = 15'd14;
                7'd8: get_step_size = 15'd16;
                7'd9: get_step_size = 15'd17;
                7'd10: get_step_size = 15'd19;
                7'd11: get_step_size = 15'd21;
                7'd12: get_step_size = 15'd23;
                7'd13: get_step_size = 15'd25;
                7'd14: get_step_size = 15'd28;
                7'd15: get_step_size = 15'd31;
                7'd16: get_step_size = 15'd34;
                7'd17: get_step_size = 15'd37;
                7'd18: get_step_size = 15'd41;
                7'd19: get_step_size = 15'd45;
                7'd20: get_step_size = 15'd50;
                7'd21: get_step_size = 15'd55;
                7'd22: get_step_size = 15'd60;
                7'd23: get_step_size = 15'd66;
                7'd24: get_step_size = 15'd73;
                7'd25: get_step_size = 15'd80;
                7'd26: get_step_size = 15'd88;
                7'd27: get_step_size = 15'd97;
                7'd28: get_step_size = 15'd107;
                7'd29: get_step_size = 15'd118;
                7'd30: get_step_size = 15'd130;
                7'd31: get_step_size = 15'd143;
                7'd32: get_step_size = 15'd157;
                7'd33: get_step_size = 15'd173;
                7'd34: get_step_size = 15'd190;
                7'd35: get_step_size = 15'd209;
                7'd36: get_step_size = 15'd230;
                7'd37: get_step_size = 15'd253;
                7'd38: get_step_size = 15'd279;
                7'd39: get_step_size = 15'd307;
                7'd40: get_step_size = 15'd337;
                7'd41: get_step_size = 15'd371;
                7'd42: get_step_size = 15'd408;
                7'd43: get_step_size = 15'd449;
                7'd44: get_step_size = 15'd494;
                7'd45: get_step_size = 15'd544;
                7'd46: get_step_size = 15'd598;
                7'd47: get_step_size = 15'd658;
                7'd48: get_step_size = 15'd724;
                7'd49: get_step_size = 15'd796;
                7'd50: get_step_size = 15'd876;
                7'd51: get_step_size = 15'd963;
                7'd52: get_step_size = 15'd1060;
                7'd53: get_step_size = 15'd1166;
                7'd54: get_step_size = 15'd1282;
                7'd55: get_step_size = 15'd1411;
                7'd56: get_step_size = 15'd1552;
                7'd57: get_step_size = 15'd1707;
                7'd58: get_step_size = 15'd1878;
                7'd59: get_step_size = 15'd2066;
                7'd60: get_step_size = 15'd2272;
                7'd61: get_step_size = 15'd2499;
                7'd62: get_step_size = 15'd2749;
                7'd63: get_step_size = 15'd3024;
                7'd64: get_step_size = 15'd3327;
                7'd65: get_step_size = 15'd3660;
                7'd66: get_step_size = 15'd4026;
                7'd67: get_step_size = 15'd4428;
                7'd68: get_step_size = 15'd4871;
                7'd69: get_step_size = 15'd5358;
                7'd70: get_step_size = 15'd5894;
                7'd71: get_step_size = 15'd6484;
                7'd72: get_step_size = 15'd7132;
                7'd73: get_step_size = 15'd7845;
                7'd74: get_step_size = 15'd8630;
                7'd75: get_step_size = 15'd9493;
                7'd76: get_step_size = 15'd10442;
                7'd77: get_step_size = 15'd11487;
                7'd78: get_step_size = 15'd12635;
                7'd79: get_step_size = 15'd13899;
                7'd80: get_step_size = 15'd15289;
                7'd81: get_step_size = 15'd16818;
                7'd82: get_step_size = 15'd18500;
                7'd83: get_step_size = 15'd20350;
                7'd84: get_step_size = 15'd22385;
                7'd85: get_step_size = 15'd24623;
                7'd86: get_step_size = 15'd27086;
                7'd87: get_step_size = 15'd29794;
                7'd88: get_step_size = 15'd32767;
                default: get_step_size = 15'd7;
            endcase
        end
    endfunction
    
    // Function to calculate expected dequantized value with proper rounding
    function signed [19:0] calc_dequant(input [3:0] code, input [14:0] step_size);
        reg [2:0] mag;
        reg [19:0] numerator;
        reg [19:0] abs_dequant;
        begin
            mag = code[2:0];
            // IMA ADPCM formula: diff = ((2*mag + 1) * step_size) / 8
            // with rounding to nearest (add 4 before dividing by 8)
            numerator = (2 * mag + 1) * step_size;
            abs_dequant = (numerator + 4) / 8;
            
            if (code[3]) begin
                calc_dequant = -$signed(abs_dequant);
            end else begin
                calc_dequant = $signed(abs_dequant);
            end
        end
    endfunction
    
    // Task to check dequantization for a specific code
    task check_dequant(input [3:0] code, input [6:0] step_idx, input [15:0] pred);
        reg [14:0] step_size;
        reg signed [19:0] expected_dequant;
        reg signed [19:0] expected_out;
        reg [15:0] expected_samp;
        reg [2:0] mag;
        integer i;
        begin
            // Load state
            load_state(pred, step_idx);
            
            // Get step size
            step_size = get_step_size(step_idx);
            
            // Calculate expected dequantized value with proper rounding
            expected_dequant = calc_dequant(code, step_size);
            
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
            
            // Calculate expected output with proper signed arithmetic
            expected_out = $signed({3'b0, pred}) + expected_dequant;
            
            // Clamp to 16-bit signed range
            if (expected_out > 20'sd32767) begin
                expected_samp = 16'h7FFF;
            end else if (expected_out < -20'sd32768) begin
                expected_samp = 16'h8000;
            end else begin
                expected_samp = expected_out[15:0];
            end
            
            // Check output
            if (outSamp !== expected_samp) begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Code %0d (step_idx=%0d, pred=%0d): Expected outSamp %0d, got %0d", 
                       code, step_idx, pred, expected_samp, outSamp);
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
        
        // Test boundary conditions with proper signed handling
        check_dequant(4'b0000, 7'd88, 16'h7FFF);  // max predictor, code 0
        check_dequant(4'b0111, 7'd88, 16'h7FFF);  // max predictor with max magnitude
        check_dequant(4'b1000, 7'd88, 16'h8000);  // min predictor, code 8
        check_dequant(4'b1111, 7'd88, 16'h8000);  // min predictor with max magnitude
        
        // Additional boundary tests
        check_dequant(4'b0000, 7'd88, 16'h7FFF);  // max predictor, negative dequant
        check_dequant(4'b1000, 7'd88, 16'h7FFF);  // max predictor, positive dequant
        check_dequant(4'b0000, 7'd88, 16'h8000);  // min predictor, negative dequant
        check_dequant(4'b1000, 7'd88, 16'h8000);  // min predictor, positive dequant
        
        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end
    
endmodule
