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
    localparam int STEP_SIZE_TABLE [0:88] = '{
        7, 8, 9, 10, 11, 12, 13, 14,
        16, 17, 19, 21, 23, 25, 28, 31,
        34, 37, 41, 45, 50, 55, 60, 66,
        73, 80, 88, 97, 107, 118, 130, 143,
        157, 173, 190, 209, 230, 253, 279, 307,
        337, 371, 408, 449, 494, 544, 598, 658,
        724, 796, 876, 963, 1060, 1166, 1282, 1411,
        1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024,
        3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484,
        7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899,
        15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794,
        32767
    };

    // IMA step index adjustment table (index 0..15)
    localparam int signed STEP_INDEX_ADJUST [0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };

    // Clock generation
    always #5 clock = ~clock;

    // Task to apply reset
    task automatic apply_reset();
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

    // Task to send a single ADPCM nibble and check dequantization
    // We check the internal dequantSamp signal indirectly by observing
    // the predictor update and output sample.
    // The dequantization formula:
    //   diff = (stepSize >> 3) if magnitude_code == 0
    //   diff = (stepSize >> 3) + (stepSize >> 2) if magnitude_code == 1
    //   diff = (stepSize >> 3) + (stepSize >> 1) if magnitude_code == 2
    //   diff = (stepSize >> 3) + (stepSize >> 1) + (stepSize >> 2) if magnitude_code == 3
    //   diff = (stepSize >> 3) + stepSize if magnitude_code == 4
    //   diff = (stepSize >> 3) + stepSize + (stepSize >> 2) if magnitude_code == 5
    //   diff = (stepSize >> 3) + stepSize + (stepSize >> 1) if magnitude_code == 6
    //   diff = (stepSize >> 3) + stepSize + (stepSize >> 1) + (stepSize >> 2) if magnitude_code == 7
    // The sign is determined by bit 3 of inPCM.
    // The predictor is updated: predictorSamp = predictorSamp + diff (if sign=0) or predictorSamp - diff (if sign=1)
    // The output sample is clamped to 16-bit signed range.
    task automatic send_nibble_and_check(
        input [3:0] nibble,
        input [15:0] expected_step_size,
        input [15:0] current_predictor,
        input [6:0] current_step_index,
        output [15:0] new_predictor,
        output [6:0] new_step_index
    );
        logic [18:0] diff;
        logic [18:0] predictor_19;
        logic [19:0] pre_pred;
        logic [16:0] pre_out;
        logic [15:0] expected_out;
        logic [7:0] pre_step_idx;
        logic [6:0] exp_step_idx;
        logic [14:0] step_size_15;
        logic [2:0] mag_code;
        logic sign;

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

        // Compute expected dequantized difference
        step_size_15 = expected_step_size[14:0];
        mag_code = nibble[2:0];
        sign = nibble[3];

        diff = step_size_15 >> 3; // base
        case (mag_code)
            3'd1: diff = diff + (step_size_15 >> 2);
            3'd2: diff = diff + (step_size_15 >> 1);
            3'd3: diff = diff + (step_size_15 >> 1) + (step_size_15 >> 2);
            3'd4: diff = diff + step_size_15;
            3'd5: diff = diff + step_size_15 + (step_size_15 >> 2);
            3'd6: diff = diff + step_size_15 + (step_size_15 >> 1);
            3'd7: diff = diff + step_size_15 + (step_size_15 >> 1) + (step_size_15 >> 2);
            default: diff = diff; // mag_code == 0
        endcase

        // Compute expected predictor update
        predictor_19 = {3'b0, current_predictor};
        if (sign)
            pre_pred = predictor_19 - diff;
        else
            pre_pred = predictor_19 + diff;

        // Clamp to 16-bit signed
        if ($signed(pre_pred) > 32767)
            pre_out = 17'h07FFF;
        else if ($signed(pre_pred) < -32768)
            pre_out = 17'h18000;
        else
            pre_out = pre_pred[16:0];

        expected_out = pre_out[15:0];

        // Compute expected step index update
        pre_step_idx = current_step_index + STEP_INDEX_ADJUST[nibble];
        if (pre_step_idx < 0)
            exp_step_idx = 0;
        else if (pre_step_idx > 88)
            exp_step_idx = 88;
        else
            exp_step_idx = pre_step_idx[6:0];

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
        int i, mag;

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
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd0);
            predictor = 16'd0;
            step_idx = 7'd0;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=10 (step_size=34)
        $display("Testing with step_index=10 (step_size=34)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd10);
            predictor = 16'd0;
            step_idx = 7'd10;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd10);
            predictor = 16'd0;
            step_idx = 7'd10;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=20 (step_size=230)
        $display("Testing with step_index=20 (step_size=230)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd20);
            predictor = 16'd0;
            step_idx = 7'd20;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd20);
            predictor = 16'd0;
            step_idx = 7'd20;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=40 (step_size=15289)
        $display("Testing with step_index=40 (step_size=15289)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd40);
            predictor = 16'd0;
            step_idx = 7'd40;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd40);
            predictor = 16'd0;
            step_idx = 7'd40;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with step_index=88 (step_size=32767) - maximum
        $display("Testing with step_index=88 (step_size=32767)");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd0, 7'd88);
            predictor = 16'd0;
            step_idx = 7'd88;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd0, 7'd88);
            predictor = 16'd0;
            step_idx = 7'd88;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test with non-zero predictor to verify correct addition/subtraction
        $display("Testing with non-zero predictor (1000) and step_index=10");
        for (mag = 0; mag < 8; mag++) begin
            // Sign = 0
            load_state(16'd1000, 7'd10);
            predictor = 16'd1000;
            step_idx = 7'd10;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b0, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
            // Sign = 1
            load_state(16'd1000, 7'd10);
            predictor = 16'd1000;
            step_idx = 7'd10;
            step_size_val = STEP_SIZE_TABLE[step_idx];
            send_nibble_and_check({1'b1, mag[2:0]}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);
        end

        // Test clamping behavior with large predictor and large step size
        $display("Testing clamping with predictor=30000, step_index=88, mag=7, sign=0");
        load_state(16'd30000, 7'd88);
        predictor = 16'd30000;
        step_idx = 7'd88;
        step_size_val = STEP_SIZE_TABLE[step_idx];
        send_nibble_and_check({1'b0, 3'd7}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);

        $display("Testing clamping with predictor=-30000, step_index=88, mag=7, sign=1");
        load_state(-16'sd30000, 7'd88);
        predictor = -16'sd30000;
        step_idx = 7'd88;
        step_size_val = STEP_SIZE_TABLE[step_idx];
        send_nibble_and_check({1'b1, 3'd7}, step_size_val, predictor, step_idx, next_predictor, next_step_idx);

        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

endmodule
