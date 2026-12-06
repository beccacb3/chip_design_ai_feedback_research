// Self-checking testbench for mix_columns module
// Tests all requirement groups from the specification
// Reference model matches DUT internal byte ordering:
//   col[0] = mix_in[7:0]   (LSB)
//   col[1] = mix_in[15:8]
//   col[2] = mix_in[23:16]
//   col[3] = mix_in[31:24] (MSB)

module tb_mix_columns;

    // DUT interface
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // =========================================================================
    // GF(2^8) multiplication functions per AES specification
    // =========================================================================

    // Multiply by 2 in GF(2^8)
    function automatic logic [7:0] gf_mult_02(input logic [7:0] b);
        logic [7:0] result;
        result = {b[6:0], 1'b0};
        if (b[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // Multiply by 3 in GF(2^8) = mult_02(b) ^ b
    function automatic logic [7:0] gf_mult_03(input logic [7:0] b);
        return gf_mult_02(b) ^ b;
    endfunction

    // Multiply by 4 in GF(2^8) = mult_02(mult_02(b))
    function automatic logic [7:0] gf_mult_04(input logic [7:0] b);
        return gf_mult_02(gf_mult_02(b));
    endfunction

    // Multiply by 8 in GF(2^8) = mult_02(mult_04(b))
    function automatic logic [7:0] gf_mult_08(input logic [7:0] b);
        return gf_mult_02(gf_mult_04(b));
    endfunction

    // Multiply by 9 in GF(2^8) = mult_08(b) ^ b
    function automatic logic [7:0] gf_mult_09(input logic [7:0] b);
        return gf_mult_08(b) ^ b;
    endfunction

    // Multiply by 11 (0x0b) in GF(2^8) = mult_08(b) ^ mult_02(b) ^ b
    function automatic logic [7:0] gf_mult_0b(input logic [7:0] b);
        return gf_mult_08(b) ^ gf_mult_02(b) ^ b;
    endfunction

    // Multiply by 13 (0x0d) in GF(2^8) = mult_08(b) ^ mult_04(b) ^ b
    function automatic logic [7:0] gf_mult_0d(input logic [7:0] b);
        return gf_mult_08(b) ^ gf_mult_04(b) ^ b;
    endfunction

    // Multiply by 14 (0x0e) in GF(2^8) = mult_08(b) ^ mult_04(b) ^ mult_02(b)
    function automatic logic [7:0] gf_mult_0e(input logic [7:0] b);
        return gf_mult_08(b) ^ gf_mult_04(b) ^ gf_mult_02(b);
    endfunction

    // =========================================================================
    // Reference model for encryption MixColumns
    // AES encryption MixColumns matrix:
    //   | 02 03 01 01 |   | col[0] |
    //   | 01 02 03 01 | * | col[1] |
    //   | 01 01 02 03 |   | col[2] |
    //   | 03 01 01 02 |   | col[3] |
    // =========================================================================
    function automatic logic [31:0] ref_mix_enc(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] out [0:3];
        integer j;
        // Extract bytes: col[0] = LSB (bits 7:0), col[3] = MSB (bits 31:24)
        for (j = 0; j < 4; j++) begin
            col[j] = in[8*j +: 8];
        end
        // Row 0: 02*col[0] ^ 03*col[1] ^ 01*col[2] ^ 01*col[3]
        out[0] = gf_mult_02(col[0]) ^ gf_mult_03(col[1]) ^ col[2] ^ col[3];
        // Row 1: 01*col[0] ^ 02*col[1] ^ 03*col[2] ^ 01*col[3]
        out[1] = col[0] ^ gf_mult_02(col[1]) ^ gf_mult_03(col[2]) ^ col[3];
        // Row 2: 01*col[0] ^ 01*col[1] ^ 02*col[2] ^ 03*col[3]
        out[2] = col[0] ^ col[1] ^ gf_mult_02(col[2]) ^ gf_mult_03(col[3]);
        // Row 3: 03*col[0] ^ 01*col[1] ^ 01*col[2] ^ 02*col[3]
        out[3] = gf_mult_03(col[0]) ^ col[1] ^ col[2] ^ gf_mult_02(col[3]);
        return {out[3], out[2], out[1], out[0]};
    endfunction

    // =========================================================================
    // Reference model for decryption (inverse) MixColumns
    // AES inverse MixColumns matrix:
    //   | 0e 0b 0d 09 |   | col[0] |
    //   | 09 0e 0b 0d | * | col[1] |
    //   | 0d 09 0e 0b |   | col[2] |
    //   | 0b 0d 09 0e |   | col[3] |
    // =========================================================================
    function automatic logic [31:0] ref_mix_dec(input logic [31:0] in);
        logic [7:0] col [0:3];
        logic [7:0] out [0:3];
        integer j;
        // Extract bytes
        for (j = 0; j < 4; j++) begin
            col[j] = in[8*j +: 8];
        end
        // Row 0: 0e*col[0] ^ 0b*col[1] ^ 0d*col[2] ^ 09*col[3]
        out[0] = gf_mult_0e(col[0]) ^ gf_mult_0b(col[1]) ^ gf_mult_0d(col[2]) ^ gf_mult_09(col[3]);
        // Row 1: 09*col[0] ^ 0e*col[1] ^ 0b*col[2] ^ 0d*col[3]
        out[1] = gf_mult_09(col[0]) ^ gf_mult_0e(col[1]) ^ gf_mult_0b(col[2]) ^ gf_mult_0d(col[3]);
        // Row 2: 0d*col[0] ^ 09*col[1] ^ 0e*col[2] ^ 0b*col[3]
        out[2] = gf_mult_0d(col[0]) ^ gf_mult_09(col[1]) ^ gf_mult_0e(col[2]) ^ gf_mult_0b(col[3]);
        // Row 3: 0b*col[0] ^ 0d*col[1] ^ 09*col[2] ^ 0e*col[3]
        out[3] = gf_mult_0b(col[0]) ^ gf_mult_0d(col[1]) ^ gf_mult_09(col[2]) ^ gf_mult_0e(col[3]);
        return {out[3], out[2], out[1], out[0]};
    endfunction

    // =========================================================================
    // Helper: check for X or Z in output
    // =========================================================================
    function automatic logic has_unknown(input logic [31:0] val);
        return (^val === 1'bx);
    endfunction

    // =========================================================================
    // Test helper tasks
    // =========================================================================
    task automatic check_enc(input logic [31:0] input_val, input string test_name);
        logic [31:0] expected;
        expected = ref_mix_enc(input_val);
        #1; // Allow combinational propagation
        if (has_unknown(mix_out_enc)) begin
            $fatal(1, "FAIL [%s]: mix_out_enc contains X or Z. Input=0x%08h, Got=0x%08h",
                   test_name, input_val, mix_out_enc);
        end
        if (mix_out_enc !== expected) begin
            $fatal(1, "FAIL [%s]: mix_out_enc mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   test_name, input_val, expected, mix_out_enc);
        end
    endtask

    task automatic check_dec(input logic [31:0] input_val, input string test_name);
        logic [31:0] expected;
        expected = ref_mix_dec(input_val);
        #1;
        if (has_unknown(mix_out_dec)) begin
            $fatal(1, "FAIL [%s]: mix_out_dec contains X or Z. Input=0x%08h, Got=0x%08h",
                   test_name, input_val, mix_out_dec);
        end
        if (mix_out_dec !== expected) begin
            $fatal(1, "FAIL [%s]: mix_out_dec mismatch. Input=0x%08h, Expected=0x%08h, Got=0x%08h",
                   test_name, input_val, expected, mix_out_dec);
        end
    endtask

    task automatic check_both(input logic [31:0] input_val, input string test_name);
        check_enc(input_val, test_name);
        check_dec(input_val, test_name);
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    initial begin
        // Initialize input to known value
        mix_in = 32'h00000000;
        #10;

        // ---------------------------------------------------------------
        // [REQ_BYTE_EXTRACTION] - Verify byte extraction
        // col[0] = LSB, col[3] = MSB
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // byte0_distinct: col[0] distinct, others zero
            test_val = 32'h000000AB;
            mix_in = test_val;
            check_both(test_val, "REQ_BYTE_EXTRACTION_byte0_distinct");

            // byte3_distinct: col[3] distinct, others zero
            test_val = 32'hCD000000;
            mix_in = test_val;
            check_both(test_val, "REQ_BYTE_EXTRACTION_byte3_distinct");

            // all_bytes_distinct: all bytes different
            test_val = 32'hDEADBEEF;
            mix_in = test_val;
            check_both(test_val, "REQ_BYTE_EXTRACTION_all_bytes_distinct");
        end

        // ---------------------------------------------------------------
        // [REQ_GF_MULT_02] - Galois Field multiplication by 2
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // operand_msb_set: Input byte with MSB=1 triggers XOR with 0x1b
            test_val = 32'h00000080;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_02_operand_msb_set");

            // Another test with MSB set and other bits set
            test_val = 32'h000000FF;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_02_operand_msb_set_FF");

            // operand_msb_clear: Input byte with MSB=0, no XOR with 0x1b
            test_val = 32'h0000007F;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_02_operand_msb_clear");

            // Zero input
            test_val = 32'h00000000;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_02_zero");
        end

        // ---------------------------------------------------------------
        // [REQ_GF_MULT_04] - Galois Field multiplication by 4
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // y0_upper_bits_00: bits 7:6 = 00
            test_val = 32'h0000003F;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y0_upper_bits_00");

            // y0_upper_bits_01: bits 7:6 = 01 (bit6=1, bit7=0)
            test_val = 32'h00000040;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y0_upper_bits_01");

            // y0_upper_bits_10: bits 7:6 = 10 (bit7=1, bit6=0)
            test_val = 32'h00000080;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y0_upper_bits_10");

            // y0_upper_bits_11: bits 7:6 = 11
            test_val = 32'h000000C0;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y0_upper_bits_11");

            // y1_upper_bits_00: col[1] and col[3] with bits 7:6 = 00
            test_val = 32'h3F003F00;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y1_upper_bits_00");

            // y1_upper_bits_01
            test_val = 32'h40004000;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y1_upper_bits_01");

            // y1_upper_bits_10
            test_val = 32'h80008000;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y1_upper_bits_10");

            // y1_upper_bits_11
            test_val = 32'hC000C000;
            mix_in = test_val;
            check_both(test_val, "REQ_GF_MULT_04_y1_upper_bits_11");
        end

        // ---------------------------------------------------------------
        // [REQ_ENC_SUM_PARTIAL] - Partial sum computation
        // sum_p[j] = XOR of three columns excluding col[j]
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // sum_p0_nonzero: col[1]^col[2]^col[3] != 0
            test_val = 32'h01010100;
            mix_in = test_val;
            check_both(test_val, "REQ_ENC_SUM_PARTIAL_sum_p0_nonzero");

            // sum_p0_zero: col[1]^col[2]^col[3] == 0
            test_val = 32'h000000FF;
            mix_in = test_val;
            check_both(test_val, "REQ_ENC_SUM_PARTIAL_sum_p0_zero");

            // sum_p3_nonzero: col[0]^col[1]^col[2] != 0
            test_val = 32'h00010101;
            mix_in = test_val;
            check_both(test_val, "REQ_ENC_SUM_PARTIAL_sum_p3_nonzero");

            // sum_p3_zero: col[0]^col[1]^col[2] == 0
            test_val = 32'hFF000000;
            mix_in = test_val;
            check_both(test_val, "REQ_ENC_SUM_PARTIAL_sum_p3_zero");
        end

        // ---------------------------------------------------------------
        // [REQ_ENC_MIXCOLUMNS] - Encryption MixColumns
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // byte0_input_nonzero: col[0] non-zero, others zero
            test_val = 32'h000000AB;
            mix_in = test_val;
            check_enc(test_val, "REQ_ENC_MIXCOLUMNS_byte0_input_nonzero");

            // byte3_input_nonzero: col[3] non-zero, others zero
            test_val = 32'hCD000000;
            mix_in = test_val;
            check_enc(test_val, "REQ_ENC_MIXCOLUMNS_byte3_input_nonzero");

            // all_bytes_distinct: all bytes different
            test_val = 32'hDEADBEEF;
            mix_in = test_val;
            check_enc(test_val, "REQ_ENC_MIXCOLUMNS_all_bytes_distinct");

            // Zero input
            test_val = 32'h00000000;
            mix_in = test_val;
            check_enc(test_val, "REQ_ENC_MIXCOLUMNS_zero_input");
        end

        // ---------------------------------------------------------------
        // [REQ_DEC_Y0_Y1] - Decryption y[0] and y[1] computation
        // y[0] = aes_mult_04(col[2] ^ col[0])
        // y[1] = aes_mult_04(col[3] ^ col[1])
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // y0_input_nonzero: col[2]^col[0] != 0, col[3]^col[1] == 0
            test_val = 32'h0000ABAB;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_Y0_Y1_y0_input_nonzero");

            // y1_input_nonzero: col[3]^col[1] != 0, col[2]^col[0] == 0
            test_val = 32'hCDCD0000;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_Y0_Y1_y1_input_nonzero");

            // both_inputs_nonzero: both XOR pairs non-zero
            test_val = 32'hCDABEF01;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_Y0_Y1_both_inputs_nonzero");
        end

        // ---------------------------------------------------------------
        // [REQ_DEC_Y2] - Decryption y[2] computation
        // y[2] = aes_mult_02(y[1] ^ y[0])
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // y0_y1_distinct: y[0] != y[1]
            test_val = 32'hCDABEF01;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_Y2_y0_y1_distinct");

            // y0_y1_same: y[0] == y[1] (when col[2]^col[0] == col[3]^col[1])
            test_val = 32'hABABCDCD;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_Y2_y0_y1_same");
        end

        // ---------------------------------------------------------------
        // [REQ_DEC_MIXCOLUMNS] - Decryption MixColumns
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;

            // dec_input_nonzero: general non-zero input
            test_val = 32'h01020304;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_MIXCOLUMNS_dec_input_nonzero");

            // dec_all_bytes_distinct: all bytes different
            test_val = 32'hDEADBEEF;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_MIXCOLUMNS_dec_all_bytes_distinct");

            // dec_y0_y1_distinct: y[0] and y[1] different
            test_val = 32'h0F1E2D3C;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_MIXCOLUMNS_dec_y0_y1_distinct");

            // dec_zero_input: zero input
            test_val = 32'h00000000;
            mix_in = test_val;
            check_dec(test_val, "REQ_DEC_MIXCOLUMNS_dec_zero_input");
        end

        // ---------------------------------------------------------------
        // Additional corner cases
        // ---------------------------------------------------------------
        begin
            logic [31:0] test_val;
            integer i;

            // All ones
            test_val = 32'hFFFFFFFF;
            mix_in = test_val;
            check_both(test_val, "CORNER_all_ones");

            // Alternating bits
            test_val = 32'hAA55AA55;
            mix_in = test_val;
            check_both(test_val, "CORNER_alternating");

            // Single bit set in each byte position
            for (i = 0; i < 32; i++) begin
                test_val = 32'h00000001 << i;
                mix_in = test_val;
                check_both(test_val, $sformatf("CORNER_single_bit_%0d", i));
            end
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
