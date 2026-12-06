`timescale 1ns/1ps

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
    
    // Task to initialize DUT state
    task initialize_dut(input [15:0] pred, input [6:0] step_idx);
        begin
            @(negedge clock);
            reset = 1;
            inValid = 0;
            inStateLoad = 0;
            inPCM = 4'b0000;
            inPredictSamp = 16'h0000;
            inStepIndex = 7'h00;
            @(negedge clock);
            reset = 0;
            // Load initial state
            inStateLoad = 1;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            @(negedge clock);
            inStateLoad = 0;
            @(negedge clock);
        end
    endtask
    
    // Task to apply input and check dequantization
    task check_dequantization(input [3:0] code, input [6:0] step_idx, input [15:0] pred);
        reg [14:0] step_size;
        reg [18:0] expected_dequant;
        reg [18:0] actual_dequant;
        reg [3:0] magnitude;
        reg [2:0] lower_bits;
        reg [18:0] diff;
        
        begin
            // Calculate expected dequantized value
            // Step size table (standard IMA ADPCM)
            case (step_idx)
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
            
            // Extract magnitude and lower bits
            magnitude = code[3:1];
            lower_bits = code[2:0];
            
            // Calculate expected dequantized value
            // Standard IMA ADPCM dequantization
            diff = 19'd0;
            case (magnitude)
                4'd0: diff = 19'd0;
                4'd1: diff = step_size;
                4'd2: diff = step_size * 2;
                4'd3: diff = step_size * 3;
                4'd4: diff = step_size * 4;
                4'd5: diff = step_size * 5;
                4'd6: diff = step_size * 6;
                4'd7: diff = step_size * 7;
                default: diff = 19'd0;
            endcase
            
            // Add half step for odd magnitudes
            if (magnitude[0])
                diff = diff + (step_size >> 1);
            
            // Apply sign
            if (code[3])
                expected_dequant = -diff;
            else
                expected_dequant = diff;
            
            // Apply stimulus
            @(negedge clock);
            inPCM = code;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            
            // Wait for output
            @(posedge clock);
            #1;
            
            // Check output validity
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Output not valid for code %0d", code);
            end
            
            // Check output sample matches expected
            // The output should be predictor + dequantized value
            // We can verify dequantization by checking the output difference
            if (outSamp !== (pred + expected_dequant)) begin
                $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Dequantization mismatch for code %0d: expected %0d, got %0d", 
                       code, pred + expected_dequant, outSamp);
            end
            
            test_count = test_count + 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Test all magnitude codes with various step indices
        // Test magnitude_code_0
        initialize_dut(16'h1000, 7'd10);
        check_dequantization(4'b0000, 7'd10, 16'h1000);
        
        // Test magnitude_code_1
        initialize_dut(16'h2000, 7'd20);
        check_dequantization(4'b0010, 7'd20, 16'h2000);
        
        // Test magnitude_code_2
        initialize_dut(16'h3000, 7'd30);
        check_dequantization(4'b0100, 7'd30, 16'h3000);
        
        // Test magnitude_code_3
        initialize_dut(16'h4000, 7'd40);
        check_dequantization(4'b0110, 7'd40, 16'h4000);
        
        // Test magnitude_code_4
        initialize_dut(16'h5000, 7'd50);
        check_dequantization(4'b1000, 7'd50, 16'h5000);
        
        // Test magnitude_code_5
        initialize_dut(16'h6000, 7'd60);
        check_dequantization(4'b1010, 7'd60, 16'h6000);
        
        // Test magnitude_code_6
        initialize_dut(16'h7000, 7'd70);
        check_dequantization(4'b1100, 7'd70, 16'h7000);
        
        // Test magnitude_code_7
        initialize_dut(16'h8000, 7'd80);
        check_dequantization(4'b1110, 7'd80, 16'h8000);
        
        // Additional edge cases
        // Test with minimum step index
        initialize_dut(16'h0000, 7'd0);
        check_dequantization(4'b0001, 7'd0, 16'h0000);
        
        // Test with maximum step index
        initialize_dut(16'hFFFF, 7'd88);
        check_dequantization(4'b0111, 7'd88, 16'hFFFF);
        
        // Test negative codes
        initialize_dut(16'h1234, 7'd15);
        check_dequantization(4'b1001, 7'd15, 16'h1234);
        
        // Test all lower bit combinations for magnitude 1
        initialize_dut(16'h1000, 7'd25);
        check_dequantization(4'b0010, 7'd25, 16'h1000);
        check_dequantization(4'b0011, 7'd25, 16'h1000);
        
        // Test all lower bit combinations for magnitude 2
        initialize_dut(16'h2000, 7'd35);
        check_dequantization(4'b0100, 7'd35, 16'h2000);
        check_dequantization(4'b0101, 7'd35, 16'h2000);
        
        // Test all lower bit combinations for magnitude 3
        initialize_dut(16'h3000, 7'd45);
        check_dequantization(4'b0110, 7'd45, 16'h3000);
        check_dequantization(4'b0111, 7'd45, 16'h3000);
        
        // Test all lower bit combinations for magnitude 4
        initialize_dut(16'h4000, 7'd55);
        check_dequantization(4'b1000, 7'd55, 16'h4000);
        check_dequantization(4'b1001, 7'd55, 16'h4000);
        
        // Test all lower bit combinations for magnitude 5
        initialize_dut(16'h5000, 7'd65);
        check_dequantization(4'b1010, 7'd65, 16'h5000);
        check_dequantization(4'b1011, 7'd65, 16'h5000);
        
        // Test all lower bit combinations for magnitude 6
        initialize_dut(16'h6000, 7'd75);
        check_dequantization(4'b1100, 7'd75, 16'h6000);
        check_dequantization(4'b1101, 7'd75, 16'h6000);
        
        // Test all lower bit combinations for magnitude 7
        initialize_dut(16'h7000, 7'd85);
        check_dequantization(4'b1110, 7'd85, 16'h7000);
        check_dequantization(4'b1111, 7'd85, 16'h7000);
        
        // Test with various step indices to ensure step size scaling
        initialize_dut(16'h0000, 7'd1);
        check_dequantization(4'b0010, 7'd1, 16'h0000);
        
        initialize_dut(16'h0000, 7'd5);
        check_dequantization(4'b0100, 7'd5, 16'h0000);
        
        initialize_dut(16'h0000, 7'd10);
        check_dequantization(4'b0110, 7'd10, 16'h0000);
        
        initialize_dut(16'h0000, 7'd20);
        check_dequantization(4'b1000, 7'd20, 16'h0000);
        
        initialize_dut(16'h0000, 7'd30);
        check_dequantization(4'b1010, 7'd30, 16'h0000);
        
        initialize_dut(16'h0000, 7'd40);
        check_dequantization(4'b1100, 7'd40, 16'h0000);
        
        initialize_dut(16'h0000, 7'd50);
        check_dequantization(4'b1110, 7'd50, 16'h0000);
        
        // Test boundary values
        initialize_dut(16'h7FFF, 7'd88);
        check_dequantization(4'b1111, 7'd88, 16'h7FFF);
        
        initialize_dut(16'h8000, 7'd0);
        check_dequantization(4'b0001, 7'd0, 16'h8000);
        
        // Report success
        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Test timeout");
    end

endmodule
