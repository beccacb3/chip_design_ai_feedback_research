module tb_REQ_STEP_SIZE_LOOKUP;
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
    
    // Function to get expected step size (avoids array initialization issues)
    function automatic [15:0] get_expected_step_size(input [6:0] idx);
        case (idx)
            7'd0: get_expected_step_size = 16'd7;
            7'd1: get_expected_step_size = 16'd8;
            7'd2: get_expected_step_size = 16'd9;
            7'd3: get_expected_step_size = 16'd10;
            7'd4: get_expected_step_size = 16'd11;
            7'd5: get_expected_step_size = 16'd12;
            7'd6: get_expected_step_size = 16'd13;
            7'd7: get_expected_step_size = 16'd14;
            7'd8: get_expected_step_size = 16'd16;
            7'd9: get_expected_step_size = 16'd17;
            7'd10: get_expected_step_size = 16'd19;
            7'd11: get_expected_step_size = 16'd21;
            7'd12: get_expected_step_size = 16'd23;
            7'd13: get_expected_step_size = 16'd25;
            7'd14: get_expected_step_size = 16'd28;
            7'd15: get_expected_step_size = 16'd31;
            7'd16: get_expected_step_size = 16'd34;
            7'd17: get_expected_step_size = 16'd37;
            7'd18: get_expected_step_size = 16'd41;
            7'd19: get_expected_step_size = 16'd45;
            7'd20: get_expected_step_size = 16'd50;
            7'd21: get_expected_step_size = 16'd55;
            7'd22: get_expected_step_size = 16'd60;
            7'd23: get_expected_step_size = 16'd66;
            7'd24: get_expected_step_size = 16'd73;
            7'd25: get_expected_step_size = 16'd80;
            7'd26: get_expected_step_size = 16'd88;
            7'd27: get_expected_step_size = 16'd97;
            7'd28: get_expected_step_size = 16'd107;
            7'd29: get_expected_step_size = 16'd118;
            7'd30: get_expected_step_size = 16'd130;
            7'd31: get_expected_step_size = 16'd143;
            7'd32: get_expected_step_size = 16'd157;
            7'd33: get_expected_step_size = 16'd173;
            7'd34: get_expected_step_size = 16'd190;
            7'd35: get_expected_step_size = 16'd209;
            7'd36: get_expected_step_size = 16'd230;
            7'd37: get_expected_step_size = 16'd253;
            7'd38: get_expected_step_size = 16'd279;
            7'd39: get_expected_step_size = 16'd307;
            7'd40: get_expected_step_size = 16'd337;
            7'd41: get_expected_step_size = 16'd371;
            7'd42: get_expected_step_size = 16'd408;
            7'd43: get_expected_step_size = 16'd449;
            7'd44: get_expected_step_size = 16'd494;
            7'd45: get_expected_step_size = 16'd544;
            7'd46: get_expected_step_size = 16'd598;
            7'd47: get_expected_step_size = 16'd658;
            7'd48: get_expected_step_size = 16'd724;
            7'd49: get_expected_step_size = 16'd796;
            7'd50: get_expected_step_size = 16'd876;
            7'd51: get_expected_step_size = 16'd963;
            7'd52: get_expected_step_size = 16'd1060;
            7'd53: get_expected_step_size = 16'd1166;
            7'd54: get_expected_step_size = 16'd1282;
            7'd55: get_expected_step_size = 16'd1411;
            7'd56: get_expected_step_size = 16'd1552;
            7'd57: get_expected_step_size = 16'd1707;
            7'd58: get_expected_step_size = 16'd1878;
            7'd59: get_expected_step_size = 16'd2066;
            7'd60: get_expected_step_size = 16'd2272;
            7'd61: get_expected_step_size = 16'd2499;
            7'd62: get_expected_step_size = 16'd2749;
            7'd63: get_expected_step_size = 16'd3024;
            7'd64: get_expected_step_size = 16'd3327;
            7'd65: get_expected_step_size = 16'd3660;
            7'd66: get_expected_step_size = 16'd4026;
            7'd67: get_expected_step_size = 16'd4428;
            7'd68: get_expected_step_size = 16'd4871;
            7'd69: get_expected_step_size = 16'd5358;
            7'd70: get_expected_step_size = 16'd5894;
            7'd71: get_expected_step_size = 16'd6484;
            7'd72: get_expected_step_size = 16'd7132;
            7'd73: get_expected_step_size = 16'd7845;
            7'd74: get_expected_step_size = 16'd8630;
            7'd75: get_expected_step_size = 16'd9493;
            7'd76: get_expected_step_size = 16'd10442;
            7'd77: get_expected_step_size = 16'd11487;
            7'd78: get_expected_step_size = 16'd12635;
            7'd79: get_expected_step_size = 16'd13899;
            7'd80: get_expected_step_size = 16'd15289;
            7'd81: get_expected_step_size = 16'd16818;
            7'd82: get_expected_step_size = 16'd18500;
            7'd83: get_expected_step_size = 16'd20350;
            7'd84: get_expected_step_size = 16'd22385;
            7'd85: get_expected_step_size = 16'd24623;
            7'd86: get_expected_step_size = 16'd27086;
            7'd87: get_expected_step_size = 16'd29794;
            7'd88: get_expected_step_size = 16'd32767;
            default: get_expected_step_size = 16'd32767;
        endcase
    endfunction
    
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
    
    // Task to initialize and reset DUT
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
    
    // Task to load initial state and process one sample
    task process_sample(
        input [6:0] step_idx,
        input [3:0] pcm_code,
        input [15:0] pred_samp
    );
        begin
            // Load initial state
            inStateLoad = 1;
            inStepIndex = step_idx;
            inPredictSamp = pred_samp;
            @(posedge clock);
            #1;
            inStateLoad = 0;
            
            // Process sample
            inPCM = pcm_code;
            inValid = 1;
            @(posedge clock);
            #1;
            inValid = 0;
            inPCM = 4'd0;
        end
    endtask
    
    // Task to check step size behavior
    task check_step_size(
        input [6:0] step_idx,
        input [15:0] expected_step_size,
        input string scenario_name
    );
        logic [15:0] expected_out;
        logic [15:0] actual_out;
        
        begin
            // Process a sample with zero code to observe step size effect
            process_sample(step_idx, 4'd0, 16'd0);
            
            // Wait for output
            wait(outValid);
            #1;
            
            // For code 0, the dequantized value is -step_size
            // predictorSamp = 0 initially, so outSamp = -stepSize
            expected_out = ~expected_step_size + 1; // Two's complement of step_size
            actual_out = outSamp;
            
            // Check output matches expected
            if (actual_out !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] %s: Expected output %0d (step %0d), got %0d", 
                       scenario_name, expected_out, expected_step_size, actual_out);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'd0;
        inValid = 0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 0;
        
        // Reset DUT
        reset_dut();
        
        // Test 1: step_index_zero
        check_step_size(7'd0, get_expected_step_size(7'd0), "step_index_zero");
        
        // Test 2: step_index_max (index 88)
        check_step_size(7'd88, get_expected_step_size(7'd88), "step_index_max");
        
        // Test 3: step_index_out_of_range (index 127)
        check_step_size(7'd127, get_expected_step_size(7'd127), "step_index_out_of_range");
        
        // Test 4: step_index_intermediate (index 44)
        check_step_size(7'd44, get_expected_step_size(7'd44), "step_index_intermediate");
        
        // Test 5: Another intermediate index (index 20)
        check_step_size(7'd20, get_expected_step_size(7'd20), "step_index_intermediate_20");
        
        // Test 6: Out of range low (index 89)
        check_step_size(7'd89, get_expected_step_size(7'd89), "step_index_out_of_range_low");
        
        // Test 7: Out of range high (index 100)
        check_step_size(7'd100, get_expected_step_size(7'd100), "step_index_out_of_range_high");
        
        // All tests passed
        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Simulation timeout");
    end

endmodule
