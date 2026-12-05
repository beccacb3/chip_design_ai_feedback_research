module tb_REQ_PREDICTOR_UPDATE;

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

    // Testbench local constants
    localparam int MAX_POS = 32767;
    localparam int MAX_NEG = -32768;
    localparam int TIMEOUT_CYCLES = 10;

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

    // Task to wait for outValid with timeout
    task wait_for_outValid(input string scenario);
        int wait_count;
        wait_count = 0;
        while (outValid !== 1'b1) begin
            @(posedge clock);
            #1;
            wait_count++;
            if (wait_count > TIMEOUT_CYCLES) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outValid timeout after %0d cycles", scenario, TIMEOUT_CYCLES);
            end
        end
    endtask

    // Task to send one ADPCM sample and check output
    task send_sample(input [3:0] pcm_code, input [15:0] expected_out, input string scenario);
        // Wait for inReady before sending
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: inReady not asserted before sending", scenario);
        end
        
        inValid = 1;
        inPCM = pcm_code;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Wait for output valid
        wait_for_outValid(scenario);
        
        // Check output sample
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] %s: outSamp = %0d, expected %0d", scenario, outSamp, expected_out);
        end
        
        // Wait for output to deassert
        @(posedge clock);
        #1;
    endtask

    // Helper function to compute expected predictor using IMA ADPCM algorithm
    function automatic [15:0] compute_expected_predictor(
        input [3:0] code,
        input [15:0] current_pred,
        input [6:0] step_idx
    );
        int step_size;
        int diff;
        int new_pred;
        int temp;
        
        // Get step size from table (standard IMA ADPCM table)
        case (step_idx)
            7'd0: step_size = 7;
            7'd1: step_size = 8;
            7'd2: step_size = 9;
            7'd3: step_size = 10;
            7'd4: step_size = 11;
            7'd5: step_size = 12;
            7'd6: step_size = 13;
            7'd7: step_size = 14;
            7'd8: step_size = 16;
            7'd9: step_size = 17;
            7'd10: step_size = 19;
            7'd11: step_size = 21;
            7'd12: step_size = 23;
            7'd13: step_size = 25;
            7'd14: step_size = 28;
            7'd15: step_size = 31;
            7'd16: step_size = 34;
            7'd17: step_size = 37;
            7'd18: step_size = 41;
            7'd19: step_size = 45;
            7'd20: step_size = 50;
            7'd21: step_size = 55;
            7'd22: step_size = 60;
            7'd23: step_size = 66;
            7'd24: step_size = 73;
            7'd25: step_size = 80;
            7'd26: step_size = 88;
            7'd27: step_size = 97;
            7'd28: step_size = 107;
            7'd29: step_size = 118;
            7'd30: step_size = 130;
            7'd31: step_size = 143;
            7'd32: step_size = 157;
            7'd33: step_size = 173;
            7'd34: step_size = 190;
            7'd35: step_size = 209;
            7'd36: step_size = 230;
            7'd37: step_size = 253;
            7'd38: step_size = 279;
            7'd39: step_size = 307;
            7'd40: step_size = 337;
            7'd41: step_size = 371;
            7'd42: step_size = 408;
            7'd43: step_size = 449;
            7'd44: step_size = 494;
            7'd45: step_size = 544;
            7'd46: step_size = 598;
            7'd47: step_size = 658;
            7'd48: step_size = 724;
            7'd49: step_size = 796;
            7'd50: step_size = 876;
            7'd51: step_size = 963;
            7'd52: step_size = 1060;
            7'd53: step_size = 1166;
            7'd54: step_size = 1282;
            7'd55: step_size = 1411;
            7'd56: step_size = 1552;
            7'd57: step_size = 1707;
            7'd58: step_size = 1878;
            7'd59: step_size = 2066;
            7'd60: step_size = 2272;
            7'd61: step_size = 2499;
            7'd62: step_size = 2749;
            7'd63: step_size = 3024;
            7'd64: step_size = 3327;
            7'd65: step_size = 3660;
            7'd66: step_size = 4026;
            7'd67: step_size = 4428;
            7'd68: step_size = 4871;
            7'd69: step_size = 5358;
            7'd70: step_size = 5894;
            7'd71: step_size = 6484;
            7'd72: step_size = 7132;
            7'd73: step_size = 7845;
            7'd74: step_size = 8630;
            7'd75: step_size = 9493;
            7'd76: step_size = 10442;
            7'd77: step_size = 11487;
            7'd78: step_size = 12635;
            7'd79: step_size = 13899;
            7'd80: step_size = 15289;
            7'd81: step_size = 16818;
            7'd82: step_size = 18500;
            7'd83: step_size = 20350;
            7'd84: step_size = 22385;
            7'd85: step_size = 24623;
            7'd86: step_size = 27086;
            7'd87: step_size = 29794;
            7'd88: step_size = 32767;
            default: step_size = 7;
        endcase
        
        // Compute dequantized difference using IMA ADPCM algorithm
        // diff = (code[2] ? step_size : 0) + (code[1] ? step_size>>1 : 0) + 
        //        (code[0] ? step_size>>2 : 0) + (step_size>>3)
        diff = 0;
        if (code[2]) diff += step_size;
        if (code[1]) diff += step_size >> 1;
        if (code[0]) diff += step_size >> 2;
        diff += step_size >> 3;
        
        // Apply sign
        if (code[3]) begin
            new_pred = current_pred - diff;
        end else begin
            new_pred = current_pred + diff;
        end
        
        // Saturate to 16-bit signed range
        if (new_pred > MAX_POS) new_pred = MAX_POS;
        if (new_pred < MAX_NEG) new_pred = MAX_NEG;
        
        return new_pred;
    endfunction

    // Main test sequence
    initial begin
        // Initialize signals
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        
        // Apply reset
        apply_reset();
        
        // Test 1: valid_input_positive_overflow
        // Predictor = 32752, step index 15 (step size 31)
        // code 0111: diff = 31 + 15 + 7 + 3 = 56, new_pred = 32752 + 56 = 32808 -> saturate to 32767
        load_state(16'h7FF0, 7'd15);
        send_sample(4'b0111, 16'h7FFF, "valid_input_positive_overflow");
        
        // Test 2: valid_input_negative_overflow
        // Predictor = -32768, step index 15 (step size 31)
        // code 1111: diff = 31 + 15 + 7 + 3 = 56, new_pred = -32768 - 56 = -32824 -> saturate to -32768
        load_state(16'h8000, 7'd15);
        send_sample(4'b1111, 16'h8000, "valid_input_negative_overflow");
        
        // Test 3: valid_input_normal
        // Predictor = 4096, step index 0 (step size 7)
        // code 0000: diff = 0 + 0 + 0 + 0 = 0 (7>>3 = 0), new_pred = 4096 + 0 = 4096
        load_state(16'h1000, 7'd0);
        send_sample(4'b0000, 16'h1000, "valid_input_normal");
        
        // Test 4: Another normal case with actual difference
        // Predictor = 4096, step index 0 (step size 7)
        // code 0001: diff = 0 + 0 + 1 + 0 = 1, new_pred = 4096 + 1 = 4097
        load_state(16'h1000, 7'd0);
        send_sample(4'b0001, 16'h1001, "valid_input_normal_diff");
        
        // Test 5: Negative normal case
        // Predictor = 4096, step index 0 (step size 7)
        // code 1000: diff = 0 + 0 + 0 + 0 = 0, new_pred = 4096 - 0 = 4096
        load_state(16'h1000, 7'd0);
        send_sample(4'b1000, 16'h1000, "valid_input_normal_neg");
        
        // Test 6: Negative with difference
        // Predictor = 4096, step index 0 (step size 7)
        // code 1001: diff = 0 + 0 + 1 + 0 = 1, new_pred = 4096 - 1 = 4095
        load_state(16'h1000, 7'd0);
        send_sample(4'b1001, 16'h0FFF, "valid_input_normal_neg_diff");
        
        // Test 7: Check inReady is asserted when idle
        if (inReady !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] inReady not asserted when idle");
        end
        
        // Test 8: Verify no update when inValid is low
        load_state(16'h1000, 7'd0);
        inValid = 0;
        @(posedge clock);
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid asserted without valid input");
        end
        
        // Test 9: Verify state load doesn't update predictor
        load_state(16'h2000, 7'd0);
        @(posedge clock);
        #1;
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid asserted during state load");
        end
        
        // Test 10: Verify reset clears state
        apply_reset();
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid asserted after reset");
        end
        
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

endmodule
