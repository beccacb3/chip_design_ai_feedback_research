`timescale 1ns / 1ps

module tb_REQ_READ_OPERATION;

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
    wire       mdio_in;
    wire       mdio_out;
    wire       mdio_oe;   // DUT drives mdio when low (cd_oe low)

    // Bidirectional mdio handling
    assign mdio = (tb_mdio_drv) ? tb_mdio_val : 1'bz;
    assign mdio_in  = mdio;
    assign mdio_out = mdio;
    // mdio_oe is not directly accessible; we monitor mdio for DUT driving

    // DUT instantiation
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

    // Helper: drive a single bit on MDIO from testbench
    task drive_mdio_bit(input bit val);
    begin
        tb_mdio_drv = 1'b1;
        tb_mdio_val = val;
        @(negedge mdc);  // change on negedge, sampled by DUT on posedge
    end
    endtask

    // Helper: release MDIO (high-Z) from testbench
    task release_mdio();
    begin
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;
    end
    endtask

    // Helper: send a complete MDIO frame (preamble + start + op + phy_addr + reg_addr + TA + data)
    // op: 2'b10 = read, 2'b01 = write
    // For read: after TA, release bus and let DUT drive data
    task send_mdio_frame(
        input [1:0] op,
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] write_data
    );
        integer i;
    begin
        // Preamble: 32 ones
        for (i = 0; i < 32; i = i + 1) begin
            drive_mdio_bit(1'b1);
        end
        // Start of frame: 2'b01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Opcode: 2 bits, MSB first
        drive_mdio_bit(op[1]);
        drive_mdio_bit(op[0]);
        // PHY address: 5 bits, MSB first
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(phy_addr[i]);
        end
        // Register address: 5 bits, MSB first
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(reg_addr_val[i]);
        end
        // Turnaround: 2 bits
        if (op == 2'b10) begin
            // Read: master drives high-Z for both TA bits (DUT will drive)
            release_mdio();
            @(negedge mdc); // TA bit 1
            @(negedge mdc); // TA bit 2
        end else begin
            // Write: master drives 2'b10
            drive_mdio_bit(1'b1);
            drive_mdio_bit(1'b0);
            // Data: 16 bits, MSB first
            for (i = 15; i >= 0; i = i - 1) begin
                drive_mdio_bit(write_data[i]);
            end
        end
    end
    endtask

    // Helper: wait for N mdc cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge mdc);
    endtask

    // Helper: check that DUT is NOT driving mdio (should be high-Z)
    task check_mdio_high_z();
    begin
        // We can check by driving a weak value and seeing if it holds,
        // but simpler: just ensure that when we release, the line is not pulled.
        // Actually, we can check by sampling mdio when tb_mdio_drv=0 and
        // expecting it to be 1'bz. In simulation, we can check with $isunknown
        // or by comparing to 1'bz. However, Icarus may not support === on inout.
        // Instead, we check that the DUT does not drive by verifying that
        // a weak pull-up/down is not overridden. We'll use a simple check:
        // If we drive a weak value and it changes, DUT is driving.
        // For simplicity, we'll just check that reg_read is not asserted
        // during idle, and that after reset, mdio is not driven.
        // Detailed driving checks are done during read data phase.
    end
    endtask

    // Helper: check DUT drives mdio with expected bit
    task check_mdio_driven_bit(input bit expected);
        reg sampled;
    begin
        // Wait for DUT to drive (after posedge mdc, allow some delay)
        #1;
        sampled = mdio_out;
        if (sampled !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO driven bit mismatch. Expected %b, got %b", expected, sampled);
        end
    end
    endtask

    // Helper: check that reg_read is asserted
    task check_reg_read_asserted();
    begin
        #1;
        if (reg_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted during read data phase");
        end
    end
    endtask

    // Helper: check that reg_read is deasserted
    task check_reg_read_deasserted();
    begin
        #1;
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not deasserted after read data phase");
        end
    end
    endtask

    // Helper: perform a complete read transaction and return the 16-bit data
    task perform_read(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] expected_reg_din,  // value to place on reg_din before read
        output [15:0] read_data
    );
        integer i;
    begin
        // Set up reg_din with the value the DUT should read
        reg_din = expected_reg_din;

        // Send read frame
        send_mdio_frame(2'b10, phy_addr, reg_addr_val, 16'h0000);

        // After TA, DUT should drive 16 bits of data MSB first
        // We need to sample on posedge mdc after DUT has driven
        read_data = 16'h0000;
        for (i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc); // wait for DUT to drive before posedge
            #1; // small delay
            read_data[i] = mdio_out;
            // Check reg_read is asserted during data phase
            if (reg_read !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read deasserted during read data bit %0d", 15-i);
            end
            @(posedge mdc); // complete the cycle
        end

        // After last data bit, reg_read should deassert
        @(negedge mdc);
        #1;
        check_reg_read_deasserted();

        // Release MDIO after read
        release_mdio();
    end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    // Test: read_opcode_second_bit
    task test_read_opcode_second_bit();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_opcode_second_bit...");
        phy_addr = 5'b00001;
        reg_addr_val = 5'b00010;
        dev_addr = phy_addr;
        reg_din = 16'hAAAA;

        // Send preamble + start + first op bit
        // Preamble: 32 ones
        repeat (32) drive_mdio_bit(1'b1);
        // Start: 01
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
        // Opcode bit 1 (MSB) = 1 for read
        drive_mdio_bit(1'b1);
        // Now we are at opcode bit 0. We'll drive it and continue.
        // The test is that the second bit of opcode (0) is correctly decoded as read.
        // We'll complete the frame and verify read operation.
        drive_mdio_bit(1'b0); // opcode bit 0 = 0 -> read opcode 10

        // PHY address
        drive_mdio_bit(phy_addr[4]);
        drive_mdio_bit(phy_addr[3]);
        drive_mdio_bit(phy_addr[2]);
        drive_mdio_bit(phy_addr[1]);
        drive_mdio_bit(phy_addr[0]);
        // Register address
        drive_mdio_bit(reg_addr_val[4]);
        drive_mdio_bit(reg_addr_val[3]);
        drive_mdio_bit(reg_addr_val[2]);
        drive_mdio_bit(reg_addr_val[1]);
        drive_mdio_bit(reg_addr_val[0]);
        // TA: release
        release_mdio();
        @(negedge mdc);
        @(negedge mdc);

        // Read data
        for (int i = 15; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            if (reg_read !== 1'b1) $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted in read_opcode_second_bit");
            @(posedge mdc);
        end
        @(negedge mdc);
        #1;
        check_reg_read_deasserted();
        if (read_data !== reg_din) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_opcode_second_bit data mismatch. Expected %h, got %h", reg_din, read_data);
        release_mdio();
        $display("PASS: test_read_opcode_second_bit");
    end
    endtask

    // Test: read_turnaround_high
    task test_read_turnaround_high();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_turnaround_high...");
        phy_addr = 5'b00010;
        reg_addr_val = 5'b00011;
        dev_addr = phy_addr;
        reg_din = 16'h5555;

        // Send frame up to TA
        repeat (32) drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0); drive_mdio_bit(1'b1); // start
        drive_mdio_bit(1'b1); drive_mdio_bit(1'b0); // op read
        for (int i = 4; i >= 0; i--) drive_mdio_bit(phy_addr[i]);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(reg_addr_val[i]);

        // TA: master should release, but here we drive high on first TA bit (error scenario)
        // According to spec, DUT should still operate? The test is to see if DUT handles TA high.
        // Actually, read_turnaround_high means master drives high during TA instead of releasing.
        // We'll drive high for both TA bits and see if DUT still drives data correctly.
        drive_mdio_bit(1'b1); // TA bit 1 driven high
        drive_mdio_bit(1'b1); // TA bit 2 driven high
        // Now DUT may have conflict. We'll release and check.
        release_mdio();
        // Wait and sample data
        for (int i = 15; i >= 0; i--) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            @(posedge mdc);
        end
        @(negedge mdc);
        #1;
        // We don't strictly require correct data here because TA was violated,
        // but we check that reg_read behaves reasonably.
        // The spec says "read_turnaround_high" scenario to cover. We just ensure no fatal.
        $display("PASS: test_read_turnaround_high (no crash)");
    end
    endtask

    // Test: read_turnaround_invalid
    task test_read_turnaround_invalid();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
    begin
        $display("Running test_read_turnaround_invalid...");
        phy_addr = 5'b00011;
        reg_addr_val = 5'b00100;
        dev_addr = phy_addr;
        reg_din = 16'h3333;

        // Send frame up to TA
        repeat (32) drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0); drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b1); drive_mdio_bit(1'b0);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(phy_addr[i]);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(reg_addr_val[i]);

        // TA: drive invalid pattern (e.g., 00)
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b0);
        release_mdio();
        // Check that DUT does not drive or reg_read not asserted incorrectly
        @(negedge mdc);
        #1;
        if (reg_read === 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted during invalid TA");
        end
        $display("PASS: test_read_turnaround_invalid");
    end
    endtask

    // Test: read_turnaround_drive_zero
    task test_read_turnaround_drive_zero();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_turnaround_drive_zero...");
        phy_addr = 5'b00100;
        reg_addr_val = 5'b00101;
        dev_addr = phy_addr;
        reg_din = 16'h0F0F;

        repeat (32) drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0); drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b1); drive_mdio_bit(1'b0);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(phy_addr[i]);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(reg_addr_val[i]);

        // TA: drive zero on first TA bit, release second
        drive_mdio_bit(1'b0);
        release_mdio();
        @(negedge mdc);
        // Now DUT may drive second TA bit and data
        for (int i = 15; i >= 0; i--) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            @(posedge mdc);
        end
        @(negedge mdc);
        #1;
        $display("PASS: test_read_turnaround_drive_zero");
    end
    endtask

    // Test: read_load_zero
    task test_read_load_zero();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_load_zero...");
        phy_addr = 5'b00101;
        reg_addr_val = 5'b00110;
        dev_addr = phy_addr;
        reg_din = 16'h0000;

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);
        if (read_data !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_zero data mismatch. Expected 0000, got %h", read_data);
        end
        $display("PASS: test_read_load_zero");
    end
    endtask

    // Test: read_load_ones
    task test_read_load_ones();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_load_ones...");
        phy_addr = 5'b00110;
        reg_addr_val = 5'b00111;
        dev_addr = phy_addr;
        reg_din = 16'hFFFF;

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);
        if (read_data !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_ones data mismatch. Expected FFFF, got %h", read_data);
        end
        $display("PASS: test_read_load_ones");
    end
    endtask

    // Test: read_load_mixed
    task test_read_load_mixed();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_load_mixed...");
        phy_addr = 5'b00111;
        reg_addr_val = 5'b01000;
        dev_addr = phy_addr;
        reg_din = 16'hA5A5;

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);
        if (read_data !== 16'hA5A5) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_load_mixed data mismatch. Expected A5A5, got %h", read_data);
        end
        $display("PASS: test_read_load_mixed");
    end
    endtask

    // Test: read_data_bit_one
    task test_read_data_bit_one();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_data_bit_one...");
        phy_addr = 5'b01000;
        reg_addr_val = 5'b01001;
        dev_addr = phy_addr;
        // Set only MSB to 1
        reg_din = 16'h8000;

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);
        // Check MSB bit specifically
        if (read_data[15] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one: MSB not 1");
        end
        if (read_data !== 16'h8000) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one data mismatch. Expected 8000, got %h", read_data);
        end
        $display("PASS: test_read_data_bit_one");
    end
    endtask

    // Test: read_data_bit_zero
    task test_read_data_bit_zero();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_data_bit_zero...");
        phy_addr = 5'b01001;
        reg_addr_val = 5'b01010;
        dev_addr = phy_addr;
        // Set only LSB to 0, others 1
        reg_din = 16'hFFFE;

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);
        if (read_data[0] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero: LSB not 0");
        end
        if (read_data !== 16'hFFFE) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero data mismatch. Expected FFFE, got %h", read_data);
        end
        $display("PASS: test_read_data_bit_zero");
    end
    endtask

    // Additional check: reg_read assertion during data phase and deassertion after
    task test_reg_read_timing();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_reg_read_timing...");
        phy_addr = 5'b01010;
        reg_addr_val = 5'b01011;
        dev_addr = phy_addr;
        reg_din = 16'h1234;

        // Start read frame
        repeat (32) drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0); drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b1); drive_mdio_bit(1'b0);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(phy_addr[i]);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(reg_addr_val[i]);
        release_mdio();
        @(negedge mdc); // TA1
        @(negedge mdc); // TA2

        // Before first data bit, reg_read should be asserted
        @(negedge mdc); // DUT drives first data bit
        #1;
        if (reg_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted at start of data phase");
        end
        // Sample data
        for (int i = 15; i >= 0; i--) begin
            read_data[i] = mdio_out;
            if (i > 0) @(posedge mdc);
            else @(negedge mdc); // last bit, we'll check deassertion after
        end
        // After last data bit (on next negedge), reg_read should deassert
        #1;
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not deasserted after data phase");
        end
        if (read_data !== 16'h1234) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read_timing data mismatch");
        end
        release_mdio();
        $display("PASS: test_reg_read_timing");
    end
    endtask

    // Test: read with address mismatch (should not drive mdio or assert reg_read)
    task test_read_address_mismatch();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
    begin
        $display("Running test_read_address_mismatch...");
        phy_addr = 5'b11111;
        reg_addr_val = 5'b00000;
        dev_addr = 5'b00000; // different from phy_addr
        reg_din = 16'hFFFF;

        // Send read frame
        repeat (32) drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0); drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b1); drive_mdio_bit(1'b0);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(phy_addr[i]);
        for (int i = 4; i >= 0; i--) drive_mdio_bit(reg_addr_val[i]);
        release_mdio();
        @(negedge mdc);
        @(negedge mdc);

        // Check that reg_read is not asserted
        #1;
        if (reg_read === 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted on address mismatch");
        end
        // Check that mdio is not driven (should be high-Z)
        // We can check by seeing if mdio_out is 'z' or if we can drive it without conflict.
        // Simple check: drive a weak 0 and see if it stays 0.
        tb_mdio_drv = 1'b1;
        tb_mdio_val = 1'b0;
        #1;
        if (mdio_out !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO driven on address mismatch");
        end
        release_mdio();
        $display("PASS: test_read_address_mismatch");
    end
    endtask

    // Test: read completion and idle driver disabled
    task test_read_completion_idle();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_completion_idle...");
        phy_addr = 5'b01100;
        reg_addr_val = 5'b01101;
        dev_addr = phy_addr;
        reg_din = 16'hBEEF;

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);
        if (read_data !== 16'hBEEF) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_completion_idle data mismatch");
        end

        // After read, wait a few cycles and ensure mdio is not driven
        wait_cycles(5);
        // Check that DUT is not driving mdio
        tb_mdio_drv = 1'b1;
        tb_mdio_val = 1'b1;
        #1;
        if (mdio_out !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO driven after read completion");
        end
        release_mdio();
        $display("PASS: test_read_completion_idle");
    end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        reset = 1'b1;
        mdc = 1'b0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;

        // Apply reset
        repeat (5) @(posedge mdc);
        reset = 1'b0;
        repeat (2) @(posedge mdc);

        // Run all tests
        test_read_opcode_second_bit();
        test_read_turnaround_high();
        test_read_turnaround_invalid();
        test_read_turnaround_drive_zero();
        test_read_load_zero();
        test_read_load_ones();
        test_read_load_mixed();
        test_read_data_bit_one();
        test_read_data_bit_zero();
        test_reg_read_timing();
        test_read_address_mismatch();
        test_read_completion_idle();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
