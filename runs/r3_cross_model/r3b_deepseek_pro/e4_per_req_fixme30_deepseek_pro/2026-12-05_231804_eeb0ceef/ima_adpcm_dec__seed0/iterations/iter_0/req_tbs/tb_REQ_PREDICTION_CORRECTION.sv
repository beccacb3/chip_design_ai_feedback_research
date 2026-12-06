module tb_REQ_PREDICTION_CORRECTION;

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

    // Step size table (IMA ADPCM standard)
    // Index 0..88, but we only need up to 88 for stepIndex (7 bits, 0..88)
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

    // Index adjustment table (IMA ADPCM standard)
    localparam int INDEX_ADJUST [0:15] = '{
        -1, -1, -1, -1, 2, 4, 6, 8,
        -1, -1, -1, -1, 2, 4, 6, 8
    };

    // Clock generation
    always #5 clock = ~clock;

    // Helper function: compute expected dequantized sample
    function automatic logic signed [18:0] compute_dequant(
        input logic [3:0] pcm_code,
        input logic [14:0] step_size
    );
        logic signed [18:0] diff;
        logic [2:0] mag;
        mag = pcm_code[2:0];
        diff = step_size >> 3;
        if (mag & 3'b100) diff = diff + step_size;
        if (mag & 3'b010) diff = diff + (step_size >> 1);
        if (mag & 3'b001) diff = diff + (step_size >> 2);
        diff = diff + step_size;  // Add half step for rounding
        if (pcm_code[3])
            compute_dequant = -diff;
        else
            compute_dequant = diff;
    endfunction

    // Helper function: compute expected prePredSamp (20 bits)
    function automatic logic signed [19:0] compute_pre_pred(
        input logic signed [18:0] predictor,
        input logic signed [18:0] dequant,
        input logic sign_bit
    );
        if (sign_bit)
            compute_pre_pred = predictor - dequant;
        else
            compute_pre_pred = predictor + dequant;
    endfunction

    // Helper function: clamp step index
    function automatic logic [6:0] clamp_step_index(input int idx);
        if (idx < 0)
            clamp_step_index = 0;
        else if (idx > 88)
            clamp_step_index = 88;
        else
            clamp_step_index = idx[6:0];
    endfunction

    // Helper function: clamp output sample
    function automatic logic [15:0] clamp_out_samp(input logic signed [19:0] val);
        if (val > 32767)
            clamp_out_samp = 32767;
        else if (val < -32768)
            clamp_out_samp = -32768;
        else
            clamp_out_samp = val[15:0];
    endfunction

    // Task: apply reset
    task automatic apply_reset();
        reset <= 1;
        inValid <= 0;
        inPCM <= 0;
        inPredictSamp <= 0;
        inStepIndex <= 0;
        inStateLoad <= 0;
        @(posedge clock);
        reset <= 0;
        @(posedge clock);
    endtask

    // Task: load initial state
    task automatic load_state(
        input logic [15:0] pred,
        input logic [6:0]  step_idx
    );
        inStateLoad <= 1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        @(posedge clock);
        inStateLoad <= 0;
        inPredictSamp <= 0;
        inStepIndex <= 0;
        @(posedge clock);
    endtask

    // Task: send ADPCM sample and check prediction correction
    task automatic send_and_check(
        input logic [3:0]  pcm_val,
        input logic [15:0] current_predictor,
        input logic [6:0]  current_step_index,
        input logic [15:0] expected_out,
        input logic [6:0]  expected_new_step_index
    );
        logic [14:0] step_size;
        logic signed [18:0] dequant;
        logic signed [19:0] expected_pre_pred;
        logic [15:0] expected_out_samp;
        logic [6:0]  new_step_idx;
        int step_idx_int;

        step_size = STEP_SIZE_TABLE[current_step_index];
        dequant = compute_dequant(pcm_val, step_size);
        expected_pre_pred = compute_pre_pred({1'b0, current_predictor}, dequant, pcm_val[3]);
        expected_out_samp = clamp_out_samp(expected_pre_pred);

        // Compute expected new step index
        step_idx_int = current_step_index + INDEX_ADJUST[pcm_val];
        new_step_idx = clamp_step_index(step_idx_int);

        // Drive input
        inPCM <= pcm_val;
        inValid <= 1;
        @(posedge clock);
        inValid <= 0;
        inPCM <= 0;

        // Wait for output valid
        // The DUT should produce outValid after processing
        // According to spec, outValid indicates when outSamp is valid
        // We'll wait a few cycles if needed, but typically it's next cycle
        @(posedge clock);
        if (!outValid) begin
            // Wait one more cycle
            @(posedge clock);
        end

        if (!outValid) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outValid not asserted after sending PCM code 0x%0h", pcm_val);
        end

        // Check output sample
        if (outSamp !== expected_out_samp) begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] outSamp mismatch: got 0x%0h, expected 0x%0h (PCM=0x%0h, pred=0x%0h, step_idx=%0d)",
                   outSamp, expected_out_samp, pcm_val, current_predictor, current_step_index);
        end

        // Check that the prediction correction logic worked correctly
        // by verifying the output matches our computed expected value
        // This inherently tests add_difference (sign=0) and subtract_difference (sign=1)
        $display("PCM=0x%0h (sign=%0b), pred=0x%0h, step_idx=%0d -> out=0x%0h (expected 0x%0h) OK",
                 pcm_val, pcm_val[3], current_predictor, current_step_index, outSamp, expected_out_samp);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clock = 0;
        reset = 1;
        inValid = 0;
        inPCM = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        inStateLoad = 0;

        // Apply reset
        repeat(2) @(posedge clock);
        reset = 0;
        @(posedge clock);

        $display("=== TEST: REQ_PREDICTION_CORRECTION ===");

        // Test scenario: subtract_difference (sign bit = 1)
        $display("--- Scenario: subtract_difference ---");
        begin
            logic [15:0] init_pred;
            logic [6:0]  init_step_idx;
            logic [3:0]  pcm_codes [];
            int i;

            // Initialize with known state
            init_pred = 16'h0100;  // 256
            init_step_idx = 7'd10;  // step size = 12 from table
            load_state(init_pred, init_step_idx);

            // Test several PCM codes with sign bit = 1 (subtract)
            pcm_codes = '{4'h8, 4'h9, 4'hA, 4'hB, 4'hC, 4'hD, 4'hE, 4'hF};
            for (i = 0; i < 8; i++) begin
                logic [15:0] current_pred;
                logic [6:0]  current_step_idx;
                logic [14:0] step_size;
                logic signed [18:0] dequant;
                logic signed [19:0] pre_pred;
                logic [15:0] expected_out;
                logic [6:0]  expected_new_step_idx;
                int step_idx_int;

                current_pred = init_pred;
                current_step_idx = init_step_idx;

                step_size = STEP_SIZE_TABLE[current_step_idx];
                dequant = compute_dequant(pcm_codes[i], step_size);
                pre_pred = compute_pre_pred({1'b0, current_pred}, dequant, pcm_codes[i][3]);
                expected_out = clamp_out_samp(pre_pred);
                step_idx_int = current_step_idx + INDEX_ADJUST[pcm_codes[i]];
                expected_new_step_idx = clamp_step_index(step_idx_int);

                send_and_check(pcm_codes[i], current_pred, current_step_idx, expected_out, expected_new_step_idx);

                // Update expected state for next iteration
                init_pred = expected_out;
                init_step_idx = expected_new_step_idx;
            end
        end

        // Test scenario: add_difference (sign bit = 0)
        $display("--- Scenario: add_difference ---");
        begin
            logic [15:0] init_pred;
            logic [6:0]  init_step_idx;
            logic [3:0]  pcm_codes [];
            int i;

            // Initialize with known state
            init_pred = 16'h0100;  // 256
            init_step_idx = 7'd10;  // step size = 12 from table
            load_state(init_pred, init_step_idx);

            // Test several PCM codes with sign bit = 0 (add)
            pcm_codes = '{4'h0, 4'h1, 4'h2, 4'h3, 4'h4, 4'h5, 4'h6, 4'h7};
            for (i = 0; i < 8; i++) begin
                logic [15:0] current_pred;
                logic [6:0]  current_step_idx;
                logic [14:0] step_size;
                logic signed [18:0] dequant;
                logic signed [19:0] pre_pred;
                logic [15:0] expected_out;
                logic [6:0]  expected_new_step_idx;
                int step_idx_int;

                current_pred = init_pred;
                current_step_idx = init_step_idx;

                step_size = STEP_SIZE_TABLE[current_step_idx];
                dequant = compute_dequant(pcm_codes[i], step_size);
                pre_pred = compute_pre_pred({1'b0, current_pred}, dequant, pcm_codes[i][3]);
                expected_out = clamp_out_samp(pre_pred);
                step_idx_int = current_step_idx + INDEX_ADJUST[pcm_codes[i]];
                expected_new_step_idx = clamp_step_index(step_idx_int);

                send_and_check(pcm_codes[i], current_pred, current_step_idx, expected_out, expected_new_step_idx);

                // Update expected state for next iteration
                init_pred = expected_out;
                init_step_idx = expected_new_step_idx;
            end
        end

        // Test corner cases: large predictor values, overflow/underflow
        $display("--- Corner cases: overflow/underflow ---");
        begin
            // Test with predictor near max positive
            load_state(16'h7FF0, 7'd10);
            // PCM code 0x7 (add large difference) - should clamp to 32767
            send_and_check(4'h7, 16'h7FF0, 7'd10, 16'h7FFF, 7'd16);

            // Test with predictor near max negative
            load_state(16'h8010, 7'd10);
            // PCM code 0xF (subtract large difference) - should clamp to -32768
            send_and_check(4'hF, 16'h8010, 7'd10, 16'h8000, 7'd4);
        end

        // Test with zero predictor and various step indices
        $display("--- Zero predictor, various step indices ---");
        begin
            logic [6:0] step_indices [];
            int i;
            step_indices = '{7'd0, 7'd10, 7'd20, 7'd40, 7'd60, 7'd88};

            for (i = 0; i < 6; i++) begin
                load_state(16'h0000, step_indices[i]);
                // Add difference (sign=0)
                send_and_check(4'h3, 16'h0000, step_indices[i], 16'h0000, step_indices[i]);  // Small diff, may round to 0
                // Subtract difference (sign=1)
                load_state(16'h0000, step_indices[i]);
                send_and_check(4'hB, 16'h0000, step_indices[i], 16'h0000, step_indices[i]);  // Small diff, may round to 0
            end
        end

        // Test with alternating add/subtract to verify sign bit handling
        $display("--- Alternating add/subtract ---");
        begin
            logic [15:0] pred;
            logic [6:0]  step_idx;
            int i;

            pred = 16'h0100;
            step_idx = 7'd20;
            load_state(pred, step_idx);

            // Alternate between add and subtract
            for (i = 0; i < 10; i++) begin
                logic [3:0] pcm_code;
                logic [14:0] step_size;
                logic signed [18:0] dequant;
                logic signed [19:0] pre_pred;
                logic [15:0] expected_out;
                logic [6:0]  expected_new_step_idx;
                int step_idx_int;

                if (i % 2 == 0)
                    pcm_code = 4'h3;  // Add
                else
                    pcm_code = 4'hB;  // Subtract

                step_size = STEP_SIZE_TABLE[step_idx];
                dequant = compute_dequant(pcm_code, step_size);
                pre_pred = compute_pre_pred({1'b0, pred}, dequant, pcm_code[3]);
                expected_out = clamp_out_samp(pre_pred);
                step_idx_int = step_idx + INDEX_ADJUST[pcm_code];
                expected_new_step_idx = clamp_step_index(step_idx_int);

                send_and_check(pcm_code, pred, step_idx, expected_out, expected_new_step_idx);

                pred = expected_out;
                step_idx = expected_new_step_idx;
            end
        end

        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end

endmodule
