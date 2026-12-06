module tb_REQ_XOR_FEEDBACK_UPDATE;

    // DUT signals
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
        forever #5 CLK = ~CLK; // 10 time units clock period
    end

    // Task to reset the DUT
    task reset_dut;
        begin
            RST = 1;
            #10; // Hold reset for a short duration
            RST = 0;
            #10; // Allow some time for the DUT to settle
        end
    endtask

    // Task to apply input and check expected CRC values
    task check_crc(input logic [6:0] expected_crc);
        begin
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: [REQ_XOR_FEEDBACK_UPDATE] Expected CRC: %b, Got: %b", expected_crc, CRC);
            end
        end
    endtask

    // Test scenarios
    initial begin
        // Scenario 1: enabled_feedback_zero
        reset_dut();
        Enable = 1;
        BITVAL = 0; // Initial input
        #10; // Wait for clock edge
        check_crc(7'b0000000); // CRC should remain 0

        // Scenario 2: enabled_feedback_one
        BITVAL = 1; // Input 1
        #10; // Wait for clock edge
        check_crc(7'b0000001); // CRC should update to 1

        // Scenario 3: enabled_feedback_one_from_msb
        BITVAL = 1; // Input 1 again
        #10; // Wait for clock edge
        check_crc(7'b0000011); // CRC should update based on feedback (CRC[3] = CRC[2] XOR inv)

        // Scenario 4: enabled_feedback_zero_from_both_one
        BITVAL = 0; // Input 0
        #10; // Wait for clock edge
        check_crc(7'b0000010); // CRC should update based on feedback (CRC[0] = inv)

        // End of tests
        $display("PASS: [REQ_XOR_FEEDBACK_UPDATE]");
        $finish;
    end

endmodule
