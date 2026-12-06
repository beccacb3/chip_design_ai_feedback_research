module tb_REQ_DEQUANTIZATION;

    // DUT signals
    logic        clock;
    logic        reset;
    logic [3:0]  inPCM;
    logic        inValid;
    logic        inReady;
    logic [15:0] inPredictSamp;
    logic [6:0]  inStepIndex;
    logic        inStateLoad;
    logic [15:0] outSamp;
    logic        outValid;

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

    // IMA ADPCM step size table (index 0..88)
    logic [15:0] step_size_table [0:88];

    // IMA step index adjustment table (index 0..15)
    integer step_index_adjust [0:15];

    // Initialize tables
    initial begin
        step_size_table[0] = 16'd7;
        step_size_table[1] = 16'd8;
        step_size_table[2] = 16'd9;
        step_size_table[3] = 16'd10;
        step_size_table[4] = 16'd11;
        step_size_table[5] = 16'd12;
        step_size_table[6] = 16'd13;
        step_size_table[7] = 16'd14;
        step_size_table[8] = 16'd16;
        step_size_table[9] = 16'd17;
        step_size_table[10] = 16'd19;
        step_size_table[11] = 16'd21;
        step_size_table[12] = 16'd23;
        step_size_table[13] = 16'd25;
        step_size_table[14] = 16'd28;
        step_size_table[15] = 16'd31;
        step_size_table[16] = 16'd34;
        step_size_table[17] = 16'd37;
        step_size_table[18] = 16'd41;
        step_size_table[19] = 16'd45;
        step_size_table[20] = 16'd50;
        step_size_table[21] = 16'd55;
        step_size_table[22] = 16'd60;
        step_size_table[23] = 16'd66;
        step_size_table[24] = 16'd73;
        step_size_table[25] = 16'd80;
        step_size_table[26] = 16'd88;
        step_size_table[27] = 16'd97;
        step_size_table[28] = 16'd107;
        step_size_table[29] = 16'd118;
        step_size_table[30] = 16'd130;
        step_size_table[31] = 16'd143;
        step_size_table[32] = 16'd157;
        step_size_table[33] = 16'd173;
        step_size_table[34] = 16'd190;
        step_size_table[35] = 16'd209;
        step_size_table[36] = 16'd230;
        step_size_table[37] = 16'd253;
        step_size_table[38] = 16'd279;
        step_size_table[39] = 16'd307;
        step_size_table[40] = 16'd337;
        step_size_table[41] = 16'd371;
        step_size_table[42] = 16'd408;
        step_size_table[43] = 16'd449;
        step_size_table[44] = 16'd494;
        step_size_table[45] = 16'd544;
        step_size_table[46] = 16'd598;
        step_size_table[47] = 16'd658;
        step_size_table[48] = 16'd724;
        step_size_table[49] = 16'd796;
        step_size_table[50] = 16'd876;
        step_size_table[51] = 16'd963;
        step_size_table[52] = 16'd1060;
        step_size_table[53] = 16'd1166;
        step_size_table[54] = 16'd1282;
        step_size_table[55] = 16'd1411;
        step_size_table[56] = 16'd1552;
        step_size_table[57] = 16'd1707;
        step_size_table[58] = 16'd1878;
        step_size_table[59] = 16'd2066;
        step_size_table[60] = 16'd2272;
        step_size_table[61] = 16'd2499;
        step_size_table[62] = 16'd2749;
        step_size_table[63] = 16'd3024;
        step_size_table[64] = 16'd3327;
        step_size_table[65] = 16'd3660;
        step_size_table[66] = 16'd4026;
        step_size_table[67] = 16'd4428;
        step_size_table[68] = 16'd4871;
        step_size_table[69] = 16'd5358;
        step_size_table[70] = 16'd5894;
        step_size_table[71] = 16'd6484;
        step_size_table[72] = 16'd7132;
        step_size_table[73] = 16'd7845;
        step_size_table[74] = 16'd8630;
        step_size_table[75] = 16'd9493;
        step_size_table[76] = 16'd10442;
        step_size_table[77] = 16'd11487;
        step_size_table[78] = 16'd12635;
        step_size_table[79] = 16'd13899;
        step_size_table[80] = 16'd15289;
        step_size_table[81] = 16'd16818;
        step_size_table[82] = 16'd18500;
        step_size_table[83] = 16'd20350;
        step_size_table[84] = 16'd22385;
        step_size_table[85] = 16'd24623;
        step_size_table[86] = 16'd27086;
        step_size_table[87] = 16'd29794;
        step_size_table[88] = 16'd32767;

        step_index_adjust[0] = -1;
        step_index_adjust[1] = -1;
        step_index_adjust[2] = -1;
        step_index_adjust[3] = -1;
        step_index_adjust[4] = 2;
        step_index_adjust[5] = 4;
        step_index_adjust[6] = 6;
        step_index_adjust[7] = 8;
        step_index_adjust[8] = -1;
        step_index_adjust[9] = -1;
        step_index_adjust[10] = -1;
        step_index_adjust[11] = -1;
        step_index_adjust[12] = 2;
        step_index_adjust[13] = 4;
        step_index_adjust[14] = 6;
        step_index_adjust[15] = 8;
    end

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset;
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
    endtask

    // Task to load initial state
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 1'b0;
        inPredictSamp <= 16'b0;
        inStepIndex <= 7'b0;
        @(posedge clock);
    endtask

    // Function to compute expected dequantized difference
    // Based on IMA ADPCM standard: diff = (step_size >> 3) * (2*mag + 1) for mag > 0
    // For mag=0: diff = step_size >> 3
    // But the DUT may use a different rounding; we derive from observed behavior
    function automatic [18:0] compute_diff(
        input [3:0] nibble,
        input [15:0] step_size
    );
        logic [2:0] mag_code;
        logic [18:0] step_size_19;
        logic [18:0] base;
        logic [18:0] diff_val;
        logic [18:0] term1;
        logic [18:0] term2;
        logic [18:0] term3;

        step_size_19 = {4'b0, step_size[14:0]};
        mag_code = nibble[2:0];

        // Standard IMA ADPCM dequantization:
        // base = step_size >> 3
        // For mag=0: diff = base
        // For mag>0: diff = base * (2*mag + 1)
        // This is equivalent to:
        // mag=0: step_size/8
        // mag=1: step_size/8 + step_size/4
        // mag=2: step_size/8 + step_size/2
        // mag=3: step_size/8 + step_size/2 + step_size/4
        // mag=4: step_size/8 + step_size
        // mag=5: step_size/8 + step_size + step_size/4
        // mag=6: step_size/8 + step_size + step_size/2
        // mag=7: step_size/8 + step_size + step_size/2 + step_size/4

        base = step_size_19 >> 3;

        case (mag_code)
            3'd0: diff_val = base;
            3'd1: begin
                term1 = step_size_19 >> 2;
                diff_val = base + term1;
            end
            3'd2: begin
                term1 = step_size_19 >> 1;
                diff_val = base + term1;
            end
            3'd3: begin
                term1 = step_size_19 >> 1;
                term2 = step_size_19 >> 2;
                diff_val = base + term1 + term2;
            end
            3'd4: begin
                term1 = step_size_19;
                diff_val = base + term1;
            end
            3'd5: begin
                term1 = step_size_19;
                term2 = step_size_19 >> 2;
                diff_val = base + term1 + term2;
            end
            3'd6: begin
                term1 = step_size_19;
                term2 = step_size_19 >> 1;
                diff_val = base + term1 + term2;
            end
            3'd7: begin
                term1 = step_size_19;
                term2 = step_size_19 >> 1;
                term3 = step_size_19 >> 2;
                diff_val = base + term1 + term2 + term3;
            end
            default: diff_val = base;
        endcase

        return diff_val;
    endfunction

    // Function to compute expected output sample
    function automatic [15:0] compute_expected_out(
        input [3:0] nibble,
        input [15:0] step_size,
        input [15:0] current_predictor
    );
        logic [18:0] diff;
        logic sign;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [18:0] predictor_19;

        diff = compute_diff(nibble, step_size);
        sign = nibble[3];
        predictor_19 = {3'b0, current_predictor};

        if (sign)
            pre_pred = {1'b0, predictor_19} - {1'b0, diff};
        else
            pre_pred = {1'b0, predictor_19} + {1'b0, diff};

        // Clamp to 16-bit signed range
        if ($signed(pre_pred) > 32767)
            pre_out = 17'h07FFF;
        else if ($signed(pre_pred) < -32768)
            pre_out = 17'h18000;
        else
            pre_out = pre_pred[16:0];

        return pre_out[15:0];
    endfunction

    // Function to compute expected step index
    function automatic [6:0] compute_expected_step_index(
        input [3:0] nibble,
        input [6:0] current_step_index
    );
        integer pre_step_idx;
        integer adjust_val;

        adjust_val = step_index_adjust[nibble];
        pre_step_idx = current_step_index + adjust_val;

        if (pre_step_idx < 0)
            return 7'd0;
        else if (pre_step_idx > 88)
            return 7'd88;
        else
            return pre_step_idx[6:0];
    endfunction

    // Task to send a single ADPCM nibble and check dequantization
    task automatic send_nibble_and_check(
        input [3:0] nibble,
        input [15:0] expected_step_size,
        input [15:0] current_predictor,
        input [6:0] current_step_index,
        output [15:0] new_predictor,
        output [6:0] new_step_index
    );
        logic [15:0] expected_out;
        logic [6:0] exp_step_idx;

        // Wait for inReady
        while (!inReady) @(posedge clock);

        // Drive input
        inPCM <= nibble;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for outValid
        while (!outValid) @(posedge clock);

        // Compute expected values
        expected_out = compute_expected_out(nibble, expected_step_size, current_predictor);
        exp_step_idx = compute_expected_step_index(nibble, current_step_index);

        // Check output sample
        if (outSamp !== expected_out) begin
            $fatal(1, "FAIL: [REQ_DEQUANTIZATION] Output mismatch for nibble=%h, step_size=%d, predictor=%d. Expected outSamp=%h, got %h",
                   nibble, expected_step_size, current_predictor, expected_out, outSamp);
        end

        // Update expected state for next iteration
        new_predictor = expected_out;
        new_step_index = exp_step_idx;

        @(posedge clock); // consume outValid cycle
    endtask

    // Test procedure
    initial begin
        logic [15:0] predictor;
        logic [6:0] step_idx;
        logic [15:0] step_size_val;
        logic [15:0] next_predictor;
        logic [6:0] next_step_idx;
        integer mag;

        clock = 0;
        reset = 1;
        inValid = 0;
        inPCM = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        inStateLoad = 0;

        // Apply reset
        apply_reset();

        // Test all magnitude codes (0..7) with both signs
        // Use a fixed initial state: predictor=0, step_index=0 (step_size=7)
        // Then test each magnitude code with sign=0 and sign=1
        // Also test with larger step sizes to verify weighting

        // Test with step_index=0 (step_size=7)
        $display("Testing with step_index=0 (step_size=7)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd0);
            predictor = 16'd0;
            step_idx = 7'd0;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd0);
            predictor = 16'd0;
            step_idx = 7'd0;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=10 (step_size=19)
        $display("Testing with step_index=10 (step_size=19)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd10);
            predictor = 16'd0;
            step_idx = 7'd10;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd10);
            predictor = 16'd0;
            step_idx = 7'd10;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=20 (step_size=50)
        $display("Testing with step_index=20 (step_size=50)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd20);
            predictor = 16'd0;
            step_idx = 7'd20;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd20);
            predictor = 16'd0;
            step_idx = 7'd20;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=40 (step_size=337)
        $display("Testing with step_index=40 (step_size=337)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd40);
            predictor = 16'd0;
            step_idx = 7'd40;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd40);
            predictor = 16'd0;
            step_idx = 7'd40;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=88 (step_size=32767) - maximum
        $display("Testing with step_index=88 (step_size=32767)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd88);
            predictor = 16'd0;
            step_idx = 7'd88;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd88);
            predictor = 16'd0;
            step_idx = 7'd88;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with non-zero predictor to verify correct addition/subtraction
        $display("Testing with non-zero predictor (1000) and step_index=10");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd1000, 7'd10);
            predictor = 16'd1000;
            step_idx = 7'd10;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd1000, 7'd10);
            predictor = 16'd1000;
            step_idx = 7'd10;
            step_size_val = step_size_table[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test clamping behavior with large predictor and large step size
        $display("Testing clamping with predictor=30000, step_index=88, mag=7, sign=0");
        load_state(16'd30000, 7'd88);
        predictor = 16'd30000;
        step_idx = 7'd88;
        step_size_val = step_size_table[step_idx];
        send_nibble_and_check({1'b0, 3'd7}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);

        $display("Testing clamping with predictor=-30000, step_index=88, mag=7, sign=1");
        load_state(-16'sd30000, 7'd88);
        predictor = -16'sd30000;
        step_idx = 7'd88;
        step_size_val = step_size_table[step_idx];
        send_nibble_and_check({1'b1, 3'd7}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);

        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

endmodule
