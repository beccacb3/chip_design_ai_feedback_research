`timescale 1ns/1ps

module ima_adpcm_dec_tb;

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

    integer checks = 0;

    // Independent IMA ADPCM reference model.
    reg  [14:0] step_table [0:88];
    reg  [18:0] ref_pred;
    reg         ref_pred_valid;
    reg  [15:0] ref_out_samp;
    reg         ref_out_valid;
    reg  [6:0]  ref_step_idx;
    reg  [14:0] ref_step_size;

    ima_adpcm_dec dut (
        .clock         (clock),
        .reset         (reset),
        .inPCM         (inPCM),
        .inValid       (inValid),
        .inReady       (inReady),
        .inPredictSamp (inPredictSamp),
        .inStepIndex   (inStepIndex),
        .inStateLoad   (inStateLoad),
        .outSamp       (outSamp),
        .outValid      (outValid)
    );

    initial clock = 1'b0;
    always #5 clock = ~clock;

    task init_step_table;
        begin
            step_table[0]  = 7;     step_table[1]  = 8;     step_table[2]  = 9;     step_table[3]  = 10;
            step_table[4]  = 11;    step_table[5]  = 12;    step_table[6]  = 13;    step_table[7]  = 14;
            step_table[8]  = 16;    step_table[9]  = 17;    step_table[10] = 19;    step_table[11] = 21;
            step_table[12] = 23;    step_table[13] = 25;    step_table[14] = 28;    step_table[15] = 31;
            step_table[16] = 34;    step_table[17] = 37;    step_table[18] = 41;    step_table[19] = 45;
            step_table[20] = 50;    step_table[21] = 55;    step_table[22] = 60;    step_table[23] = 66;
            step_table[24] = 73;    step_table[25] = 80;    step_table[26] = 88;    step_table[27] = 97;
            step_table[28] = 107;   step_table[29] = 118;   step_table[30] = 130;   step_table[31] = 143;
            step_table[32] = 157;   step_table[33] = 173;   step_table[34] = 190;   step_table[35] = 209;
            step_table[36] = 230;   step_table[37] = 253;   step_table[38] = 279;   step_table[39] = 307;
            step_table[40] = 337;   step_table[41] = 371;   step_table[42] = 408;   step_table[43] = 449;
            step_table[44] = 494;   step_table[45] = 544;   step_table[46] = 598;   step_table[47] = 658;
            step_table[48] = 724;   step_table[49] = 796;   step_table[50] = 876;   step_table[51] = 963;
            step_table[52] = 1060;  step_table[53] = 1166;  step_table[54] = 1282;  step_table[55] = 1411;
            step_table[56] = 1552;  step_table[57] = 1707;  step_table[58] = 1878;  step_table[59] = 2066;
            step_table[60] = 2272;  step_table[61] = 2499;  step_table[62] = 2749;  step_table[63] = 3024;
            step_table[64] = 3327;  step_table[65] = 3660;  step_table[66] = 4026;  step_table[67] = 4428;
            step_table[68] = 4871;  step_table[69] = 5358;  step_table[70] = 5894;  step_table[71] = 6484;
            step_table[72] = 7132;  step_table[73] = 7845;  step_table[74] = 8630;  step_table[75] = 9493;
            step_table[76] = 10442; step_table[77] = 11487; step_table[78] = 12635; step_table[79] = 13899;
            step_table[80] = 15289; step_table[81] = 16818; step_table[82] = 18500; step_table[83] = 20350;
            step_table[84] = 22385; step_table[85] = 24623; step_table[86] = 27086; step_table[87] = 29794;
            step_table[88] = 32767;
        end
    endtask

    task step;
        input        rst_i;
        input        load_i;
        input        val_i;
        input [3:0]  pcm_i;
        input [15:0] pred_i;
        input [6:0]  idx_i;

        reg [18:0] dequant;
        reg [19:0] pre_pred;
        reg [16:0] pre_out;
        reg [4:0]  sdelta;
        reg [7:0]  pre_idx;
        reg [18:0] n_pred;
        reg        n_pred_valid;
        reg [15:0] n_out_samp;
        reg        n_out_valid;
        reg [6:0]  n_step_idx;
        reg [14:0] n_step_size;
        begin
            @(negedge clock);
            reset         = rst_i;
            inStateLoad   = load_i;
            inValid       = val_i;
            inPCM         = pcm_i;
            inPredictSamp = pred_i;
            inStepIndex   = idx_i;

            if (rst_i) begin
                ref_pred       = 19'b0;
                ref_pred_valid = 1'b0;
                ref_out_samp   = 16'b0;
                ref_out_valid  = 1'b0;
                ref_step_idx   = 7'b0;
            end

            @(posedge clock);
            dequant = (pcm_i[2] ? {1'b0, ref_step_size, 3'b0} : 19'b0)
                    + (pcm_i[1] ? {2'b0, ref_step_size, 2'b0} : 19'b0)
                    + (pcm_i[0] ? {3'b0, ref_step_size, 1'b0} : 19'b0)
                    + {4'b0, ref_step_size};

            pre_pred = pcm_i[3] ? ({ref_pred[18], ref_pred} - {1'b0, dequant})
                                : ({ref_pred[18], ref_pred} + {1'b0, dequant});

            pre_out = {ref_pred[18], ref_pred[18:3]} + ref_pred[2];

            case (pcm_i[2:0])
                3'd0, 3'd1, 3'd2, 3'd3: sdelta = 5'd31;
                3'd4: sdelta = 5'd2;
                3'd5: sdelta = 5'd4;
                3'd6: sdelta = 5'd6;
                3'd7: sdelta = 5'd8;
            endcase
            pre_idx = {1'b0, ref_step_idx} + {{3{sdelta[4]}}, sdelta};

            // StepSize lookup uses pre-edge stepIndex.
            n_step_size = (ref_step_idx <= 7'd88) ? step_table[ref_step_idx] : 15'd32767;

            if (rst_i) begin
                n_pred       = 19'b0;
                n_pred_valid = 1'b0;
                n_out_samp   = 16'b0;
                n_out_valid  = 1'b0;
                n_step_idx   = 7'b0;
            end else begin
                if (load_i) begin
                    n_pred       = {pred_i, 3'b0};
                    n_pred_valid = 1'b0;
                    n_step_idx   = idx_i;
                end else if (val_i) begin
                    if (pre_pred[19] && !pre_pred[18])
                        n_pred = {1'b1, 18'b0};
                    else if (!pre_pred[19] && pre_pred[18])
                        n_pred = {1'b0, {18{1'b1}}};
                    else
                        n_pred = pre_pred[18:0];
                    n_pred_valid = 1'b1;

                    if (pre_idx[7])
                        n_step_idx = 7'd0;
                    else if (pre_idx[6:0] > 7'd88)
                        n_step_idx = 7'd88;
                    else
                        n_step_idx = pre_idx[6:0];
                end else begin
                    n_pred       = ref_pred;
                    n_pred_valid = 1'b0;
                    n_step_idx   = ref_step_idx;
                end

                if (ref_pred_valid) begin
                    if (!pre_out[16] && pre_out[15])
                        n_out_samp = {1'b0, {15{1'b1}}};
                    else if (pre_out[16] && !pre_out[15])
                        n_out_samp = {1'b1, 15'b0};
                    else
                        n_out_samp = pre_out[15:0];
                    n_out_valid = 1'b1;
                end else begin
                    n_out_samp  = ref_out_samp;
                    n_out_valid = 1'b0;
                end
            end

            #1;
            ref_pred       = n_pred;
            ref_pred_valid = n_pred_valid;
            ref_out_samp   = n_out_samp;
            ref_out_valid  = n_out_valid;
            ref_step_idx   = n_step_idx;
            ref_step_size  = n_step_size;

            if (inReady !== ~ref_pred_valid)
                $fatal(1, "FAIL: inReady expected=%b actual=%b", ~ref_pred_valid, inReady);
            if (outValid !== ref_out_valid)
                $fatal(1, "FAIL: outValid expected=%b actual=%b", ref_out_valid, outValid);
            if (outSamp !== ref_out_samp)
                $fatal(1, "FAIL: outSamp expected=%h actual=%h", ref_out_samp, outSamp);

            checks = checks + 1;
        end
    endtask

    integer k;

    initial begin
        init_step_table();
        reset         = 1'b1;
        inStateLoad   = 1'b0;
        inValid       = 1'b0;
        inPCM         = 4'h0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'd0;
        ref_pred      = 19'b0;
        ref_pred_valid= 1'b0;
        ref_out_samp  = 16'b0;
        ref_out_valid = 1'b0;
        ref_step_idx  = 7'd0;
        ref_step_size = 15'd7;

        // 1. Reset initialization (2 cycles so stepSize latches table[0]=7).
        step(1, 0, 0, 4'h0, 16'h0000, 7'd0);
        step(1, 0, 0, 4'h0, 16'h0000, 7'd0);
        step(0, 0, 0, 4'h0, 16'h0000, 7'd0);

        // 2. Step index underflow at 0 (inPCM=0 -> delta=-1 -> clamps to 0).
        step(0, 0, 1, 4'b0000, 16'h0000, 7'd0);
        step(0, 0, 0, 4'b0000, 16'h0000, 7'd0);

        // 3. State load with zero, positive, negative predictors & priority over inValid.
        step(0, 1, 0, 4'h0, 16'h0000, 7'd0);  // load_zero_predictor
        step(0, 1, 1, 4'h7, 16'h0200, 7'd40); // load_positive_predictor + load_priority_over_valid + intermediate
        step(0, 0, 0, 4'h0, 16'h0000, 7'd0);  // wait 1 cycle for stepSize[40] to latch

        // 4. Exercise all 8 magnitude codes (0..7) with both positive and negative signs.
        for (k = 0; k < 8; k = k + 1) begin
            step(0, 0, 1, {1'b0, k[2:0]}, 16'h0000, 7'd0); // add
            step(0, 0, 0, 4'h0,           16'h0000, 7'd0); // observe outValid
            step(0, 0, 1, {1'b1, k[2:0]}, 16'h0000, 7'd0); // subtract
            step(0, 0, 0, 4'h0,           16'h0000, 7'd0); // observe outValid
        end

        // 5. Positive predictor overflow + positive output rounding overflow + step index overflow.
        step(0, 1, 0, 4'h0, 16'h7F00, 7'd88); // step_index_max
        step(0, 0, 0, 4'h0, 16'h0000, 7'd0);  // latch stepSize[88] = 32767
        step(0, 0, 1, 4'b0111, 16'h0000, 7'd0); // positive overflow -> pred=0x3FFFF, stepIdx clamps to 88
        step(0, 0, 0, 4'h0,    16'h0000, 7'd0); // preOutSamp = 0x07FFF + 1 = 0x08000 -> output_positive_overflow

        // 6. Negative predictor overflow + load_negative_predictor.
        step(0, 1, 0, 4'h0, 16'h8000, 7'd88);
        step(0, 0, 0, 4'h0, 16'h0000, 7'd0);
        step(0, 0, 1, 4'b1111, 16'h0000, 7'd0); // negative overflow -> pred=0x40000
        step(0, 0, 0, 4'h0,    16'h0000, 7'd0);

        // 7. Out-of-range step index (> 88) triggers default stepSize = 32767.
        step(0, 1, 0, 4'h0, 16'h0100, 7'd95); // step_index_out_of_range
        step(0, 0, 0, 4'h0, 16'h0000, 7'd0);  // latch default stepSize
        step(0, 0, 1, 4'b0100, 16'h0000, 7'd0);
        step(0, 0, 0, 4'h0,    16'h0000, 7'd0);

        $display("PASS: ima_adpcm_dec reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: ima_adpcm_dec reference testbench");
    end

endmodule
