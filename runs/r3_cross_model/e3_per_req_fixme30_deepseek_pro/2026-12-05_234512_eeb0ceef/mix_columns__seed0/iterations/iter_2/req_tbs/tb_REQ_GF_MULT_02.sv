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
    integer   i;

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

    // Reference model: Galois Field multiplication by 3 in GF(2^8)
    // 3 * a = 2 * a ^ a
    function automatic [7:0] gf_mult_03_ref(input [7:0] byte_in);
        reg [7:0] result;
        begin
            result = gf_mult_02_ref(byte_in) ^ byte_in;
            gf_mult_03_ref = result;
        end
    endfunction

    // Compute full 32-bit expected mix_out_enc given four input bytes
    // AES MixColumns encryption:
    // out[0] = 2*a ^ 3*b ^ 1*c ^ 1*d
    // out[1] = 1*a ^ 2*b ^ 3*c ^ 1*d
    // out[2] = 1*a ^ 1*b ^ 2*c ^ 3*d
    // out[3] = 3*a ^ 1*b ^ 1*c ^ 2*d
    // DUT output byte ordering: mix_out_enc[31:24]=out1, [23:16]=out2, [15:8]=out3, [7:0]=out0
    function automatic [31:0] expected_mix_out_enc(
        input [7:0] a, input [7:0] b, input [7:0] c, input [7:0] d
    );
        reg [7:0] out0, out1, out2, out3;
        begin
            out0 = gf_mult_02_ref(a) ^ gf_mult_03_ref(b) ^ c ^ d;
            out1 = a ^ gf_mult_02_ref(b) ^ gf_mult_03_ref(c) ^ d;
            out2 = a ^ b ^ gf_mult_02_ref(c) ^ gf_mult_03_ref(d);
            out3 = gf_mult_03_ref(a) ^ b ^ c ^ gf_mult_02_ref(d);
            // DUT byte ordering: {out1, out2, out3, out0}
            expected_mix_out_enc = {out1, out2, out3, out0};
        end
    endfunction

    // Task to test aes_mult_02 by placing a single byte in one position
    // and zeroing the other three bytes. The full expected output is
    // computed using the complete MixColumns formula.
    task automatic test_aes_mult_02_byte(input [7:0] byte_val);
        reg [31:0] expected_enc;
        reg [7:0]  a, b, c, d;
        begin
            // Test byte in position 0 (mix_in[7:0])
            a = byte_val; b = 8'h00; c = 8'h00; d = 8'h00;
            mix_in = {d, c, b, a};
            #1;
            expected_enc = expected_mix_out_enc(a, b, c, d);
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte0 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Test byte in position 1 (mix_in[15:8])
            a = 8'h00; b = byte_val; c = 8'h00; d = 8'h00;
            mix_in = {d, c, b, a};
            #1;
            expected_enc = expected_mix_out_enc(a, b, c, d);
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte1 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Test byte in position 2 (mix_in[23:16])
            a = 8'h00; b = 8'h00; c = byte_val; d = 8'h00;
            mix_in = {d, c, b, a};
            #1;
            expected_enc = expected_mix_out_enc(a, b, c, d);
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte2 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end

            // Test byte in position 3 (mix_in[31:24])
            a = 8'h00; b = 8'h00; c = 8'h00; d = byte_val;
            mix_in = {d, c, b, a};
            #1;
            expected_enc = expected_mix_out_enc(a, b, c, d);
            if (mix_out_enc !== expected_enc) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] aes_mult_02(%h) in byte3 failed. Expected %h, got %h",
                       byte_val, expected_enc, mix_out_enc);
            end
        end
    endtask

    initial begin
        // Test all 256 possible byte values
        // This covers both MSB set (0x80-0xFF) and MSB clear (0x00-0x7F) scenarios
        for (i = 0; i < 256; i = i + 1) begin
            test_byte = i[7:0];
            test_aes_mult_02_byte(test_byte);
        end

        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
