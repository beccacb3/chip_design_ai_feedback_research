`timescale 1ns / 1ps

module tb_mdio_slave;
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
    reg        tb_mdio_out;
    reg        mdio_oe;
    wire       mdio_in;

    // Bidirectional MDIO control
    assign mdio = mdio_oe ? tb_mdio_out : 1'bz;
    assign mdio_in = mdio;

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

    // Clock generation: 2.5 MHz (400ns period)
    localparam CLK_PERIOD = 400;
    initial mdc = 1'b0;
    always #(CLK_PERIOD/2) mdc = ~mdc;

    // MDIO protocol constants
    localparam OP_WRITE = 2'b01;
    localparam OP_READ  = 2'b10;

    // Expected state tracking
    reg [4:0]  exp_reg_addr;
    reg [15:0] exp_reg_dout;
    reg        exp_reg_read;
    reg        exp_reg_write;

    // Strobe detection flags (edge-triggered across entire transaction)
    reg        saw_reg_read;
    reg        saw_reg_write;

    // Task: Drive MDIO with specified value for one MDC cycle
    task mdio_drive(input logic value);
        mdio_oe = 1'b1;
        tb_mdio_out = value;
        @(posedge mdc);
        #1;
    endtask

    // Task: Release MDIO (high-Z) for one MDC cycle
    task mdio_release();
        mdio_oe = 1'b0;
        @(posedge mdc);
        #1;
    endtask

    // Task: Send preamble (32 consecutive 1's)
    task send_preamble();
        integer i;
        for (i = 0; i < 32; i = i + 1) begin
            mdio_drive(1'b1);
        end
    endtask

    // Task: Send start-of-frame (01)
    task send_sof();
        mdio_drive(1'b0);
        mdio_drive(1'b1);
    endtask

    // Task: Send opcode (2 bits)
    task send_opcode(input [1:0] op);
        mdio_drive(op[1]);
        mdio_drive(op[0]);
    endtask

    // Task: Send 5-bit field MSB first
    task send_5bit(input [4:0] data);
        integer i;
        for (i = 4; i >= 0; i = i - 1) begin
            mdio_drive(data[i]);
        end
    endtask

    // Task: Send 16-bit field MSB first
    task send_16bit(input [15:0] data);
        integer i;
        for (i = 15; i >= 0; i = i - 1) begin
            mdio_drive(data[i]);
        end
    endtask

    // Task: Receive 16-bit field MSB first, compare with expected
    task recv_16bit(input [15:0] expected);
        integer i;
        reg [15:0] received;
        for (i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            received[i] = mdio_in;
        end
        if (received !== expected) begin
            $fatal(1, "FAIL: Read data mismatch. Expected 0x%04h, got 0x%04h", expected, received);
        end
    endtask

    // Task: Start strobe monitoring (call before transaction, stop after)
    // This captures any positive edge of reg_read/reg_write across the
    // entire transaction window.
    task start_strobe_monitor();
        saw_reg_read  = 1'b0;
        saw_reg_write = 1'b0;
        fork
            begin
                // Monitor reg_read edges
                forever begin
                    @(posedge reg_read);
                    saw_reg_read = 1'b1;
                end
            end
            begin
                // Monitor reg_write edges
                forever begin
                    @(posedge reg_write);
                    saw_reg_write = 1'b1;
                end
            end
        join_none
    endtask

    // Task: Stop strobe monitoring and disable the fork processes
    task stop_strobe_monitor();
        disable fork;
        // Small delay to ensure all pending events settle
        #1;
    endtask

    // Task: Perform a complete write transaction
    task do_write(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        // Update expected state
        exp_reg_addr = reg_addr_val;
        exp_reg_dout = data;
        exp_reg_read = 1'b0;
        exp_reg_write = 1'b1;

        // Start monitoring strobes before the transaction begins
        start_strobe_monitor();

        send_preamble();
        send_sof();
        send_opcode(OP_WRITE);
        send_5bit(phy_addr);
        send_5bit(reg_addr_val);
        send_16bit(2'b10); // Turnaround TA = 10 for write
        send_16bit(data);

        // Allow a few extra cycles for DUT to assert strobes after frame end
        repeat (4) begin
            @(posedge mdc);
            #1;
        end

        // Stop monitoring and check results
        stop_strobe_monitor();

        // Check that reg_write strobe was seen during the transaction
        if (phy_addr == dev_addr) begin
            if (saw_reg_write !== 1'b1) begin
                $fatal(1, "FAIL: reg_write not asserted during write transaction");
            end
            if (saw_reg_read !== 1'b0) begin
                $fatal(1, "FAIL: reg_read asserted during write transaction");
            end
            if (reg_addr !== exp_reg_addr) begin
                $fatal(1, "FAIL: reg_addr mismatch. Expected 0x%0h, got 0x%0h", exp_reg_addr, reg_addr);
            end
        end else begin
            // Non-matching address: strobes should NOT be seen
            if (saw_reg_write !== 1'b0) begin
                $fatal(1, "FAIL: reg_write asserted for non-matching address");
            end
            if (saw_reg_read !== 1'b0) begin
                $fatal(1, "FAIL: reg_read asserted for non-matching address");
            end
        end
    endtask

    // Task: Perform a complete read transaction
    task do_read(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] expected_data);
        // Update expected state
        exp_reg_addr = reg_addr_val;
        exp_reg_dout = expected_data;
        exp_reg_read = 1'b1;
        exp_reg_write = 1'b0;

        // Start monitoring strobes before the transaction begins
        start_strobe_monitor();

        send_preamble();
        send_sof();
        send_opcode(OP_READ);
        send_5bit(phy_addr);
        send_5bit(reg_addr_val);
        // Turnaround: release MDIO for 2 bits, DUT will drive 0 then data
        mdio_release(); // Z for first TA bit
        mdio_release(); // Z for second TA bit (DUT should drive 0)

        // Receive data
        recv_16bit(expected_data);

        // Allow a few extra cycles for DUT to assert strobes after frame end
        repeat (4) begin
            @(posedge mdc);
            #1;
        end

        // Stop monitoring and check results
        stop_strobe_monitor();

        // Check that reg_read strobe was seen during the transaction
        if (phy_addr == dev_addr) begin
            if (saw_reg_read !== 1'b1) begin
                $fatal(1, "FAIL: reg_read not asserted during read transaction");
            end
            if (saw_reg_write !== 1'b0) begin
                $fatal(1, "FAIL: reg_write asserted during read transaction");
            end
            if (reg_addr !== exp_reg_addr) begin
                $fatal(1, "FAIL: reg_addr mismatch. Expected 0x%0h, got 0x%0h", exp_reg_addr, reg_addr);
            end
        end else begin
            if (saw_reg_read !== 1'b0) begin
                $fatal(1, "FAIL: reg_read asserted for non-matching address");
            end
            if (saw_reg_write !== 1'b0) begin
                $fatal(1, "FAIL: reg_write asserted for non-matching address");
            end
        end
    endtask

    // Task: Apply reset
    task apply_reset();
        reset = 1'b1;
        @(posedge mdc);
        #1;
        reset = 1'b0;
        @(posedge mdc);
        #1;
    endtask

    // Task: Check idle state (no transaction in progress)
    task check_idle();
        @(posedge mdc);
        #1;
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: reg_read asserted in idle state");
        end
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: reg_write asserted in idle state");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize testbench signals
        mdio_oe = 1'b0;
        tb_mdio_out = 1'b0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        exp_reg_addr = 5'b00000;
        exp_reg_dout = 16'h0000;
        exp_reg_read = 1'b0;
        exp_reg_write = 1'b0;
        saw_reg_read = 1'b0;
        saw_reg_write = 1'b0;

        // Apply reset
        apply_reset();
        check_idle();

        // -------------------------------------------------------------
        // Test 1: Write transaction with matching address
        // -------------------------------------------------------------
        $display("Test 1: Write transaction with matching address");
        dev_addr = 5'b01010;
        reg_din = 16'hABCD;
        do_write(5'b01010, 5'b00011, 16'hABCD);
        check_idle();

        // -------------------------------------------------------------
        // Test 2: Read transaction with matching address
        // -------------------------------------------------------------
        $display("Test 2: Read transaction with matching address");
        dev_addr = 5'b01010;
        reg_din = 16'h1234;
        do_read(5'b01010, 5'b00101, 16'h1234);
        check_idle();

        // -------------------------------------------------------------
        // Test 3: Write transaction with non-matching address (should be ignored)
        // -------------------------------------------------------------
        $display("Test 3: Write transaction with non-matching address");
        dev_addr = 5'b11111;
        reg_din = 16'hDEAD;
        do_write(5'b00000, 5'b00000, 16'hDEAD);
        check_idle();

        // -------------------------------------------------------------
        // Test 4: Read transaction with non-matching address (should be ignored)
        // -------------------------------------------------------------
        $display("Test 4: Read transaction with non-matching address");
        dev_addr = 5'b11111;
        reg_din = 16'hBEEF;
        do_read(5'b00000, 5'b00000, 16'hBEEF);
        check_idle();

        // -------------------------------------------------------------
        // Test 5: Multiple consecutive writes
        // -------------------------------------------------------------
        $display("Test 5: Multiple consecutive writes");
        dev_addr = 5'b00101;
        reg_din = 16'h55AA;
        do_write(5'b00101, 5'b00001, 16'h55AA);
        check_idle();
        reg_din = 16'hAA55;
        do_write(5'b00101, 5'b00010, 16'hAA55);
        check_idle();
        reg_din = 16'h1234;
        do_write(5'b00101, 5'b00011, 16'h1234);
        check_idle();

        // -------------------------------------------------------------
        // Test 6: Multiple consecutive reads
        // -------------------------------------------------------------
        $display("Test 6: Multiple consecutive reads");
        dev_addr = 5'b00101;
        reg_din = 16'h1111;
        do_read(5'b00101, 5'b00001, 16'h1111);
        check_idle();
        reg_din = 16'h2222;
        do_read(5'b00101, 5'b00010, 16'h2222);
        check_idle();
        reg_din = 16'h3333;
        do_read(5'b00101, 5'b00011, 16'h3333);
        check_idle();

        // -------------------------------------------------------------
        // Test 7: Write followed by read to same register
        // -------------------------------------------------------------
        $display("Test 7: Write followed by read to same register");
        dev_addr = 5'b01100;
        reg_din = 16'hCAFE;
        do_write(5'b01100, 5'b01100, 16'hCAFE);
        check_idle();
        reg_din = 16'hCAFE;
        do_read(5'b01100, 5'b01100, 16'hCAFE);
        check_idle();

        // -------------------------------------------------------------
        // Test 8: Address boundary values (all zeros, all ones)
        // -------------------------------------------------------------
        $display("Test 8: Address boundary values");
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        do_write(5'b00000, 5'b00000, 16'h0000);
        check_idle();
        dev_addr = 5'b11111;
        reg_din = 16'hFFFF;
        do_read(5'b11111, 5'b11111, 16'hFFFF);
        check_idle();

        // -------------------------------------------------------------
        // Test 9: Data boundary values
        // -------------------------------------------------------------
        $display("Test 9: Data boundary values");
        dev_addr = 5'b01010;
        reg_din = 16'h0000;
        do_write(5'b01010, 5'b00000, 16'h0000);
        check_idle();
        reg_din = 16'hFFFF;
        do_write(5'b01010, 5'b00001, 16'hFFFF);
        check_idle();
        reg_din = 16'h0000;
        do_read(5'b01010, 5'b00000, 16'h0000);
        check_idle();
        reg_din = 16'hFFFF;
        do_read(5'b01010, 5'b00001, 16'hFFFF);
        check_idle();

        // -------------------------------------------------------------
        // Test 10: Reset during transaction
        // -------------------------------------------------------------
        $display("Test 10: Reset during transaction");
        dev_addr = 5'b01010;
        reg_din = 16'hABCD;
        send_preamble();
        send_sof();
        send_opcode(OP_WRITE);
        send_5bit(5'b01010);
        apply_reset();
        check_idle();
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: reg_write asserted after reset during transaction");
        end
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: reg_read asserted after reset during transaction");
        end

        // -------------------------------------------------------------
        // Test 11: Back-to-back transactions without idle gap
        // -------------------------------------------------------------
        $display("Test 11: Back-to-back transactions");
        dev_addr = 5'b00110;
        reg_din = 16'hDEAD;
        do_write(5'b00110, 5'b00001, 16'hDEAD);
        reg_din = 16'hBEEF;
        do_read(5'b00110, 5'b00001, 16'hBEEF);
        check_idle();

        // -------------------------------------------------------------
        // Test 12: Verify reg_dout is stable during write
        // -------------------------------------------------------------
        $display("Test 12: Verify reg_dout stability during write");
        dev_addr = 5'b01010;
        reg_din = 16'h9876;
        do_write(5'b01010, 5'b00100, 16'h9876);
        if (reg_dout !== 16'h9876) begin
            $fatal(1, "FAIL: reg_dout mismatch during write. Expected 0x9876, got 0x%04h", reg_dout);
        end
        check_idle();

        // -------------------------------------------------------------
        // Test 13: Verify reg_dout is stable during read
        // -------------------------------------------------------------
        $display("Test 13: Verify reg_dout stability during read");
        dev_addr = 5'b01010;
        reg_din = 16'h5432;
        do_read(5'b01010, 5'b00100, 16'h5432);
        if (reg_dout !== 16'h5432) begin
            $fatal(1, "FAIL: reg_dout mismatch during read. Expected 0x5432, got 0x%04h", reg_dout);
        end
        check_idle();

        // -------------------------------------------------------------
        // Test 14: All register address combinations
        // -------------------------------------------------------------
        $display("Test 14: All register address combinations");
        dev_addr = 5'b00001;
        begin
            integer ra;
            for (ra = 0; ra < 32; ra = ra + 1) begin
                reg [4:0] ra_val;
                ra_val = ra[4:0];
                reg_din = ra_val * 16'h0101;
                do_write(5'b00001, ra_val, reg_din);
                check_idle();
                do_read(5'b00001, ra_val, reg_din);
                check_idle();
            end
        end

        // -------------------------------------------------------------
        // Test 15: All device address combinations
        // -------------------------------------------------------------
        $display("Test 15: All device address combinations");
        begin
            integer da;
            for (da = 0; da < 32; da = da + 1) begin
                reg [4:0] da_val;
                da_val = da[4:0];
                dev_addr = da_val;
                reg_din = da_val * 16'h0101;
                do_write(da_val, 5'b00000, reg_din);
                check_idle();
                do_read(da_val, 5'b00000, reg_din);
                check_idle();
            end
        end

        // -------------------------------------------------------------
        // All tests passed
        // -------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
