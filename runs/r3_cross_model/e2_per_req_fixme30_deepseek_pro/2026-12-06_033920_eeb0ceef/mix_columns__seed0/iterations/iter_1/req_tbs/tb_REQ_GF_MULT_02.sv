module tb_REQ_GF_MULT_02;
    // No ports for testbench

    // DUT instantiation
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;
    reg  [31:0] mix_in;

    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Test variables
    reg [7:0] test_byte;
    reg [7:0] expected_result;
    reg [7:0] actual_result;
    integer i;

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
    // We isolate the aes_mult_02 behavior by observing mix_out_enc
    // For a single column input where only one byte is non-zero,
    // the encryption output reveals the multiplication results.
    // Specifically, if we set mix_in = {col[3], col[2], col[1], col[0]}
    // and col[0] = test_byte, col[1]=col[2]=col[3]=0,
    // then mix_out_enc[7:0] = aes_mult_02(test_byte)
    // because the MixColumns formula for byte 0 is:
    // 2*col[0] + 3*col[1] + 1*col[2] + 1*col[3]
    // With col[1]=col[2]=col[3]=0, this reduces to 2*col[0].
    task automatic test_single_byte(input [7:0] byte_val);
        reg [31:0] input_col;
        reg [7:0] observed;
        begin
            // Construct column: only byte 0 is non-zero
            input_col = {24'h000000, byte_val};
            mix_in = input_col;
            #1; // Allow combinational logic to settle
            observed = mix_out_enc[7:0];
            expected_result = gf_mult_02_ref(byte_val);
            if (observed !== expected_result) begin
                $fatal(1, "FAIL: [REQ_GF_MULT_02] For input byte 0x%02h, expected 0x%02h but got 0x%02h",
                       byte_val, expected_result, observed);
            end
        end
    endtask

    // Test procedure
    initial begin
        $display("Starting REQ_GF_MULT_02 tests...");

        // Test all 256 possible byte values
        for (i = 0; i < 256; i = i + 1) begin
            test_byte = i[7:0];
            test_single_byte(test_byte);
        end

        // Additional focused tests for corner cases
        // MSB set (operand_msb_set): values 0x80 to 0xFF
        // Already covered in the loop above, but we can add explicit checks
        // MSB clear (operand_msb_clear): values 0x00 to 0x7F
        // Already covered in the loop above

        // Specific corner: 0x00 (MSB clear, all zeros)
        test_single_byte(8'h00);

        // Specific corner: 0x01 (MSB clear, LSB set)
        test_single_byte(8'h01);

        // Specific corner: 0x80 (MSB set, all other bits zero)
        test_single_byte(8'h80);

        // Specific corner: 0xFF (MSB set, all bits set)
        test_single_byte(8'hFF);

        // Specific corner: 0x7F (MSB clear, all other bits set)
        test_single_byte(8'h7F);

        $display("PASS: [REQ_GF_MULT_02]");
        $finish;
    end

endmodule
