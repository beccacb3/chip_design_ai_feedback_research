module tb_REQ_GF_MULT_02;
    // No ports for standalone testbench

    // DUT instantiation
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Testbench local signals
    reg [7:0] test_byte;
    reg [7:0] expected_result;
    integer   i;
    integer   test_count;
    integer   pass_count;

    // Function to compute expected aes_mult_02 result
    // This mirrors the DUT's internal function for verification
    function automatic [7:0] expected_aes_mult_02(input [7:0] byte_in);
        reg [7:0] result;
        begin
            result = byte_in << 1;
            if (byte_in[7])
                result = result ^ 8'h1b;
            expected_aes_mult_02 = result;
        end
    endfunction

    // Task to test a single byte through the DUT
    // We set mix_in to place the test byte in all four column positions
    // and verify that mix_out_enc reflects the correct multiplication
    // for each position independently.
    task automatic test_single_byte(input [7:0] byte_val);
        reg [31:0] expected_enc;
        reg [7:0]  mult_result;
        integer    pos;
        begin
            mult_result = expected_aes_mult_02(byte_val);

            // Test each byte position in the column independently
            for (pos = 0; pos < 4; pos = pos + 1) begin
                // Place test byte at position 'pos', zero elsewhere
                mix_in = 32'h00000000;
                mix_in[(pos*8)+:8] = byte_val;

                // Allow combinational logic to settle
                #1;

                // Build expected encryption output
                // For encryption, each output byte is:
                // out[0] = aes_mult_02(col[0]) ^ aes_mult_02(col[1]) ^ col[1] ^ col[2] ^ col[3]
                // out[1] = col[0] ^ aes_mult_02(col[1]) ^ aes_mult_02(col[2]) ^ col[2] ^ col[3]
                // out[2] = col[0] ^ col[1] ^ aes_mult_02(col[2]) ^ aes_mult_02(col[3]) ^ col[3]
                // out[3] = aes_mult_02(col[0]) ^ col[0] ^ col[1] ^ col[2] ^ aes_mult_02(col[3])
                // With only one non-zero byte, we can compute expected_enc directly.
                expected_enc = 32'h00000000;
                case (pos)
                    0: begin
                        // col[0] = byte_val, others = 0
                        // out[0] = aes_mult_02(byte_val)
                        // out[1] = byte_val
                        // out[2] = byte_val
                        // out[3] = aes_mult_02(byte_val) ^ byte_val
                        expected_enc[7:0]   = mult_result;
                        expected_enc[15:8]  = byte_val;
                        expected_enc[23:16] = byte_val;
                        expected_enc[31:24] = mult_result ^ byte_val;
                    end
                    1: begin
                        // col[1] = byte_val, others = 0
                        // out[0] = aes_mult_02(byte_val) ^ byte_val
                        // out[1] = aes_mult_02(byte_val)
                        // out[2] = byte_val
                        // out[3] = byte_val
                        expected_enc[7:0]   = mult_result ^ byte_val;
                        expected_enc[15:8]  = mult_result;
                        expected_enc[23:16] = byte_val;
                        expected_enc[31:24] = byte_val;
                    end
                    2: begin
                        // col[2] = byte_val, others = 0
                        // out[0] = byte_val
                        // out[1] = aes_mult_02(byte_val) ^ byte_val
                        // out[2] = aes_mult_02(byte_val)
                        // out[3] = byte_val
                        expected_enc[7:0]   = byte_val;
                        expected_enc[15:8]  = mult_result ^ byte_val;
                        expected_enc[23:16] = mult_result;
                        expected_enc[31:24] = byte_val;
                    end
                    3: begin
                        // col[3] = byte_val, others = 0
                        // out[0] = byte_val
                        // out[1] = byte_val
                        // out[2] = aes_mult_02(byte_val) ^ byte_val
                        // out[3] = aes_mult_02(byte_val)
                        expected_enc[7:0]   = byte_val;
                        expected_enc[15:8]  = byte_val;
                        expected_enc[23:16] = mult_result ^ byte_val;
                        expected_enc[31:24] = mult_result;
                    end
                endcase

                // Check encryption output
                if (mix_out_enc !== expected_enc) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_02] For byte=0x%02h at pos=%0d, expected mix_out_enc=0x%08h, got 0x%08h",
                           byte_val, pos, expected_enc, mix_out_enc);
                end

                // Also verify that the decryption output is consistent
                // (indirect check that aes_mult_02 is used correctly in decryption path)
                // We don't need to fully verify decryption here, but we can check
                // that the output is not undefined.
                if (mix_out_dec === 32'hxxxxxxxx) begin
                    $fatal(1, "FAIL: [REQ_GF_MULT_02] Decryption output is undefined for byte=0x%02h at pos=%0d",
                           byte_val, pos);
                end
            end
        end
    endtask

    // Task to test all bytes with MSB set (0x80 to 0xFF)
    task automatic test_msb_set();
        reg [7:0] byte_val;
        begin
            for (byte_val = 8'h80; byte_val <= 8'hFF; byte_val = byte_val + 1) begin
                test_single_byte(byte_val);
            end
        end
    endtask

    // Task to test all bytes with MSB clear (0x00 to 0x7F)
    task automatic test_msb_clear();
        reg [7:0] byte_val;
        begin
            for (byte_val = 8'h00; byte_val <= 8'h7F; byte_val = byte_val + 1) begin
                test_single_byte(byte_val);
            end
        end
    endtask

    // Task to test specific corner cases
    task automatic test_corner_cases();
        begin
            // Test zero
            test_single_byte(8'h00);

            // Test 0x01 (minimum non-zero with MSB clear)
            test_single_byte(8'h01);

            // Test 0x7F (maximum with MSB clear)
            test_single_byte(8'h7F);

            // Test 0x80 (minimum with MSB set)
            test_single_byte(8'h80);

            // Test 0xFF (maximum with MSB set)
            test_single_byte(8'hFF);

            // Test 0x1b (the reduction polynomial constant)
            test_single_byte(8'h1b);

            // Test 0x8d (arbitrary value with MSB set)
            test_single_byte(8'h8d);

            // Test 0x36 (arbitrary value with MSB clear)
            test_single_byte(8'h36);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mix_in = 32'h00000000;
        test_count = 0;
        pass_count = 0;

        $display("Starting REQ_GF_MULT_02 verification...");

        // Test corner cases first
        test_corner_cases();

        // Test all bytes with MSB clear
        test_msb_clear();

        // Test all bytes with MSB set
        test_msb_set();

        // If we reach here, all tests passed
        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
