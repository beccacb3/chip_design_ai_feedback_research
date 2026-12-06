module tb_REQ_ADDRESS_MISMATCH_IGNORE;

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

    // Bidirectional MDIO handling
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;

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

    // Global timeout to prevent infinite simulation
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Global timeout reached. Simulation hung.");
    end

    // Task to drive MDIO from testbench
    task drive_mdio;
        input val;
        tb_mdio_drive = 1'b1;
        tb_mdio_val   = val;
    endtask

    // Task to release MDIO (high-Z)
    task release_mdio;
        tb_mdio_drive = 1'b0;
        tb_mdio_val   = 1'b0;
    endtask

    // Task to send MDIO preamble (32 consecutive ones)
    task send_preamble;
        integer i;
        for (i = 0; i < 32; i = i + 1) begin
            @(negedge mdc);
            drive_mdio(1'b1);
        end
    endtask

    // Task to send a complete MDIO frame including preamble
    // op: 2'b10 = read, 2'b01 = write
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input [1:0] op;
        input [15:0] data;
        integer i;
        reg [31:0] frame;
        begin
            // Send preamble first
            send_preamble();
            // Build frame: ST(01) + OP(2) + PHYAD(5) + REGAD(5) + TA(2) + DATA(16)
            frame = {2'b01, op, phy_addr, reg_addr_val, 2'b10, data};
            // Send MSB first
            for (i = 31; i >= 0; i = i - 1) begin
                @(negedge mdc);
                drive_mdio(frame[i]);
            end
            @(negedge mdc);
            release_mdio();
        end
    endtask

    // Task to apply reset
    task apply_reset;
        @(negedge mdc);
        reset = 1'b1;
        @(negedge mdc);
        reset = 1'b0;
    endtask

    // Task to wait for a specified number of MDC cycles
    task wait_cycles;
        input int n;
        repeat (n) @(negedge mdc);
    endtask

    // Task to check that no read/write strobes occur for a given number of cycles
    task check_no_strobes;
        input int cycles;
        integer c;
        for (c = 0; c < cycles; c = c + 1) begin
            @(negedge mdc);
            if (reg_read || reg_write) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Unexpected reg_read or reg_write asserted during mismatch frame.");
            end
        end
    endtask

    // Task to check that reg_addr and reg_dout remain unchanged
    task check_outputs_unchanged;
        input [4:0]  exp_reg_addr;
        input [15:0] exp_reg_dout;
        @(negedge mdc);
        if (reg_addr !== exp_reg_addr) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_addr changed unexpectedly. Expected %0h, got %0h", exp_reg_addr, reg_addr);
        end
        if (reg_dout !== exp_reg_dout) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_dout changed unexpectedly. Expected %0h, got %0h", exp_reg_dout, reg_dout);
        end
    endtask

    // Task to wait for a signal with timeout
    task wait_signal_with_timeout;
        input wire sig;
        input int max_cycles;
        integer cnt;
        begin
            cnt = 0;
            while (!sig && cnt < max_cycles) begin
                @(negedge mdc);
                cnt = cnt + 1;
            end
            if (cnt >= max_cycles) begin
                $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] Timeout waiting for signal after %0d cycles.", max_cycles);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'd0;
        reg_din = 16'd0;
        tb_mdio_drive = 1'b0;
        tb_mdio_val = 1'b0;

        // Apply reset
        apply_reset();

        // After reset, DUT should be idle. Set a known dev_addr.
        dev_addr = 5'b10101; // 21

        // Wait a few cycles for stability
        wait_cycles(5);

        // ------------------------------------------------------------
        // Test 1: phy_addr_mismatch_during_read
        // Send a read frame with mismatched PHY address.
        // DUT should ignore the frame, no reg_read/reg_write asserted,
        // and reg_addr/reg_dout should remain unchanged.
        // ------------------------------------------------------------
        $display("Test 1: phy_addr_mismatch_during_read");
        // Capture current state of reg_addr and reg_dout (should be reset values)
        @(negedge mdc);
        fork
            begin
                // Send a read frame with wrong PHY address
                // dev_addr = 5'b10101, we send 5'b01010 (mismatch)
                send_mdio_frame(5'b01010, 5'b00001, 2'b10, 16'h0000);
            end
            begin
                // Concurrently check that no strobes occur during the frame + some extra cycles
                // Frame is 32 preamble + 32 data = 64 cycles, check for 80 cycles to be safe
                check_no_strobes(80);
            end
        join

        // After frame, check that reg_addr and reg_dout are still reset values (0)
        check_outputs_unchanged(5'd0, 16'd0);

        // ------------------------------------------------------------
        // Test 2: phy_addr_mismatch_during_write
        // Send a write frame with mismatched PHY address.
        // DUT should ignore the frame, no reg_read/reg_write asserted,
        // and reg_addr/reg_dout should remain unchanged.
        // ------------------------------------------------------------
        $display("Test 2: phy_addr_mismatch_during_write");
        @(negedge mdc);
        fork
            begin
                // Send a write frame with wrong PHY address
                send_mdio_frame(5'b01010, 5'b00010, 2'b01, 16'hABCD);
            end
            begin
                check_no_strobes(80);
            end
        join

        check_outputs_unchanged(5'd0, 16'd0);

        // ------------------------------------------------------------
        // Test 3: Valid frame after mismatch (sanity check)
        // After mismatch, DUT should be able to process
        // a valid frame normally (proving it returned to idle correctly).
        // ------------------------------------------------------------
        $display("Test 3: Valid write frame after mismatch");
        // Send a valid write frame with matching PHY address
        @(negedge mdc);
        fork
            begin
                send_mdio_frame(dev_addr, 5'b00011, 2'b01, 16'h1234);
            end
            begin
                // Wait for reg_write to be asserted with timeout
                wait_signal_with_timeout(reg_write, 200);
            end
        join

        // Check that reg_write was asserted and reg_addr matches
        if (reg_write !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_write not asserted after valid write frame.");
        end
        if (reg_addr !== 5'b00011) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_addr mismatch after valid write frame. Expected 0x03, got %0h", reg_addr);
        end

        // Test 4: Valid read frame after mismatch
        $display("Test 4: Valid read frame after mismatch");
        reg_din = 16'h5678; // Data to be read
        @(negedge mdc);
        fork
            begin
                send_mdio_frame(dev_addr, 5'b00100, 2'b10, 16'h0000);
            end
            begin
                wait_signal_with_timeout(reg_read, 200);
            end
        join

        if (reg_read !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_read not asserted after valid read frame.");
        end
        if (reg_addr !== 5'b00100) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_MISMATCH_IGNORE] reg_addr mismatch after valid read frame. Expected 0x04, got %0h", reg_addr);
        end

        // All tests passed
        $display("PASS: [REQ_ADDRESS_MISMATCH_IGNORE]");
        $finish;
    end

endmodule
