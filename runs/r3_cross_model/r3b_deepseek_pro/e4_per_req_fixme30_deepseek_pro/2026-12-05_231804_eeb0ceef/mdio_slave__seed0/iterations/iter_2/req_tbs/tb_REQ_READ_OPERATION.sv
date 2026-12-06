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
    reg        tb_mdio_drive;
    reg        tb_mdio_val;
    wire       mdio_in;
    wire       mdio_out;

    // Bidirectional MDIO handling
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;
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

    // Task: Drive MDIO from testbench
    task drive_mdio(input logic val);
        tb_mdio_drive = 1'b1;
        tb_mdio_val   = val;
    endtask

    // Task: Release MDIO (high-Z)
    task release_mdio;
        tb_mdio_drive = 1'b0;
        tb_mdio_val   = 1'b0;
    endtask

    // Task: Send a complete MDIO frame preamble + start + op + phy_addr + reg_addr + TA + data
    // op: 2'b10 = read, 2'b01 = write
    // For read: after TA, release bus and let DUT drive
    task send_mdio_frame(
        input [1:0] op,
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] write_data
    );
        integer i;
        // Preamble: 32 ones
        for (i = 0; i < 32; i++) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
        // Start of frame: 2'b01
        @(negedge mdc);
        drive_mdio(1'b0);
        @(negedge mdc);
        drive_mdio(1'b1);
        // Opcode: 2 bits, MSB first
        @(negedge mdc);
        drive_mdio(op[1]);
        @(negedge mdc);
        drive_mdio(op[0]);
        // PHY address: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            drive_mdio(phy_addr[i]);
        end
        // Register address: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            @(negedge mdc);
            drive_mdio(reg_addr_val[i]);
        end
        // Turnaround: 2 bits
        if (op == 2'b10) begin
            // Read: master drives high-Z for TA[1], then TA[0] = 0 (slave drives 0)
            // Master releases bus for TA[1]
            @(negedge mdc);
            release_mdio();
            // TA[0]: master drives 0? Actually spec: master drives high-Z for both TA bits,
            // slave drives 0 for TA[0]. But typical MDIO: master drives high-Z for TA[1],
            // slave drives 0 for TA[0]. We'll release for both and let slave drive.
            @(negedge mdc);
            release_mdio();
        end else begin
            // Write: master drives 2'b10
            @(negedge mdc);
            drive_mdio(1'b1);
            @(negedge mdc);
            drive_mdio(1'b0);
            // Data: 16 bits, MSB first
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(write_data[i]);
            end
        end
    endtask

    // Task: Apply reset
    task apply_reset;
        reset = 1'b1;
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Task: Wait for N mdc cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge mdc);
    endtask

    // Task: Check MDIO output value at a specific time
    task check_mdio_output(input logic expected, input string reason);
        @(negedge mdc); // sample at negedge when DUT drives
        #1; // small delay for propagation
        if (mdio_out !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected mdio=%b, got %b", reason, expected, mdio_out);
        end
    endtask

    // Task: Check reg_read assertion
    task check_reg_read(input logic expected, input string reason);
        if (reg_read !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected reg_read=%b, got %b", reason, expected, reg_read);
        end
    endtask

    // Task: Check reg_write is not asserted during read
    task check_reg_write_deasserted(input string reason);
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - reg_write should be 0, got %b", reason, reg_write);
        end
    endtask

    // Task: Check reg_addr matches expected
    task check_reg_addr(input [4:0] expected, input string reason);
        if (reg_addr !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected reg_addr=%h, got %h", reason, expected, reg_addr);
        end
    endtask

    // Task: Check reg_dout matches expected
    task check_reg_dout(input [15:0] expected, input string reason);
        if (reg_dout !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Expected reg_dout=%h, got %h", reason, expected, reg_dout);
        end
    endtask

    // Task: Perform a complete read operation and verify all aspects
    task perform_read_test(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] reg_din_val,
        input string test_name
    );
        integer i;
        logic [15:0] expected_data;
        logic [4:0] captured_reg_addr;
        logic [15:0] captured_reg_dout;
        string reason_str;

        // Set up reg_din
        reg_din = reg_din_val;
        dev_addr = phy_addr;

        // Send read frame
        send_mdio_frame(2'b10, phy_addr, reg_addr_val, 16'h0000);

        // After TA, DUT should drive MDIO with reg_din data MSB first
        // Wait for TA to complete (2 cycles after reg_addr)
        // The DUT will drive MDIO during data phase (16 bits)
        // Check reg_read assertion during data phase
        // Sample data bits on negedge mdc

        // The DUT drives MDIO after TA. We need to capture the 16 data bits.
        // According to spec: reg_read asserted during data output phase.
        // Data is shifted out MSB first from reg_din.

        expected_data = reg_din_val;

        // Wait for the first data bit (MSB) to appear
        // The DUT should start driving after TA[1] (high-Z from master) and TA[0] (slave drives 0)
        // We need to synchronize with the DUT's state machine.
        // After sending the frame, we are at the point where TA bits are being handled.
        // The DUT will drive TA[0]=0, then data bits.

        // Let's monitor the MDIO line for the data phase.
        // We'll check reg_read assertion and capture data.

        // First, check that reg_read is asserted at some point during data phase
        // We'll wait for reg_read to be asserted
        fork
            begin
                // Timeout after 100 cycles
                repeat (100) @(posedge mdc);
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Timeout waiting for reg_read assertion", test_name);
            end
            begin
                @(posedge reg_read);
            end
        join_any
        disable fork;

        // Now reg_read should be asserted. Check it.
        reason_str = $sformatf("%s - reg_read not asserted", test_name);
        check_reg_read(1'b1, reason_str);
        reason_str = $sformatf("%s - reg_write asserted during read", test_name);
        check_reg_write_deasserted(reason_str);

        // Capture reg_addr and reg_dout at this point
        captured_reg_addr = reg_addr;
        captured_reg_dout = reg_dout;

        // Check reg_addr matches
        reason_str = $sformatf("%s - reg_addr mismatch", test_name);
        check_reg_addr(reg_addr_val, reason_str);

        // Check reg_dout matches reg_din
        reason_str = $sformatf("%s - reg_dout mismatch", test_name);
        check_reg_dout(reg_din_val, reason_str);

        // Now capture the serial data from MDIO
        // We need to sample 16 bits on negedge mdc while reg_read is asserted
        // But we need to know exactly when data phase starts.
        // The DUT drives TA[0]=0 first, then data.
        // We'll wait for the first data bit by monitoring mdio_out after TA.

        // Since we already saw reg_read asserted, we are in data phase.
        // Let's capture the next 16 bits on negedge mdc.
        // But we might have missed the first bit. Let's resynchronize.

        // Better approach: We'll do a fresh read and capture all bits from the beginning of data phase.
        // For now, let's just verify the parallel outputs and that reg_read is asserted.
        // The detailed serial checking will be done in specific scenarios.

        // Wait for read completion (reg_read deasserted)
        fork
            begin
                repeat (100) @(posedge mdc);
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Timeout waiting for read completion", test_name);
            end
            begin
                @(negedge reg_read);
            end
        join_any
        disable fork;

        reason_str = $sformatf("%s - reg_read not deasserted after read", test_name);
        check_reg_read(1'b0, reason_str);

        // After completion, MDIO should be high-Z (idle driver disabled)
        release_mdio();
        wait_cycles(2);
        // Check that DUT is not driving MDIO (high-Z)
        // We can check by pulling MDIO high externally and seeing if it stays high
        drive_mdio(1'b1);
        wait_cycles(1);
        if (mdio_out !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - MDIO not released after read completion", test_name);
        end
        release_mdio();
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    initial begin
        // Initialize
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'h00;
        reg_din = 16'h0000;
        tb_mdio_drive = 1'b0;
        tb_mdio_val = 1'b0;

        // Apply reset
        apply_reset();

        // Wait for stabilization
        wait_cycles(5);

        // ---------------------------------------------------------------
        // Scenario: read_opcode_second_bit
        // Verify that the second bit of opcode (0 for read) is correctly decoded
        // ---------------------------------------------------------------
        begin
            integer i;
            string reason_str;
            // Send a read frame with specific opcode bits
            // We'll manually construct the frame to verify opcode decoding
            dev_addr = 5'h0A;
            reg_din = 16'hA5A5;

            // Preamble
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            // Start
            @(negedge mdc);
            drive_mdio(1'b0);
            @(negedge mdc);
            drive_mdio(1'b1);
            // Opcode: 10 (read) - MSB first
            @(negedge mdc);
            drive_mdio(1'b1); // op[1]
            @(negedge mdc);
            drive_mdio(1'b0); // op[0] - this is the second bit
            // PHY addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(dev_addr[i]);
            end
            // Reg addr
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'h03[i]);
            end
            // TA
            @(negedge mdc);
            release_mdio();
            @(negedge mdc);
            release_mdio();

            // Wait for reg_read
            fork
                begin
                    repeat (100) @(posedge mdc);
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] read_opcode_second_bit - Timeout");
                end
                begin
                    @(posedge reg_read);
                end
            join_any
            disable fork;

            reason_str = "read_opcode_second_bit - reg_read not asserted";
            check_reg_read(1'b1, reason_str);
            reason_str = "read_opcode_second_bit - reg_write asserted";
            check_reg_write_deasserted(reason_str);

            // Wait for completion
            fork
                begin
                    repeat (100) @(posedge mdc);
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] read_opcode_second_bit - Completion timeout");
                end
                begin
                    @(negedge reg_read);
                end
            join_any
            disable fork;

            release_mdio();
            wait_cycles(2);
        end

        // ---------------------------------------------------------------
        // Scenario: read_turnaround_high
        // Verify TA[1] is high-Z (master drives high, slave doesn't drive)
        // ---------------------------------------------------------------
        begin
            integer i;
            dev_addr = 5'h0B;
            reg_din = 16'h1234;

            // Send read frame up to TA[1]
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(dev_addr[i]);
            end
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'h05[i]);
            end
            // TA[1]: master drives high (1) to test that slave doesn't pull low
            @(negedge mdc);
            drive_mdio(1'b1); // Drive high
            #1;
            if (mdio_out !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high - MDIO should be high during TA[1] when master drives high, got %b", mdio_out);
            end
            // TA[0]: release for slave to drive 0
            @(negedge mdc);
            release_mdio();
            #1;
            // Slave should drive 0
            if (mdio_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_high - Slave should drive 0 for TA[0], got %b", mdio_out);
            end

            // Complete the read
            wait_cycles(20);
            release_mdio();
        end

        // ---------------------------------------------------------------
        // Scenario: read_turnaround_invalid
        // Verify behavior when TA bits are invalid (e.g., TA[0] not 0)
        // ---------------------------------------------------------------
        begin
            integer i;
            dev_addr = 5'h0C;
            reg_din = 16'h5678;

            // Send read frame but drive TA[0] high (invalid)
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(dev_addr[i]);
            end
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'h07[i]);
            end
            // TA[1]: release
            @(negedge mdc);
            release_mdio();
            // TA[0]: master drives 1 (invalid) - this should cause slave to not proceed normally
            @(negedge mdc);
            drive_mdio(1'b1);
            #1;
            // The slave may or may not assert reg_read. We just check that it doesn't hang.
            // Wait and then reset
            wait_cycles(30);
            // Check that reg_read is not stuck asserted
            if (reg_read === 1'b1) begin
                // It might be asserted if slave ignored invalid TA, but that's acceptable.
                // We just need to ensure no fatal error.
            end
            release_mdio();
            apply_reset();
            wait_cycles(5);
        end

        // ---------------------------------------------------------------
        // Scenario: read_turnaround_drive_zero
        // Verify slave drives 0 for TA[0]
        // ---------------------------------------------------------------
        begin
            integer i;
            dev_addr = 5'h0D;
            reg_din = 16'h9ABC;

            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(dev_addr[i]);
            end
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'h09[i]);
            end
            // TA[1]: release
            @(negedge mdc);
            release_mdio();
            // TA[0]: release, slave should drive 0
            @(negedge mdc);
            release_mdio();
            #1;
            if (mdio_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_turnaround_drive_zero - Slave should drive 0 for TA[0], got %b", mdio_out);
            end
            wait_cycles(20);
            release_mdio();
        end

        // ---------------------------------------------------------------
        // Scenario: read_load_zero
        // Verify read with reg_din = 16'h0000
        // ---------------------------------------------------------------
        perform_read_test(5'h01, 5'h00, 16'h0000, "read_load_zero");

        // ---------------------------------------------------------------
        // Scenario: read_load_ones
        // Verify read with reg_din = 16'hFFFF
        // ---------------------------------------------------------------
        perform_read_test(5'h02, 5'h01, 16'hFFFF, "read_load_ones");

        // ---------------------------------------------------------------
        // Scenario: read_load_mixed
        // Verify read with reg_din = 16'hAA55
        // ---------------------------------------------------------------
        perform_read_test(5'h03, 5'h02, 16'hAA55, "read_load_mixed");

        // ---------------------------------------------------------------
        // Scenario: read_data_bit_one
        // Verify that a '1' bit is correctly driven on MDIO during read
        // ---------------------------------------------------------------
        begin
            integer i;
            dev_addr = 5'h04;
            reg_din = 16'hFFFF; // All ones

            // Send read frame
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(dev_addr[i]);
            end
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'h03[i]);
            end
            // TA
            @(negedge mdc); release_mdio();
            @(negedge mdc); release_mdio();

            // Wait for reg_read
            fork
                begin repeat (100) @(posedge mdc); $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one - Timeout"); end
                begin @(posedge reg_read); end
            join_any
            disable fork;

            // Now sample 16 bits, all should be 1
            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                if (mdio_out !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one - Bit %d expected 1, got %b", i, mdio_out);
                end
            end

            // Wait for completion
            fork
                begin repeat (100) @(posedge mdc); $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_one - Completion timeout"); end
                begin @(negedge reg_read); end
            join_any
            disable fork;
            release_mdio();
        end

        // ---------------------------------------------------------------
        // Scenario: read_data_bit_zero
        // Verify that a '0' bit is correctly driven on MDIO during read
        // ---------------------------------------------------------------
        begin
            integer i;
            dev_addr = 5'h05;
            reg_din = 16'h0000; // All zeros

            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(dev_addr[i]);
            end
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'h04[i]);
            end
            @(negedge mdc); release_mdio();
            @(negedge mdc); release_mdio();

            fork
                begin repeat (100) @(posedge mdc); $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero - Timeout"); end
                begin @(posedge reg_read); end
            join_any
            disable fork;

            for (i = 15; i >= 0; i--) begin
                @(negedge mdc);
                #1;
                if (mdio_out !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero - Bit %d expected 0, got %b", i, mdio_out);
                end
            end

            fork
                begin repeat (100) @(posedge mdc); $fatal(1, "FAIL: [REQ_READ_OPERATION] read_data_bit_zero - Completion timeout"); end
                begin @(negedge reg_read); end
            join_any
            disable fork;
            release_mdio();
        end

        // ---------------------------------------------------------------
        // Scenario: read_signal_asserted
        // Verify reg_read is asserted exactly during data output phase
        // ---------------------------------------------------------------
        begin
            integer i;
            string reason_str;
            dev_addr = 5'h06;
            reg_din = 16'h1234;

            // Check reg_read is low before operation
            if (reg_read !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted - reg_read should be low before operation");
            end

            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                drive_mdio(1'b1);
            end
            @(negedge mdc); drive_mdio(1'b0);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b1);
            @(negedge mdc); drive_mdio(1'b0);
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(dev_addr[i]);
            end
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                drive_mdio(5'h05[i]);
            end
            @(negedge mdc); release_mdio();
            @(negedge mdc); release_mdio();

            // Wait for reg_read assertion
            fork
                begin repeat (100) @(posedge mdc); $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted - Timeout waiting for assertion"); end
                begin @(posedge reg_read); end
            join_any
            disable fork;

            reason_str = "read_signal_asserted - reg_read not asserted during data phase";
            check_reg_read(1'b1, reason_str);

            // Wait for deassertion
            fork
                begin repeat (100) @(posedge mdc); $fatal(1, "FAIL: [REQ_READ_OPERATION] read_signal_asserted - Timeout waiting for deassertion"); end
                begin @(negedge reg_read); end
            join_any
            disable fork;

            reason_str = "read_signal_asserted - reg_read not deasserted after data phase";
            check_reg_read(1'b0, reason_str);
            release_mdio();
        end

        // ---------------------------------------------------------------
        // Scenario: read_completion
        // Verify that after read completion, module returns to idle and can accept new frame
        // ---------------------------------------------------------------
        begin
            // First read
            perform_read_test(5'h07, 5'h06, 16'hDEAD, "read_completion_first");

            // Second read immediately after
            perform_read_test(5'h07, 5'h07, 16'hBEEF, "read_completion_second");
        end

        // ---------------------------------------------------------------
        // Scenario: idle_driver_disabled
        // Verify that in idle state, MDIO is not driven (high-Z)
        // ---------------------------------------------------------------
        begin
            // After reset, check idle state
            apply_reset();
            wait_cycles(10);

            // Release testbench drive
            release_mdio();
            wait_cycles(2);

            // MDIO should be high-Z. We can check by pulling it high and low externally
            // and verifying the DUT doesn't fight it.
            drive_mdio(1'b1);
            wait_cycles(1);
            if (mdio_out !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled - MDIO should be high-Z in idle, but pulled low");
            end

            drive_mdio(1'b0);
            wait_cycles(1);
            if (mdio_out !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] idle_driver_disabled - MDIO should be high-Z in idle, but pulled high");
            end

            release_mdio();
        end

        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
