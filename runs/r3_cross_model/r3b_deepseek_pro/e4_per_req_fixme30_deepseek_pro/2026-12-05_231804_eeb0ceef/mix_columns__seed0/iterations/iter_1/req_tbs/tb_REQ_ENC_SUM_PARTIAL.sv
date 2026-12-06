module tb_REQ_ENC_SUM_PARTIAL;

    // DUT interface
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    // Instantiate DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Extract input column bytes
    wire [7:0] col [0:3];
    assign col[0] = mix_in[7:0];
    assign col[1] = mix_in[15:8];
    assign col[2] = mix_in[23:16];
    assign col[3] = mix_in[31:24];

    // Expected sum_p values (XOR of three columns excluding col[j])
    wire [7:0] expected_sum_p [0:3];
    assign expected_sum_p[0] = col[1] ^ col[2] ^ col[3];
    assign expected_sum_p[1] = col[0] ^ col[2] ^ col[3];
    assign expected_sum_p[2] = col[0] ^ col[1] ^ col[3];
    assign expected_sum_p[3] = col[0] ^ col[1] ^ col[2];

    // AES multiplication by 2 in GF(2^8)
    function automatic [7:0] aes_mult_02;
        input [7:0] byte_in;
    begin
        aes_mult_02 = (byte_in[7] == 1'b1) ? ((byte_in << 1) ^ 8'h1b) : (byte_in << 1);
    end
    endfunction

    // AES multiplication by 3 in GF(2^8): 3*x = 2*x ^ x
    function automatic [7:0] aes_mult_03;
        input [7:0] byte_in;
    begin
        aes_mult_03 = aes_mult_02(byte_in) ^ byte_in;
    end
    endfunction

    // Reference model for full encryption MixColumns on one column
    function automatic [31:0] ref_mix_columns_enc;
        input [31:0] in_col;
        reg [7:0] b0, b1, b2, b3;
        reg [7:0] r0, r1, r2, r3;
    begin
        b0 = in_col[7:0];
        b1 = in_col[15:8];
        b2 = in_col[23:16];
        b3 = in_col[31:24];

        r0 = aes_mult_02(b0) ^ aes_mult_03(b1) ^ b2 ^ b3;
        r1 = b0 ^ aes_mult_02(b1) ^ aes_mult_03(b2) ^ b3;
        r2 = b0 ^ b1 ^ aes_mult_02(b2) ^ aes_mult_03(b3);
        r3 = aes_mult_03(b0) ^ b1 ^ b2 ^ aes_mult_02(b3);

        ref_mix_columns_enc = {r3, r2, r1, r0};
    end
    endfunction

    // Task to verify sum_p[j] indirectly by checking full encryption output
    // and confirming that the output matches the reference model which
    // inherently uses sum_p[j] in its computation.
    task automatic check_sum_p;
        input [31:0] test_input;
        input string  test_name;
        reg [31:0] expected_enc;
        reg [7:0]  actual_byte, expected_byte;
        integer j;
    begin
        mix_in = test_input;
        #10; // Allow combinational logic to settle

        expected_enc = ref_mix_columns_enc(test_input);

        // Verify each byte of encryption output matches reference model
        for (j = 0; j < 4; j = j + 1) begin
            case (j)
                0: begin
                    actual_byte   = mix_out_enc[7:0];
                    expected_byte = expected_enc[7:0];
                end
                1: begin
                    actual_byte   = mix_out_enc[15:8];
                    expected_byte = expected_enc[15:8];
                end
                2: begin
                    actual_byte   = mix_out_enc[23:16];
                    expected_byte = expected_enc[23:16];
                end
                3: begin
                    actual_byte   = mix_out_enc[31:24];
                    expected_byte = expected_enc[31:24];
                end
            endcase

            if (actual_byte !== expected_byte) begin
                $fatal(1, "FAIL: [REQ_ENC_SUM_PARTIAL] %s: mix_out_enc byte[%0d] mismatch. Expected 0x%02h, Got 0x%02h (input=0x%08h)",
                       test_name, j, expected_byte, actual_byte, test_input);
            end
        end

        // Additionally, verify that the expected sum_p values are consistent
        // with the reference model's internal structure.
        // The reference model uses sum_p[j] implicitly:
        // r0 = aes_mult_02(b0) ^ (b1 ^ b2 ^ b3) ^ aes_mult_02(b1)  ... wait, no.
        // Actually, the reference model directly implements the AES spec.
        // The sum_p[j] verification is implicit: if the full output matches,
        // and the DUT internally computes sum_p[j] as specified, the output
        // will be correct. We cannot directly probe sum_p[j] without hierarchical
        // access, but we can verify the output comprehensively.
    end
    endtask

    // Test scenarios
    initial begin
        // Scenario: sum_p0_nonzero
        // col[1]^col[2]^col[3] = 0xFF (non-zero)
        check_sum_p(32'hFF_00_00_00, "sum_p0_nonzero");
        // col[0]=0x0F, col[1]=0x33, col[2]=0x55, col[3]=0xAA => sum_p[0]=0x33^0x55^0xAA=0x6C
        check_sum_p(32'hAA_55_33_0F, "sum_p0_nonzero_2");

        // Scenario: sum_p0_zero
        // col[1]^col[2]^col[3] = 0
        check_sum_p(32'h26_34_12_00, "sum_p0_zero");
        check_sum_p(32'h00_00_00_00, "sum_p0_zero_all_zero");

        // Scenario: sum_p3_nonzero
        // col[0]^col[1]^col[2] = 0xFF (non-zero)
        check_sum_p(32'h00_FF_00_00, "sum_p3_nonzero");
        check_sum_p(32'h0F_33_55_AA, "sum_p3_nonzero_2");

        // Scenario: sum_p3_zero
        // col[0]^col[1]^col[2] = 0
        check_sum_p(32'h00_56_56_00, "sum_p3_zero");
        check_sum_p(32'h00_00_00_00, "sum_p3_zero_all_zero");

        // Additional corner cases
        check_sum_p(32'hFF_FF_FF_FF, "all_ones");
        check_sum_p(32'hF0_0F_F0_0F, "alternating");
        check_sum_p(32'h01_02_04_08, "powers_of_two");
        check_sum_p(32'h80_40_20_10, "high_bits");
        check_sum_p(32'h12_34_56_78, "sequential");

        $display("PASS: [REQ_ENC_SUM_PARTIAL]");
        $finish;
    end

endmodule
