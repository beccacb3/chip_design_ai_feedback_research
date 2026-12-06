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
    // Declare as unpacked array of 15-bit values without '{} assignment pattern
    localparam logic [14:0] STEP_SIZE_TABLE [0:88] = {
        15'd7, 15'd8, 15'd9, 15'd10, 15'd11, 15'd12, 15'd13, 15'd14,
        15'd16, 15'd17, 15'd19, 15'd21, 15'd23, 15'd25, 15'd28, 15'd31,
        15'd34, 15'd37, 15'd41, 15'd45, 15'd50, 15'd55, 15'd60, 15'd66,
        15'd73, 15'd80, 15'd88, 15'd97, 15'd107, 15'd118, 15'd130, 15'd143,
        15'd157, 15'd173, 15'd190, 15'd209, 15'd230, 15'd253, 15'd279, 15'd307,
        15'd337, 15'd371, 15'd408, 15'd449, 15'd494, 15'd544, 15'd598, 15'd658,
        15'd724, 15'd796, 15'd876, 15'd963, 15'd1060, 15'd1166, 15'd1282, 15'd1411,
        15'd1552, 15'd1707, 15'd1878, 15'd2066, 15'd2272, 15'd2499, 15'd2749, 15'd3024,
        15'd3327, 15'd3660, 15'd4026, 15'd4428, 15'd4871, 15'd5358, 15'd5894, 15'd6484,
        15'd7132, 15'd7845, 15'd8630, 15'd9493, 15'd10442, 15'd11487, 15'd12635, 15'd13899,
        15'd15289, 15'd16818, 15'd18500, 15'd20350, 15'd22385, 15'd24623, 15'd27086, 15'd29794,
        15'd32767
    };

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

    // Function to compute expected dequantized sample
    // Based on IMA ADPCM specification:
    // dequant = stepSize / 8                     for magnitude == 0
    // dequant = (stepSize * (2*magnitude + 1)) / 8  for magnitude > 0
    // where magnitude = inPCM[2:0], sign = inPCM[3]
    function automatic [18:0] expected_dequant(input [3:0] pcm, input [14:0] step_size);
        logic [2:0]  magnitude;
        logic [18:0] result;
        logic [18:0] step_ext;
        logic [18:0] mult_result;
        logic [18:0] numerator;
        magnitude = pcm[2:0];
        step_ext = {4'b0, step_size};
        if (magnitude == 3'b000) begin
            // dequant = stepSize / 8
            result = step_ext / 19'd8;
        end else begin
            // dequant = (stepSize * (2*magnitude + 1)) / 8
            mult_result = step_ext * ({16'b0, magnitude} * 19'd2 + 19'd1);
            result = mult_result / 19'd8;
        end
        return result;
    endfunction

    // Task to test a specific magnitude code with a given step index
    task automatic test_magnitude_step(
        input [2:0]  magnitude,
        input        sign,
        input [6:0]  step_idx
    );
        logic [3:0]  pcm_val;
        logic [14:0] step_size;
        logic [18:0] expected;
        logic [15:0] expected_out;
        logic [15:0] actual_out;
        logic [18:0] expected_unsigned;

        step_size = STEP_SIZE_TABLE[step_idx];
        pcm_val = {sign, magnitude};

        // Load state with predictor=0 and the specified step index
        load_state(16'd0, step_idx);

        // Apply input PCM
        @(posedge clock);
        inValid <= 1'b1;
        inPCM <= pcm_val;
        @(posedge clock);
        inValid <= 1'b0;
        inPCM <= 4'b0;

        // Wait for output to be valid
        wait(outValid == 1'b1);
        actual_out = outSamp;

        // Compute expected dequantized value
        expected = expected_dequant(pcm_val, step_size);

        // The DUT adds dequantSamp to predictorSamp (which is 0) and clamps to 16-bit signed
        // For sign=0: outSamp = clamp(+dequantSamp, -32768, 32767)
        // For sign=1: outSamp = clamp(-dequantSamp, -32768, 32767)
        if (sign == 1'b0) begin
            // Positive dequant
            if (expected > 19'd32767) begin
                expected_out = 16'sd32767;
            end else begin
                expected_out = expected[15:0];
            end
        end else begin
            // Negative dequant
            if (expected > 19'd32768) begin
                expected_out = -16'sd32768;
            end else begin
                // expected fits in 16 bits signed, negate it
                expected_unsigned = expected;
                expected_out = -$signed(expected_unsigned[15:0]);
            end
        end

        if ($signed(actual_out) != $signed(expected_out)) begin
            $fatal(1, "FAIL: [REQ_DEQUANTIZATION] magnitude=%0d sign=%0d step_idx=%0d: Expected outSamp %0d, got %0d",
                   magnitude, sign, step_idx, $signed(expected_out), $signed(actual_out));
        end

        @(posedge clock); // consume outValid cycle
    endtask

    // Task to test a specific magnitude code across multiple step indices
    task automatic test_magnitude(input [2:0] magnitude, input logic sign);
        integer i;
        // Fixed-size array of test step indices
        integer test_indices [0:4];
        test_indices[0] = 0;
        test_indices[1] = 10;
        test_indices[2] = 30;
        test_indices[3] = 60;
        test_indices[4] = 88;

        for (i = 0; i < 5; i = i + 1) begin
            test_magnitude_step(magnitude, sign, test_indices[i][6:0]);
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
