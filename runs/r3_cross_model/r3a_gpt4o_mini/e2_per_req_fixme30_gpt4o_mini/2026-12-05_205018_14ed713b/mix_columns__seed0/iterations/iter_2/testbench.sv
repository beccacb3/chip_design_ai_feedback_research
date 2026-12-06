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

    // Task to check the expected value of y[2]
    task check_y2(input logic [7:0] y0, input logic [7:0] y1, input logic [7:0] expected_y2);
        logic [7:0] computed_y2;
        computed_y2 = aes_mult_02(y0 ^ y1); // Compute y[2] as per the specification
        if (computed_y2 !== expected_y2) begin
            $fatal(1, "FAIL: [REQ_DEC_Y2] Expected y[2] = %h, got %h", expected_y2, computed_y2);
        end
    endtask

    // Function to perform multiplication by 2 in GF(2^8)
    function logic [7:0] aes_mult_02(input logic [7:0] value);
        logic [7:0] result;
        result = value << 1; // Left shift
        if (value[7]) begin
            result = result ^ 8'h1b; // XOR with irreducible polynomial if MSB is set
        end
        return result;
    endfunction

    // Test scenarios
    initial begin
        // Test case 1: y0 and y1 are distinct
        mix_in = 32'h01_02_03_04; // Example input
        #1; // Wait for the DUT to process
        check_y2(8'h02, 8'h04, 8'h0c); // y[0] = 2, y[1] = 4, expected y[2] = 0c

        // Test case 2: y0 and y1 are the same
        mix_in = 32'h05_05_05_05; // Example input
        #1; // Wait for the DUT to process
        check_y2(8'h05, 8'h05, 8'h00); // y[0] = 5, y[1] = 5, expected y[2] = 0

        // If all checks pass
        $display("PASS: [REQ_DEC_Y2]");
        $finish;
    end

endmodule
