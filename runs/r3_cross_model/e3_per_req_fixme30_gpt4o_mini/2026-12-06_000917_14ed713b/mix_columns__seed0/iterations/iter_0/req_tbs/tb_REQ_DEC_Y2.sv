module tb_REQ_DEC_Y2;

    // DUT signals
    reg [31:0] mix_in;
    wire [31:0] mix_out_enc;
    wire [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check the expected output
    task check_y2(input logic [7:0] y0, input logic [7:0] y1, input logic [7:0] expected_y2);
        logic [7:0] computed_y2;
        computed_y2 = aes_mult_02(y0 ^ y1); // Compute y2 as per the specification

        if (computed_y2 !== expected_y2) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] Expected y2 = %h, got %h", expected_y2, computed_y2);
        end
    endtask

    // Function to perform aes_mult_02
    function logic [7:0] aes_mult_02(input logic [7:0] byte);
        logic [7:0] result;
        result = (byte << 1);
        if (byte[7]) begin
            result = result ^ 8'h1b; // Reduce by the irreducible polynomial
        end
        return result;
    endfunction

    // Test scenarios
    initial begin
        // Test case 1: y0 and y1 are distinct
        mix_in = 32'h01_02_03_04; // Example input
        #10; // Wait for DUT to process
        check_y2(8'h01, 8'h02, 8'h03); // Expected y2 = aes_mult_02(1 ^ 2) = aes_mult_02(3)

        // Test case 2: y0 and y1 are the same
        mix_in = 32'h05_05_05_05; // Example input
        #10; // Wait for DUT to process
        check_y2(8'h05, 8'h05, 8'h0A); // Expected y2 = aes_mult_02(5 ^ 5) = aes_mult_02(0) = 0

        // If all checks pass
        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end

endmodule
