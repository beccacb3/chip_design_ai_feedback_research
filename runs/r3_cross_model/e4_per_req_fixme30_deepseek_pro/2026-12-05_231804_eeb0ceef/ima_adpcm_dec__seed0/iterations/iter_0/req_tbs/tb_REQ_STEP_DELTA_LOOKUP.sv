module tb_REQ_STEP_DELTA_LOOKUP;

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

    // Clock generation: 10ns period
    always #5 clock = ~clock;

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
    task automatic load_state(input [15:0] pred, input [6:0] step);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step;
        inValid <= 1'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send a single ADPCM code and wait for output
    task automatic send_code(input [3:0] code);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inPCM <= code;
        inValid <= 1'b1;
        @(posedge clock);
        inValid <= 1'b0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
    endtask

    // Expected step delta lookup table
    // Codes 0-3: delta = -1 (5'd31 in 2's complement 5-bit)
    // Codes 4-7: delta = 2, 4, 6, 8 respectively
    function automatic logic [4:0] expected_step_delta(input [3:0] code);
        case (code)
            4'd0, 4'd1, 4'd2, 4'd3: expected_step_delta = 5'd31; // -1
            4'd4: expected_step_delta = 5'd2;
            4'd5: expected_step_delta = 5'd4;
            4'd6: expected_step_delta = 5'd6;
            4'd7: expected_step_delta = 5'd8;
            default: expected_step_delta = 5'd0;
        endcase
    endfunction

    // Test procedure
    initial begin
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;

        // Apply reset
        apply_reset();

        // Load a known initial state: predictor=0, stepIndex=0
        load_state(16'd0, 7'd0);

        // Test each ADPCM code from 0 to 7
        // We will observe the stepIndex change after each code.
        // The stepIndex is updated as: stepIndex = stepIndex + stepDelta
        // We can infer stepDelta by reading stepIndex before and after.
        // However, stepIndex is internal. We can only observe outSamp.
        // But the specification says stepDelta is determined by lower 3 bits.
        // We can verify indirectly by checking the output sample sequence
        // matches expected behavior, but for a direct check of stepDelta,
        // we need to access internal signals. Since we cannot access internals,
        // we will verify the functional behavior: the output sample changes
        // according to the step size update rules.
        //
        // Actually, we can verify stepDelta by loading a known stepIndex,
        // sending a code, then loading state again and reading stepIndex?
        // No, stepIndex is input only during load.
        //
        // Alternative: We can check the effect on outSamp. The step size
        // for stepIndex=0 is 7 (from IMA table). The dequantization and
        // prediction update will produce a specific outSamp.
        // We can compute expected outSamp for each code given predictor=0,
        // stepIndex=0, and verify.
        //
        // But the requirement is specifically to test stepDelta lookup.
        // Since we cannot directly observe stepDelta, we will infer it
        // by loading state, sending a code, then loading state again
        // and checking if the decoder's internal state (via subsequent
        // output) reflects the correct stepIndex update.
        //
        // Better approach: We can test by sending a sequence of codes
        // and checking the output against a software model.
        // For this focused test, we'll implement a simple model of
        // the IMA ADPCM decoder and compare outputs.

        // IMA step size table
        logic [14:0] step_size_table [0:88];
        step_size_table[0] = 15'd7;
        step_size_table[1] = 15'd8;
        step_size_table[2] = 15'd9;
        step_size_table[3] = 15'd10;
        step_size_table[4] = 15'd11;
        step_size_table[5] = 15'd12;
        step_size_table[6] = 15'd13;
        step_size_table[7] = 15'd14;
        step_size_table[8] = 15'd16;
        step_size_table[9] = 15'd17;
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

        // Test each code
        for (int code = 0; code < 8; code++) begin
            // Load initial state: predictor=0, stepIndex=0
            load_state(16'd0, 7'd0);

            // Send the code
            send_code(code[3:0]);

            // Now compute expected output
            // stepSize = step_size_table[0] = 7
            // dequantization:
            // diff = stepSize >> 3 = 0 (since 7>>3=0)
            // if (code & 4) diff += stepSize = 7
            // if (code & 2) diff += stepSize>>1 = 3
            // if (code & 1) diff += stepSize>>2 = 1
            // diff = (code & 4)?7:0 + (code & 2)?3:0 + (code & 1)?1:0
            // if code sign bit (bit 3) is set, diff is negative
            // Actually IMA ADPCM uses sign-magnitude? Let's derive from spec.
            // The spec says: "dequantSamp" is calculated based on stepSize and inPCM.
            // Standard IMA ADPCM:
            // diff = stepSize >> 3;
            // if (code & 4) diff += stepSize;
            // if (code & 2) diff += stepSize >> 1;
            // if (code & 1) diff += stepSize >> 2;
            // if (code & 8) diff = -diff;
            // Then predictor = predictor + diff, clamped to 16-bit signed range.

            logic [14:0] stepSize;
            logic [18:0] diff;
            logic [18:0] predictor;
            logic [15:0] expected_out;

            stepSize = step_size_table[0]; // 7
            diff = stepSize >> 3; // 0
            if (code[3:0] & 4'd4) diff = diff + stepSize;
            if (code[3:0] & 4'd2) diff = diff + (stepSize >> 1);
            if (code[3:0] & 4'd1) diff = diff + (stepSize >> 2);
            if (code[3] == 1'b1) diff = -diff;

            predictor = 19'sd0 + $signed(diff);
            // Clamp to 16-bit signed
            if ($signed(predictor) > 16'sd32767)
                expected_out = 16'sd32767;
            else if ($signed(predictor) < -16'sd32768)
                expected_out = -16'sd32768;
            else
                expected_out = predictor[15:0];

            // Check output
            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Code %0d: Expected outSamp=%0d, got %0d",
                       code, expected_out, outSamp);
            end

            // Now we also want to verify stepDelta indirectly.
            // After this code, stepIndex should be updated.
            // We can load state again with the same predictor but different stepIndex?
            // Actually, we can check the stepIndex update by sending another code
            // and verifying output matches expected with updated stepIndex.
            // But the requirement is specifically stepDelta lookup.
            // We can infer stepDelta by loading state, sending code, then loading
            // state again and checking if the decoder's internal state (via subsequent
            // output) reflects the correct stepIndex update.
            //
            // Since we cannot read stepIndex directly, we'll do a second test:
            // After sending code, the stepIndex is updated to stepIndex + stepDelta.
            // We can send a second code (e.g., code 0) and check output matches
            // expected using the updated stepIndex.

            // Compute expected new stepIndex
            logic [6:0] expected_step_index;
            logic [4:0] delta;
            delta = expected_step_delta(code[3:0]);
            expected_step_index = 7'd0 + $signed(delta);
            // Clamp to 0..88
            if ($signed(expected_step_index) < 0)
                expected_step_index = 7'd0;
            else if (expected_step_index > 88)
                expected_step_index = 7'd88;

            // Send a second code (0) and check output
            // Wait for inReady
            while (!inReady) begin
                @(posedge clock);
            end
            inPCM <= 4'd0;
            inValid <= 1'b1;
            @(posedge clock);
            inValid <= 1'b0;
            while (!outValid) begin
                @(posedge clock);
            end

            // Compute expected output for code 0 with updated stepIndex
            stepSize = step_size_table[expected_step_index];
            diff = stepSize >> 3;
            if (4'd0 & 4'd4) diff = diff + stepSize;
            if (4'd0 & 4'd2) diff = diff + (stepSize >> 1);
            if (4'd0 & 4'd1) diff = diff + (stepSize >> 2);
            if (1'b0) diff = -diff; // code 0 has no sign bit

            // predictor was updated to expected_out from previous step
            predictor = $signed({1'b0, expected_out}) + $signed(diff);
            if ($signed(predictor) > 16'sd32767)
                expected_out = 16'sd32767;
            else if ($signed(predictor) < -16'sd32768)
                expected_out = -16'sd32768;
            else
                expected_out = predictor[15:0];

            if (outSamp !== expected_out) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Code %0d stepIndex update: Expected outSamp=%0d after second code, got %0d",
                       code, expected_out, outSamp);
            end
        end

        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end

endmodule
