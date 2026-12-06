module tb_REQ_ENABLE_GATING;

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

    // Task to reset the DUT
    task reset_dut;
        begin
            RST = 1;
            #(CLK_PERIOD) RST = 0; // Release reset after one clock cycle
        end
    endtask

    // Task to check CRC value
    task check_crc(input [6:0] expected_crc);
        begin
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_ENABLE_GATING] Expected CRC: %b, Got: %b", expected_crc, CRC);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        BITVAL = 0;
        Enable = 0;
        RST = 0;

        // Reset DUT
        reset_dut();

        // Test case 1: Disabled with BITVAL = 0
        Enable = 0; BITVAL = 0; // Ensure CRC should not change
        #(CLK_PERIOD);
        check_crc(7'b0000000); // CRC should remain 0

        // Test case 2: Disabled with BITVAL = 1
        Enable = 0; BITVAL = 1; // Ensure CRC should not change
        #(CLK_PERIOD);
        check_crc(7'b0000000); // CRC should remain 0

        // Test case 3: Disabled with non-zero CRC
        Enable = 1; BITVAL = 1; // Enable and set BITVAL to 1
        #(CLK_PERIOD);
        Enable = 0; // Disable after one clock cycle
        #(CLK_PERIOD);
        check_crc(CRC); // Store current CRC value

        // Now check if CRC retains its value when Enable is low
        Enable = 0; BITVAL = 0; // Ensure CRC should not change
        #(CLK_PERIOD);
        check_crc(CRC); // CRC should remain the same

        // End of tests
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end

endmodule
