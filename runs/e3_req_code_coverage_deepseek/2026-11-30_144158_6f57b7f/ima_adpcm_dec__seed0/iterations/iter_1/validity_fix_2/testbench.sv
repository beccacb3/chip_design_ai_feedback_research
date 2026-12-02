`timescale 1ns/1ps

module tb_ima_adpcm_dec;

// DUT signals
logic clock;
logic reset;
logic [3:0] inPCM;
logic inValid;
logic inReady;
logic [15:0] inPredictSamp;
logic [6:0] inStepIndex;
logic inStateLoad;
logic [15:0] outSamp;
logic outValid;

// Testbench signals
logic [15:0] expected_outSamp;
logic expected_outValid;
logic expected_inReady;
logic [6:0] expected_stepIndex;
logic [18:0] expected_predictorSamp;
logic [14:0] expected_stepSize;
logic [4:0] expected_stepDelta;
logic [19:0] expected_prePredSamp;
logic [16:0] expected_preOutSamp;
logic [7:0] expected_preStepIndex;

// IMA ADPCM step size table
logic [14:0] step_table [0:88];
initial begin
    step_table[0] = 7;
    step_table[1] = 8;
    step_table[2] = 9;
    step_table[3] = 10;
    step_table[4] = 11;
    step_table[5] = 12;
    step_table[6] = 13;
    step_table[7] = 14;
    step_table[8] = 16;
    step_table[9] = 17;
    step_table[10] = 19;
    step_table[11] = 21;
    step_table[12] = 23;
    step_table[13] = 25;
    step_table[14] = 28;
    step_table[15] = 31;
    step_table[16] = 34;
    step_table[17] = 37;
    step_table[18] = 41;
    step_table[19] = 45;
    step_table[20] = 50;
    step_table[21] = 55;
    step_table[22] = 60;
    step_table[23] = 66;
    step_table[24] = 73;
    step_table[25] = 80;
    step_table[26] = 88;
    step_table[27] = 97;
    step_table[28] = 107;
    step_table[29] = 118;
    step_table[30] = 130;
    step_table[31] = 143;
    step_table[32] = 157;
    step_table[33] = 173;
    step_table[34] = 190;
    step_table[35] = 209;
    step_table[36] = 230;
    step_table[37] = 253;
    step_table[38] = 279;
    step_table[39] = 307;
    step_table[40] = 337;
    step_table[41] = 371;
    step_table[42] = 408;
    step_table[43] = 449;
    step_table[44] = 494;
    step_table[45] = 544;
    step_table[46] = 598;
    step_table[47] = 658;
    step_table[48] = 724;
    step_table[49] = 796;
    step_table[50] = 876;
    step_table[51] = 963;
    step_table[52] = 1060;
    step_table[53] = 1166;
    step_table[54] = 1282;
    step_table[55] = 1411;
    step_table[56] = 1552;
    step_table[57] = 1707;
    step_table[58] = 1878;
    step_table[59] = 2066;
    step_table[60] = 2272;
    step_table[61] = 2499;
    step_table[62] = 2749;
    step_table[63] = 3024;
    step_table[64] = 3327;
    step_table[65] = 3660;
    step_table[66] = 4026;
    step_table[67] = 4428;
    step_table[68] = 4871;
    step_table[69] = 5358;
    step_table[70] = 5894;
    step_table[71] = 6484;
    step_table[72] = 7132;
    step_table[73] = 7845;
    step_table[74] = 8630;
    step_table[75] = 9493;
    step_table[76] = 10442;
    step_table[77] = 11487;
    step_table[78] = 12635;
    step_table[79] = 13899;
    step_table[80] = 15289;
    step_table[81] = 16818;
    step_table[82] = 18500;
    step_table[83] = 20350;
    step_table[84] = 22385;
    step_table[85] = 24623;
    step_table[86] = 27086;
    step_table[87] = 29794;
    step_table[88] = 32767;
end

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

// Clock generation
initial clock = 0;
always #5 clock = ~clock;

// Task to apply reset
task apply_reset();
    begin
        reset = 1;
        inPCM = 4'b0;
        inValid = 0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 0;
        @(posedge clock);
        #1;
        // [REQ_RESET_INIT] Check reset values
        if (outSamp !== 16'b0) $fatal(1, "[REQ_RESET_INIT] FAIL: outSamp not cleared on reset");
        if (outValid !== 0) $fatal(1, "[REQ_RESET_INIT] FAIL: outValid not cleared on reset");
        if (inReady !== 1) $fatal(1, "[REQ_RESET_INIT] FAIL: inReady not asserted after reset");
        reset = 0;
        @(posedge clock);
        #1;
    end
endtask

// Task to load state
task load_state(input [15:0] pred, input [6:0] step_idx);
    begin
        inStateLoad = 1;
        inPredictSamp = pred;
        inStepIndex = step_idx;
        inValid = 0;
        inPCM = 4'b0;
        @(posedge clock);
        #1;
        inStateLoad = 0;
        // [REQ_STATE_LOAD] Check state loading
        expected_predictorSamp = {pred, 3'b0};
        expected_stepIndex = step_idx;
        if (outValid !== 0) $fatal(1, "[REQ_STATE_LOAD] FAIL: outValid not cleared after state load");
        if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after state load");
        @(posedge clock);
        #1;
    end
endtask

// Task to apply valid input and check output
task apply_input(input [3:0] pcm, input [6:0] expected_new_step_idx);
    begin
        logic [18:0] current_predictor;
        logic [14:0] current_step_size;
        logic [19:0] dequant_samp;
        logic [19:0] pre_pred;
        logic [18:0] new_predictor;
        logic [19:0] pre_out_ext;
        logic [16:0] pre_out;
        logic [15:0] final_out;
        logic [4:0] step_delta;
        logic [7:0] pre_step_idx;
        
        // Get current state
        current_predictor = expected_predictorSamp;
        current_step_size = step_table[expected_stepIndex];
        
        // Calculate dequantized sample
        case (pcm[2:0])
            3'b000: dequant_samp = 20'd0;
            3'b001: dequant_samp = {5'b0, current_step_size};
            3'b010: dequant_samp = {5'b0, current_step_size} * 2;
            3'b011: dequant_samp = {5'b0, current_step_size} * 3;
            3'b100: dequant_samp = {5'b0, current_step_size} * 4;
            3'b101: dequant_samp = {5'b0, current_step_size} * 5;
            3'b110: dequant_samp = {5'b0, current_step_size} * 6;
            3'b111: dequant_samp = {5'b0, current_step_size} * 7;
            default: dequant_samp = 20'd0;
        endcase
        
        // Calculate corrected prediction (sign-extend predictor to 20 bits)
        if (pcm[3]) begin
            pre_pred = {{1{current_predictor[18]}}, current_predictor} - dequant_samp;
        end else begin
            pre_pred = {{1{current_predictor[18]}}, current_predictor} + dequant_samp;
        end
        
        // Saturate predictor to 19-bit signed range
        if (pre_pred > 20'sh3FFFF) begin
            new_predictor = 19'sh3FFFF;
        end else if (pre_pred < -20'sh40000) begin
            new_predictor = -19'sh40000;
        end else begin
            new_predictor = pre_pred[18:0];
        end
        
        // Calculate step delta
        case (pcm[2:0])
            3'b000: step_delta = 5'd31;
            3'b001: step_delta = 5'd31;
            3'b010: step_delta = 5'd31;
            3'b011: step_delta = 5'd31;
            3'b100: step_delta = 5'd2;
            3'b101: step_delta = 5'd4;
            3'b110: step_delta = 5'd6;
            3'b111: step_delta = 5'd8;
            default: step_delta = 5'd0;
        endcase
        
        // Calculate new step index
        pre_step_idx = expected_stepIndex + step_delta;
        if (pre_step_idx > 88) begin
            expected_stepIndex = 7'd88;
        end else if (pre_step_idx[7]) begin
            expected_stepIndex = 7'd0;
        end else begin
            expected_stepIndex = pre_step_idx[6:0];
        end
        
        // Apply input
        inValid = 1;
        inPCM = pcm;
        @(posedge clock);
        #1;
        inValid = 0;
        
        // Check predictor update (after first clock edge)
        expected_predictorSamp = new_predictor;
        
        // Check inReady deasserted after valid input
        if (inReady !== 0) $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not deasserted after valid input");
        
        // Wait for output generation (second clock edge)
        @(posedge clock);
        #1;
        
        // Check output generation with proper sign extension
        pre_out_ext = {{1{new_predictor[18]}}, new_predictor};
        if (pre_out_ext > 20'sh07FFF) begin
            final_out = 16'h7FFF;
        end else if (pre_out_ext < -20'sh08000) begin
            final_out = 16'h8000;
        end else begin
            final_out = pre_out_ext[15:0];
        end
        
        if (outValid !== 1) $fatal(1, "[REQ_PREDICTOR_UPDATE] FAIL: outValid not set after valid input");
        if (outSamp !== final_out) $fatal(1, "[REQ_OUTPUT_GENERATION] FAIL: outSamp mismatch");
        
        // Wait for output to be consumed (third clock edge)
        @(posedge clock);
        #1;
        
        // Check output invalid after predictor consumed
        if (outValid !== 0) $fatal(1, "[REQ_OUTPUT_INVALID] FAIL: outValid not cleared after output");
        if (inReady !== 1) $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not reasserted");
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    reset = 0;
    inPCM = 4'b0;
    inValid = 0;
    inPredictSamp = 16'b0;
    inStepIndex = 7'b0;
    inStateLoad = 0;
    
    // Test reset
    apply_reset();
    
    // [REQ_STATE_LOAD] Test state load with various values
    load_state(16'h0000, 7'd0);
    load_state(16'h1234, 7'd45);
    load_state(16'h8000, 7'd88);
    load_state(16'h7FFF, 7'd1);
    
    // [REQ_DEQUANTIZATION] and [REQ_PREDICTION_CORRECTION] tests
    // Test all 8 magnitude codes with positive and negative signs
    load_state(16'h1000, 7'd10);
    apply_input(4'h0, 7'd0);  // delta_code_0, magnitude_code_0
    apply_input(4'h1, 7'd0);  // delta_code_1, magnitude_code_1
    apply_input(4'h2, 7'd0);  // delta_code_2, magnitude_code_2
    apply_input(4'h3, 7'd0);  // delta_code_3, magnitude_code_3
    apply_input(4'h4, 7'd2);  // delta_code_4, magnitude_code_4
    apply_input(4'h5, 7'd4);  // delta_code_5, magnitude_code_5
    apply_input(4'h6, 7'd6);  // delta_code_6, magnitude_code_6
    apply_input(4'h7, 7'd8);  // delta_code_7, magnitude_code_7
    
    // Test negative codes (sign bit set)
    load_state(16'h1000, 7'd10);
    apply_input(4'h8, 7'd0);  // subtract_difference
    apply_input(4'h9, 7'd0);
    apply_input(4'hA, 7'd0);
    apply_input(4'hB, 7'd0);
    apply_input(4'hC, 7'd2);
    apply_input(4'hD, 7'd4);
    apply_input(4'hE, 7'd6);
    apply_input(4'hF, 7'd8);
    
    // [REQ_PREDICTOR_UPDATE] Test overflow conditions
    load_state(16'h7FFF, 7'd88);
    apply_input(4'h7, 7'd88);  // positive overflow
    load_state(16'h8000, 7'd88);
    apply_input(4'hF, 7'd88);  // negative overflow
    
    // [REQ_STEP_INDEX_UPDATE] Test step index clamping
    load_state(16'h0000, 7'd0);
    apply_input(4'h0, 7'd0);  // underflow (stays at 0)
    load_state(16'h0000, 7'd88);
    apply_input(4'h7, 7'd88);  // overflow (stays at 88)
    load_state(16'h0000, 7'd44);
    apply_input(4'h4, 7'd46);  // normal update
    
    // [REQ_STEP_SIZE_LOOKUP] Test step size lookup
    load_state(16'h0000, 7'd0);
    apply_input(4'h1, 7'd0);  // step_index_zero
    load_state(16'h0000, 7'd88);
    apply_input(4'h1, 7'd88);  // step_index_max
    load_state(16'h0000, 7'd45);
    apply_input(4'h1, 7'd45);  // step_index_intermediate
    
    // [REQ_PREDICTOR_INVALID] Test no valid input
    load_state(16'h1000, 7'd10);
    inValid = 0;
    inPCM = 4'b0;
    @(posedge clock);
    #1;
    if (outValid !== 0) $fatal(1, "[REQ_PREDICTOR_INVALID] FAIL: outValid not cleared with no input");
    if (inReady !== 1) $fatal(1, "[REQ_INPUT_READY] FAIL: inReady not asserted with no input");
    
    // [REQ_STATE_LOAD] Test load priority over valid
    inValid = 1;
    inPCM = 4'h7;
    inStateLoad = 1;
    inPredictSamp = 16'h2000;
    inStepIndex = 7'd20;
    @(posedge clock);
    #1;
    inStateLoad = 0;
    inValid = 0;
    if (outValid !== 0) $fatal(1, "[REQ_STATE_LOAD] FAIL: load priority over valid not working");
    if (inReady !== 1) $fatal(1, "[REQ_STATE_LOAD] FAIL: inReady not asserted after load priority");
    
    // [REQ_OUTPUT_GENERATION] Test output saturation
    load_state(16'h7FFF, 7'd88);
    apply_input(4'h7, 7'd88);  // positive overflow
    load_state(16'h8000, 7'd88);
    apply_input(4'hF, 7'd88);  // negative overflow
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
