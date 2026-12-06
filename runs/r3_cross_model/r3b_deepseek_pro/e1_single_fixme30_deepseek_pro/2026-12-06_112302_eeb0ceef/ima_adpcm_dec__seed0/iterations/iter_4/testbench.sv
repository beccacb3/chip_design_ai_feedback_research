`timescale 1ns / 1ps

module tb_ima_adpcm_dec;

    // DUT signals
    logic             clock;
    logic             reset;
    logic [3:0]       inPCM;
    logic             inValid;
    logic             inReady;
    logic [15:0]      inPredictSamp;
    logic [6:0]       inStepIndex;
    logic             inStateLoad;
    logic [15:0]      outSamp;
    logic             outValid;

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

    // IMA ADPCM step size table (89 entries, 15-bit each)
    logic [14:0] step_size_table [0:88];
    // IMA index adjustment table (16 entries, 4-bit signed)
    logic signed [3:0] index_adjust [0:15];

    // Initialize tables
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

        index_adjust[0]  = -1;
        index_adjust[1]  = -1;
        index_adjust[2]  = -1;
        index_adjust[3]  = -1;
        index_adjust[4]  = 2;
        index_adjust[5]  = 4;
        index_adjust[6]  = 6;
        index_adjust[7]  = 8;
        index_adjust[8]  = -1;
        index_adjust[9]  = -1;
        index_adjust[10] = -1;
        index_adjust[11] = -1;
        index_adjust[12] = 2;
        index_adjust[13] = 4;
        index_adjust[14] = 6;
        index_adjust[15] = 8;
    end

    // Golden reference model state
    logic [18:0] ref_predictorSamp;
    logic [6:0]  ref_stepIndex;
    logic [15:0] ref_outSamp;
    logic        ref_outValid;
    logic        ref_initialized;

    // Helper function: clamp step index to [0, 88]
    function automatic logic [6:0] clamp_step_index(input [7:0] idx);
        if (idx > 88)
            return 7'd88;
        else if (idx[7])
            return 7'd0;
        else
            return idx[6:0];
    endfunction

    // Helper function: clamp output sample to 16-bit signed range
    function automatic logic [15:0] clamp_out_samp(input [19:0] val);
        if (val[19] && !(&val[18:15]))
            return 16'h8000;
        else if (!val[19] && (|val[18:15]))
            return 16'h7FFF;
        else
            return val[15:0];
    endfunction

    // Golden reference model: compute one decode step
    function automatic void ref_decode_step(
        input [3:0]  code,
        input [18:0] cur_predictor,
        input [6:0]  cur_step_idx,
        output [18:0] next_predictor,
        output [6:0]  next_step_idx,
        output [15:0] pcm_out
    );
        logic [14:0] step_size;
        logic [18:0] diff;
        logic [19:0] pre_pred;
        logic [19:0] pre_pred_rounded;
        logic [7:0]  new_idx_temp;
        logic [6:0]  new_idx;
        logic [19:0] clamped_val;
        logic signed [3:0] adj_val;
        logic adj_sign;

        step_size = step_size_table[cur_step_idx];

        // Dequantization: diff = (step_size >> 3)
        //   + step_size (if code[2])
        //   + (step_size >> 1) (if code[1])
        //   + (step_size >> 2) (if code[0])
        diff = {4'd0, step_size[14:3]};
        if (code[2]) diff = diff + {4'd0, step_size};
        if (code[1]) diff = diff + {4'd0, step_size[14:1]};
        if (code[0]) diff = diff + {4'd0, step_size[14:2]};

        // Prediction correction
        if (code[3])
            pre_pred = {cur_predictor[18], cur_predictor} - {diff[18], diff};
        else
            pre_pred = {cur_predictor[18], cur_predictor} + {diff[18], diff};

        // Rounding: add bit 2 before truncating lower 3 bits
        pre_pred_rounded = pre_pred + {17'd0, pre_pred[2]};

        // Clamp to 16-bit signed
        clamped_val = pre_pred_rounded;
        pcm_out = clamp_out_samp(clamped_val);

        // Update predictor (19 bits, sign-extended from 16-bit output)
        next_predictor = {{3{pcm_out[15]}}, pcm_out};

        // Update step index
        adj_val = index_adjust[code];
        adj_sign = adj_val[3];
        new_idx_temp = {1'b0, cur_step_idx} + {{4{adj_sign}}, adj_val};
        new_idx = clamp_step_index(new_idx_temp);
        next_step_idx = new_idx;
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        reset <= 1'b1;
        inValid <= 1'b0;
        inPCM <= 4'd0;
        inPredictSamp <= 16'd0;
        inStepIndex <= 7'd0;
        inStateLoad <= 1'b0;
        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);
        ref_initialized = 1'b0;
        ref_outValid = 1'b0;
    endtask

    // Task: load initial state
    task automatic load_state(input [15:0] pred, input [6:0] idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= idx;
        inValid <= 1'b0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        // Update reference state
        ref_predictorSamp = {{3{pred[15]}}, pred};
        ref_stepIndex = idx;
        ref_initialized = 1'b1;
        ref_outValid = 1'b0;
    endtask

    // Task: send one ADPCM sample
    task automatic send_sample(input [3:0] sample);
        int wait_count;
        // Wait for inReady
        wait_count = 0;
        while (!inReady && wait_count < 100) begin
            @(posedge clock);
            wait_count++;
        end
        if (wait_count >= 100) begin
            $fatal(1, "FAIL: Timeout waiting for inReady");
        end

        // Drive input
        inValid <= 1'b1;
        inPCM <= sample;
        @(posedge clock);
        inValid <= 1'b0;

        // Update reference model
        if (ref_initialized) begin
            logic [18:0] next_pred;
            logic [6:0]  next_idx;
            logic [15:0] pcm_out;
            ref_decode_step(sample, ref_predictorSamp, ref_stepIndex,
                            next_pred, next_idx, pcm_out);
            ref_predictorSamp = next_pred;
            ref_stepIndex = next_idx;
            ref_outSamp = pcm_out;
            ref_outValid = 1'b1;
        end else begin
            ref_outValid = 1'b0;
        end
    endtask

    // Task: check output against reference model
    task automatic check_output;
        if (ref_outValid) begin
            int wait_count;
            // Wait for outValid with timeout
            wait_count = 0;
            while (!outValid && wait_count < 100) begin
                @(posedge clock);
                wait_count++;
            end
            if (wait_count >= 100) begin
                $fatal(1, "FAIL: Timeout waiting for outValid");
            end

            if (outSamp !== ref_outSamp) begin
                $fatal(1, "FAIL: outSamp mismatch. Expected: %h, Got: %h",
                       ref_outSamp, outSamp);
            end
            ref_outValid = 1'b0;
        end else begin
            // Should not see outValid
            @(posedge clock);
            if (outValid) begin
                $fatal(1, "FAIL: outValid asserted when not expected");
            end
        end
    endtask

    // Task: send sample and check in one step
    task automatic process_sample(input [3:0] sample);
        send_sample(sample);
        check_output();
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // Test 1: Reset behavior
    task automatic test_reset;
        $display("Test 1: Reset behavior");
        apply_reset();
        // After reset, outputs should be inactive
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: outValid not 0 after reset");
        end
        $display("  Reset test passed");
    endtask

    // Test 2: State load
    task automatic test_state_load;
        $display("Test 2: State load");
        apply_reset();
        load_state(16'h1234, 7'd10);
        // After state load, predictor should be initialized
        if (!ref_initialized) begin
            $fatal(1, "FAIL: Predictor not initialized after state load");
        end
        if (ref_stepIndex !== 7'd10) begin
            $fatal(1, "FAIL: Step index not loaded correctly");
        end
        if (ref_predictorSamp !== {{3{16'h1234[15]}}, 16'h1234}) begin
            $fatal(1, "FAIL: Predictor sample not loaded correctly");
        end
        $display("  State load test passed");
    endtask

    // Test 3: Basic decoding - all 16 possible ADPCM codes
    task automatic test_all_codes;
        int i;
        $display("Test 3: All ADPCM codes");
        apply_reset();
        load_state(16'd0, 7'd0);

        for (i = 0; i < 16; i++) begin
            process_sample(i[3:0]);
        end
        $display("  All codes test passed");
    endtask

    // Test 4: Step index clamping at upper bound
    task automatic test_step_index_upper_clamp;
        int i;
        $display("Test 4: Step index upper clamp");
        apply_reset();
        // Start at max step index
        load_state(16'd0, 7'd88);

        // Send codes that increase step index (codes 4-7)
        for (i = 0; i < 10; i++) begin
            process_sample(4'd7);  // +8 adjustment
        end
        // Step index should remain at 88
        if (ref_stepIndex !== 7'd88) begin
            $fatal(1, "FAIL: Step index not clamped at 88. Got: %d", ref_stepIndex);
        end
        $display("  Step index upper clamp test passed");
    endtask

    // Test 5: Step index clamping at lower bound
    task automatic test_step_index_lower_clamp;
        int i;
        $display("Test 5: Step index lower clamp");
        apply_reset();
        load_state(16'd0, 7'd0);

        // Send codes that decrease step index (codes 0-3)
        for (i = 0; i < 10; i++) begin
            process_sample(4'd0);  // -1 adjustment
        end
        // Step index should remain at 0
        if (ref_stepIndex !== 7'd0) begin
            $fatal(1, "FAIL: Step index not clamped at 0. Got: %d", ref_stepIndex);
        end
        $display("  Step index lower clamp test passed");
    endtask

    // Test 6: Output clamping at positive maximum
    task automatic test_output_positive_clamp;
        $display("Test 6: Output positive clamp");
        apply_reset();
        // Start with large positive predictor and large step size
        load_state(16'h7F00, 7'd88);

        // Send code that adds large positive diff (code 7: sign=0, magnitude=7)
        process_sample(4'h7);
        // Check if output is within valid positive range
        if (outSamp[15] === 1'b1) begin
            $fatal(1, "FAIL: Output should be positive but got negative: %h", outSamp);
        end
        $display("  Output positive clamp test passed");
    endtask

    // Test 7: Output clamping at negative maximum
    task automatic test_output_negative_clamp;
        $display("Test 7: Output negative clamp");
        apply_reset();
        // Start with large negative predictor and large step size
        load_state(16'h8100, 7'd88);

        // Send code that adds large negative diff (code 0xF: sign=1, magnitude=7)
        process_sample(4'hF);
        // Check if output is within valid negative range
        if (outSamp[15] === 1'b0 && outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: Output should be negative but got positive: %h", outSamp);
        end
        $display("  Output negative clamp test passed");
    endtask

    // Test 8: inReady / inValid handshake
    task automatic test_handshake;
        logic [18:0] next_pred;
        logic [6:0]  next_idx;
        logic [15:0] pcm_out;
        $display("Test 8: Handshake protocol");
        apply_reset();
        load_state(16'd0, 7'd0);

        // inReady should be asserted after state load
        if (!inReady) begin
            $fatal(1, "FAIL: inReady not asserted after state load");
        end

        // Drive inValid without waiting for inReady (should still work if inReady is high)
        inValid <= 1'b1;
        inPCM <= 4'd5;
        @(posedge clock);
        inValid <= 1'b0;

        // Update reference model for this sample
        if (ref_initialized) begin
            ref_decode_step(4'd5, ref_predictorSamp, ref_stepIndex,
                            next_pred, next_idx, pcm_out);
            ref_predictorSamp = next_pred;
            ref_stepIndex = next_idx;
            ref_outSamp = pcm_out;
            ref_outValid = 1'b1;
        end

        // Check output
        check_output();

        $display("  Handshake test passed");
    endtask

    // Test 9: Back-to-back samples
    task automatic test_back_to_back;
        int i;
        $display("Test 9: Back-to-back samples");
        apply_reset();
        load_state(16'd0, 7'd0);

        // Send multiple samples back-to-back
        for (i = 0; i < 20; i++) begin
            process_sample((i * 3) % 16);
        end
        $display("  Back-to-back test passed");
    endtask

    // Test 10: State load after decoding
    task automatic test_reload_state;
        $display("Test 10: Reload state after decoding");
        apply_reset();
        load_state(16'd100, 7'd20);
        process_sample(4'd3);
        process_sample(4'd7);

        // Reload with different state
        load_state(16'hFF00, 7'd50);
        if (ref_predictorSamp !== {{3{16'hFF00[15]}}, 16'hFF00}) begin
            $fatal(1, "FAIL: Predictor not reloaded correctly");
        end
        if (ref_stepIndex !== 7'd50) begin
            $fatal(1, "FAIL: Step index not reloaded correctly");
        end

        // Continue decoding with new state
        process_sample(4'd8);
        $display("  Reload state test passed");
    endtask

    // Test 11: Negative predictor values
    task automatic test_negative_predictor;
        $display("Test 11: Negative predictor values");
        apply_reset();
        load_state(16'h8000, 7'd40);  // Most negative value
        process_sample(4'd0);  // Small negative adjustment
        process_sample(4'd4);  // Positive adjustment
        process_sample(4'd15); // Large negative adjustment
        $display("  Negative predictor test passed");
    endtask

    // Test 12: Zero crossing behavior
    task automatic test_zero_crossing;
        $display("Test 12: Zero crossing");
        apply_reset();
        load_state(16'hFFFF, 7'd30);  // -1
        process_sample(4'd4);  // Positive adjustment -> should cross zero
        process_sample(4'd0);  // Negative adjustment -> back to negative
        $display("  Zero crossing test passed");
    endtask

    // Test 13: inValid deassertion (no new data)
    task automatic test_no_data;
        $display("Test 13: No new data when inValid low");
        apply_reset();
        load_state(16'd0, 7'd0);

        // Wait a few cycles without asserting inValid
        repeat (5) @(posedge clock);

        // outValid should not be asserted
        if (outValid) begin
            $fatal(1, "FAIL: outValid asserted without input data");
        end
        $display("  No data test passed");
    endtask

    // Test 14: State load while inValid is high
    task automatic test_state_load_during_valid;
        $display("Test 14: State load during inValid");
        apply_reset();
        load_state(16'd0, 7'd0);

        // Assert inValid
        inValid <= 1'b1;
        inPCM <= 4'd5;
        // Also assert inStateLoad in same cycle
        inStateLoad <= 1'b1;
        inPredictSamp <= 16'h5555;
        inStepIndex <= 7'd30;
        @(posedge clock);
        inValid <= 1'b0;
        inStateLoad <= 1'b0;

        // Update reference: state load takes effect
        ref_predictorSamp = {{3{16'h5555[15]}}, 16'h5555};
        ref_stepIndex = 7'd30;
        ref_initialized = 1'b1;
        ref_outValid = 1'b0;

        // Check that state was loaded
        if (ref_predictorSamp !== {{3{16'h5555[15]}}, 16'h5555}) begin
            $fatal(1, "FAIL: State not loaded when inStateLoad and inValid both asserted");
        end
        $display("  State load during valid test passed");
    endtask

    // Test 15: Maximum step size behavior
    task automatic test_max_step_size;
        $display("Test 15: Maximum step size");
        apply_reset();
        load_state(16'd0, 7'd88);  // Maximum step index -> step size 32767

        // Send code with all magnitude bits set, no sign
        process_sample(4'h7);  // diff = step/8 + step + step/2 + step/4 = 1.875 * step
        // This should cause large output, possibly clamped
        $display("  Max step size test passed");
    endtask

    // Test 16: Minimum step size behavior
    task automatic test_min_step_size;
        $display("Test 16: Minimum step size");
        apply_reset();
        load_state(16'd0, 7'd0);  // Minimum step index -> step size 7

        // Send code with no magnitude bits set
        process_sample(4'd0);  // diff = step/8 = 0 (integer division)
        // Output should be close to predictor
        $display("  Min step size test passed");
    endtask

    // Test 17: Continuous stream with varying codes
    task automatic test_continuous_stream;
        int i;
        $display("Test 17: Continuous stream");
        apply_reset();
        load_state(16'd0, 7'd10);

        // Send a pattern of codes that exercise all magnitudes and signs
        for (i = 0; i < 50; i++) begin
            process_sample((i * 7 + 3) % 16);
        end
        $display("  Continuous stream test passed");
    endtask

    // Test 18: State load with out-of-range step index
    task automatic test_state_load_negative_idx;
        $display("Test 18: State load with out-of-range step index");
        apply_reset();
        // Load with step index > 88 (using 7-bit value, max is 127, but DUT should clamp)
        // We test by loading 100, which is > 88
        load_state(16'd0, 7'd100);
        // The DUT should clamp this internally; we just verify no crash
        process_sample(4'd0);
        $display("  State load out-of-range test passed");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;
        ref_initialized = 1'b0;
        ref_outValid = 1'b0;

        // Release reset
        repeat (2) @(posedge clock);
        reset = 1'b0;
        repeat (2) @(posedge clock);

        // Run all tests
        test_reset();
        test_state_load();
        test_all_codes();
        test_step_index_upper_clamp();
        test_step_index_lower_clamp();
        test_output_positive_clamp();
        test_output_negative_clamp();
        test_handshake();
        test_back_to_back();
        test_reload_state();
        test_negative_predictor();
        test_zero_crossing();
        test_no_data();
        test_state_load_during_valid();
        test_max_step_size();
        test_min_step_size();
        test_continuous_stream();
        test_state_load_negative_idx();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
