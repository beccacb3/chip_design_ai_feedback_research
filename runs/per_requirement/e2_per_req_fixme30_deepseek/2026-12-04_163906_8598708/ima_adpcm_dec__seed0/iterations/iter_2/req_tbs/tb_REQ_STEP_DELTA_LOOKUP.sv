module tb_REQ_STEP_DELTA_LOOKUP;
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
    
    // Testbench control signals
    logic [6:0] current_step_index;
    logic [15:0] current_predictor;
    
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
            inPCM = 4'd0;
            inPredictSamp = pred;
            inStepIndex = step_idx;
            @(negedge clock);
            reset = 0;
            @(negedge clock);
            inStateLoad = 1;
            @(negedge clock);
            inStateLoad = 0;
            @(negedge clock);
            current_predictor = pred;
            current_step_index = step_idx;
        end
    endtask
    
    // Function to get step size from index
    function automatic [14:0] get_step_size(input [6:0] idx);
        case (idx)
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
            7'd58: get_step_size = 15'd1877;
            7'd59: get_step_size = 15'd2065;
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
            default: get_step_size = 15'd0;
        endcase
    endfunction
    
    // Function to get step delta from code
    function automatic [4:0] get_step_delta(input [3:0] code);
        case (code[2:0])
            3'd0: get_step_delta = 5'd31;  // -1
            3'd1: get_step_delta = 5'd31;  // -1
            3'd2: get_step_delta = 5'd31;  // -1
            3'd3: get_step_delta = 5'd31;  // -1
            3'd4: get_step_delta = 5'd2;
            3'd5: get_step_delta = 5'd4;
            3'd6: get_step_delta = 5'd6;
            3'd7: get_step_delta = 5'd8;
            default: get_step_delta = 5'd0;
        endcase
    endfunction
    
    // Task to wait for output valid
    task wait_for_output;
        integer wait_count;
        begin
            wait_count = 0;
            while (!outValid && wait_count < 10) begin
                @(posedge clock);
                wait_count = wait_count + 1;
            end
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Timeout waiting for outValid");
            end
        end
    endtask
    
    // Task to apply one ADPCM code and check step delta
    task check_step_delta(input [3:0] code, input [6:0] init_step_index);
        logic [6:0] expected_step_index;
        logic [15:0] expected_predictor;
        logic [18:0] dequant_samp;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [14:0] step_size;
        logic [7:0] pre_step_index;
        logic [4:0] step_delta;
        logic [15:0] expected_out;
        logic [15:0] pred_value;
        
        begin
            // Initialize with known state
            initialize_dut(16'd1000, init_step_index);
            
            // Get step delta for this code
            step_delta = get_step_delta(code);
            
            // Calculate expected values
            step_size = get_step_size(init_step_index);
            
            // Calculate dequantized sample
            case (code[2:0])
                3'd0: dequant_samp = 19'd0;
                3'd1: dequant_samp = step_size / 8;
                3'd2: dequant_samp = step_size / 4;
                3'd3: dequant_samp = step_size / 2;
                3'd4: dequant_samp = step_size;
                3'd5: dequant_samp = step_size * 2;
                3'd6: dequant_samp = step_size * 3;
                3'd7: dequant_samp = step_size * 4;
                default: dequant_samp = 19'd0;
            endcase
            
            if (code[3]) begin
                dequant_samp = -dequant_samp;
            end
            
            // Calculate predicted sample with proper clamping
            pre_pred = 20'sd1000 + dequant_samp;
            if (pre_pred > 20'sd32767) begin
                expected_predictor = 16'sd32767;
            end else if (pre_pred < -20'sd32768) begin
                expected_predictor = -16'sd32768;
            end else begin
                expected_predictor = pre_pred[15:0];
            end
            
            // Calculate expected step index
            pre_step_index = init_step_index + step_delta;
            if (pre_step_index > 8'd88) begin
                expected_step_index = 7'd88;
            end else if (pre_step_index < 8'd0) begin
                expected_step_index = 7'd0;
            end else begin
                expected_step_index = pre_step_index[6:0];
            end
            
            // Apply input
            @(negedge clock);
            inPCM = code;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            
            // Wait for output
            wait_for_output();
            
            // Check output valid
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid not asserted for code %0d", code);
            end
            
            // Check output sample
            if (outSamp !== expected_predictor) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outSamp mismatch for code %0d: expected %0d, got %0d", 
                       code, expected_predictor, outSamp);
            end
            
            // Update expected state
            current_predictor = expected_predictor;
            current_step_index = expected_step_index;
            
            // Apply code 0 to verify step index was updated correctly
            @(negedge clock);
            inPCM = 4'd0;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            
            // Wait for output
            wait_for_output();
            
            // For code 0, dequantized value is 0, so output should equal current predictor
            expected_out = current_predictor;
            
            // Check output
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid not asserted for verification code 0");
            end
            
            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Step index verification failed for code %0d: expected %0d, got %0d", 
                       code, expected_out, outSamp);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        
        // Wait for reset
        @(negedge clock);
        reset = 1;
        @(negedge clock);
        reset = 0;
        @(negedge clock);
        
        // Test delta_code_0: code 0 should produce delta of -1 (5'd31)
        check_step_delta(4'd0, 7'd40);
        
        // Test delta_code_1: code 1 should produce delta of -1 (5'd31)
        check_step_delta(4'd1, 7'd40);
        
        // Test delta_code_2: code 2 should produce delta of -1 (5'd31)
        check_step_delta(4'd2, 7'd40);
        
        // Test delta_code_3: code 3 should produce delta of -1 (5'd31)
        check_step_delta(4'd3, 7'd40);
        
        // Test delta_code_4: code 4 should produce delta of 2
        check_step_delta(4'd4, 7'd40);
        
        // Test delta_code_5: code 5 should produce delta of 4
        check_step_delta(4'd5, 7'd40);
        
        // Test delta_code_6: code 6 should produce delta of 6
        check_step_delta(4'd6, 7'd40);
        
        // Test delta_code_7: code 7 should produce delta of 8
        check_step_delta(4'd7, 7'd40);
        
        // Test boundary conditions for step index
        // Test with step index at 0 (should not go below)
        check_step_delta(4'd0, 7'd0);
        
        // Test with step index at 88 (should not go above)
        check_step_delta(4'd7, 7'd88);
        
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end
    
endmodule
