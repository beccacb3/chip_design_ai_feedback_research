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

    // Reference model: Galois Field multiplication by 2 in GF(2^8)
    // Left-shift by 1, then XOR with 0x1b if MSB was set
    function automatic [7:0] gf_mult_02_ref(input [7:0] byte_in);
        reg [7:0] shifted;
        reg [7:0] result;
        begin
            shifted = byte_in << 1;
            if (byte_in[7])
                result = shifted ^ 8'h1b;
            else
                result = shifted;
            gf_mult_02_ref = result;
        end
    endfunction

    // Task to test a single byte through the DUT
    // We set mix_in such that all four bytes are the same test_byte,
    // then check that each byte of mix_out_enc equals the expected result.
    // This isolates the aes_mult_02 function because the encryption output
    // for identical bytes simplifies to: out_byte = aes_mult_02(byte) ^ byte ^ byte ^ byte
    // = aes_mult_02(byte) ^ byte (since byte^byte^byte = byte).
    // Wait: Let's derive the expected output for identical bytes.
    // AES MixColumns for encryption:
    // out[0] = 2*a + 3*b + 1*c + 1*d
    // out[1] = 1*a + 2*b + 3*c + 1*d
    // out[2] = 1*a + 1*b + 2*c + 3*d
    // out[3] = 3*a + 1*b + 1*c + 2*d
    // If a=b=c=d = X:
    // out[0] = 2*X + 3*X + 1*X + 1*X = (2+3+1+1)*X = 7*X? No, addition is XOR in GF(2^8).
    // 2*X ^ 3*X ^ X ^ X = (2*X ^ 3*X) ^ (X ^ X) = (2*X ^ 3*X) ^ 0 = 2*X ^ 3*X.
    // 3*X = 2*X ^ X. So 2*X ^ (2*X ^ X) = X.
    // So out[0] = X.
    // Similarly all outputs = X.
    // That doesn't help isolate aes_mult_02.
    // Better approach: Use the decryption output to verify aes_mult_02 indirectly?
    // The specification says: "The aes_mult_02 function performs Galois Field (2^8) multiplication by 2".
    // We can test it by setting mix_in to specific patterns and checking mix_out_enc and mix_out_dec.
    // But the DUT does not expose aes_mult_02 directly. We must infer its behavior from outputs.
    // However, the requirement is to test REQ_GF_MULT_02. We can do this by setting mix_in such that
    // the output depends solely on aes_mult_02 of a known byte.
    // For encryption: mix_out_enc[7:0] = 2*a ^ 3*b ^ c ^ d.
    // If we set b=c=d=0, then mix_out_enc[7:0] = 2*a.
    // Similarly, mix_out_enc[15:8] = a ^ 2*b ^ 3*c ^ d. With a=c=d=0, this becomes 2*b.
    // So we can test aes_mult_02 by zeroing three bytes and varying the fourth.
    // We'll test all 256 possible input bytes for both MSB set and clear scenarios.

    task automatic test_aes_mult_02_byte(input [7:0] byte_val);
        reg [31:0] expected_enc;
        reg [7:0]  mult_result;
        begin
            mult_result = gf_mult_02_ref(byte_val);

            // Test byte in position 0 (mix_in[7:0])
            mix_in = {24'h000000, byte_val};
            #1;
            expected_enc = {24'h000000, mult_result};
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte0 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Test byte in position 1 (mix_in[15:8])
            mix_in = {16'h0000, byte_val, 8'h00};
            #1;
            expected_enc = {16'h0000, mult_result, 8'h00};
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte1 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Test byte in position 2 (mix_in[23:16])
            mix_in = {8'h00, byte_val, 16'h0000};
            #1;
            expected_enc = {8'h00, mult_result, 16'h0000};
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte2 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Test byte in position 3 (mix_in[31:24])
            mix_in = {byte_val, 24'h000000};
            #1;
            expected_enc = {mult_result, 24'h000000};
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte3 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end
        end
    endtask

    initial begin
        test_count = 0;
        pass_count = 0;

        // Test all 256 possible byte values
        for (i = 0; i < 256; i = i + 1) begin
            test_byte = i[7:0];
            test_aes_mult_02_byte(test_byte);
            test_count = test_count + 1;
        end

        // Additional explicit corner cases for MSB set and clear
        // MSB clear: 0x00, 0x01, 0x7F
        // MSB set:   0x80, 0xFF, 0x81
        // These are already covered in the loop, but we can add explicit checks for clarity.
        // The loop already covers all, so no need to duplicate.

        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
