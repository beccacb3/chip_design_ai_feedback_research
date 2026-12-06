module tb_REQ_STEP_DELTA_LOOKUP;

    // DUT interface signals
    reg         clock;
    reg         reset;
    reg  [3:0]  inPCM;
    reg         inValid;
    wire        inReady;
    reg  [15:0] inPredictSamp;
    reg  [6:0]  inStepIndex;
    reg         inStateLoad;
    wire [15:0] outSamp;
    wire        outValid;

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

    // Task to apply reset
    task automatic apply_reset;
        reset <= 1'b1;
        inValid <= 1'b0;
        inStateLoad <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        @(posedge clock);
    endtask

    // Task to send one ADPCM sample and wait for output
    task automatic send_sample(input [3:0] sample);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= sample;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'd0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // IMA ADPCM step size table
    function automatic [14:0] get_step_size(input [6:0] index);
        case (index)
            7'd0:  get_step_size = 15'd7;
            7'd1:  get_step_size = 15'd8;
            7'd2:  get_step_size = 15'd9;
            7'd3:  get_step_size = 15'd10;
            7'd4:  get_step_size = 15'd11;
            7'd5:  get_step_size = 15'd12;
            7'd6:  get_step_size = 15'd13;
            7'd7:  get_step_size = 15'd14;
            7'd8:  get_step_size = 15'd16;
            7'd9:  get_step_size = 15'd17;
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
            default: get_step_size = 15'd32767;
        endcase
    endfunction

    // Function to compute dequantized difference
    function automatic [18:0] compute_diff(input [3:0] code, input [14:0] step);
        reg [18:0] diff_val;
        reg [18:0] step_ext;
        begin
            step_ext = {4'd0, step};
            diff_val = step_ext >> 3;
            if (code[0]) diff_val = diff_val + (step_ext >> 2);
            if (code[1]) diff_val = diff_val + (step_ext >> 1);
            if (code[2]) diff_val = diff_val + step_ext;
            compute_diff = diff_val;
        end
    endfunction

    // Function to compute expected step delta per specification
    function automatic [4:0] expected_step_delta(input [3:0] code);
        case (code[2:0])
            3'd0: expected_step_delta = 5'd31; // -1
            3'd1: expected_step_delta = 5'd31; // -1
            3'd2: expected_step_delta = 5'd31; // -1
            3'd3: expected_step_delta = 5'd31; // -1
            3'd4: expected_step_delta = 5'd2;
            3'd5: expected_step_delta = 5'd4;
            3'd6: expected_step_delta = 5'd6;
            3'd7: expected_step_delta = 5'd8;
        endcase
    endfunction

    // Function to apply step delta to step index with clamping
    function automatic [6:0] apply_step_delta(input [6:0] cur_index, input [4:0] delta);
        reg signed [31:0] signed_index;
        reg signed [31:0] signed_delta;
        reg signed [31:0] new_index;
        begin
            signed_index = $signed({1'b0, cur_index});
            // Decode 5-bit signed delta
            if (delta[4] == 1'b1)
                signed_delta = $signed({27'd0, delta}) - 32;
            else
                signed_delta = $signed({27'd0, delta});
            new_index = signed_index + signed_delta;
            if (new_index < 0)
                apply_step_delta = 7'd0;
            else if (new_index > 88)
                apply_step_delta = 7'd88;
            else
                apply_step_delta = new_index[6:0];
        end
    endfunction

    // Test procedure
    initial begin
        // Declare all variables at the top (Icarus requirement)
        integer code;
        reg [4:0]  exp_delta;
        reg [6:0]  expected_step_index_after;
        reg [14:0] expected_step_size_after;
        reg [18:0] diff1;
        reg [18:0] diff2;
        reg [18:0] pred_after_first;
        reg [18:0] pred_after_second;
        reg [15:0] exp_out;
        reg [14:0] step_size_initial;
        reg [14:0] step_size_second;

        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inStateLoad = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;

        // Apply reset
        apply_reset();

        // Test each ADPCM code (0 through 7)
        for (code = 0; code < 8; code = code + 1) begin
            // Load fresh state with predictor=0, stepIndex=0
            load_state(16'd0, 7'd0);

            // Send first sample (code under test)
            send_sample(code[3:0]);

            // Send second sample (code 0) to probe the new step size
            send_sample(4'd0);

            // --- Compute expected behavior ---

            // Expected step delta for the code under test
            exp_delta = expected_step_delta(code[3:0]);

            // Expected step index after first sample
            expected_step_index_after = apply_step_delta(7'd0, exp_delta);

            // Step sizes
            step_size_initial = get_step_size(7'd0);
            step_size_second  = get_step_size(expected_step_index_after);

            // First sample: predictor starts at 0, step size at index 0
            diff1 = compute_diff(code[3:0], step_size_initial);
            if (code[3] == 1'b0)
                pred_after_first = 19'd0 + diff1;
            else
                pred_after_first = 19'd0 - diff1;

            // Second sample: code 0, sign bit 0, so add diff2
            diff2 = compute_diff(4'd0, step_size_second);
            pred_after_second = pred_after_first + diff2;

            // Clamp to 16-bit signed range
            if ($signed(pred_after_second) > 32767)
                exp_out = 16'd32767;
            else if ($signed(pred_after_second) < -32768)
                exp_out = 16'h8000;
            else
                exp_out = pred_after_second[15:0];

            // Check output
            if (outSamp !== exp_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Code %0d: Expected outSamp=%0d, got %0d. Step delta mismatch.",
                       code, $signed(exp_out), $signed(outSamp));
            end

            $display("Code %0d: outSamp=%0d matches expected.", code, $signed(outSamp));
        end

        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end

endmodule
