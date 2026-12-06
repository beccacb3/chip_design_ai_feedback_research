`timescale 1ns / 1ps

module tb_REQ_PREAMBLE_DETECTION;

    // DUT signals
    reg        reset;
    reg        mdc;
    wire       mdio;
    reg  [4:0] dev_addr;
    wire [4:0] reg_addr;
    wire       reg_read;
    wire       reg_write;
    wire [15:0] reg_dout;
    reg  [15:0] reg_din;

    // Testbench control signals
    reg        tb_mdio_drv;
    reg        tb_mdio_val;

    // Strobe capture flags
    reg        captured_reg_read;
    reg        captured_reg_write;

    // Assign bidirectional mdio
    assign mdio = tb_mdio_drv ? tb_mdio_val : 1'bz;

    // Instantiate DUT
    mdio_slave dut (
        .reset    (reset),
        .mdc      (mdc),
        .mdio     (mdio),
        .dev_addr (dev_addr),
        .reg_addr (reg_addr),
        .reg_read (reg_read),
        .reg_write(reg_write),
        .reg_dout (reg_dout),
        .reg_din  (reg_din)
    );

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Strobe capture: latch reg_read and reg_write on posedge mdc
    always @(posedge mdc) begin
        if (reg_read)
            captured_reg_read <= 1'b1;
        if (reg_write)
            captured_reg_write <= 1'b1;
    end

    // Task to clear strobe capture flags
    task clear_strobes();
        captured_reg_read  = 1'b0;
        captured_reg_write = 1'b0;
    endtask

    // Task to drive a single bit on MDIO
    task drive_mdio_bit(input logic bit_val);
        tb_mdio_drv = 1'b1;
        tb_mdio_val = bit_val;
        @(negedge mdc);
        #1; // small delay to avoid race
    endtask

    // Task to release MDIO (high-Z)
    task release_mdio();
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;
    endtask

    // Task to apply reset
    task apply_reset();
        reset = 1'b1;
        @(posedge mdc);
        #1;
        reset = 1'b0;
        @(posedge mdc);
        #1;
        clear_strobes();
    endtask

    // Task to send a complete preamble (32 ones) followed by start bits (01)
    task send_preamble_and_start();
        integer i;
        // 32 ones
        for (i = 0; i < 32; i = i + 1) begin
            drive_mdio_bit(1'b1);
        end
        // start bit 0
        drive_mdio_bit(1'b0);
        // start bit 1
        drive_mdio_bit(1'b1);
    endtask

    // Task to send opcode bits (2 bits)
    task send_opcode(input logic [1:0] op);
        drive_mdio_bit(op[1]);
        drive_mdio_bit(op[0]);
    endtask

    // Task to send PHY address (5 bits, MSB first)
    task send_phy_addr(input logic [4:0] addr);
        integer i;
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(addr[i]);
        end
    endtask

    // Task to send register address (5 bits, MSB first)
    task send_reg_addr(input logic [4:0] addr);
        integer i;
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(addr[i]);
        end
    endtask

    // Task to send turn-around bits (2 bits)
    task send_turnaround(input logic [1:0] ta);
        drive_mdio_bit(ta[1]);
        drive_mdio_bit(ta[0]);
    endtask

    // Task to send 16-bit data (MSB first)
    task send_data(input logic [15:0] data);
        integer i;
        for (i = 15; i >= 0; i = i - 1) begin
            drive_mdio_bit(data[i]);
        end
    endtask

    // Task to read 16-bit data from MDIO (MSB first)
    task read_data(output logic [15:0] data);
        integer i;
        data = 16'h0000;
        for (i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            data[i] = mdio;
        end
    endtask

    // Task to wait for a specified number of MDC cycles
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge mdc);
            #1;
        end
    endtask

    // Task to perform a complete write transaction
    task do_write(input logic [4:0] phy_addr, input logic [4:0] reg_addr_val, input logic [15:0] data);
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b01); // write opcode
        send_phy_addr(phy_addr);
        send_reg_addr(reg_addr_val);
        send_turnaround(2'b10); // TA for write
        send_data(data);
        release_mdio();
        // Wait a few cycles for the DUT to assert reg_write strobe
        wait_cycles(3);
    endtask

    // Task to perform a complete read transaction
    task do_read(input logic [4:0] phy_addr, input logic [4:0] reg_addr_val, output logic [15:0] data);
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b10); // read opcode
        send_phy_addr(phy_addr);
        send_reg_addr(reg_addr_val);
        // Turnaround: release MDIO for first bit, DUT drives 0 for second bit
        release_mdio();
        @(negedge mdc);
        #1;
        // DUT should drive 0 for second turnaround bit
        @(negedge mdc);
        #1;
        // Now read 16 bits of data
        read_data(data);
        release_mdio();
        // Wait a few cycles for the DUT to assert reg_read strobe
        wait_cycles(3);
    endtask

    // ========================================================================
    // Test scenarios for REQ_PREAMBLE_DETECTION
    // ========================================================================

    // Helper to check that DUT is in idle state (no reg_read, reg_write captured)
    task check_idle();
        if (captured_reg_read !== 1'b0 || captured_reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] DUT not idle after reset or incomplete frame");
        end
    endtask

    // Helper to check that a write operation completed successfully
    task check_write_done();
        if (captured_reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write operation not detected");
        end
        if (captured_reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_read asserted during write");
        end
    endtask

    // Helper to check that a read operation completed successfully
    task check_read_done();
        if (captured_reg_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Read operation not detected");
        end
        if (captured_reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_write asserted during read");
        end
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        // Initialize
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00001; // DUT address
        reg_din = 16'h0000;
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;
        captured_reg_read  = 1'b0;
        captured_reg_write = 1'b0;

        // Apply reset
        apply_reset();
        check_idle();

        // ------------------------------------------------------------
        // Scenario: preamble_start
        // Description: Verify that after reset, the module is ready to detect preamble.
        // We send a full valid frame and check that it works.
        // ------------------------------------------------------------
        $display("Test: preamble_start");
        do_write(dev_addr, 5'h00, 16'hAAAA);
        check_write_done();
        apply_reset();
        check_idle();

        // ------------------------------------------------------------
        // Scenario: preamble_ones
        // Description: Verify that 32 consecutive ones are required.
        // Send 31 ones, then start bits, then valid frame. Should be ignored.
        // ------------------------------------------------------------
        $display("Test: preamble_ones (31 ones)");
        apply_reset();
        clear_strobes();
        // Send 31 ones
        for (int i = 0; i < 31; i++) begin
            drive_mdio_bit(1'b1);
        end
        // Now send start bits (01) and a valid write frame
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        send_opcode(2'b01);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h00);
        send_turnaround(2'b10);
        send_data(16'h1234);
        release_mdio();
        wait_cycles(5);
        // DUT should not have recognized the frame
        check_idle();

        // ------------------------------------------------------------
        // Scenario: start_bit_zero
        // Description: After 32 ones, the first start bit must be 0.
        // The DUT may treat extra 1s after 32 as preamble continuation
        // (counter saturation). To properly test that a 0 is required
        // as the first start bit, we send 32 ones, then 0, then 0
        // (invalid second start bit). The frame should be rejected.
        // ------------------------------------------------------------
        $display("Test: start_bit_zero (invalid second start bit: 0,0)");
        apply_reset();
        clear_strobes();
        // Send 32 ones
        for (int i = 0; i < 32; i++) begin
            drive_mdio_bit(1'b1);
        end
        // First start bit 0 (valid), second start bit 0 (invalid)
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b0);
        send_opcode(2'b01);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h00);
        send_turnaround(2'b10);
        send_data(16'h5678);
        release_mdio();
        wait_cycles(5);
        check_idle();

        // ------------------------------------------------------------
        // Scenario: start_bit_one
        // Description: After 32 ones and a 0, the second start bit must be 1.
        // Send 32 ones, 0, then 0 (invalid), then valid frame.
        // This is the same as start_bit_zero above; we also test with
        // 32 ones, then 1, then 0, then 1 to verify that a 1 where 0
        // is expected (as first start bit) causes rejection if the
        // counter does not saturate. But since the DUT may saturate,
        // we test the unambiguous case: 32 ones, 0, 0.
        // ------------------------------------------------------------
        $display("Test: start_bit_one (invalid: 0 instead of 1)");
        apply_reset();
        clear_strobes();
        for (int i = 0; i < 32; i++) begin
            drive_mdio_bit(1'b1);
        end
        drive_mdio_bit(1'b0); // valid start bit 0
        drive_mdio_bit(1'b0); // invalid start bit 1
        send_opcode(2'b01);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h00);
        send_turnaround(2'b10);
        send_data(16'h9ABC);
        release_mdio();
        wait_cycles(5);
        check_idle();

        // ------------------------------------------------------------
        // Scenario: opcode_first_bit
        // Description: After valid preamble and start, opcode first bit is sampled.
        // We test with valid read opcode (10) and write opcode (01).
        // ------------------------------------------------------------
        $display("Test: opcode_first_bit (valid read opcode 10)");
        apply_reset();
        do_read(dev_addr, 5'h01, reg_din);
        check_read_done();

        $display("Test: opcode_first_bit (valid write opcode 01)");
        apply_reset();
        do_write(dev_addr, 5'h02, 16'hDEAD);
        check_write_done();

        // ------------------------------------------------------------
        // Scenario: opcode_second_bit
        // Description: Verify both opcode bits are correctly decoded.
        // Already covered above with read (10) and write (01).
        // ------------------------------------------------------------
        $display("Test: opcode_second_bit (covered with opcode_first_bit)");

        // ------------------------------------------------------------
        // Scenario: preamble_complete
        // Description: After a complete valid frame, the module should be ready for next preamble.
        // Send two consecutive valid frames.
        // ------------------------------------------------------------
        $display("Test: preamble_complete (two consecutive frames)");
        apply_reset();
        do_write(dev_addr, 5'h03, 16'h1111);
        check_write_done();
        // Wait a bit, then send another frame
        wait_cycles(5);
        do_read(dev_addr, 5'h04, reg_din);
        check_read_done();

        // ------------------------------------------------------------
        // Scenario: interrupted_preamble
        // Description: During preamble (ones), if a 0 appears before 32 ones, the counter resets.
        // Send 16 ones, then a 0, then 32 ones + start + valid frame.
        // ------------------------------------------------------------
        $display("Test: interrupted_preamble (0 during preamble)");
        apply_reset();
        clear_strobes();
        // Send 16 ones
        for (int i = 0; i < 16; i++) begin
            drive_mdio_bit(1'b1);
        end
        // Interrupt with 0
        drive_mdio_bit(1'b0);
        // Now send 32 ones + start + valid frame
        send_preamble_and_start();
        send_opcode(2'b01);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h05);
        send_turnaround(2'b10);
        send_data(16'h2222);
        release_mdio();
        wait_cycles(5);
        check_write_done();

        // ------------------------------------------------------------
        // Scenario: invalid_second_start_bit
        // Description: After 32 ones and a 0, the second start bit is 0 (invalid).
        // Already covered in start_bit_one scenario.
        // ------------------------------------------------------------
        $display("Test: invalid_second_start_bit (covered in start_bit_one)");

        // ------------------------------------------------------------
        // Scenario: write_opcode_first_bit
        // Description: Verify write opcode first bit is 0.
        // Send 32 ones, start, then opcode 11 (invalid write, first bit 1).
        // ------------------------------------------------------------
        $display("Test: write_opcode_first_bit (invalid: 11)");
        apply_reset();
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b11); // invalid opcode
        send_phy_addr(dev_addr);
        send_reg_addr(5'h06);
        send_turnaround(2'b10);
        send_data(16'h3333);
        release_mdio();
        wait_cycles(5);
        check_idle();

        // ------------------------------------------------------------
        // Scenario: write_opcode_second_bit
        // Description: Verify write opcode second bit is 1.
        // Send 32 ones, start, then opcode 00 (invalid write, second bit 0).
        // ------------------------------------------------------------
        $display("Test: write_opcode_second_bit (invalid: 00)");
        apply_reset();
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b00); // invalid opcode
        send_phy_addr(dev_addr);
        send_reg_addr(5'h07);
        send_turnaround(2'b10);
        send_data(16'h4444);
        release_mdio();
        wait_cycles(5);
        check_idle();

        // ------------------------------------------------------------
        // Scenario: invalid_read_opcode
        // Description: Read opcode must be 10. Send 11 and 00, verify no read.
        // ------------------------------------------------------------
        $display("Test: invalid_read_opcode (11)");
        apply_reset();
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b11);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h08);
        release_mdio(); // TA
        @(negedge mdc);
        #1;
        @(negedge mdc);
        #1;
        // Should not drive data
        wait_cycles(5);
        check_idle();

        $display("Test: invalid_read_opcode (00)");
        apply_reset();
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b00);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h09);
        release_mdio();
        @(negedge mdc);
        #1;
        @(negedge mdc);
        #1;
        wait_cycles(5);
        check_idle();

        // ------------------------------------------------------------
        // Scenario: invalid_write_opcode
        // Description: Write opcode must be 01. Send 10 and 00, verify no write.
        // ------------------------------------------------------------
        $display("Test: invalid_write_opcode (10)");
        apply_reset();
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b10); // read opcode, not write
        send_phy_addr(dev_addr);
        send_reg_addr(5'h0A);
        send_turnaround(2'b10);
        send_data(16'h5555);
        release_mdio();
        wait_cycles(5);
        // reg_write should not be asserted
        if (captured_reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write detected with read opcode");
        end

        $display("Test: invalid_write_opcode (00)");
        apply_reset();
        clear_strobes();
        send_preamble_and_start();
        send_opcode(2'b00);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h0B);
        send_turnaround(2'b10);
        send_data(16'h6666);
        release_mdio();
        wait_cycles(5);
        if (captured_reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write detected with invalid opcode 00");
        end

        // ------------------------------------------------------------
        // Additional corner: preamble with exactly 32 ones, then start, then valid frame
        // ------------------------------------------------------------
        $display("Test: exact 32 ones preamble");
        apply_reset();
        send_preamble_and_start();
        send_opcode(2'b01);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h0C);
        send_turnaround(2'b10);
        send_data(16'h7777);
        release_mdio();
        wait_cycles(5);
        check_write_done();

        // ------------------------------------------------------------
        // Additional corner: preamble with more than 32 ones (33 ones)
        // ------------------------------------------------------------
        $display("Test: 33 ones preamble");
        apply_reset();
        clear_strobes();
        for (int i = 0; i < 33; i++) begin
            drive_mdio_bit(1'b1);
        end
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        send_opcode(2'b01);
        send_phy_addr(dev_addr);
        send_reg_addr(5'h0D);
        send_turnaround(2'b10);
        send_data(16'h8888);
        release_mdio();
        wait_cycles(5);
        check_write_done();

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_PREAMBLE_DETECTION]");
        $finish;
    end

endmodule
