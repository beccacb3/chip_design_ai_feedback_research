module tb_REQ_ASYNC_RESET;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg BITVAL;
    reg Enable;
    reg CLK;
    reg RST;
    wire [6:0] CRC;

    // Instantiate the DUT
    CRC_7 dut (
        .BITVAL(BITVAL),
        .Enable(Enable),
        .CLK(CLK),
        .RST(RST),
        .CRC(CRC)
    );

    // Clock generation
    initial begin
        CLK = 0;
        forever #(CLK_PERIOD / 2) CLK = ~CLK;
    end

    // Task to check CRC value
    task check_crc_value(input [6:0] expected_crc);
        if (CRC !== expected_crc) begin
            $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected CRC: %b, Got: %b", expected_crc, CRC);
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;

        // Test reset asserted
        RST = 1; // Assert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Check if CRC is reset to 0
        RST = 0; // Deassert reset
        #(CLK_PERIOD); // Wait for one clock cycle

        // Test reset asserted with enable
        Enable = 1; // Enable CRC calculation
        BITVAL = 1; // Set BITVAL to 1
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000001); // Check CRC after one input
        RST = 1; // Assert reset again
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Check if CRC is reset to 0
        RST = 0; // Deassert reset
        #(CLK_PERIOD); // Wait for one clock cycle

        // Test reset asserted with BITVAL
        RST = 1; // Assert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        BITVAL = 1; // Set BITVAL to 1
        Enable = 1; // Enable CRC calculation
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000001); // Check CRC after one input
        RST = 1; // Assert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Check if CRC is reset to 0
        RST = 0; // Deassert reset
        #(CLK_PERIOD); // Wait for one clock cycle

        // Final check to ensure no unexpected behavior
        Enable = 0; // Disable CRC calculation
        #(CLK_PERIOD); // Wait for one clock cycle
        check_crc_value(7'b0000000); // Ensure CRC remains 0 when disabled

        // If all checks pass
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
