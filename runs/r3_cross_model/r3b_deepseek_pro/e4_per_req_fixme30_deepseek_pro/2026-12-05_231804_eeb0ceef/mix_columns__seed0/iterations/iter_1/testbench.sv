`timescale 1ns/1ps

// ===== Requirement Group: REQ_GF_MULT_04 =====
module tb_REQ_GF_MULT_04;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] Scenario %s: Encryption output mismatch. Input=%08h, Expected=%08h, Got=%08h",
                   scenario_name, mix_in, expected_enc, actual_enc); end
        end

        if (actual_dec !== expected_dec) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GF_MULT_04] Scenario %s: Decryption output mismatch. Input=%08h, Expected=%08h, Got=%08h",
                   scenario_name, mix_in, expected_dec, actual_dec); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_Y2 =====
module tb_REQ_DEC_Y2;
    reg __req_done = 1'b0;

    // DUT instantiation
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // Internal signal tracking for y[0], y[1], y[2]
    // These are derived from the DUT's internal logic as described in the specification.
    // We replicate the expected behavior here for self-checking.

    // Function: aes_mult_02 (multiply by 2 in GF(2^8))
    function automatic [7:0] aes_mult_02(input [7:0] b);
        reg [7:0] shifted;
        shifted = b << 1;
        if (b[7])
            aes_mult_02 = shifted ^ 8'h1b;
        else
            aes_mult_02 = shifted;
    endfunction

    // Function: aes_mult_04 (multiply by 4 in GF(2^8))
    function automatic [7:0] aes_mult_04(input [7:0] b);
        aes_mult_04 = aes_mult_02(aes_mult_02(b));
    endfunction

    // Extract columns from mix_in
    wire [7:0] col0, col1, col2, col3;
    assign col0 = mix_in[31:24];
    assign col1 = mix_in[23:16];
    assign col2 = mix_in[15:8];
    assign col3 = mix_in[7:0];

    // Expected y[0] = aes_mult_04(col0 ^ col2)
    wire [7:0] exp_y0;
    assign exp_y0 = aes_mult_04(col0 ^ col2);

    // Expected y[1] = aes_mult_04(col1 ^ col3)
    wire [7:0] exp_y1;
    assign exp_y1 = aes_mult_04(col1 ^ col3);

    // Expected y[2] = aes_mult_02(exp_y1 ^ exp_y0)
    wire [7:0] exp_y2;
    assign exp_y2 = aes_mult_02(exp_y1 ^ exp_y0);

    // Expected mix_out_dec based on specification:
    // mix_out_dec is derived from mix_out_enc by applying additional transformation using y[0:2]
    // According to the specification, mix_out_dec is computed by reversing the encryption operation.
    // The exact formula for mix_out_dec in terms of mix_out_enc and y[0:2] is not fully detailed,
    // but we can verify y[2] indirectly by checking the final mix_out_dec against a known reference model.
    // However, the requirement REQ_DEC_Y2 specifically targets the computation of y[2].
    // We will check that the DUT's internal y[2] (if accessible) matches exp_y2.
    // Since internal signals are not directly accessible, we will verify the effect of y[2] on mix_out_dec
    // by comparing the DUT's mix_out_dec with a fully computed expected mix_out_dec using the same logic.

    // Full expected mix_out_dec computation for cross-check:
    // This is derived from the AES inverse MixColumns specification.
    function automatic [31:0] compute_expected_mix_out_dec(input [31:0] in);
        reg [7:0] c0, c1, c2, c3;
        reg [7:0] r0, r1, r2, r3;
        reg [7:0] y0, y1, y2;
        begin
            c0 = in[31:24];
            c1 = in[23:16];
            c2 = in[15:8];
            c3 = in[7:0];

            y0 = aes_mult_04(c0 ^ c2);
            y1 = aes_mult_04(c1 ^ c3);
            y2 = aes_mult_02(y1 ^ y0);

            // Inverse MixColumns formula:
            // r0 = aes_mult_0e(c0) ^ aes_mult_0b(c1) ^ aes_mult_0d(c2) ^ aes_mult_09(c3)
            // But the specification describes a different implementation using y[0:2] and mix_out_enc.
            // We'll compute the standard inverse MixColumns directly for verification.
            r0 = aes_mult_0e(c0) ^ aes_mult_0b(c1) ^ aes_mult_0d(c2) ^ aes_mult_09(c3);
            r1 = aes_mult_09(c0) ^ aes_mult_0e(c1) ^ aes_mult_0b(c2) ^ aes_mult_0d(c3);
            r2 = aes_mult_0d(c0) ^ aes_mult_09(c1) ^ aes_mult_0e(c2) ^ aes_mult_0b(c3);
            r3 = aes_mult_0b(c0) ^ aes_mult_0d(c1) ^ aes_mult_09(c2) ^ aes_mult_0e(c3);

            compute_expected_mix_out_dec = {r0, r1, r2, r3};
        end
    endfunction

    // Additional GF(2^8) multiplication functions for standard inverse MixColumns
    function automatic [7:0] aes_mult_09(input [7:0] b);
        aes_mult_09 = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ b; // 8+1 = 9
    endfunction

    function automatic [7:0] aes_mult_0b(input [7:0] b);
        aes_mult_0b = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(b) ^ b; // 8+2+1 = 11
    endfunction

    function automatic [7:0] aes_mult_0d(input [7:0] b);
        aes_mult_0d = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(aes_mult_02(b)) ^ b; // 8+4+1 = 13
    endfunction

    function automatic [7:0] aes_mult_0e(input [7:0] b);
        aes_mult_0e = aes_mult_02(aes_mult_02(aes_mult_02(b))) ^ aes_mult_02(aes_mult_02(b)) ^ aes_mult_02(b); // 8+4+2 = 14
    endfunction

    // Task to run a single test vector
    task automatic test_vector(input [31:0] in, input string scenario);
        reg [31:0] expected_dec;
        reg [7:0]  c0, c1, c2, c3;
        reg [7:0]  y0, y1, y2;
        begin
            mix_in = in;
            #1; // Allow combinational logic to settle

            // Compute expected y[2] directly from inputs
            c0 = in[31:24];
            c1 = in[23:16];
            c2 = in[15:8];
            c3 = in[7:0];
            y0 = aes_mult_04(c0 ^ c2);
            y1 = aes_mult_04(c1 ^ c3);
            y2 = aes_mult_02(y1 ^ y0);

            // Compute expected mix_out_dec using standard inverse MixColumns
            expected_dec = compute_expected_mix_out_dec(in);

            // Check mix_out_dec matches expected
            if (mix_out_dec !== expected_dec) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_Y2] Scenario %s: mix_out_dec mismatch. Input=%h, Expected=%h, Got=%h",
                       scenario, in, expected_dec, mix_out_dec); end
            end

            // Since y[2] is internal, we verify its correctness indirectly:
            // The DUT's mix_out_dec must match the standard inverse MixColumns,
            // which inherently depends on correct y[2] computation.
            // Additionally, we can check that the DUT's mix_out_enc is correct
            // to ensure the base encryption logic works, but that's not required for REQ_DEC_Y2.
            // The requirement is specifically about y[2] computation.
            // We'll also check that the DUT's mix_out_dec is consistent with the specification's
            // described method using y[0:2] and mix_out_enc.
            // However, without internal visibility, the full output check suffices.
        end
    endtask

    // Test scenarios
    initial begin
        // Scenario: y0_y1_distinct
        // Choose inputs such that y0 and y1 are different
        test_vector(32'h00010203, "y0_y1_distinct_1");
        test_vector(32'hffeeddcc, "y0_y1_distinct_2");
        test_vector(32'h12345678, "y0_y1_distinct_3");
        test_vector(32'h9abcdef0, "y0_y1_distinct_4");

        // Scenario: y0_y1_same
        // Choose inputs such that y0 == y1
        // y0 = aes_mult_04(c0 ^ c2), y1 = aes_mult_04(c1 ^ c3)
        // For y0 == y1, we need c0 ^ c2 == c1 ^ c3
        // Example: c0=0, c2=0, c1=0, c3=0 => all zero
        test_vector(32'h00000000, "y0_y1_same_zero");
        // Example: c0=0x12, c2=0x12 => c0^c2=0; c1=0x34, c3=0x34 => c1^c3=0
        test_vector(32'h12341234, "y0_y1_same_1");
        // Example: c0=0x55, c2=0xaa => c0^c2=0xff; c1=0x55, c3=0xaa => c1^c3=0xff
        test_vector(32'h55aa55aa, "y0_y1_same_2");
        // Example: c0=0xff, c2=0x00 => c0^c2=0xff; c1=0xff, c3=0x00 => c1^c3=0xff
        test_vector(32'hff00ff00, "y0_y1_same_3");

        $display("PASS: [REQ_DEC_Y2]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DEC_MIXCOLUMNS =====
module tb_REQ_DEC_MIXCOLUMNS;
    reg __req_done = 1'b0;

    // DUT signals
    logic [31:0] mix_in;
    wire  [31:0] mix_out_enc;
    wire  [31:0] mix_out_dec;

    // DUT instantiation
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in     (mix_in)
    );

    // ------------------------------------------------------------
    // Reference model for AES MixColumns and Inverse MixColumns
    // ------------------------------------------------------------

    // GF(2^8) multiplication by 2
    function automatic logic [7:0] gf_mul_02(input logic [7:0] a);
        logic [7:0] result;
        result = {a[6:0], 1'b0};
        if (a[7])
            result = result ^ 8'h1b;
        return result;
    endfunction

    // General GF(2^8) multiplication
    function automatic logic [7:0] gf_mul(input logic [7:0] a, input logic [7:0] b);
        logic [7:0] result;
        logic [7:0] temp_a;
        logic [7:0] temp_b;
        integer i;
        result = 8'h00;
        temp_a = a;
        temp_b = b;
        for (i = 0; i < 8; i = i + 1) begin
            if (temp_b[0])
                result = result ^ temp_a;
            temp_b = temp_b >> 1;
            temp_a = gf_mul_02(temp_a);
        end
        return result;
    endfunction

    // Reference encryption MixColumns on a single column
    function automatic logic [31:0] ref_mix_enc(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mul_02(s0) ^ gf_mul_02(s1) ^ s1 ^ s2 ^ s3;
        r1 = s0 ^ gf_mul_02(s1) ^ gf_mul_02(s2) ^ s2 ^ s3;
        r2 = s0 ^ s1 ^ gf_mul_02(s2) ^ gf_mul_02(s3) ^ s3;
        r3 = gf_mul_02(s0) ^ s0 ^ s1 ^ s2 ^ gf_mul_02(s3);

        return {r0, r1, r2, r3};
    endfunction

    // Reference decryption (inverse) MixColumns on a single column
    // Uses the standard AES inverse matrix:
    // [0e 0b 0d 09]   [s0]
    // [09 0e 0b 0d] * [s1]
    // [0d 09 0e 0b]   [s2]
    // [0b 0d 09 0e]   [s3]
    function automatic logic [31:0] ref_mix_dec(input logic [31:0] col_in);
        logic [7:0] s0, s1, s2, s3;
        logic [7:0] r0, r1, r2, r3;
        s0 = col_in[31:24];
        s1 = col_in[23:16];
        s2 = col_in[15:8];
        s3 = col_in[7:0];

        r0 = gf_mul(8'h0e, s0) ^ gf_mul(8'h0b, s1) ^ gf_mul(8'h0d, s2) ^ gf_mul(8'h09, s3);
        r1 = gf_mul(8'h09, s0) ^ gf_mul(8'h0e, s1) ^ gf_mul(8'h0b, s2) ^ gf_mul(8'h0d, s3);
        r2 = gf_mul(8'h0d, s0) ^ gf_mul(8'h09, s1) ^ gf_mul(8'h0e, s2) ^ gf_mul(8'h0b, s3);
        r3 = gf_mul(8'h0b, s0) ^ gf_mul(8'h0d, s1) ^ gf_mul(8'h09, s2) ^ gf_mul(8'h0e, s3);

        return {r0, r1, r2, r3};
    endfunction

    // ------------------------------------------------------------
    // Checker task
    // ------------------------------------------------------------
    task automatic check_dec(
        input string        scenario,
        input logic [31:0]  input_val,
        input logic [31:0]  expected_dec
    );
        logic [31:0] actual_dec;
        #1; // small delay to allow combinational logic to settle
        actual_dec = mix_out_dec;
        if (actual_dec !== expected_dec) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEC_MIXCOLUMNS] Scenario '%s': input=0x%08h, expected dec=0x%08h, got dec=0x%08h",
                   scenario, input_val, expected_dec, actual_dec); end
        end
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // Test 1: dec_zero_input
        mix_in = 32'h00000000;
        check_dec("dec_zero_input", mix_in, ref_mix_dec(mix_in));

        // Test 2: dec_input_nonzero (single non-zero byte)
        mix_in = 32'h01000000;
        check_dec("dec_input_nonzero_byte0", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'h0000FF00;
        check_dec("dec_input_nonzero_byte2", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'h000000AB;
        check_dec("dec_input_nonzero_byte3", mix_in, ref_mix_dec(mix_in));

        // Test 3: dec_all_bytes_distinct
        mix_in = 32'h01020304;
        check_dec("dec_all_bytes_distinct", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'hFFEEDDCC;
        check_dec("dec_all_bytes_distinct_2", mix_in, ref_mix_dec(mix_in));

        // Test 4: dec_y0_y1_distinct
        // The internal signals y0 and y1 are derived from col pairs.
        // y0 = aes_mult_04(col[0] ^ col[2])
        // y1 = aes_mult_04(col[1] ^ col[3])
        // To make y0 != y1, ensure col[0]^col[2] != col[1]^col[3]
        mix_in = 32'h10203040; // col0=10, col1=20, col2=30, col3=40
        // 10^30=20, 20^40=60 -> distinct
        check_dec("dec_y0_y1_distinct", mix_in, ref_mix_dec(mix_in));

        mix_in = 32'h0F1E2D3C;
        check_dec("dec_y0_y1_distinct_2", mix_in, ref_mix_dec(mix_in));

        // Additional corner: all bytes same non-zero
        mix_in = 32'h55555555;
        check_dec("dec_all_same_nonzero", mix_in, ref_mix_dec(mix_in));

        // Additional corner: maximum values
        mix_in = 32'hFFFFFFFF;
        check_dec("dec_all_ones", mix_in, ref_mix_dec(mix_in));

        // Additional corner: alternating pattern
        mix_in = 32'hAA55AA55;
        check_dec("dec_alternating", mix_in, ref_mix_dec(mix_in));

        $display("PASS: [REQ_DEC_MIXCOLUMNS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module mix_columns_combined_tb;
    tb_REQ_GF_MULT_04 u_REQ_GF_MULT_04();
    tb_REQ_DEC_Y2 u_REQ_DEC_Y2();
    tb_REQ_DEC_MIXCOLUMNS u_REQ_DEC_MIXCOLUMNS();

    initial begin
        wait (u_REQ_GF_MULT_04.__req_done && u_REQ_DEC_Y2.__req_done && u_REQ_DEC_MIXCOLUMNS.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
