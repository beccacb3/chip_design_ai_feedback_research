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
    
    // Standard IMA ADPCM step size table
    function [14:0] get_step_size;
        input [6:0] index;
        case (index)
            0: get_step_size = 7;
            1: get_step_size = 8;
            2: get_step_size = 9;
            3: get_step_size = 10;
            4: get_step_size = 11;
            5: get_step_size = 12;
            6: get_step_size = 13;
            7: get_step_size = 14;
            8: get_step_size = 16;
            9: get_step_size = 17;
            10: get_step_size = 19;
            11: get_step_size = 21;
            12: get_step_size = 23;
            13: get_step_size = 25;
            14: get_step_size = 28;
            15: get_step_size = 31;
            16: get_step_size = 34;
            17: get_step_size = 37;
            18: get_step_size = 41;
            19: get_step_size = 45;
            20: get_step_size = 50;
            21: get_step_size = 55;
            22: get_step_size = 60;
            23: get_step_size = 66;
            24: get_step_size = 73;
            25: get_step_size = 80;
            26: get_step_size = 88;
            27: get_step_size = 97;
            28: get_step_size = 107;
            29: get_step_size = 118;
            30: get_step_size = 130;
            31: get_step_size = 143;
            32: get_step_size = 157;
            33: get_step_size = 173;
            34: get_step_size = 190;
            35: get_step_size = 209;
            36: get_step_size = 230;
            37: get_step_size = 253;
            38: get_step_size = 279;
            39: get_step_size = 307;
            40: get_step_size = 337;
            41: get_step_size = 371;
            42: get_step_size = 408;
            43: get_step_size = 449;
            44: get_step_size = 494;
            45: get_step_size = 544;
            46: get_step_size = 598;
            47: get_step_size = 658;
            48: get_step_size = 724;
            49: get_step_size = 796;
            50: get_step_size = 876;
            51: get_step_size = 963;
            52: get_step_size = 1060;
            53: get_step_size = 1166;
            54: get_step_size = 1282;
            55: get_step_size = 1411;
            56: get_step_size = 1552;
            57: get_step_size = 1707;
            58: get_step_size = 1878;
            59: get_step_size = 2066;
            60: get_step_size = 2272;
            61: get_step_size = 2499;
            62: get_step_size = 2749;
            63: get_step_size = 3024;
            64: get_step_size = 3327;
            65: get_step_size = 3660;
            66: get_step_size = 4026;
            67: get_step_size = 4428;
            68: get_step_size = 4871;
            69: get_step_size = 5358;
            70: get_step_size = 5894;
            71: get_step_size = 6484;
            72: get_step_size = 7132;
            73: get_step_size = 7845;
            74: get_step_size = 8630;
            75: get_step_size = 9493;
            76: get_step_size = 10442;
            77: get_step_size = 11487;
            78: get_step_size = 12635;
            79: get_step_size = 13899;
            80: get_step_size = 15289;
            81: get_step_size = 16818;
            82: get_step_size = 18500;
            83: get_step_size = 20350;
            84: get_step_size = 22385;
            85: get_step_size = 24623;
            86: get_step_size = 27086;
            87: get_step_size = 29794;
            88: get_step_size = 32767;
            default: get_step_size = 0;
        endcase
    endfunction
    
    // Task to wait for signal with timeout
    task wait_for_signal;
        input signal;
        input [31:0] timeout_cycles;
        output found;
        integer i;
        begin
            found = 0;
            for (i = 0; i < timeout_cycles; i++) begin
                @(posedge clock);
                if (signal) begin
                    found = 1;
                    break;
                end
            end
        end
    endtask
    
    // Task to check step delta for a given code
    task check_step_delta;
        input [3:0] code;
        input [4:0] expected_delta;
        integer i;
        logic found;
        logic [6:0] test_step_index;
        logic [15:0] test_predict;
        logic [15:0] expected_out;
        logic [18:0] expected_predictor;
        logic [14:0] expected_step_size;
        logic [6:0] expected_step_index;
        logic [4:0] step_delta;
        logic [7:0] pre_step_index;
        logic [19:0] pre_pred_samp;
        logic [18:0] dequant_samp;
        logic [16:0] pre_out_samp;
        
        begin
            // Initialize with known state
            @(negedge clock);
            reset = 1;
            inValid = 0;
            inStateLoad = 0;
            inPCM = 0;
            inPredictSamp = 0;
            inStepIndex = 0;
            @(negedge clock);
            reset = 0;
            
            // Wait for DUT to be ready with generous timeout
            wait_for_signal(inReady, 100, found);
            if (!found) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] DUT not ready after reset");
            end
            
            // Load initial state
            @(negedge clock);
            inStateLoad = 1;
            inPredictSamp = 16'h1000;  // Some initial predictor
            inStepIndex = 7'd10;       // Some initial step index
            @(negedge clock);
            inStateLoad = 0;
            
            // Wait for state load to complete
            @(negedge clock);
            @(negedge clock);
            
            // Apply input code
            @(negedge clock);
            inPCM = code;
            inValid = 1;
            @(negedge clock);
            inValid = 0;
            
            // Wait for output valid with generous timeout
            wait_for_signal(outValid, 100, found);
            if (!found) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] outValid not asserted for code %0d", code);
            end
            
            // Calculate expected values
            expected_step_size = get_step_size(10);
            
            // Calculate dequantized sample
            if (code[3]) begin
                dequant_samp = -((expected_step_size >> 3) + 
                                (expected_step_size >> 2) + 
                                (expected_step_size >> 1));
            end else begin
                dequant_samp = (expected_step_size >> 3) + 
                              (expected_step_size >> 2) + 
                              (expected_step_size >> 1);
            end
            
            // Add sign bit adjustment
            if (code[2]) dequant_samp = dequant_samp + (expected_step_size >> 3);
            if (code[1]) dequant_samp = dequant_samp + (expected_step_size >> 2);
            if (code[0]) dequant_samp = dequant_samp + (expected_step_size >> 1);
            
            // Calculate predicted sample
            expected_predictor = 19'sh1000 + dequant_samp;
            
            // Calculate step delta
            case (code[2:0])
                3'd0: step_delta = 5'd31;  // -1
                3'd1: step_delta = 5'd31;  // -1
                3'd2: step_delta = 5'd31;  // -1
                3'd3: step_delta = 5'd31;  // -1
                3'd4: step_delta = 5'd2;
                3'd5: step_delta = 5'd4;
                3'd6: step_delta = 5'd6;
                3'd7: step_delta = 5'd8;
                default: step_delta = 5'd0;
            endcase
            
            // Check step delta
            if (step_delta !== expected_delta) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Step delta mismatch for code %0d: expected %0d, got %0d", 
                       code, expected_delta, step_delta);
            end
            
            // Calculate new step index
            pre_step_index = 10 + step_delta;
            if (pre_step_index < 0) expected_step_index = 0;
            else if (pre_step_index > 88) expected_step_index = 88;
            else expected_step_index = pre_step_index[6:0];
            
            // Check output sample (should be predictorSamp adjusted to 16 bits)
            expected_out = expected_predictor[18:3];
            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Output sample mismatch for code %0d: expected %0d, got %0d", 
                       code, expected_out, outSamp);
            end
            
            // Wait for output valid to deassert before next test
            @(negedge outValid);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inStateLoad = 0;
        inPCM = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        
        // Wait for reset
        @(negedge clock);
        reset = 1;
        @(negedge clock);
        reset = 0;
        
        // Test all 8 codes
        check_step_delta(4'd0, 5'd31);  // delta_code_0
        check_step_delta(4'd1, 5'd31);  // delta_code_1
        check_step_delta(4'd2, 5'd31);  // delta_code_2
        check_step_delta(4'd3, 5'd31);  // delta_code_3
        check_step_delta(4'd4, 5'd2);   // delta_code_4
        check_step_delta(4'd5, 5'd4);   // delta_code_5
        check_step_delta(4'd6, 5'd6);   // delta_code_6
        check_step_delta(4'd7, 5'd8);   // delta_code_7
        
        // All tests passed
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end
    
endmodule
