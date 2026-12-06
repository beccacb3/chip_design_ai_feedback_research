`timescale 1ns / 1ps

module tb_REQ_REG_ADDRESS_CAPTURE;

    // DUT signals
    reg             reset;
    reg             mdc;
    wire            mdio;
    reg   [4:0]     dev_addr;
    wire  [4:0]     reg_addr;
    wire            reg_read;
    wire            reg_write;
    wire  [15:0]    reg_dout;
    reg   [15:0]    reg_din;

    // Testbench control signals
    reg             tb_mdio_drive;
    reg             tb_mdio_val;
    wire            mdio_in;

    // MDIO is bidirectional: drive when tb_mdio_drive=1, else high-Z
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;
    assign mdio_in = mdio;

    // Instantiate DUT
    mdio_slave dut (
        .reset    (reset),
        .mdc      (mdc),
        .mdio     (mdio),
        .dev_addr (dev_addr),
        .reg_addr (reg_addr),
        .reg_read (reg_read),
        .reg_write (reg_write),
        .reg_dout (reg_dout),
        .reg_din  (reg_din)
    );

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Task: drive a single bit on MDIO
    task drive_mdio_bit(input bit val);
        tb_mdio_drive = 1;
        tb_mdio_val   = val;
    endtask

    // Task: release MDIO (high-Z)
    task release_mdio();
        tb_mdio_drive = 0;
        tb_mdio_val   = 1'bz;
    endtask

    // Task: send a complete MDIO frame (32 bits after preamble)
    // Preamble: 32 ones
    // Start: 01
    // Op: 10 (read) or 01 (write)
    // PHY addr: 5 bits
    // REG addr: 5 bits
    // TA: 2 bits (Z0 for read, 10 for write)
    // Data: 16 bits
    // Returns sampled reg_read and reg_write values captured during the frame
    task send_mdio_frame(
        input  [4:0]  phy_addr,
        input  [4:0]  reg_addr_val,
        input         is_read,  // 1=read, 0=write
        input  [15:0] write_data,
        output        captured_reg_read,
        output        captured_reg_write
    );
        integer i;
        reg     local_reg_read;
        reg     local_reg_write;
        begin
            local_reg_read  = 1'b0;
            local_reg_write = 1'b0;

            // Preamble: 32 ones
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio_bit(1'b1);
                @(posedge mdc);
            end
            // Start: 01
            @(negedge mdc);
            drive_mdio_bit(1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio_bit(1'b1);
            @(posedge mdc);
            // Opcode: 10 for read, 01 for write
            @(negedge mdc);
            drive_mdio_bit(is_read ? 1'b1 : 1'b0);
            @(posedge mdc);
            @(negedge mdc);
            drive_mdio_bit(is_read ? 1'b0 : 1'b1);
            @(posedge mdc);
            // PHY address (MSB first)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio_bit(phy_addr[i]);
                @(posedge mdc);
            end
            // REG address (MSB first)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio_bit(reg_addr_val[i]);
                @(posedge mdc);
            end
            // Turnaround
            if (is_read) begin
                // TA: Z0
                @(negedge mdc);
                release_mdio();
                @(posedge mdc);
                @(negedge mdc);
                drive_mdio_bit(1'b0);
                @(posedge mdc);
            end else begin
                // TA: 10
                @(negedge mdc);
                drive_mdio_bit(1'b1);
                @(posedge mdc);
                @(negedge mdc);
                drive_mdio_bit(1'b0);
                @(posedge mdc);
            end

            // Sample reg_read and reg_write immediately after turnaround
            // The DUT asserts these signals once the opcode and addresses are decoded
            @(posedge mdc);
            if (reg_read === 1'b1)  local_reg_read  = 1'b1;
            if (reg_write === 1'b1) local_reg_write = 1'b1;

            // Data phase
            if (is_read) begin
                // During read, DUT drives data; we release and sample
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    release_mdio();
                    @(posedge mdc);
                    // Continue sampling in case signals change
                    if (reg_read === 1'b1)  local_reg_read  = 1'b1;
                    if (reg_write === 1'b1) local_reg_write = 1'b1;
                end
            end else begin
                // Write data (MSB first)
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    drive_mdio_bit(write_data[i]);
                    @(posedge mdc);
                    if (reg_read === 1'b1)  local_reg_read  = 1'b1;
                    if (reg_write === 1'b1) local_reg_write = 1'b1;
                end
            end
            // Release MDIO after frame
            @(negedge mdc);
            release_mdio();
            @(posedge mdc);

            captured_reg_read  = local_reg_read;
            captured_reg_write = local_reg_write;
        end
    endtask

    // Task: apply reset
    task apply_reset();
        @(negedge mdc);
        reset = 1;
        @(posedge mdc);
        @(negedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask

    // Task: wait for N mdc cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge mdc);
    endtask

    // Task: check reg_addr output matches expected
    task check_reg_addr(input [4:0] expected);
        if (reg_addr !== expected) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr mismatch. Expected %b, got %b",
                   expected, reg_addr);
        end
    endtask

    // ============================================================
    // Test scenarios
    // ============================================================

    // Scenario: reg_addr_shift
    // Verify that reg_addr shifts in correctly bit-by-bit for a specific value
    task test_reg_addr_shift();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_reg_addr_shift...");
        apply_reset();
        dev_addr = 5'b00001;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b10101; // arbitrary pattern
        // Send write frame with matching PHY addr
        send_mdio_frame(dev_addr, expected_reg_addr, 0, 16'hABCD,
                        captured_read, captured_write);
        // After frame, reg_addr should be captured
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        $display("test_reg_addr_shift PASSED");
    endtask

    // Scenario: reg_addr_shift_zero
    // Verify reg_addr captures all zeros
    task test_reg_addr_shift_zero();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_reg_addr_shift_zero...");
        apply_reset();
        dev_addr = 5'b00010;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b00000;
        send_mdio_frame(dev_addr, expected_reg_addr, 0, 16'h1234,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        $display("test_reg_addr_shift_zero PASSED");
    endtask

    // Scenario: reg_addr_capture_start
    // Verify that reg_addr is captured at the correct time (after PHY addr)
    // and not before. We check that reg_addr remains unchanged until capture.
    task test_reg_addr_capture_start();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_reg_addr_capture_start...");
        apply_reset();
        dev_addr = 5'b00011;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b11100;
        // Send a frame with different PHY addr first (should be ignored)
        send_mdio_frame(5'b11111, 5'b01010, 0, 16'h0000,
                        captured_read, captured_write);
        wait_cycles(2);
        // reg_addr should not be 01010 because PHY mismatch
        if (reg_addr === 5'b01010) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr captured despite PHY mismatch");
        end
        // Now send matching frame
        send_mdio_frame(dev_addr, expected_reg_addr, 0, 16'h5555,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        $display("test_reg_addr_capture_start PASSED");
    endtask

    // Scenario: write_reg_addr_capture_start
    // Verify reg_addr is captured during write operation and reg_write is asserted
    task test_write_reg_addr_capture_start();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_write_reg_addr_capture_start...");
        apply_reset();
        dev_addr = 5'b00100;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b01101;
        send_mdio_frame(dev_addr, expected_reg_addr, 0, 16'hBEEF,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        if (captured_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write not asserted when expected");
        end
        if (captured_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read asserted when not expected");
        end
        $display("test_write_reg_addr_capture_start PASSED");
    endtask

    // Scenario: read_register_minimum
    // Read with reg_addr = 0
    task test_read_register_minimum();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_read_register_minimum...");
        apply_reset();
        dev_addr = 5'b00101;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b00000;
        send_mdio_frame(dev_addr, expected_reg_addr, 1, 16'h0000,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        if (captured_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read not asserted when expected");
        end
        if (captured_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write asserted when not expected");
        end
        $display("test_read_register_minimum PASSED");
    endtask

    // Scenario: read_register_intermediate
    // Read with reg_addr = 5'b01010 (10)
    task test_read_register_intermediate();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_read_register_intermediate...");
        apply_reset();
        dev_addr = 5'b00110;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b01010;
        send_mdio_frame(dev_addr, expected_reg_addr, 1, 16'h0000,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        if (captured_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read not asserted when expected");
        end
        if (captured_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write asserted when not expected");
        end
        $display("test_read_register_intermediate PASSED");
    endtask

    // Scenario: read_register_maximum
    // Read with reg_addr = 5'b11111 (31)
    task test_read_register_maximum();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_read_register_maximum...");
        apply_reset();
        dev_addr = 5'b00111;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b11111;
        send_mdio_frame(dev_addr, expected_reg_addr, 1, 16'h0000,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        if (captured_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read not asserted when expected");
        end
        if (captured_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write asserted when not expected");
        end
        $display("test_read_register_maximum PASSED");
    endtask

    // Scenario: write_register_minimum
    // Write with reg_addr = 0
    task test_write_register_minimum();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_write_register_minimum...");
        apply_reset();
        dev_addr = 5'b01000;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b00000;
        send_mdio_frame(dev_addr, expected_reg_addr, 0, 16'hDEAD,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        if (captured_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write not asserted when expected");
        end
        if (captured_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read asserted when not expected");
        end
        $display("test_write_register_minimum PASSED");
    endtask

    // Scenario: write_register_intermediate
    // Write with reg_addr = 5'b10000 (16)
    task test_write_register_intermediate();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_write_register_intermediate...");
        apply_reset();
        dev_addr = 5'b01001;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b10000;
        send_mdio_frame(dev_addr, expected_reg_addr, 0, 16'hCAFE,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        if (captured_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write not asserted when expected");
        end
        if (captured_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read asserted when not expected");
        end
        $display("test_write_register_intermediate PASSED");
    endtask

    // Scenario: write_register_maximum
    // Write with reg_addr = 5'b11111 (31)
    task test_write_register_maximum();
        reg captured_read, captured_write;
        reg [4:0] expected_reg_addr;
        $display("Running test_write_register_maximum...");
        apply_reset();
        dev_addr = 5'b01010;
        reg_din  = 16'h0000;
        expected_reg_addr = 5'b11111;
        send_mdio_frame(dev_addr, expected_reg_addr, 0, 16'hF00D,
                        captured_read, captured_write);
        wait_cycles(2);
        check_reg_addr(expected_reg_addr);
        if (captured_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_write not asserted when expected");
        end
        if (captured_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_read asserted when not expected");
        end
        $display("test_write_register_maximum PASSED");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize signals
        mdc = 0;
        reset = 0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        tb_mdio_drive = 0;
        tb_mdio_val = 1'bz;

        // Wait for initial stabilization
        #2;

        // Run all tests
        test_reg_addr_shift();
        test_reg_addr_shift_zero();
        test_reg_addr_capture_start();
        test_write_reg_addr_capture_start();
        test_read_register_minimum();
        test_read_register_intermediate();
        test_read_register_maximum();
        test_write_register_minimum();
        test_write_register_intermediate();
        test_write_register_maximum();

        $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
        $finish;
    end

endmodule
