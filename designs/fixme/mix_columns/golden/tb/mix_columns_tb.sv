`timescale 1ns/1ps

module mix_columns_tb;

    reg  [31:0] mix_in;
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;

    integer checks = 0;

    mix_columns dut (
        .mix_out_enc (mix_out_enc),
        .mix_out_dec (mix_out_dec),
        .mix_in      (mix_in)
    );

    // Independent GF(2^8) multiplication (AES irreducible polynomial 0x11b).
    function [7:0] gf_mul;
        input [7:0] a;
        input [7:0] b;
        reg   [7:0] p;
        reg   [7:0] aa;
        reg   [7:0] bb;
        integer k;
        begin
            p  = 8'h00;
            aa = a;
            bb = b;
            for (k = 0; k < 8; k = k + 1) begin
                if (bb[0])
                    p = p ^ aa;
                if (aa[7])
                    aa = (aa << 1) ^ 8'h1b;
                else
                    aa = (aa << 1);
                bb = bb >> 1;
            end
            gf_mul = p;
        end
    endfunction

    function [31:0] ref_enc;
        input [31:0] din;
        reg [7:0] c0, c1, c2, c3;
        reg [7:0] e0, e1, e2, e3;
        begin
            c0 = din[7:0];
            c1 = din[15:8];
            c2 = din[23:16];
            c3 = din[31:24];
            e0 = gf_mul(8'h02, c0) ^ c1 ^ c2 ^ gf_mul(8'h03, c3);
            e1 = gf_mul(8'h03, c0) ^ gf_mul(8'h02, c1) ^ c2 ^ c3;
            e2 = c0 ^ gf_mul(8'h03, c1) ^ gf_mul(8'h02, c2) ^ c3;
            e3 = c0 ^ c1 ^ gf_mul(8'h03, c2) ^ gf_mul(8'h02, c3);
            ref_enc = {e3, e2, e1, e0};
        end
    endfunction

    function [31:0] ref_dec;
        input [31:0] din;
        reg [7:0] c0, c1, c2, c3;
        reg [7:0] d0, d1, d2, d3;
        begin
            c0 = din[7:0];
            c1 = din[15:8];
            c2 = din[23:16];
            c3 = din[31:24];
            d0 = gf_mul(8'h0e, c0) ^ gf_mul(8'h09, c1) ^ gf_mul(8'h0d, c2) ^ gf_mul(8'h0b, c3);
            d1 = gf_mul(8'h0b, c0) ^ gf_mul(8'h0e, c1) ^ gf_mul(8'h09, c2) ^ gf_mul(8'h0d, c3);
            d2 = gf_mul(8'h0d, c0) ^ gf_mul(8'h0b, c1) ^ gf_mul(8'h0e, c2) ^ gf_mul(8'h09, c3);
            d3 = gf_mul(8'h09, c0) ^ gf_mul(8'h0d, c1) ^ gf_mul(8'h0b, c2) ^ gf_mul(8'h0e, c3);
            ref_dec = {d3, d2, d1, d0};
        end
    endfunction

    task check_vector;
        input [31:0] vec;
        reg   [31:0] exp_enc;
        reg   [31:0] exp_dec;
        reg   [31:0] saved_enc;
        begin
            mix_in = vec;
            #5;
            exp_enc = ref_enc(vec);
            exp_dec = ref_dec(vec);

            if (mix_out_enc !== exp_enc)
                $fatal(1, "FAIL: enc mix_in=%h expected=%h actual=%h", vec, exp_enc, mix_out_enc);
            if (mix_out_dec !== exp_dec)
                $fatal(1, "FAIL: dec mix_in=%h expected=%h actual=%h", vec, exp_dec, mix_out_dec);

            // Round-trip property: InvMixColumns(MixColumns(x)) == x.
            saved_enc = mix_out_enc;
            mix_in = saved_enc;
            #5;
            if (mix_out_dec !== vec)
                $fatal(1, "FAIL: round-trip vec=%h enc=%h dec=%h", vec, saved_enc, mix_out_dec);

            checks = checks + 1;
        end
    endtask

    integer a, b;
    reg [31:0] lfsr;

    initial begin
        // Zero and all-ones edge cases.
        check_vector(32'h0000_0000);
        check_vector(32'hFFFF_FFFF);
        check_vector(32'h0101_0101);
        check_vector(32'h8080_8080);

        // Standard AES FIPS-197 test vectors.
        check_vector(32'hd4bf_5d30);
        check_vector(32'hdb13_5345);
        check_vector(32'hf20a_225c);
        check_vector(32'h0101_0101);
        check_vector(32'hc6c6_c6c6);

        // Explicitly hit sum_p0 == 0, sum_p3 == 0, y0_y1_same, y0_y1_distinct.
        check_vector(32'h1234_2678); // 12^34^26 = 00 -> sum_p0 == 0
        check_vector(32'h5512_3426); // 12^34^26 = 00 -> sum_p3 == 0
        check_vector(32'hAA55_AA55); // c2^c0 == 0 == c3^c1
        check_vector(32'h1234_5678); // all bytes distinct

        // Exhaustively cover all 16 pairs of (y0_upper_bits, y1_upper_bits) in {00,01,10,11}^2.
        for (a = 0; a < 4; a = a + 1) begin
            for (b = 0; b < 4; b = b + 1) begin
                check_vector({b[1:0], 6'h13, a[1:0], 6'h27, 8'h05, 8'h09});
            end
        end

        // Pseudo-random sweep across 64 vectors.
        lfsr = 32'hACE1_1357;
        for (a = 0; a < 64; a = a + 1) begin
            lfsr = {lfsr[30:0], lfsr[31] ^ lfsr[21] ^ lfsr[1] ^ lfsr[0]};
            check_vector(lfsr);
        end

        $display("PASS: mix_columns reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: mix_columns reference testbench");
    end

endmodule
