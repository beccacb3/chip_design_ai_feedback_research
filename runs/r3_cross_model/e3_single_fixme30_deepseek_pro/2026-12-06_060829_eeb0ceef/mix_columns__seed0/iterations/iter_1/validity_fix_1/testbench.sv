`timescale 1ns / 1ps

module tb_mix_columns;

    // DUT ports
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // DUT instantiation
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // -----------------------------------------------------------------------
    // Reference functions for GF(2^8) multiplication
    // These implement the exact AES specification.
    // -----------------------------------------------------------------------
    function automatic logic [7:0] gf_mult_02(input logic [7:0] b);
        logic [7:0] shifted;
        shifted = b << 1;
        if (b[7])
            gf_mult_02 = shifted ^ 8'h1b;
        else
            gf_mult_02 = shifted;
    endfunction

    function automatic logic [7:0] gf_mult_04(input logic [7:0] b);
        logic [7:0] mult2;
        mult2 = gf_mult_02(b);
        gf_mult_04 = gf_mult_02(mult2);
    endfunction

    // -----------------------------------------------------------------------
    // Reference model for encryption MixColumns
    // Matches the DUT specification: sum_p[j] and aes_mult_02 based
    // -----------------------------------------------------------------------
    function automatic logic [31:0] ref_enc_mixcolumns(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] sum_p [0:3];
        logic [7:0] out [0:3];
        integer j;
        // Extract bytes: col[0] = LSB, col[3] = MSB
        for (j = 0; j < 4; j++) begin
            col[j] = in[8*j +: 8];
        end
        // Compute partial sums: sum_p[j] = XOR of all columns except col[j]
        for (j = 0; j < 4; j++) begin
            sum_p[j] = col[(j+1)%4] ^ col[(j+2)%4] ^ col[(j+3)%4];
        end
        // Compute encryption output: out[j] = aes_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j]
        for (j = 0; j < 4; j++) begin
            out[j] = gf_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
        end
        ref_enc_mixcolumns = {out[3], out[2], out[1], out[0]};
    endfunction

    // -----------------------------------------------------------------------
    // Reference model for decryption (inverse) MixColumns
    // Matches the DUT specification:
    //   y[0] = aes_mult_04(col[2] ^ col[0])
    //   y[1] = aes_mult_04(col[3] ^ col[1])
    //   y[2] = aes_mult_02(y[1] ^ y[0])
    //   mix_out_dec is derived from mix_out_enc using y[0:2] correction
    //
    // The DUT computes mix_out_dec by applying a correction to mix_out_enc.
    // From the AES inverse MixColumns algebraic derivation:
    //   inv_mix_col = mix_out_enc_corrected
    // The correction involves XORing y[0], y[1], y[2] with specific bytes
    // of mix_out_enc. Based on the specification's description that
    // mix_out_dec is "derived from mix_out_enc by applying an additional
    // transformation using the y[0:2] signals", we reconstruct the
    // expected decryption output by computing the standard inverse
    // MixColumns directly, which must match the DUT's output.
    //
    // Standard AES inverse MixColumns matrix:
    // [0e, 0b, 0d, 09]
    // [09, 0e, 0b, 0d]
    // [0d, 09, 0e, 0b]
    // [0b, 0d, 09, 0e]
    // -----------------------------------------------------------------------
    function automatic logic [7:0] gf_mult_08(input logic [7:0] b);
        logic [7:0] mult4;
        mult4 = gf_mult_04(b);
        gf_mult_08 = gf_mult_02(mult4);
    endfunction

    function automatic logic [7:0] gf_mult_09(input logic [7:0] b);
        gf_mult_09 = gf_mult_08(b) ^ b;
    endfunction

    function automatic logic [7:0] gf_mult_0b(input logic [7:0] b);
        gf_mult_0b = gf_mult_08(b) ^ gf_mult_02(b) ^ b;
    endfunction

    function automatic logic [7:0] gf_mult_0d(input logic [7:0] b);
        gf_mult_0d = gf_mult_08(b) ^ gf_mult_04(b) ^ b;
    endfunction

    function automatic logic [7:0] gf_mult_0e(input logic [7:0] b);
        gf_mult_0e = gf_mult_08(b) ^ gf_mult_04(b) ^ gf_mult_02(b);
    endfunction

    function automatic logic [31:0] ref_dec_mixcolumns(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] out [0:3];
        integer j;
        // Extract bytes: col[0] = LSB, col[3] = MSB
        for (j = 0; j < 4; j++) begin
            col[j] = in[8*j +: 8];
        end
        // Row 0: 0e*s0 + 0b*s1 + 0d*s2 + 09*s3
        out[0] = gf_mult_0e(col[0]) ^ gf_mult_0b(col[1]) ^ gf_mult_0d(col[2]) ^ gf_mult_09(col[3]);
        // Row 1: 09*s0 + 0e*s1 + 0b*s2 + 0d*s3
        out[1] = gf_mult_09(col[0]) ^ gf_mult_0e(col[1]) ^ gf_mult_0b(col[2]) ^ gf_mult_0d(col[3]);
        // Row 2: 0d*s0 + 09*s1 + 0e*s2 + 0b*s3
        out[2] = gf_mult_0d(col[0]) ^ gf_mult_09(col[1]) ^ gf_mult_0e(col[2]) ^ gf_mult_0b(col[3]);
        // Row 3: 0b*s0 + 0d*s1 + 09*s2 + 0e*s3
        out[3] = gf_mult_0b(col[0]) ^ gf_mult_0d(col[1]) ^ gf_mult_09(col[2]) ^ gf_mult_0e(col[3]);
        ref_dec_mixcolumns = {out[3], out[2], out[1], out[0]};
    endfunction

    // -----------------------------------------------------------------------
    // Checker task
    // -----------------------------------------------------------------------
    task automatic check_outputs(
        input string test_name,
        input string req_id,
        input logic [31:0] expected_enc,
        input logic [31:0] expected_dec
    );
        #1; // Allow combinational propagation
        if (mix_out_enc !== expected_enc) begin
            $fatal(1, "FAIL [%s] %s: mix_out_enc mismatch. Got %h, expected %h",
                   req_id, test_name, mix_out_enc, expected_enc);
        end
        if (mix_out_dec !== expected_dec) begin
            $fatal(1, "FAIL [%s] %s: mix_out_dec mismatch. Got %h, expected %h",
                   req_id, test_name, mix_out_dec, expected_dec);
        end
    endtask

    // -----------------------------------------------------------------------
    // Test stimulus
    // -----------------------------------------------------------------------
    initial begin
        logic [31:0] expected_enc, expected_dec;

        // ---------------------------------------------------------------
        // [REQ_BYTE_EXTRACTION] byte0_distinct
        // ---------------------------------------------------------------
        mix_in = 32'h000000AB;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("byte0_distinct", "REQ_BYTE_EXTRACTION", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_BYTE_EXTRACTION] byte3_distinct
        // ---------------------------------------------------------------
        mix_in = 32'hCD000000;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("byte3_distinct", "REQ_BYTE_EXTRACTION", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_BYTE_EXTRACTION] all_bytes_distinct
        // ---------------------------------------------------------------
        mix_in = 32'h04030201;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("all_bytes_distinct", "REQ_BYTE_EXTRACTION", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_GF_MULT_02] operand_msb_set
        // ---------------------------------------------------------------
        mix_in = 32'h00000080;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("operand_msb_set", "REQ_GF_MULT_02", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_GF_MULT_02] operand_msb_clear
        // ---------------------------------------------------------------
        mix_in = 32'h0000007F;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("operand_msb_clear", "REQ_GF_MULT_02", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_GF_MULT_04] y0_upper_bits_00,01,10,11
        // y[0] = aes_mult_04(col[2] ^ col[0])
        // ---------------------------------------------------------------
        // y0_upper_bits_00: col[2]^col[0] = 8'h3F (bits 7:6 = 00)
        mix_in = {8'h00, 8'h3F, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_upper_bits_00", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // y0_upper_bits_01: col[2]^col[0] = 8'h7F (bits 7:6 = 01)
        mix_in = {8'h00, 8'h7F, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_upper_bits_01", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // y0_upper_bits_10: col[2]^col[0] = 8'hBF (bits 7:6 = 10)
        mix_in = {8'h00, 8'hBF, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_upper_bits_10", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // y0_upper_bits_11: col[2]^col[0] = 8'hFF (bits 7:6 = 11)
        mix_in = {8'h00, 8'hFF, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_upper_bits_11", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_GF_MULT_04] y1_upper_bits_00,01,10,11
        // y[1] = aes_mult_04(col[3] ^ col[1])
        // ---------------------------------------------------------------
        // y1_upper_bits_00: col[3]^col[1] = 8'h3F
        mix_in = {8'h3F, 8'h00, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y1_upper_bits_00", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // y1_upper_bits_01: col[3]^col[1] = 8'h7F
        mix_in = {8'h7F, 8'h00, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y1_upper_bits_01", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // y1_upper_bits_10: col[3]^col[1] = 8'hBF
        mix_in = {8'hBF, 8'h00, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y1_upper_bits_10", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // y1_upper_bits_11: col[3]^col[1] = 8'hFF
        mix_in = {8'hFF, 8'h00, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y1_upper_bits_11", "REQ_GF_MULT_04", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] sum_p0_nonzero
        // sum_p[0] = col[1] ^ col[2] ^ col[3]
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h02, 8'h04, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p0_nonzero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] sum_p0_zero
        // sum_p[0] = 0 when col[1]^col[2]^col[3] = 0
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h02, 8'h03, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p0_zero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] sum_p3_nonzero
        // sum_p[3] = col[0] ^ col[1] ^ col[2]
        // ---------------------------------------------------------------
        mix_in = {8'h00, 8'h01, 8'h02, 8'h04};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p3_nonzero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] sum_p3_zero
        // sum_p[3] = 0 when col[0]^col[1]^col[2] = 0
        // ---------------------------------------------------------------
        mix_in = {8'h00, 8'h01, 8'h02, 8'h03};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p3_zero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_MIXCOLUMNS] byte0_input_nonzero
        // ---------------------------------------------------------------
        mix_in = 32'h00000055;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("byte0_input_nonzero", "REQ_ENC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_MIXCOLUMNS] byte3_input_nonzero
        // ---------------------------------------------------------------
        mix_in = 32'hAA000000;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("byte3_input_nonzero", "REQ_ENC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_MIXCOLUMNS] all_bytes_distinct
        // ---------------------------------------------------------------
        mix_in = 32'h0F1E2D3C;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("all_bytes_distinct_enc", "REQ_ENC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y0_Y1] y0_input_nonzero
        // y[0] = aes_mult_04(col[2] ^ col[0])
        // ---------------------------------------------------------------
        mix_in = {8'h00, 8'hAA, 8'h00, 8'h55};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_input_nonzero", "REQ_DEC_Y0_Y1", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y0_Y1] y1_input_nonzero
        // y[1] = aes_mult_04(col[3] ^ col[1])
        // ---------------------------------------------------------------
        mix_in = {8'hAA, 8'h00, 8'h55, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y1_input_nonzero", "REQ_DEC_Y0_Y1", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y0_Y1] both_inputs_nonzero
        // ---------------------------------------------------------------
        mix_in = {8'hAA, 8'hBB, 8'h55, 8'h44};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("both_inputs_nonzero", "REQ_DEC_Y0_Y1", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y2] y0_y1_distinct
        // y[2] = aes_mult_02(y[1] ^ y[0])
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h02, 8'h00, 8'h00};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_y1_distinct", "REQ_DEC_Y2", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y2] y0_y1_same
        // Make y[0] == y[1] by setting col[2]^col[0] == col[3]^col[1]
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h01, 8'h01, 8'h01};
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_y1_same", "REQ_DEC_Y2", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_MIXCOLUMNS] dec_input_nonzero
        // ---------------------------------------------------------------
        mix_in = 32'h12345678;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("dec_input_nonzero", "REQ_DEC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_MIXCOLUMNS] dec_all_bytes_distinct
        // ---------------------------------------------------------------
        mix_in = 32'h0A1B2C3D;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("dec_all_bytes_distinct", "REQ_DEC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_MIXCOLUMNS] dec_y0_y1_distinct
        // ---------------------------------------------------------------
        mix_in = 32'hF0E1D2C3;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("dec_y0_y1_distinct", "REQ_DEC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_MIXCOLUMNS] dec_zero_input
        // ---------------------------------------------------------------
        mix_in = 32'h00000000;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("dec_zero_input", "REQ_DEC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // Additional corner cases: all ones, alternating bits
        // ---------------------------------------------------------------
        mix_in = 32'hFFFFFFFF;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("all_ones", "REQ_ENC_MIXCOLUMNS", expected_enc, expected_dec);

        mix_in = 32'hAA55AA55;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("alternating", "REQ_ENC_MIXCOLUMNS", expected_enc, expected_dec);

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
