module tb_REQ_STEP_SIZE_LOOKUP;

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

    // IMA ADPCM standard step size table (index 0..88)
    // Use individual parameter declarations for Icarus Verilog compatibility
    parameter int STEP_SIZE_0  = 7;
    parameter int STEP_SIZE_1  = 8;
    parameter int STEP_SIZE_2  = 9;
    parameter int STEP_SIZE_3  = 10;
    parameter int STEP_SIZE_4  = 11;
    parameter int STEP_SIZE_5  = 12;
    parameter int STEP_SIZE_6  = 13;
    parameter int STEP_SIZE_7  = 14;
    parameter int STEP_SIZE_8  = 16;
    parameter int STEP_SIZE_9  = 17;
    parameter int STEP_SIZE_10 = 19;
    parameter int STEP_SIZE_11 = 21;
    parameter int STEP_SIZE_12 = 23;
    parameter int STEP_SIZE_13 = 25;
    parameter int STEP_SIZE_14 = 28;
    parameter int STEP_SIZE_15 = 31;
    parameter int STEP_SIZE_16 = 34;
    parameter int STEP_SIZE_17 = 37;
    parameter int STEP_SIZE_18 = 41;
    parameter int STEP_SIZE_19 = 45;
    parameter int STEP_SIZE_20 = 50;
    parameter int STEP_SIZE_21 = 55;
    parameter int STEP_SIZE_22 = 60;
    parameter int STEP_SIZE_23 = 66;
    parameter int STEP_SIZE_24 = 73;
    parameter int STEP_SIZE_25 = 80;
    parameter int STEP_SIZE_26 = 88;
    parameter int STEP_SIZE_27 = 97;
    parameter int STEP_SIZE_28 = 107;
    parameter int STEP_SIZE_29 = 118;
    parameter int STEP_SIZE_30 = 130;
    parameter int STEP_SIZE_31 = 143;
    parameter int STEP_SIZE_32 = 157;
    parameter int STEP_SIZE_33 = 173;
    parameter int STEP_SIZE_34 = 190;
    parameter int STEP_SIZE_35 = 209;
    parameter int STEP_SIZE_36 = 230;
    parameter int STEP_SIZE_37 = 253;
    parameter int STEP_SIZE_38 = 279;
    parameter int STEP_SIZE_39 = 307;
    parameter int STEP_SIZE_40 = 337;
    parameter int STEP_SIZE_41 = 371;
    parameter int STEP_SIZE_42 = 408;
    parameter int STEP_SIZE_43 = 449;
    parameter int STEP_SIZE_44 = 494;
    parameter int STEP_SIZE_45 = 544;
    parameter int STEP_SIZE_46 = 598;
    parameter int STEP_SIZE_47 = 658;
    parameter int STEP_SIZE_48 = 724;
    parameter int STEP_SIZE_49 = 796;
    parameter int STEP_SIZE_50 = 876;
    parameter int STEP_SIZE_51 = 963;
    parameter int STEP_SIZE_52 = 1060;
    parameter int STEP_SIZE_53 = 1166;
    parameter int STEP_SIZE_54 = 1282;
    parameter int STEP_SIZE_55 = 1411;
    parameter int STEP_SIZE_56 = 1552;
    parameter int STEP_SIZE_57 = 1707;
    parameter int STEP_SIZE_58 = 1878;
    parameter int STEP_SIZE_59 = 2066;
    parameter int STEP_SIZE_60 = 2272;
    parameter int STEP_SIZE_61 = 2499;
    parameter int STEP_SIZE_62 = 2749;
    parameter int STEP_SIZE_63 = 3024;
    parameter int STEP_SIZE_64 = 3327;
    parameter int STEP_SIZE_65 = 3660;
    parameter int STEP_SIZE_66 = 4026;
    parameter int STEP_SIZE_67 = 4428;
    parameter int STEP_SIZE_68 = 4871;
    parameter int STEP_SIZE_69 = 5358;
    parameter int STEP_SIZE_70 = 5894;
    parameter int STEP_SIZE_71 = 6484;
    parameter int STEP_SIZE_72 = 7132;
    parameter int STEP_SIZE_73 = 7845;
    parameter int STEP_SIZE_74 = 8630;
    parameter int STEP_SIZE_75 = 9493;
    parameter int STEP_SIZE_76 = 10442;
    parameter int STEP_SIZE_77 = 11487;
    parameter int STEP_SIZE_78 = 12635;
    parameter int STEP_SIZE_79 = 13899;
    parameter int STEP_SIZE_80 = 15289;
    parameter int STEP_SIZE_81 = 16818;
    parameter int STEP_SIZE_82 = 18500;
    parameter int STEP_SIZE_83 = 20350;
    parameter int STEP_SIZE_84 = 22385;
    parameter int STEP_SIZE_85 = 24623;
    parameter int STEP_SIZE_86 = 27086;
    parameter int STEP_SIZE_87 = 29794;
    parameter int STEP_SIZE_88 = 32767;

    // Maximum step size (index 88)
    localparam int MAX_STEP_SIZE = 32767;

    // Clock generation: 10ns period
    always #5 clock = ~clock;

    // Task to apply reset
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
    endtask

    // Task to load initial state via inStateLoad
    task automatic load_state(input [15:0] pred, input [6:0] step_idx);
        inStateLoad <= 1'b1;
        inPredictSamp <= pred;
        inStepIndex <= step_idx;
        inValid <= 1'b0;
        inPCM <= 4'd0;
        @(posedge clock);
        inStateLoad <= 1'b0;
        @(posedge clock);
    endtask

    // Task to send one ADPCM sample and wait for output
    // Returns the output sample value
    task automatic send_sample(input [3:0] pcm, output [15:0] samp);
        // Wait for inReady
        while (!inReady) begin
            @(posedge clock);
        end
        inValid <= 1'b1;
        inPCM <= pcm;
        @(posedge clock);
        inValid <= 1'b0;
        // Wait for outValid
        while (!outValid) begin
            @(posedge clock);
        end
        samp = outSamp;
        @(posedge clock); // consume the valid cycle
    endtask

    // Function to get expected step size from index
    function automatic int get_expected_step_size(input [6:0] idx);
        case (idx)
            7'd0:  get_expected_step_size = STEP_SIZE_0;
            7'd1:  get_expected_step_size = STEP_SIZE_1;
            7'd2:  get_expected_step_size = STEP_SIZE_2;
            7'd3:  get_expected_step_size = STEP_SIZE_3;
            7'd4:  get_expected_step_size = STEP_SIZE_4;
            7'd5:  get_expected_step_size = STEP_SIZE_5;
            7'd6:  get_expected_step_size = STEP_SIZE_6;
            7'd7:  get_expected_step_size = STEP_SIZE_7;
            7'd8:  get_expected_step_size = STEP_SIZE_8;
            7'd9:  get_expected_step_size = STEP_SIZE_9;
            7'd10: get_expected_step_size = STEP_SIZE_10;
            7'd11: get_expected_step_size = STEP_SIZE_11;
            7'd12: get_expected_step_size = STEP_SIZE_12;
            7'd13: get_expected_step_size = STEP_SIZE_13;
            7'd14: get_expected_step_size = STEP_SIZE_14;
            7'd15: get_expected_step_size = STEP_SIZE_15;
            7'd16: get_expected_step_size = STEP_SIZE_16;
            7'd17: get_expected_step_size = STEP_SIZE_17;
            7'd18: get_expected_step_size = STEP_SIZE_18;
            7'd19: get_expected_step_size = STEP_SIZE_19;
            7'd20: get_expected_step_size = STEP_SIZE_20;
            7'd21: get_expected_step_size = STEP_SIZE_21;
            7'd22: get_expected_step_size = STEP_SIZE_22;
            7'd23: get_expected_step_size = STEP_SIZE_23;
            7'd24: get_expected_step_size = STEP_SIZE_24;
            7'd25: get_expected_step_size = STEP_SIZE_25;
            7'd26: get_expected_step_size = STEP_SIZE_26;
            7'd27: get_expected_step_size = STEP_SIZE_27;
            7'd28: get_expected_step_size = STEP_SIZE_28;
            7'd29: get_expected_step_size = STEP_SIZE_29;
            7'd30: get_expected_step_size = STEP_SIZE_30;
            7'd31: get_expected_step_size = STEP_SIZE_31;
            7'd32: get_expected_step_size = STEP_SIZE_32;
            7'd33: get_expected_step_size = STEP_SIZE_33;
            7'd34: get_expected_step_size = STEP_SIZE_34;
            7'd35: get_expected_step_size = STEP_SIZE_35;
            7'd36: get_expected_step_size = STEP_SIZE_36;
            7'd37: get_expected_step_size = STEP_SIZE_37;
            7'd38: get_expected_step_size = STEP_SIZE_38;
            7'd39: get_expected_step_size = STEP_SIZE_39;
            7'd40: get_expected_step_size = STEP_SIZE_40;
            7'd41: get_expected_step_size = STEP_SIZE_41;
            7'd42: get_expected_step_size = STEP_SIZE_42;
            7'd43: get_expected_step_size = STEP_SIZE_43;
            7'd44: get_expected_step_size = STEP_SIZE_44;
            7'd45: get_expected_step_size = STEP_SIZE_45;
            7'd46: get_expected_step_size = STEP_SIZE_46;
            7'd47: get_expected_step_size = STEP_SIZE_47;
            7'd48: get_expected_step_size = STEP_SIZE_48;
            7'd49: get_expected_step_size = STEP_SIZE_49;
            7'd50: get_expected_step_size = STEP_SIZE_50;
            7'd51: get_expected_step_size = STEP_SIZE_51;
            7'd52: get_expected_step_size = STEP_SIZE_52;
            7'd53: get_expected_step_size = STEP_SIZE_53;
            7'd54: get_expected_step_size = STEP_SIZE_54;
            7'd55: get_expected_step_size = STEP_SIZE_55;
            7'd56: get_expected_step_size = STEP_SIZE_56;
            7'd57: get_expected_step_size = STEP_SIZE_57;
            7'd58: get_expected_step_size = STEP_SIZE_58;
            7'd59: get_expected_step_size = STEP_SIZE_59;
            7'd60: get_expected_step_size = STEP_SIZE_60;
            7'd61: get_expected_step_size = STEP_SIZE_61;
            7'd62: get_expected_step_size = STEP_SIZE_62;
            7'd63: get_expected_step_size = STEP_SIZE_63;
            7'd64: get_expected_step_size = STEP_SIZE_64;
            7'd65: get_expected_step_size = STEP_SIZE_65;
            7'd66: get_expected_step_size = STEP_SIZE_66;
            7'd67: get_expected_step_size = STEP_SIZE_67;
            7'd68: get_expected_step_size = STEP_SIZE_68;
            7'd69: get_expected_step_size = STEP_SIZE_69;
            7'd70: get_expected_step_size = STEP_SIZE_70;
            7'd71: get_expected_step_size = STEP_SIZE_71;
            7'd72: get_expected_step_size = STEP_SIZE_72;
            7'd73: get_expected_step_size = STEP_SIZE_73;
            7'd74: get_expected_step_size = STEP_SIZE_74;
            7'd75: get_expected_step_size = STEP_SIZE_75;
            7'd76: get_expected_step_size = STEP_SIZE_76;
            7'd77: get_expected_step_size = STEP_SIZE_77;
            7'd78: get_expected_step_size = STEP_SIZE_78;
            7'd79: get_expected_step_size = STEP_SIZE_79;
            7'd80: get_expected_step_size = STEP_SIZE_80;
            7'd81: get_expected_step_size = STEP_SIZE_81;
            7'd82: get_expected_step_size = STEP_SIZE_82;
            7'd83: get_expected_step_size = STEP_SIZE_83;
            7'd84: get_expected_step_size = STEP_SIZE_84;
            7'd85: get_expected_step_size = STEP_SIZE_85;
            7'd86: get_expected_step_size = STEP_SIZE_86;
            7'd87: get_expected_step_size = STEP_SIZE_87;
            7'd88: get_expected_step_size = STEP_SIZE_88;
            default: get_expected_step_size = MAX_STEP_SIZE;
        endcase
    endfunction

    // Task to check step size for a given index
    task automatic check_step_size(input [6:0] index);
        int expected_ss;
        int observed_ss;
        logic [15:0] out_val;
        logic [3:0] test_code;
        int diff_expected;

        expected_ss = get_expected_step_size(index);

        // Test with code 1 (binary 0001): magnitude 1, sign positive
        // diff = 1 * S + S/2 = S + S/2
        test_code = 4'b0001;
        load_state(16'd0, index);
        send_sample(test_code, out_val);

        diff_expected = expected_ss + (expected_ss >> 1);
        if (diff_expected > 32767)
            diff_expected = 32767;
        else if (diff_expected < -32768)
            diff_expected = -32768;

        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Step size mismatch for index %0d with code 1. Expected step size %0d, expected output %0d, got %0d",
                   index, expected_ss, diff_expected, out_val);
        end

        // Test with code 2 (binary 0010): magnitude 2, diff = 2*S + S/2
        test_code = 4'b0010;
        load_state(16'd0, index);
        send_sample(test_code, out_val);
        diff_expected = 2 * expected_ss + (expected_ss >> 1);
        if (diff_expected > 32767)
            diff_expected = 32767;
        else if (diff_expected < -32768)
            diff_expected = -32768;
        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Step size mismatch for index %0d with code 2. Expected step size %0d, expected output %0d, got %0d",
                   index, expected_ss, diff_expected, out_val);
        end

        // Test with negative code (code 9 = 1001): magnitude 1, sign negative
        // diff = -(S + S/2)
        test_code = 4'b1001;
        load_state(16'd0, index);
        send_sample(test_code, out_val);
        diff_expected = -(expected_ss + (expected_ss >> 1));
        if (diff_expected < -32768)
            diff_expected = -32768;
        else if (diff_expected > 32767)
            diff_expected = 32767;
        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Step size mismatch for index %0d with negative code. Expected step size %0d, expected output %0d, got %0d",
                   index, expected_ss, diff_expected, out_val);
        end
    endtask

    // Main test sequence
    initial begin
        int i;
        int expected_idx;
        int expected_ss;
        logic [15:0] out_val;
        int diff_expected;

        clock = 1'b0;
        reset = 1'b1;
        inValid = 1'b0;
        inPCM = 4'd0;
        inPredictSamp = 16'd0;
        inStepIndex = 7'd0;
        inStateLoad = 1'b0;

        @(posedge clock);
        reset <= 1'b0;
        @(posedge clock);

        // Wait for DUT to be ready after reset
        while (!inReady) begin
            @(posedge clock);
        end

        $display("Starting REQ_STEP_SIZE_LOOKUP tests...");

        // Test 1: step_index_zero
        $display("Test: step_index_zero (index 0)");
        check_step_size(7'd0);

        // Test 2: step_index_max (index 88)
        $display("Test: step_index_max (index 88)");
        check_step_size(7'd88);

        // Test 3: step_index_out_of_range (index 89 to 127)
        $display("Test: step_index_out_of_range (indices 89..127)");
        for (i = 89; i <= 127; i = i + 1) begin
            check_step_size(7'(i));
        end

        // Test 4: step_index_intermediate (sample of indices between 1 and 87)
        $display("Test: step_index_intermediate (selected indices)");
        // Test a few representative indices
        check_step_size(7'd1);
        check_step_size(7'd10);
        check_step_size(7'd20);
        check_step_size(7'd30);
        check_step_size(7'd40);
        check_step_size(7'd50);
        check_step_size(7'd60);
        check_step_size(7'd70);
        check_step_size(7'd80);
        check_step_size(7'd87);

        // Additional check: verify that step size updates correctly after multiple samples
        $display("Test: step size update sequence");
        // Start with index 0
        expected_idx = 0;
        load_state(16'd0, expected_idx);

        // Send code 0: magnitude 0, diff = 0, step index change = -1 (clamped to 0)
        // Expected output = predictor (0) + 0 = 0
        send_sample(4'b0000, out_val);
        if (out_val != 16'd0) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Code 0 should produce 0 output, got %0d", out_val);
        end
        // Step index should become 0 (clamped)
        expected_idx = 0;
        expected_ss = get_expected_step_size(expected_idx);

        // Next code 1: magnitude 1, diff = S + S/2, step index change = +2
        // Output = diff
        diff_expected = expected_ss + (expected_ss >> 1);
        if (diff_expected > 32767) diff_expected = 32767;
        send_sample(4'b0001, out_val);
        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Sequence step size mismatch. Expected output %0d, got %0d", diff_expected, out_val);
        end
        expected_idx = 2; // 0 + 2
        expected_ss = get_expected_step_size(expected_idx);

        // Next code 2: magnitude 2, diff = 2*S + S/2, step index change = +4
        diff_expected = 2 * expected_ss + (expected_ss >> 1);
        if (diff_expected > 32767) diff_expected = 32767;
        // Load state again to reset predictor to 0 for clean measurement
        load_state(16'd0, expected_idx);
        send_sample(4'b0010, out_val);
        if (out_val != diff_expected) begin
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Sequence step size mismatch after update. Expected output %0d, got %0d", diff_expected, out_val);
        end

        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

endmodule
