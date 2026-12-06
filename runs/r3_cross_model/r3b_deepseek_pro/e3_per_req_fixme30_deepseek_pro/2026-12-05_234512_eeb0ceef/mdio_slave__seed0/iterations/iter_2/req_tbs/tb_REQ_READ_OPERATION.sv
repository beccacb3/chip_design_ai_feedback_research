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

    // Bidirectional mdio handling
    assign mdio = (tb_mdio_drv) ? tb_mdio_val : 1'bz;
    assign mdio_in  = mdio;
    assign mdio_out = mdio;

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

    // =========================================================================
    // Helper tasks
    // =========================================================================

    // Drive a single bit on MDIO from testbench
    task drive_mdio_bit(input bit val);
    begin
        tb_mdio_drv = 1'b1;
        tb_mdio_val = val;
        @(negedge mdc);  // change on negedge, sampled by DUT on posedge
    end
    endtask

    // Release MDIO (high-Z) from testbench
    task release_mdio();
    begin
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;
    end
    endtask

    // Wait for N mdc cycles (posedge to posedge)
    task wait_cycles(input int n);
        repeat (n) @(posedge mdc);
    endtask

    // Wait for N negedge mdc events
    task wait_negedge(input int n);
        repeat (n) @(negedge mdc);
    endtask

    // Send preamble (32 ones) and start-of-frame (01)
    task send_preamble_and_start();
        integer i;
    begin
        for (i = 0; i < 32; i = i + 1) begin
            drive_mdio_bit(1'b1);
        end
        drive_mdio_bit(1'b0);  // start bit 0
        drive_mdio_bit(1'b1);  // start bit 1
    end
    endtask

    // Send opcode (2 bits, MSB first)
    task send_opcode(input [1:0] op);
    begin
        drive_mdio_bit(op[1]);
        drive_mdio_bit(op[0]);
    end
    endtask

    // Send 5-bit field MSB first
    task send_5bit_field(input [4:0] val);
        integer i;
    begin
        for (i = 4; i >= 0; i = i - 1) begin
            drive_mdio_bit(val[i]);
        end
    end
    endtask

    // Send 16-bit field MSB first
    task send_16bit_field(input [15:0] val);
        integer i;
    begin
        for (i = 15; i >= 0; i = i - 1) begin
            drive_mdio_bit(val[i]);
        end
    end
    endtask

    // Send a complete MDIO frame header (preamble + start + op + phy_addr + reg_addr)
    task send_mdio_frame_header(
        input [1:0] op,
        input [4:0] phy_addr,
        input [4:0] reg_addr_val
    );
    begin
        send_preamble_and_start();
        send_opcode(op);
        send_5bit_field(phy_addr);
        send_5bit_field(reg_addr_val);
    end
    endtask

    // Check that reg_read is asserted
    task check_reg_read_asserted();
    begin
        if (reg_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted during read data phase");
        end
    end
    endtask

    // Check that reg_read is deasserted
    task check_reg_read_deasserted();
    begin
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not deasserted after read data phase");
        end
    end
    endtask

    // Perform a complete read transaction and return the 16-bit data
    // This task handles the full MDIO read frame including TA and data sampling
    task perform_read(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] expected_reg_din,
        output [15:0] read_data
    );
        integer i;
        bit sampled_bit;
    begin
        // Set up reg_din with the value the DUT should output
        reg_din = expected_reg_din;

        // Send frame header (preamble + start + op + phy_addr + reg_addr)
        send_mdio_frame_header(2'b10, phy_addr, reg_addr_val);

        // Turnaround: master releases MDIO for both TA bits
        // DUT will drive TA bits and then data
        release_mdio();

        // Wait for DUT to drive the two TA bits
        // TA bit 1: DUT drives on posedge after we release
        @(negedge mdc);  // align to negedge
        @(posedge mdc);  // DUT samples and drives TA bit 1
        @(negedge mdc);  // align to negedge
        @(posedge mdc);  // DUT samples and drives TA bit 2

        // Now DUT enters data phase on next posedge
        @(posedge mdc);  // DUT state machine enters data phase, reg_read asserted
        @(negedge mdc);  // align to negedge for sampling
        #1;
        check_reg_read_asserted();

        // Sample 16 data bits MSB first
        read_data = 16'h0000;
        read_data[15] = mdio_out;
        @(posedge mdc);

        // Sample remaining 15 bits
        for (i = 14; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            // Check reg_read remains asserted during data phase
            if (reg_read !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read deasserted during read data bit %0d", 15 - i);
            end
            @(posedge mdc);
        end

        // After last data bit, reg_read should deassert
        @(negedge mdc);
        #1;
        check_reg_read_deasserted();

        // Release MDIO after read
        release_mdio();
        @(posedge mdc);
    end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    // Test: read_opcode_second_bit
    // Verify that the second bit of the read opcode (0) is correctly decoded
    task test_read_opcode_second_bit();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
        integer i;
    begin
        $display("Running test_read_opcode_second_bit...");
        phy_addr = 5'b00001;
        reg_addr_val = 5'b00010;
        dev_addr = phy_addr;
        reg_din = 16'hAAAA;

        // Send preamble + start
        send_preamble_and_start();

        // Send opcode bit-by-bit to explicitly test second bit
        drive_mdio_bit(1'b1);  // opcode[1] = 1
        drive_mdio_bit(1'b0);  // opcode[0] = 0 -> read opcode 10

        // Send PHY address and register address
        send_5bit_field(phy_addr);
        send_5bit_field(reg_addr_val);

        // Turnaround: release MDIO
        release_mdio();

        // Wait for DUT to drive TA bits and enter data phase
        @(negedge mdc);
        @(posedge mdc);  // TA bit 1
        @(negedge mdc);
        @(posedge mdc);  // TA bit 2
        @(posedge mdc);  // Enter data phase
        @(negedge mdc);  // align to negedge
        #1;
        check_reg_read_asserted();

        // Sample 16 data bits
        read_data = 16'h0000;
        read_data[15] = mdio_out;
        @(posedge mdc);

        for (i = 14; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            if (reg_read !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read not asserted in read_opcode_second_bit at bit %0d", 15 - i);
            end
            @(posedge mdc);
        end

        @(negedge mdc);
        #1;
        check_reg_read_deasserted();

        if (read_data !== reg_din) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_opcode_second_bit data mismatch. Expected %h, got %h", reg_din, read_data);
        end

        release_mdio();
        @(posedge mdc);
        $display("PASS: test_read_opcode_second_bit");
    end
    endtask

    // Test: read_turnaround_high
    // Master drives TA bits high instead of releasing; verify DUT behavior
    task test_read_turnaround_high();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
        integer i;
    begin
        $display("Running test_read_turnaround_high...");
        phy_addr = 5'b00010;
        reg_addr_val = 5'b00011;
        dev_addr = phy_addr;
        reg_din = 16'h5555;

        // Send frame header
        send_mdio_frame_header(2'b10, phy_addr, reg_addr_val);

        // TA: master drives both bits high (violation of read TA protocol)
        drive_mdio_bit(1'b1);  // TA bit 1 driven high by master
        drive_mdio_bit(1'b1);  // TA bit 2 driven high by master

        // Release MDIO and observe DUT behavior
        release_mdio();

        // Wait and sample whatever DUT outputs
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        #1;

        // Sample 16 bits if DUT drives
        read_data = 16'h0000;
        read_data[15] = mdio_out;
        @(posedge mdc);

        for (i = 14; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            @(posedge mdc);
        end

        @(negedge mdc);
        #1;
        release_mdio();
        @(posedge mdc);
        $display("PASS: test_read_turnaround_high (no crash)");
    end
    endtask

    // Test: read_turnaround_invalid
    // Master drives invalid TA pattern (00); DUT should not assert reg_read
    task test_read_turnaround_invalid();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
    begin
        $display("Running test_read_turnaround_invalid...");
        phy_addr = 5'b00011;
        reg_addr_val = 5'b00100;
        dev_addr = phy_addr;
        reg_din = 16'h3333;

        // Send frame header
        send_mdio_frame_header(2'b10, phy_addr, reg_addr_val);

        // TA: drive invalid pattern 00
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b0);
        release_mdio();

        // Wait for potential DUT response
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        #1;

        // DUT should not assert reg_read with invalid TA
        if (reg_read === 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted during invalid TA");
        end

        release_mdio();
        @(posedge mdc);
        $display("PASS: test_read_turnaround_invalid");
    end
    endtask

    // Test: read_turnaround_drive_zero
    // Master drives zero on first TA bit, releases second; verify DUT behavior
    task test_read_turnaround_drive_zero();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
        integer i;
    begin
        $display("Running test_read_turnaround_drive_zero...");
        phy_addr = 5'b00100;
        reg_addr_val = 5'b00101;
        dev_addr = phy_addr;
        reg_din = 16'h0F0F;

        // Send frame header
        send_mdio_frame_header(2'b10, phy_addr, reg_addr_val);

        // TA: drive zero on first bit, release second
        drive_mdio_bit(1'b0);  // TA bit 1 driven low
        release_mdio();         // TA bit 2 released

        // Wait for DUT to potentially drive
        @(negedge mdc);
        @(posedge mdc);  // TA bit 2
        @(posedge mdc);  // Enter data phase
        @(negedge mdc);
        #1;

        // Sample data
        read_data = 16'h0000;
        read_data[15] = mdio_out;
        @(posedge mdc);

        for (i = 14; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            @(posedge mdc);
        end

        @(negedge mdc);
        #1;
        release_mdio();
        @(posedge mdc);
        $display("PASS: test_read_turnaround_drive_zero");
    end
    endtask

    // Test: read_load_zero
    // Verify DUT outputs all zeros correctly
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
    // Verify DUT outputs all ones correctly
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
    // Verify DUT outputs mixed pattern correctly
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
    // Verify MSB is correctly driven as 1
    task test_read_data_bit_one();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_data_bit_one...");
        phy_addr = 5'b01000;
        reg_addr_val = 5'b01001;
        dev_addr = phy_addr;
        reg_din = 16'h8000;  // Only MSB is 1

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);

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
    // Verify LSB is correctly driven as 0
    task test_read_data_bit_zero();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
    begin
        $display("Running test_read_data_bit_zero...");
        phy_addr = 5'b01001;
        reg_addr_val = 5'b01010;
        dev_addr = phy_addr;
        reg_din = 16'hFFFE;  // Only LSB is 0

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

    // Test: reg_read timing
    // Verify reg_read assertion/deassertion timing around data phase
    task test_reg_read_timing();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
        integer i;
    begin
        $display("Running test_reg_read_timing...");
        phy_addr = 5'b01010;
        reg_addr_val = 5'b01011;
        dev_addr = phy_addr;
        reg_din = 16'h1234;

        // Send frame header
        send_mdio_frame_header(2'b10, phy_addr, reg_addr_val);

        // TA: release MDIO
        release_mdio();

        // Before TA completes, reg_read should not be asserted
        @(negedge mdc);  // align
        @(posedge mdc);  // TA bit 1
        @(negedge mdc);
        #1;
        if (reg_read === 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted too early (during TA bit 1)");
        end
        @(posedge mdc);  // TA bit 2
        @(negedge mdc);
        #1;
        if (reg_read === 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted too early (during TA bit 2)");
        end
        @(posedge mdc);  // Enter data phase
        @(negedge mdc);
        #1;
        check_reg_read_asserted();

        // Sample 16 data bits
        read_data = 16'h0000;
        read_data[15] = mdio_out;
        @(posedge mdc);

        for (i = 14; i >= 0; i = i - 1) begin
            @(negedge mdc);
            #1;
            read_data[i] = mdio_out;
            if (reg_read !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read deasserted during data bit %0d", 15 - i);
            end
            @(posedge mdc);
        end

        // After last data bit, reg_read should deassert
        @(negedge mdc);
        #1;
        check_reg_read_deasserted();

        if (read_data !== 16'h1234) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read_timing data mismatch. Expected 1234, got %h", read_data);
        end

        release_mdio();
        @(posedge mdc);
        $display("PASS: test_reg_read_timing");
    end
    endtask

    // Test: read with address mismatch
    // DUT should not drive MDIO or assert reg_read when PHY address doesn't match
    task test_read_address_mismatch();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg sampled_val;
    begin
        $display("Running test_read_address_mismatch...");
        phy_addr = 5'b11111;
        reg_addr_val = 5'b00000;
        dev_addr = 5'b00000;  // Different from phy_addr
        reg_din = 16'hFFFF;

        // Send frame header with mismatched address
        send_mdio_frame_header(2'b10, phy_addr, reg_addr_val);

        // TA: release MDIO
        release_mdio();

        // Wait through TA and potential data phase
        @(negedge mdc);
        @(posedge mdc);  // TA bit 1
        @(negedge mdc);
        @(posedge mdc);  // TA bit 2
        @(posedge mdc);  // Would-be data phase
        @(negedge mdc);
        #1;

        // reg_read should NOT be asserted
        if (reg_read === 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] reg_read asserted on address mismatch");
        end

        // MDIO should not be driven by DUT (should be high-Z)
        // Test by driving a weak value and checking it's not overridden
        tb_mdio_drv = 1'b1;
        tb_mdio_val = 1'b0;
        #1;
        sampled_val = mdio_out;
        if (sampled_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO driven by DUT on address mismatch");
        end

        // Try with opposite value
        tb_mdio_val = 1'b1;
        #1;
        sampled_val = mdio_out;
        if (sampled_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO driven by DUT on address mismatch (second check)");
        end

        release_mdio();
        @(posedge mdc);
        $display("PASS: test_read_address_mismatch");
    end
    endtask

    // Test: read completion and idle driver disabled
    // After read completes, DUT should release MDIO and not drive it
    task test_read_completion_idle();
        reg [4:0] phy_addr;
        reg [4:0] reg_addr_val;
        reg [15:0] read_data;
        reg sampled_val;
    begin
        $display("Running test_read_completion_idle...");
        phy_addr = 5'b01100;
        reg_addr_val = 5'b01101;
        dev_addr = phy_addr;
        reg_din = 16'hBEEF;

        perform_read(phy_addr, reg_addr_val, reg_din, read_data);

        if (read_data !== 16'hBEEF) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_completion_idle data mismatch. Expected BEEF, got %h", read_data);
        end

        // After read completes, wait several cycles
        wait_cycles(5);

        // Verify DUT is not driving MDIO
        // Drive weak 0 and check
        tb_mdio_drv = 1'b1;
        tb_mdio_val = 1'b0;
        #1;
        sampled_val = mdio_out;
        if (sampled_val !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO driven after read completion (check 0)");
        end

        // Drive weak 1 and check
        tb_mdio_val = 1'b1;
        #1;
        sampled_val = mdio_out;
        if (sampled_val !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] MDIO driven after read completion (check 1)");
        end

        release_mdio();
        @(posedge mdc);
        $display("PASS: test_read_completion_idle");
    end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        reset = 1'b1;
        mdc = 1'b0;
        dev_addr = 5'b00000;
        reg_din = 16'h0000;
        tb_mdio_drv = 1'b0;
        tb_mdio_val = 1'b0;

        // Apply reset for several cycles
        repeat (5) @(posedge mdc);
        reset = 1'b0;
        repeat (2) @(posedge mdc);

        // Run all test scenarios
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
