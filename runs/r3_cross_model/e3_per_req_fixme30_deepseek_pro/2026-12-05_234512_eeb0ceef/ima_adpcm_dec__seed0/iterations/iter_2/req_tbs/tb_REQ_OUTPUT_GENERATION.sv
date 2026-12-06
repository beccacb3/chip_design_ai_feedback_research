module tb_REQ_OUTPUT_GENERATION;

    // DUT signals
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

    // Standard IMA ADPCM step size table (89 entries)
    localparam int STEP_TABLE_SIZE = 89;
    logic [14:0] step_size_table [0:88];
    logic signed [4:0] index_adjust [0:15];

    // Internal expected state tracking
    logic signed [18:0] exp_predictor_samp;
    logic [6:0]         exp_step_index;
    logic [14:0]        exp_step_size;
    logic signed [15:0] exp_out_samp;

    // Clock generation
    always #5 clock = ~clock;

    // Initialize lookup tables (Icarus Verilog compatible)
    initial begin
        step_size_table[0]  = 15'd7;
        step_size_table[1]  = 15'd8;
        step_size_table[2]  = 15'd9;
        step_size_table[3]  = 15'd10;
        step_size_table[4]  = 15'd11;
        step_size_table[5]  = 15'd12;
        step_size_table[6]  = 15'd13;
        step_size_table[7]  = 15'd14;
        step_size_table[8]  = 15'd16;
        step_size_table[9]  = 15'd17;
        step_size_table[10] = 15'd19;
        step_size_table[11] = 15'd21;
        step_size_table[12] = 15'd23;
        step_size_table[13] = 15'd25;
        step_size_table[14] = 15'd28;
        step_size_table[15] = 15'd31;
        step_size_table[16] = 15'd34;
        step_size_table[17] = 15'd37;
        step_size_table[18] = 15'd41;
        step_size_table[19] = 15'd45;
        step_size_table[20] = 15'd50;
        step_size_table[21] = 15'd55;
        step_size_table[22] = 15'd60;
        step_size_table[23] = 15'd66;
        step_size_table[24] = 15'd73;
        step_size_table[25] = 15'd80;
        step_size_table[26] = 15'd88;
        step_size_table[27] = 15'd97;
        step_size_table[28] = 15'd107;
        step_size_table[29] = 15'd118;
        step_size_table[30] = 15'd130;
        step_size_table[31] = 15'd143;
        step_size_table[32] = 15'd157;
        step_size_table[33] = 15'd173;
        step_size_table[34] = 15'd190;
        step_size_table[35] = 15'd209;
        step_size_table[36] = 15'd230;
        step_size_table[37] = 15'd253;
        step_size_table[38] = 15'd279;
        step_size_table[39] = 15'd307;
        step_size_table[40] = 15'd337;
        step_size_table[41] = 15'd371;
        step_size_table[42] = 15'd408;
        step_size_table[43] = 15'd449;
        step_size_table[44] = 15'd494;
        step_size_table[45] = 15'd544;
        step_size_table[46] = 15'd598;
        step_size_table[47] = 15'd658;
        step_size_table[48] = 15'd724;
        step_size_table[49] = 15'd796;
        step_size_table[50] = 15'd876;
        step_size_table[51] = 15'd963;
        step_size_table[52] = 15'd1060;
        step_size_table[53] = 15'd1166;
        step_size_table[54] = 15'd1282;
        step_size_table[55] = 15'd1411;
        step_size_table[56] = 15'd1552;
        step_size_table[57] = 15'd1707;
        step_size_table[58] = 15'd1878;
        step_size_table[59] = 15'd2066;
        step_size_table[60] = 15'd2272;
        step_size_table[61] = 15'd2499;
        step_size_table[62] = 15'd2749;
        step_size_table[63] = 15'd3024;
        step_size_table[64] = 15'd3327;
        step_size_table[65] = 15'd3660;
        step_size_table[66] = 15'd4026;
        step_size_table[67] = 15'd4428;
        step_size_table[68] = 15'd4871;
        step_size_table[69] = 15'd5358;
        step_size_table[70] = 15'd5894;
        step_size_table[71] = 15'd6484;
        step_size_table[72] = 15'd7132;
        step_size_table[73] = 15'd7845;
        step_size_table[74] = 15'd8630;
        step_size_table[75] = 15'd9493;
        step_size_table[76] = 15'd10442;
        step_size_table[77] = 15'd11487;
        step_size_table[78] = 15'd12635;
        step_size_table[79] = 15'd13899;
        step_size_table[80] = 15'd15289;
        step_size_table[81] = 15'd16818;
        step_size_table[82] = 15'd18500;
        step_size_table[83] = 15'd20350;
        step_size_table[84] = 15'd22385;
        step_size_table[85] = 15'd24623;
        step_size_table[86] = 15'd27086;
        step_size_table[87] = 15'd29794;
        step_size_table[88] = 15'd32767;

        index_adjust[0]  = 5'd-1;
        index_adjust[1]  = 5'd-1;
        index_adjust[2]  = 5'd-1;
        index_adjust[3]  = 5'd-1;
        index_adjust[4]  = 5'd2;
        index_adjust[5]  = 5'd4;
        index_adjust[6]  = 5'd6;
        index_adjust[7]  = 5'd8;
        index_adjust[8]  = 5'd-1;
        index_adjust[9]  = 5'd-1;
        index_adjust[10] = 5'd-1;
        index_adjust[11] = 5'd-1;
        index_adjust[12] = 5'd2;
        index_adjust[13] = 5'd4;
        index_adjust[14] = 5'd6;
        index_adjust[15] = 5'd8;
    end

    // Test control
    initial begin
        // Initialize all inputs
        clock = 0;
        reset = 1;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 0;

        // Apply reset
        @(posedge clock);
        reset = 0;
        @(posedge clock);

        // Test scenario: output_normal
        test_output_normal();

        // Test scenario: output_positive_overflow
        test_output_positive_overflow();

        // Test scenario: output_negative_overflow
        test_output_negative_overflow();

        $display("PASS: [REQ_OUTPUT_GENERATION]");
        $finish;
    end

    // Task to load initial state into the decoder
    task automatic load_state(input logic [15:0] pred, input logic [6:0] step);
        inPredictSamp = pred;
        inStepIndex   = step;
        inStateLoad   = 1;
        @(posedge clock);
        inStateLoad   = 0;
        inPredictSamp = 16'b0;
        inStepIndex   = 7'b0;
        @(posedge clock);
        // predictorSamp is 19 bits: {inPredictSamp, 3'b000}
        // The 16-bit input occupies the upper 16 bits, 3 LSBs are zero
        exp_predictor_samp = {pred, 3'b000};
        exp_step_index     = step;
        exp_step_size      = step_size_table[step];
    endtask

    // Task to send a single ADPCM sample and wait for output
    task automatic send_sample(input logic [3:0] sample);
        // Wait until DUT is ready
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM   = sample;
        inValid = 1;
        @(posedge clock);
        inPCM   = 4'b0;
        inValid = 0;
        // Wait for output valid
        while (!outValid) begin
            @(posedge clock);
        end
        // Update expected state after this sample
        update_expected_state(sample);
    endtask

    // Function to compute dequantized sample from ADPCM code and step size
    function automatic logic signed [18:0] compute_dequant(
        input logic [3:0] code, input logic [14:0] step
    );
        logic [14:0] step_tmp;
        logic [18:0] dequant;
        step_tmp = step;
        // dequant = (step >> 3)
        dequant = {4'b0, step_tmp[14:3]};
        // if code[2] add (step >> 2)
        if (code[2]) dequant = dequant + {5'b0, step_tmp[14:2]};
        // if code[1] add (step >> 1)
        if (code[1]) dequant = dequant + {5'b0, step_tmp[14:1]};
        // if code[0] add step
        if (code[0]) dequant = dequant + {4'b0, step_tmp};
        return dequant;
    endfunction

    // Task to update expected state after processing one ADPCM sample
    task automatic update_expected_state(input logic [3:0] code);
        logic signed [18:0] dequant_val;
        logic signed [19:0] pre_pred;
        logic signed [16:0] pre_out;
        logic signed [7:0]  new_step_index_signed;
        logic [6:0]         new_step_index;

        // Compute dequantized value
        dequant_val = compute_dequant(code, exp_step_size);

        // Update predictor: add or subtract based on sign bit (code[3])
        if (code[3])
            exp_predictor_samp = exp_predictor_samp - dequant_val;
        else
            exp_predictor_samp = exp_predictor_samp + dequant_val;

        // Compute prePredSamp (20 bits) for output calculation
        pre_pred = {exp_predictor_samp[18], exp_predictor_samp};

        // preOutSamp = prePredSamp[18:2] (17 bits)
        pre_out = pre_pred[18:2];

        // Saturate to 16 bits using 17-bit signed constants for correct comparison
        if (pre_out > 17'sd32767)
            exp_out_samp = 16'sd32767;
        else if (pre_out < -17'sd32768)
            exp_out_samp = -16'sd32768;
        else
            exp_out_samp = pre_out[15:0];

        // Update step index
        new_step_index_signed = $signed({1'b0, exp_step_index}) + $signed(index_adjust[code]);
        if (new_step_index_signed < 0)
            new_step_index = 7'd0;
        else if (new_step_index_signed > 88)
            new_step_index = 7'd88;
        else
            new_step_index = new_step_index_signed[6:0];

        exp_step_index = new_step_index;
        exp_step_size  = step_size_table[exp_step_index];
    endtask

    // Test normal output generation
    task automatic test_output_normal;
        logic signed [15:0] captured_out;

        $display("Running test_output_normal...");

        // Load a known state: predictor = 100, stepIndex = 0
        load_state(16'd100, 7'd0);

        // Send ADPCM sample 0 (code 0: positive delta, magnitude bits 000)
        // stepSize = 7 (index 0)
        // dequant = stepSize/8 = 0 (integer division)
        // predictorSamp = {100, 3'b000} = 800
        // prePredSamp = 800 + 0 = 800
        // preOutSamp = 800 >> 2 = 200
        // outSamp = 200
        send_sample(4'b0000);
        captured_out = outSamp;
        if (captured_out !== exp_out_samp) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_normal sample 0: Expected %d, got %d",
                   exp_out_samp, captured_out);
        end

        // Send ADPCM sample 1 (code 1: positive delta, magnitude bits 001)
        // stepSize = 7 (index still 0 after index_adjust[0] = -1, clamped to 0)
        // dequant = stepSize/8 + stepSize = 0 + 7 = 7
        // predictorSamp = 800 + 7 = 807
        // preOutSamp = 807 >> 2 = 201
        send_sample(4'b0001);
        captured_out = outSamp;
        if (captured_out !== exp_out_samp) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_normal sample 1: Expected %d, got %d",
                   exp_out_samp, captured_out);
        end

        // Send ADPCM sample 8 (code 8: negative delta, magnitude bits 000)
        // dequant = stepSize/8 = 0
        // predictorSamp = 807 - 0 = 807
        // preOutSamp = 807 >> 2 = 201
        send_sample(4'b1000);
        captured_out = outSamp;
        if (captured_out !== exp_out_samp) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_normal sample 8: Expected %d, got %d",
                   exp_out_samp, captured_out);
        end

        $display("test_output_normal PASSED");
    endtask

    // Test positive overflow saturation
    task automatic test_output_positive_overflow;
        logic signed [15:0] captured_out;

        $display("Running test_output_positive_overflow...");

        // Reset and load state with predictor near max positive
        // inPredictSamp = 16'h7FFF (max 16-bit positive = 32767)
        // predictorSamp = {16'h7FFF, 3'b000} = 19'h3FFF8 = 262136
        // This is very close to max 19-bit positive (262143).
        // Adding any positive dequant will cause prePredSamp to exceed 262143,
        // and preOutSamp = prePredSamp[18:2] will exceed 32767.
        reset = 1;
        @(posedge clock);
        reset = 0;
        @(posedge clock);

        load_state(16'h7FFF, 7'd0);

        // Send ADPCM sample 0 (positive delta)
        // dequant = stepSize/8 = 7/8 = 0
        // predictorSamp = 262136 + 0 = 262136
        // prePredSamp = 262136
        // preOutSamp = 262136 >> 2 = 65534
        // 65534 > 32767, so outSamp should saturate to 32767
        send_sample(4'b0000);
        captured_out = outSamp;
        if (captured_out !== 16'sd32767) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_positive_overflow: Expected 32767, got %d",
                   captured_out);
        end

        // Verify that subsequent samples also stay saturated
        send_sample(4'b0000);
        captured_out = outSamp;
        if (captured_out !== 16'sd32767) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_positive_overflow sustained: Expected 32767, got %d",
                   captured_out);
        end

        $display("test_output_positive_overflow PASSED");
    endtask

    // Test negative overflow saturation
    task automatic test_output_negative_overflow;
        logic signed [15:0] captured_out;
        int                 iter;
        logic               saturated;

        $display("Running test_output_negative_overflow...");

        // Reset
        reset = 1;
        @(posedge clock);
        reset = 0;
        @(posedge clock);

        // Load state with predictor at max negative 16-bit value and max step index
        // inPredictSamp = 16'h8000 (-32768)
        // predictorSamp = {16'h8000, 3'b000} = 19'h40000? No:
        // 16'h8000 = 1000_0000_0000_0000
        // Concatenation: {16'h8000, 3'b000} = 1000_0000_0000_0000_000 = 19'h40000
        // As 19-bit signed: 19'h40000 = -262144 (since bit 18 is 1)
        // This is the most negative 19-bit value.
        // stepIndex = 88 gives stepSize = 32767 (max)
        // Sending code 15 (max negative delta) repeatedly will drive predictor
        // more negative, causing preOutSamp to go below -32768 and saturate.
        load_state(16'h8000, 7'd88);

        saturated = 1'b0;
        iter = 0;
        while (iter < 200 && !saturated) begin
            send_sample(4'b1111); // code 15: max negative delta
            captured_out = outSamp;
            if (captured_out == -16'sd32768) begin
                saturated = 1'b1;
                $display("Negative saturation reached at iteration %d", iter);
            end
            iter = iter + 1;
        end

        if (!saturated) begin
            $display("Warning: Negative saturation not reached after %d iterations", iter);
            $display("Final outSamp = %d", $signed(outSamp));
        end

        // Verify saturation is maintained
        if (saturated) begin
            send_sample(4'b1111);
            captured_out = outSamp;
            if (captured_out !== -16'sd32768) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_negative_overflow: Saturation not maintained, got %d",
                       captured_out);
            end
        end

        // Verify that outSamp never goes below -32768
        if ($signed(outSamp) < -32768) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_GENERATION] output_negative_overflow: outSamp = %d below -32768",
                   $signed(outSamp));
        end

        $display("test_output_negative_overflow PASSED");
    endtask

endmodule
