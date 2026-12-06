module tb_REQ_PREDICTION_CORRECTION;

    // DUT interface signals
    logic            clock;
    logic            reset;
    logic [3:0]      inPCM;
    logic            inValid;
    logic            inReady;
    logic [15:0]     inPredictSamp;
    logic [6:0]      inStepIndex;
    logic            inStateLoad;
    logic [15:0]     outSamp;
    logic            outValid;

    // DUT instantiation
    ima_adpcm_dec dut (
        .clock          (clock),
        .reset          (reset),
        .inPCM          (inPCM),
        .inValid        (inValid),
        .inReady        (inReady),
        .inPredictSamp  (inPredictSamp),
        .inStepIndex    (inStepIndex),
        .inStateLoad    (inStateLoad),
        .outSamp        (outSamp),
        .outValid       (outValid)
    );

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Step size table (matching IMA ADPCM standard, indices 0..88)
    function automatic logic [14:0] get_step_size(input [6:0] idx);
        unique case (idx)
            7'd0:  return 15'd7;
            7'd1:  return 15'd8;
            7'd2:  return 15'd9;
            7'd3:  return 15'd10;
            7'd4:  return 15'd11;
            7'd5:  return 15'd12;
            7'd6:  return 15'd13;
            7'd7:  return 15'd14;
            7'd8:  return 15'd16;
            7'd9:  return 15'd17;
            7'd10: return 15'd19;
            7'd11: return 15'd21;
            7'd12: return 15'd23;
            7'd13: return 15'd25;
            7'd14: return 15'd28;
            7'd15: return 15'd31;
            7'd16: return 15'd34;
            7'd17: return 15'd37;
            7'd18: return 15'd41;
            7'd19: return 15'd45;
            7'd20: return 15'd50;
            7'd21: return 15'd55;
            7'd22: return 15'd60;
            7'd23: return 15'd66;
            7'd24: return 15'd73;
            7'd25: return 15'd80;
            7'd26: return 15'd88;
            7'd27: return 15'd97;
            7'd28: return 15'd107;
            7'd29: return 15'd118;
            7'd30: return 15'd130;
            7'd31: return 15'd143;
            7'd32: return 15'd157;
            7'd33: return 15'd173;
            7'd34: return 15'd190;
            7'd35: return 15'd209;
            7'd36: return 15'd230;
            7'd37: return 15'd253;
            7'd38: return 15'd279;
            7'd39: return 15'd307;
            7'd40: return 15'd337;
            7'd41: return 15'd371;
            7'd42: return 15'd408;
            7'd43: return 15'd449;
            7'd44: return 15'd494;
            7'd45: return 15'd544;
            7'd46: return 15'd598;
            7'd47: return 15'd658;
            7'd48: return 15'd724;
            7'd49: return 15'd796;
            7'd50: return 15'd876;
            7'd51: return 15'd963;
            7'd52: return 15'd1060;
            7'd53: return 15'd1166;
            7'd54: return 15'd1282;
            7'd55: return 15'd1411;
            7'd56: return 15'd1552;
            7'd57: return 15'd1707;
            7'd58: return 15'd1878;
            7'd59: return 15'd2066;
            7'd60: return 15'd2272;
            7'd61: return 15'd2499;
            7'd62: return 15'd2749;
            7'd63: return 15'd3024;
            7'd64: return 15'd3327;
            7'd65: return 15'd3660;
            7'd66: return 15'd4026;
            7'd67: return 15'd4428;
            7'd68: return 15'd4871;
            7'd69: return 15'd5358;
            7'd70: return 15'd5894;
            7'd71: return 15'd6484;
            7'd72: return 15'd7132;
            7'd73: return 15'd7845;
            7'd74: return 15'd8630;
            7'd75: return 15'd9493;
            7'd76: return 15'd10442;
            7'd77: return 15'd11487;
            7'd78: return 15'd12635;
            7'd79: return 15'd13899;
            7'd80: return 15'd15289;
            7'd81: return 15'd16818;
            7'd82: return 15'd18500;
            7'd83: return 15'd20350;
            7'd84: return 15'd22385;
            7'd85: return 15'd24623;
            7'd86: return 15'd27086;
            7'd87: return 15'd29794;
            7'd88: return 15'd32767;
            default: return 15'd32767;
        endcase
    endfunction

    // Index adjustment table (matching IMA ADPCM standard)
    function automatic logic [6:0] get_index_adjust(input [3:0] code);
        unique case (code)
            4'd0:  return 7'd0;
            4'd1:  return 7'd0;
            4'd2:  return 7'd0;
            4'd3:  return 7'd0;
            4'd4:  return 7'd1;
            4'd5:  return 7'd1;
            4'd6:  return 7'd1;
            4'd7:  return 7'd1;
            4'd8:  return 7'd2;
            4'd9:  return 7'd2;
            4'd10: return 7'd2;
            4'd11: return 7'd2;
            4'd12: return 7'd3;
            4'd13: return 7'd3;
            4'd14: return 7'd3;
            4'd15: return 7'd3;
            default: return 7'd0;
        endcase
    endfunction

    // Reference model for dequantization with rounding (IMA ADPCM standard)
    function automatic logic [18:0] compute_dequant_samp(
        input [14:0] step_size,
        input [3:0]  pcm_code
    );
        logic [18:0] diff;
        logic [2:0]  mag;
        logic [19:0] temp;
        mag = pcm_code[2:0];
        // diff = ((2*mag + 1) * step_size + 2) / 4   (rounding)
        temp = (20'(mag) * 20'd2 + 20'd1) * {5'b0, step_size} + 20'd2;
        diff = temp[19:2];
        return diff;
    endfunction

    // Reference model for prediction correction (combinational add/subtract)
    // Returns 20-bit prePredSamp
    function automatic logic [19:0] compute_pre_pred_samp(
        input [18:0] predictor_samp,
        input [18:0] dequant_samp,
        input [3:0]  pcm_code
    );
        logic [19:0] result;
        if (pcm_code[3] == 1'b1) begin
            // Subtract difference
            result = {1'b0, predictor_samp} - {1'b0, dequant_samp};
        end else begin
            // Add difference
            result = {1'b0, predictor_samp} + {1'b0, dequant_samp};
        end
        return result;
    endfunction

    // Clamp 20-bit signed value to 16-bit signed output
    function automatic logic [15:0] clamp_to_16bit(input [19:0] val);
        logic [15:0] result;
        if (val[19:15] == 5'b00000 || val[19:15] == 5'b11111) begin
            result = val[15:0];
        end else if (val[19] == 1'b1) begin
            result = 16'h8000;
        end else begin
            result = 16'h7FFF;
        end
        return result;
    endfunction

    // Convert 20-bit prePredSamp to next 19-bit predictorSamp
    // The DUT stores the pre-clamp corrected prediction, saturated to 19 bits.
    // prePredSamp is 20-bit signed; predictorSamp is 19-bit signed.
    function automatic logic [18:0] pre_pred_to_predictor(input [19:0] pre_pred);
        logic [18:0] result;
        // Check for positive overflow (bit 19=0, bit 18=1)
        if (pre_pred[19] == 1'b0 && pre_pred[18] == 1'b1) begin
            result = 19'h3FFFF;  // max positive 19-bit signed
        end
        // Check for negative overflow (bit 19=1, bit 18=0)
        else if (pre_pred[19] == 1'b1 && pre_pred[18] == 1'b0) begin
            result = 19'h40000;  // max negative 19-bit signed
        end
        else begin
            result = pre_pred[18:0];
        end
        return result;
    endfunction

    // Task to apply reset
    task automatic apply_reset();
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(
        input [15:0] pred,
        input [6:0]  step_idx
    );
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(posedge clock);
    endtask

    // Task to send a PCM sample and check prediction correction
    // Tracks expected internal state (19-bit predictor, 7-bit step index)
    task automatic send_and_check(
        input [3:0]  pcm_code,
        input [18:0] expected_predictor_19bit,
        input [6:0]  expected_step_index,
        output [18:0] next_predictor_19bit,
        output [6:0]  next_step_index
    );
        logic [14:0] step_size;
        logic [18:0] dequant_samp;
        logic [19:0] expected_pre_pred;
        logic [15:0] expected_out;
        logic [6:0]  new_step_idx;
        logic [7:0]  step_idx_temp;

        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end

        // Compute expected values using reference model
        step_size = get_step_size(expected_step_index);
        dequant_samp = compute_dequant_samp(step_size, pcm_code);
        expected_pre_pred = compute_pre_pred_samp(expected_predictor_19bit, dequant_samp, pcm_code);
        expected_out = clamp_to_16bit(expected_pre_pred);

        // Compute next step index
        step_idx_temp = {1'b0, expected_step_index} + {4'b0, get_index_adjust(pcm_code)};
        if (step_idx_temp > 8'd88)
            step_idx_temp = 8'd88;
        next_step_index = step_idx_temp[6:0];

        // Next predictor (19-bit): derived from prePredSamp, not from clamped output.
        // The DUT stores the pre-clamp corrected prediction saturated to 19 bits.
        next_predictor_19bit = pre_pred_to_predictor(expected_pre_pred);

        // Drive inputs
        inPCM <= pcm_code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'd0;

        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end

        // Check output sample
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output sample mismatch. PCM=0x%0h, Expected=0x%0h, Got=0x%0h",
                   pcm_code, expected_out, outSamp);
        end

        // Verify sign-based addition/subtraction behavior
        if (pcm_code[3] == 1'b1) begin
            $display("INFO: Subtract difference verified for PCM=0x%0h", pcm_code);
        end else begin
            $display("INFO: Add difference verified for PCM=0x%0h", pcm_code);
        end

        @(posedge clock);
    endtask

    // Main test sequence
    initial begin
        logic [18:0] current_predictor;
        logic [6:0]  current_step_index;
        logic [18:0] next_predictor;
        logic [6:0]  next_step_index;

        // Initialize
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;

        // Apply reset
        repeat(3) @(posedge clock);
        reset = 1'b0;
        repeat(2) @(posedge clock);

        $display("=== TEST: REQ_PREDICTION_CORRECTION ===");
        $display("Testing prediction correction: add_difference and subtract_difference scenarios");

        // Test 1: ADD difference (sign bit = 0)
        $display("Test 1: ADD difference scenario");
        load_state(16'd1000, 7'd10);
        current_predictor = {16'd1000, 3'b0};
        current_step_index = 7'd10;
        send_and_check(4'b0011, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 2: SUBTRACT difference (sign bit = 1)
        $display("Test 2: SUBTRACT difference scenario");
        load_state(16'd2000, 7'd20);
        current_predictor = {16'd2000, 3'b0};
        current_step_index = 7'd20;
        send_and_check(4'b1010, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 3: ADD near positive saturation
        $display("Test 3: ADD near positive saturation");
        load_state(16'd32000, 7'd5);
        current_predictor = {16'd32000, 3'b0};
        current_step_index = 7'd5;
        send_and_check(4'b0111, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 4: SUBTRACT near negative saturation
        $display("Test 4: SUBTRACT near negative saturation");
        load_state(16'h8000, 7'd5);
        current_predictor = {16'h8000, 3'b0};
        current_step_index = 7'd5;
        send_and_check(4'b1111, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 5: ADD with zero predictor
        $display("Test 5: ADD with zero predictor");
        load_state(16'd0, 7'd0);
        current_predictor = 19'd0;
        current_step_index = 7'd0;
        send_and_check(4'b0000, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 6: SUBTRACT with zero predictor
        $display("Test 6: SUBTRACT with zero predictor");
        load_state(16'd0, 7'd0);
        current_predictor = 19'd0;
        current_step_index = 7'd0;
        send_and_check(4'b1000, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 7: Consecutive samples with state tracking
        $display("Test 7: Consecutive samples with mixed add/subtract");
        load_state(16'd500, 7'd15);
        current_predictor = {16'd500, 3'b0};
        current_step_index = 7'd15;

        // First sample: ADD
        send_and_check(4'b0100, current_predictor, current_step_index, next_predictor, next_step_index);
        current_predictor = next_predictor;
        current_step_index = next_step_index;

        // Second sample: SUBTRACT (using updated state)
        send_and_check(4'b1100, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 8: Maximum step index
        $display("Test 8: Maximum step index");
        load_state(16'd100, 7'd88);
        current_predictor = {16'd100, 3'b0};
        current_step_index = 7'd88;
        send_and_check(4'b0001, current_predictor, current_step_index, next_predictor, next_step_index);

        // Test 9: All 16 PCM codes to verify sign bit handling
        $display("Test 9: All PCM codes verification");
        for (int i = 0; i < 16; i++) begin
            load_state(16'd1000, 7'd20);
            current_predictor = {16'd1000, 3'b0};
            current_step_index = 7'd20;
            send_and_check(i[3:0], current_predictor, current_step_index, next_predictor, next_step_index);
        end

        // Test 10: Combinational prediction correction timing check
        $display("Test 10: Combinational prediction correction timing check");
        load_state(16'd2000, 7'd30);
        current_predictor = {16'd2000, 3'b0};
        current_step_index = 7'd30;

        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end

        // Drive input
        inPCM <= 4'b0101;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'd0;

        // outValid should assert within reasonable time
        fork
            begin
                repeat(5) @(posedge clock);
                if (!outValid) begin
                    $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outValid not asserted within 5 cycles");
                end
            end
            begin
                @(posedge outValid);
                // Expected: PCM=5, predictor=2000, step_index=30
                // step_size = 130, dequant = ((2*5+1)*130+2)/4 = (11*130+2)/4 = 1432/4 = 358
                // pre_pred = 2000 + 358 = 2358
                if (outSamp !== 16'd2358) begin
                    $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Combinational check failed. Expected=2358, Got=%0d", outSamp);
                end
            end
        join

        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Simulation timeout");
    end

endmodule
