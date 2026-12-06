module tb_REQ_XOR_FEEDBACK_UPDATE;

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
            #(CLK_PERIOD) RST = 0;
            #(CLK_PERIOD); // Wait for a clock cycle after reset
        end
    endtask

    // Task to apply input and check expected CRC values
    task check_crc(input logic expected_crc[6:0]);
        begin
            #(CLK_PERIOD); // Wait for the next clock edge
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Expected CRC: %b, Got: %b", expected_crc, CRC);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Reset DUT
        reset_dut();

        // Test case: enabled_feedback_zero
        Enable = 1;
        BITVAL = 0;
        // Initial CRC should be 0
        check_crc(7'b0000000); // CRC should remain 0

        // Apply feedback
        BITVAL = 0; // inv = 0 (CRC[6] = 0)
        check_crc(7'b0000000); // CRC should remain 0

        // Test case: enabled_feedback_one
        BITVAL = 1; // inv = 1 (CRC[6] = 0)
        check_crc(7'b0000001); // CRC should update to 1

        // Test case: enabled_feedback_one_from_msb
        BITVAL = 1; // inv = 1 (CRC[6] = 0)
        check_crc(7'b0000011); // CRC should update to 3 (0b0000001 XOR 1)

        // Test case: enabled_feedback_zero_from_both_one
        BITVAL = 0; // inv = 0 (CRC[6] = 1)
        check_crc(7'b0000011); // CRC should remain 3

        // Final check
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end

endmodule
