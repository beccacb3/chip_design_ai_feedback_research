module tb_REQ_BYTE_EXTRACTION;

    // DUT signals
    logic [31:0] mix_in;
    logic [31:0] mix_out_enc;
    logic [31:0] mix_out_dec;

    // Instantiate the DUT
    mix_columns dut (
        .mix_out_enc(mix_out_enc),
        .mix_out_dec(mix_out_dec),
        .mix_in(mix_in)
    );

    // Task to check byte extraction
    task check_byte_extraction(logic [31:0] input_data, logic [7:0] expected_col0, logic [7:0] expected_col1, logic [7:0] expected_col2, logic [7:0] expected_col3);
        logic [7:0] col[0:3];
        col[0] = input_data[7:0];   // Least significant byte
        col[1] = input_data[15:8];
        col[2] = input_data[23:16];
        col[3] = input_data[31:24]; // Most significant byte

        // Check each byte against expected values
        if (col[0] !== expected_col0) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] Expected col[0] = %0h, got %0h", expected_col0, col[0]);
        end
        if (col[1] !== expected_col1) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] Expected col[1] = %0h, got %0h", expected_col1, col[1]);
        end
        if (col[2] !== expected_col2) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] Expected col[2] = %0h, got %0h", expected_col2, col[2]);
        end
        if (col[3] !== expected_col3) begin
            $fatal(1, "FAIL: [REQ_BYTE_EXTRACTION] Expected col[3] = %0h, got %0h", expected_col3, col[3]);
        end
    endtask

    // Test scenarios
    initial begin
        // Initialize mix_in to a known value
        mix_in = 32'h00000000;

        // Test case 1: byte0_distinct
        mix_in = 32'h01_23_45_67; // col[0] = 01, col[1] = 23, col[2] = 45, col[3] = 67
        #10; // Wait for the DUT to process
        check_byte_extraction(mix_in, 8'h01, 8'h23, 8'h45, 8'h67);

        // Test case 2: byte3_distinct
        mix_in = 32'h89_AB_CD_EF; // col[0] = 89, col[1] = AB, col[2] = CD, col[3] = EF
        #10; // Wait for the DUT to process
        check_byte_extraction(mix_in, 8'h89, 8'hAB, 8'hCD, 8'hEF);

        // Test case 3: all_bytes_distinct
        mix_in = 32'hFF_00_55_AA; // col[0] = FF, col[1] = 00, col[2] = 55, col[3] = AA
        #10; // Wait for the DUT to process
        check_byte_extraction(mix_in, 8'hFF, 8'h00, 8'h55, 8'hAA);

        // If all checks pass
        $display("PASS: [REQ_BYTE_EXTRACTION]");
        $finish;
    end

endmodule
