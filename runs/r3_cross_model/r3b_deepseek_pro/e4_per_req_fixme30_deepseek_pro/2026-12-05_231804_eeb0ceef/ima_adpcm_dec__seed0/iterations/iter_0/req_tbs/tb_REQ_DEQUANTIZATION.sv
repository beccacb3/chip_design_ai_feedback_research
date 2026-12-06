`timescale 1ns / 1ps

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
    // Using a localparam array for expected value calculation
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
    localparam int STEP_INDEX_ADJUST [0:15] = '{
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

    // Function to compute expected dequantized sample
    // Based on IMA ADPCM specification:
    // dequant = (stepSize * (2*magnitude + 1)) / 8  for magnitude > 0
    // dequant = stepSize / 8  for magnitude == 0
    // where magnitude = inPCM[2:0], sign = inPCM[3]
    function automatic [18:0] expected_dequant(input [3:0] pcm, input [14:0] step_size);
        logic [2:0] magnitude;
        logic [18:0] result;
        magnitude = pcm[2:0];
        if (magnitude == 3'b000) begin
            // dequant = stepSize / 8
            result = {1'b0, step_size} / 19'd8;
        end else begin
            // dequant = (stepSize * (2*magnitude + 1)) / 8
            // Use 19-bit to avoid overflow: step_size max 32767, (2*7+1)=15, product < 491505 < 2^19
            result = ({1'b0, step_size} * (19'd2 * {16'b0, magnitude} + 19'd1)) / 19'd8;
        end
        return result;
    endfunction

    // Task to test a specific magnitude code
    task automatic test_magnitude(input [2:0] magnitude, input logic sign);
        logic [3:0]  pcm_val;
        logic [14:0] step_size;
        logic [18:0] expected;
        logic [18:0] actual_dequant;
        integer      step_idx;

        // Test with a few different step sizes to ensure combinational correctness
        // Use step indices: 0 (smallest), 10, 30, 60, 88 (largest)
        integer test_indices [];
        test_indices = '{0, 10, 30, 60, 88};

        foreach (test_indices[i]) begin
            step_idx = test_indices[i];
            step_size = STEP_SIZE_TABLE[step_idx][14:0];
            pcm_val = {sign, magnitude};

            // Load state with known predictor and step index
            // Predictor doesn't affect dequantization, but we need valid state
            load_state(16'd0, step_idx[6:0]);

            // Apply input PCM
            @(posedge clock);
            inValid <= 1'b1;
            inPCM <= pcm_val;
            @(posedge clock);
            inValid <= 1'b0;
            inPCM <= 4'b0;

            // Wait for output to be valid
            // The DUT processes in a pipeline; wait for outValid
            wait(outValid == 1'b1);

            // The dequantSamp is internal. We need to infer it from the output.
            // The output outSamp is the updated predictor after adding/subtracting dequantSamp.
            // predictorSamp_new = predictorSamp_old +/- dequantSamp
            // We loaded predictorSamp_old = 0, so outSamp = +/- dequantSamp
            // Since sign=0 means positive (add), sign=1 means negative (subtract)
            // For sign=0: outSamp = dequantSamp
            // For sign=1: outSamp = -dequantSamp (in 2's complement 16-bit)
            // We can recover dequantSamp magnitude from |outSamp|

            if (sign == 1'b0) begin
                // Positive: outSamp should be dequantSamp (clamped to 16 bits)
                // dequantSamp max is about (32767*15)/8 = 61438, which fits in 16 bits signed? 
                // 61438 > 32767, so clamping may occur. We need to account for clamping.
                // The DUT internally uses 19-bit dequantSamp, then adds to 19-bit predictorSamp,
                // then clamps to 16-bit output. Since predictorSamp=0, outSamp = clamp(dequantSamp, -32768, 32767)
                // So actual_dequant magnitude may be clamped.
                if (expected > 19'd32767) begin
                    // Expect clamping to 32767
                    if ($signed(outSamp) != 16'sd32767) begin
                        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] magnitude=%0d sign=%0d step_idx=%0d: Expected clamped output 32767, got %0d",
                               magnitude, sign, step_idx, $signed(outSamp));
                    end
                end else begin
                    if ($signed(outSamp) != $signed(expected[15:0])) begin
                        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] magnitude=%0d sign=%0d step_idx=%0d: Expected outSamp %0d, got %0d",
                               magnitude, sign, step_idx, $signed(expected[15:0]), $signed(outSamp));
                    end
                end
            end else begin
                // Negative: outSamp = -dequantSamp (clamped)
                if (expected > 19'd32768) begin
                    // dequantSamp > 32768, negative clamping to -32768
                    if ($signed(outSamp) != -16'sd32768) begin
                        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] magnitude=%0d sign=%0d step_idx=%0d: Expected clamped output -32768, got %0d",
                               magnitude, sign, step_idx, $signed(outSamp));
                    end
                end else begin
                    if ($signed(outSamp) != -$signed(expected[15:0])) begin
                        $fatal(1, "FAIL: [REQ_DEQUANTIZATION] magnitude=%0d sign=%0d step_idx=%0d: Expected outSamp %0d, got %0d",
                               magnitude, sign, step_idx, -$signed(expected[15:0]), $signed(outSamp));
                    end
                end
            end

            @(posedge clock); // consume outValid cycle
        end
    endtask

    // Main test sequence
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'b0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 1'b0;

        // Apply reset
        repeat(3) @(posedge clock);
        reset = 1'b0;
        @(posedge clock);

        // Test all magnitude codes (0 through 7) with both signs
        // magnitude_code_0
        test_magnitude(3'd0, 1'b0);
        test_magnitude(3'd0, 1'b1);

        // magnitude_code_1
        test_magnitude(3'd1, 1'b0);
        test_magnitude(3'd1, 1'b1);

        // magnitude_code_2
        test_magnitude(3'd2, 1'b0);
        test_magnitude(3'd2, 1'b1);

        // magnitude_code_3
        test_magnitude(3'd3, 1'b0);
        test_magnitude(3'd3, 1'b1);

        // magnitude_code_4
        test_magnitude(3'd4, 1'b0);
        test_magnitude(3'd4, 1'b1);

        // magnitude_code_5
        test_magnitude(3'd5, 1'b0);
        test_magnitude(3'd5, 1'b1);

        // magnitude_code_6
        test_magnitude(3'd6, 1'b0);
        test_magnitude(3'd6, 1'b1);

        // magnitude_code_7
        test_magnitude(3'd7, 1'b0);
        test_magnitude(3'd7, 1'b1);

        $display("PASS: [REQ_DEQUANTIZATION]");
        $finish;
    end

endmodule
