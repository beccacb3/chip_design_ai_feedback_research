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
            #(CLK_PERIOD);
            RST = 0;
            #(CLK_PERIOD); // Allow time for reset to take effect
        end
    endtask

    // Task to apply stimulus
    task apply_stimulus(input bit bitval_input, input bit enable_input);
        begin
            BITVAL = bitval_input;
            Enable = enable_input;
            #(CLK_PERIOD); // Wait for one clock cycle
        end
    endtask

    // Check function to compare expected and actual CRC values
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
        apply_stimulus(1'b0, 1'b0); // Enable = 0
        check_crc(7'b0000000); // CRC should remain 0

        // Test case 2: Disabled with BITVAL = 1
        apply_stimulus(1'b1, 1'b0); // Enable = 0
        check_crc(7'b0000000); // CRC should remain 0

        // Test case 3: Disabled with non-zero CRC
        reset_dut(); // Reset to clear CRC
        apply_stimulus(1'b1, 1'b1); // Enable = 1, BITVAL = 1
        check_crc(7'b0000001); // CRC should be updated to 1
        apply_stimulus(1'b0, 1'b0); // Disable
        check_crc(7'b0000001); // CRC should remain 1

        // Test case 4: Continue with BITVAL = 0 and Enable = 0
        apply_stimulus(1'b0, 1'b0); // Enable = 0
        check_crc(7'b0000001); // CRC should still remain 1

        // Test case 5: Continue with BITVAL = 1 and Enable = 0
        apply_stimulus(1'b1, 1'b0); // Enable = 0
        check_crc(7'b0000001); // CRC should still remain 1

        // End of tests
        $display("PASS: [REQ_ENABLE_GATING]");
        $finish;
    end

endmodule
