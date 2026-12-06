module tb_REQ_GF_MULT_04;

    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Reference model for aes_mult_02
    // Multiplication by 2 in GF(2^8) with irreducible polynomial 0x11b
    function automatic logic [7:0] aes_mult_02_ref(input logic [7:0] x);
        logic [7:0] result;
        result = x << 1;
        if (x[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // Reference model for aes_mult_04
    // Multiplication by 4 in GF(2^8): aes_mult_04(x) = aes_mult_02(aes_mult_02(x))
    function automatic logic [7:0] aes_mult_04_ref(input logic [7:0] x);
        return aes_mult_02_ref(aes_mult_02_ref(x));
    endfunction

    // Reference model for mix_out_enc (AES MixColumns encryption)
    function automatic logic [31:0] mix_enc_ref(input logic [31:0] col_in);
        logic [7:0] c0, c1, c2, c3;
        logic [7:0] r0, r1, r2, r3;
        c0 = col_in[31:24];
        c1 = col_in[23:16];
        c2 = col_in[15:8];
        c3 = col_in[7:0];
        r0 = aes_mult_02_ref(c0) ^ aes_mult_02_ref(c1) ^ c1 ^ c2 ^ c3;
        r1 = c0 ^ aes_mult_02_ref(c1) ^ aes_mult_02_ref(c2) ^ c2 ^ c3;
        r2 = c0 ^ c1 ^ aes_mult_02_ref(c2) ^ aes_mult_02_ref(c3) ^ c3;
        r3 = aes_mult_02_ref(c0) ^ c0 ^ c1 ^ c2 ^ aes_mult_02_ref(c3);
        return {r0, r1, r2, r3};
    endfunction

    // Reference model for mix_out_dec (AES inverse MixColumns)
    // Uses standard AES inverse coefficients: 0x0e, 0x0b, 0x0d, 0x09
    function automatic logic [7:0] aes_mult_0e(input logic [7:0] x);
        return aes_mult_02_ref(aes_mult_02_ref(aes_mult_02_ref(x))) ^
               aes_mult_02_ref(aes_mult_02_ref(x)) ^
               aes_mult_02_ref(x);
    endfunction

    function automatic logic [7:0] aes_mult_0b(input logic [7:0] x);
        return aes_mult_02_ref(aes_mult_02_ref(aes_mult_02_ref(x))) ^
               aes_mult_02_ref(x) ^ x;
    endfunction

    function automatic logic [7:0] aes_mult_0d(input logic [7:0] x);
        return aes_mult_02_ref(aes_mult_02_ref(aes_mult_02_ref(x))) ^
               aes_mult_02_ref(aes_mult_02_ref(x)) ^ x;
    endfunction

    function automatic logic [7:0] aes_mult_09(input logic [7:0] x);
        return aes_mult_02_ref(aes_mult_02_ref(aes_mult_02_ref(x))) ^ x;
    endfunction

    function automatic logic [31:0] mix_dec_ref(input logic [31:0] col_in);
        logic [7:0] c0, c1, c2, c3;
        logic [7:0] r0, r1, r2, r3;
        c0 = col_in[31:24];
        c1 = col_in[23:16];
        c2 = col_in[15:8];
        c3 = col_in[7:0];
        r0 = aes_mult_0e(c0) ^ aes_mult_0b(c1) ^ aes_mult_0d(c2) ^ aes_mult_09(c3);
        r1 = aes_mult_09(c0) ^ aes_mult_0e(c1) ^ aes_mult_0b(c2) ^ aes_mult_0d(c3);
        r2 = aes_mult_0d(c0) ^ aes_mult_09(c1) ^ aes_mult_0e(c2) ^ aes_mult_0b(c3);
        r3 = aes_mult_0b(c0) ^ aes_mult_0d(c1) ^ aes_mult_09(c2) ^ aes_mult_0e(c3);
        return {r0, r1, r2, r3};
    endfunction

    // Task to apply stimulus and check both outputs
    task automatic test_scenario(
        input string scenario_name,
        input logic [7:0] c0, c1, c2, c3
    );
        logic [31:0] expected_enc, expected_dec;
        logic [31:0] actual_enc, actual_dec;

        mix_in = {c0, c1, c2, c3};
        #1; // Allow combinational logic to settle

        actual_enc = mix_out_enc;
        actual_dec = mix_out_dec;

        expected_enc = mix_enc_ref(mix_in);
        expected_dec = mix_dec_ref(mix_in);

        if (actual_enc !== expected_enc) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] Scenario %s: Encryption output mismatch. Input=%08h, Expected=%08h, Got=%08h",
                   scenario_name, mix_in, expected_enc, actual_enc);
        end

        if (actual_dec !== expected_dec) begin
            $fatal(1, "FAIL: [REQ_GF_MULT_04] Scenario %s: Decryption output mismatch. Input=%08h, Expected=%08h, Got=%08h",
                   scenario_name, mix_in, expected_dec, actual_dec);
        end
    endtask

    // Testbench main
    initial begin
        // Wait for initial stabilization
        #10;

        // The scenarios target the aes_mult_04 function behavior.
        // aes_mult_04 is used in decryption on XOR pairs: (c0^c1), (c1^c2), (c2^c3), (c3^c0).
        // We need to cover all combinations of the upper two bits (bits 7 and 6) of these XOR results,
        // as these bits control the conditional XORs with 0x1b and 0x36.
        //
        // The scenarios are:
        // y0_upper_bits_00: bits[7:6] = 00 for (c0^c1)
        // y0_upper_bits_01: bits[7:6] = 01 for (c0^c1)
        // y0_upper_bits_10: bits[7:6] = 10 for (c0^c1)
        // y0_upper_bits_11: bits[7:6] = 11 for (c0^c1)
        // y1_upper_bits_00: bits[7:6] = 00 for (c1^c2)
        // y1_upper_bits_01: bits[7:6] = 01 for (c1^c2)
        // y1_upper_bits_10: bits[7:6] = 10 for (c1^c2)
        // y1_upper_bits_11: bits[7:6] = 11 for (c1^c2)
        //
        // We set c0, c1, c2, c3 to achieve these XOR patterns while keeping other bytes
        // such that the overall decryption output can be verified.

        // y0_upper_bits_00: c0^c1 has bits[7:6]=00
        // Let c0=8'h00, c1=8'h00 => c0^c1=8'h00 (bits[7:6]=00)
        // Set c2=8'h00, c3=8'h00 for simplicity
        test_scenario("y0_upper_bits_00", 8'h00, 8'h00, 8'h00, 8'h00);

        // y0_upper_bits_01: c0^c1 has bits[7:6]=01
        // Let c0=8'h40, c1=8'h00 => c0^c1=8'h40 (bits[7:6]=01)
        test_scenario("y0_upper_bits_01", 8'h40, 8'h00, 8'h00, 8'h00);

        // y0_upper_bits_10: c0^c1 has bits[7:6]=10
        // Let c0=8'h80, c1=8'h00 => c0^c1=8'h80 (bits[7:6]=10)
        test_scenario("y0_upper_bits_10", 8'h80, 8'h00, 8'h00, 8'h00);

        // y0_upper_bits_11: c0^c1 has bits[7:6]=11
        // Let c0=8'hC0, c1=8'h00 => c0^c1=8'hC0 (bits[7:6]=11)
        test_scenario("y0_upper_bits_11", 8'hC0, 8'h00, 8'h00, 8'h00);

        // y1_upper_bits_00: c1^c2 has bits[7:6]=00
        // Let c1=8'h00, c2=8'h00 => c1^c2=8'h00 (bits[7:6]=00)
        // Keep c0, c3 arbitrary but consistent
        test_scenario("y1_upper_bits_00", 8'h00, 8'h00, 8'h00, 8'h00);

        // y1_upper_bits_01: c1^c2 has bits[7:6]=01
        // Let c1=8'h40, c2=8'h00 => c1^c2=8'h40 (bits[7:6]=01)
        test_scenario("y1_upper_bits_01", 8'h00, 8'h40, 8'h00, 8'h00);

        // y1_upper_bits_10: c1^c2 has bits[7:6]=10
        // Let c1=8'h80, c2=8'h00 => c1^c2=8'h80 (bits[7:6]=10)
        test_scenario("y1_upper_bits_10", 8'h00, 8'h80, 8'h00, 8'h00);

        // y1_upper_bits_11: c1^c2 has bits[7:6]=11
        // Let c1=8'hC0, c2=8'h00 => c1^c2=8'hC0 (bits[7:6]=11)
        test_scenario("y1_upper_bits_11", 8'h00, 8'hC0, 8'h00, 8'h00);

        // Additional corner cases: test with all bytes non-zero to ensure
        // the aes_mult_04 function works correctly in combination with other operations.
        // This also covers the other XOR pairs (c2^c3) and (c3^c0) indirectly.
        test_scenario("all_nonzero_1", 8'h12, 8'h34, 8'h56, 8'h78);
        test_scenario("all_nonzero_2", 8'hFF, 8'hFF, 8'hFF, 8'hFF);
        test_scenario("all_nonzero_3", 8'h01, 8'h02, 8'h04, 8'h08);
        test_scenario("all_nonzero_4", 8'h80, 8'h40, 8'h20, 8'h10);

        $display("PASS: [REQ_GF_MULT_04]");
        $finish;
    end

endmodule
