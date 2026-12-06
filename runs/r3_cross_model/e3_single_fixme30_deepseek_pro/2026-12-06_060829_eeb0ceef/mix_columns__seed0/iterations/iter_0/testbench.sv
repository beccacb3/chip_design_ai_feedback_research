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
    // Reference functions for GF(2^8) multiplication by 2 and 4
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
        // Compute partial sums
        for (j = 0; j < 4; j++) begin
            sum_p[j] = col[(j+1)%4] ^ col[(j+2)%4] ^ col[(j+3)%4];
        end
        // Compute encryption output
        for (j = 0; j < 4; j++) begin
            out[j] = gf_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p[j];
        end
        ref_enc_mixcolumns = {out[3], out[2], out[1], out[0]};
    endfunction

    // -----------------------------------------------------------------------
    // Reference model for decryption MixColumns
    // -----------------------------------------------------------------------
    function automatic logic [31:0] ref_dec_mixcolumns(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] y [0:2];
        logic [7:0] enc_out [0:3];
        logic [7:0] dec_out [0:3];
        integer j;
        // Extract bytes
        for (j = 0; j < 4; j++) begin
            col[j] = in[8*j +: 8];
        end
        // Compute encryption output bytes
        for (j = 0; j < 4; j++) begin
            logic [7:0] sum_p;
            sum_p = col[(j+1)%4] ^ col[(j+2)%4] ^ col[(j+3)%4];
            enc_out[j] = gf_mult_02(col[j] ^ col[(j+3)%4]) ^ sum_p;
        end
        // Compute intermediate y values
        y[0] = gf_mult_04(col[2] ^ col[0]);
        y[1] = gf_mult_04(col[3] ^ col[1]);
        y[2] = gf_mult_02(y[1] ^ y[0]);
        // Compute decryption output
        for (j = 0; j < 4; j++) begin
            dec_out[j] = enc_out[j] ^ y[2];
        end
        ref_dec_mixcolumns = {dec_out[3], dec_out[2], dec_out[1], dec_out[0]};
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
        logic [7:0]  col [0:3];
        integer i;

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
        // Use an input that forces aes_mult_02 with MSB set on some byte.
        // We'll test indirectly through mix_columns. Choose input where
        // col[0] has MSB set and other bytes zero to isolate behavior.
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
        // We test aes_mult_04 indirectly through decryption path.
        // y[0] = aes_mult_04(col[2] ^ col[0])
        // We set col[2]^col[0] to values with bits [7:6] = 00,01,10,11
        // ---------------------------------------------------------------
        // y0_upper_bits_00: col[2]^col[0] = 8'h3F (bits 7:6 = 00)
        mix_in = {8'h00, 8'h3F, 8'h00, 8'h00}; // col[3]=00, col[2]=3F, col[1]=00, col[0]=00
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
        mix_in = {8'h3F, 8'h00, 8'h00, 8'h00}; // col[3]=3F, col[2]=00, col[1]=00, col[0]=00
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
        // Set col[1],col[2],col[3] such that XOR is non-zero
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h02, 8'h04, 8'h00}; // col[3]=01, col[2]=02, col[1]=04, col[0]=00
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p0_nonzero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] sum_p0_zero
        // sum_p[0] = 0 when col[1]^col[2]^col[3] = 0
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h02, 8'h03, 8'h00}; // 01^02^03 = 0
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p0_zero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] sum_p3_nonzero
        // sum_p[3] = col[0] ^ col[1] ^ col[2]
        // ---------------------------------------------------------------
        mix_in = {8'h00, 8'h01, 8'h02, 8'h04}; // col[3]=00, col[2]=01, col[1]=02, col[0]=04
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p3_nonzero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] sum_p3_zero
        // sum_p[3] = 0 when col[0]^col[1]^col[2] = 0
        // ---------------------------------------------------------------
        mix_in = {8'h00, 8'h01, 8'h02, 8'h03}; // 01^02^03 = 0
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("sum_p3_zero", "REQ_ENC_SUM_PARTIAL", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_ENC_MIXCOLUMNS] byte0_input_nonzero
        // Already covered by byte0_distinct, but we explicitly test
        // a non-zero input for byte0 with other bytes zero.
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
        // [REQ_ENC_MIXCOLUMNS] all_bytes_distinct (already tested above,
        // but we include a different pattern for thoroughness)
        // ---------------------------------------------------------------
        mix_in = 32'h0F1E2D3C;
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("all_bytes_distinct_enc", "REQ_ENC_MIXCOLUMNS", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y0_Y1] y0_input_nonzero
        // y[0] = aes_mult_04(col[2] ^ col[0])
        // Set col[2]^col[0] non-zero
        // ---------------------------------------------------------------
        mix_in = {8'h00, 8'hAA, 8'h00, 8'h55}; // col[3]=00, col[2]=AA, col[1]=00, col[0]=55
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_input_nonzero", "REQ_DEC_Y0_Y1", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y0_Y1] y1_input_nonzero
        // y[1] = aes_mult_04(col[3] ^ col[1])
        // ---------------------------------------------------------------
        mix_in = {8'hAA, 8'h00, 8'h55, 8'h00}; // col[3]=AA, col[2]=00, col[1]=55, col[0]=00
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
        // Make y[0] != y[1]
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h02, 8'h00, 8'h00}; // col[3]=01, col[2]=02, col[1]=00, col[0]=00
        expected_enc = ref_enc_mixcolumns(mix_in);
        expected_dec = ref_dec_mixcolumns(mix_in);
        check_outputs("y0_y1_distinct", "REQ_DEC_Y2", expected_enc, expected_dec);

        // ---------------------------------------------------------------
        // [REQ_DEC_Y2] y0_y1_same
        // Make y[0] == y[1] by setting col[2]^col[0] == col[3]^col[1]
        // ---------------------------------------------------------------
        mix_in = {8'h01, 8'h01, 8'h01, 8'h01}; // all bytes equal -> col[2]^col[0]=0, col[3]^col[1]=0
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
        // Already covered by y0_y1_distinct, but we add another case.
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
