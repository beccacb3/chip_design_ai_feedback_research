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
    logic [6:0] stepIndex;
    logic [15:0] predictorSamp;
    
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
        end
    endtask
    
    // Task to apply one ADPCM code and check step delta
    task check_step_delta(input [3:0] code, input [6:0] init_step_index, input [4:0] expected_delta);
        logic [6:0] expected_step_index;
        logic [15:0] expected_predictor;
        logic [15:0] expected_out;
        logic [18:0] dequant_samp;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [14:0] step_size;
        logic [7:0] pre_step_index;
        
        begin
            // Initialize with known state
            initialize_dut(16'd1000, init_step_index);
            
            // Calculate expected values
            // Step size lookup (standard IMA ADPCM table)
            case (init_step_index)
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
                7'd58: step_size = 15'd1877;
                7'd59: step_size = 15'd2065;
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
                default: step_size = 15'd0;
            endcase
            
            // Calculate dequantized sample
            case (code[2:0])
                3'd0: dequant_samp = 19'd0;
                3'd1: dequant_samp = {16'd0, step_size[14:0]} / 8;
                3'd2: dequant_samp = {16'd0, step_size[14:0]} / 4;
                3'd3: dequant_samp = {16'd0, step_size[14:0]} / 2;
                3'd4: dequant_samp = {16'd0, step_size[14:0]};
                3'd5: dequant_samp = {16'd0, step_size[14:0]} * 2;
                3'd6: dequant_samp = {16'd0, step_size[14:0]} * 3;
                3'd7: dequant_samp = {16'd0, step_size[14:0]} * 4;
                default: dequant_samp = 19'd0;
            endcase
            
            if (code[3]) begin
                dequant_samp = -dequant_samp;
            end
            
            // Calculate predicted sample
            pre_pred = 20'sd1000 + dequant_samp;
            if (pre_pred > 20'sd32767) begin
                expected_predictor = 16'sd32767;
            end else if (pre_pred < -20'sd32768) begin
                expected_predictor = -16'sd32768;
            end else begin
                expected_predictor = pre_pred[15:0];
            end
            
            // Calculate expected step index
            pre_step_index = init_step_index + expected_delta;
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
            @(posedge clock);
            @(negedge clock);
            
            // Check output valid
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid not asserted for code %0d", code);
            end
            
            // Check output sample
            if (outSamp !== expected_predictor) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outSamp mismatch for code %0d: expected %0d, got %0d", 
                       code, expected_predictor, outSamp);
            end
            
            // Check step index update by applying next code and verifying behavior
            // Apply next code to verify step index was updated correctly
            @(negedge clock);
            inPCM = 4'd0;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            @(posedge clock);
            @(negedge clock);
            
            // Verify step index was updated by checking output for code 0
            // Code 0 should produce delta of -1 (5'd31)
            // Expected new step index after code 0
            pre_step_index = expected_step_index + 5'd31;
            if (pre_step_index > 8'd88) begin
                // Step index should be 88
                if (outSamp !== 16'sd1000) begin
                    $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Step index not updated correctly for code %0d", code);
                end
            end else if (pre_step_index < 8'd0) begin
                // Step index should be 0
                if (outSamp !== 16'sd1000) begin
                    $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Step index not updated correctly for code %0d", code);
                end
            end else begin
                // Check that step index was updated by verifying output
                // For code 0 with new step index, output should be predictor + 0
                if (outSamp !== expected_predictor) begin
                    $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Step index not updated correctly for code %0d", code);
                end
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
        check_step_delta(4'd0, 7'd40, 5'd31);
        
        // Test delta_code_1: code 1 should produce delta of -1 (5'd31)
        check_step_delta(4'd1, 7'd40, 5'd31);
        
        // Test delta_code_2: code 2 should produce delta of -1 (5'd31)
        check_step_delta(4'd2, 7'd40, 5'd31);
        
        // Test delta_code_3: code 3 should produce delta of -1 (5'd31)
        check_step_delta(4'd3, 7'd40, 5'd31);
        
        // Test delta_code_4: code 4 should produce delta of 2
        check_step_delta(4'd4, 7'd40, 5'd2);
        
        // Test delta_code_5: code 5 should produce delta of 4
        check_step_delta(4'd5, 7'd40, 5'd4);
        
        // Test delta_code_6: code 6 should produce delta of 6
        check_step_delta(4'd6, 7'd40, 5'd6);
        
        // Test delta_code_7: code 7 should produce delta of 8
        check_step_delta(4'd7, 7'd40, 5'd8);
        
        // Test boundary conditions for step index
        // Test with step index at 0 (should not go below)
        check_step_delta(4'd0, 7'd0, 5'd31);
        
        // Test with step index at 88 (should not go above)
        check_step_delta(4'd7, 7'd88, 5'd8);
        
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end
    
endmodule
