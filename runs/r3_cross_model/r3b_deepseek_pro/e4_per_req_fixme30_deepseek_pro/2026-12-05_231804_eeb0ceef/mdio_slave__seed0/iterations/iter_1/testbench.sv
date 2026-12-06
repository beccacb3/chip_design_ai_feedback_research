module tb_REQ_RESET;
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

    // MDIO bidirectional control
    reg        mdio_drive;
    reg        mdio_out;
    assign mdio = mdio_drive ? mdio_out : 1'bz;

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

    // Task to apply reset and check initial state
    task automatic check_reset_state(string scenario);
        // Assert reset
        reset = 1'b1;
        @(posedge mdc);
        // After reset, all outputs should be in known state
        // Check reg_read and reg_write are deasserted
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_read not 0 after reset (got %b)", scenario, reg_read);
        end
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_write not 0 after reset (got %b)", scenario, reg_write);
        end
        // Check reg_addr is cleared
        if (reg_addr !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_addr not cleared after reset (got %b)", scenario, reg_addr);
        end
        // Check reg_dout is cleared
        if (reg_dout !== 16'b0000000000000000) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_dout not cleared after reset (got %h)", scenario, reg_dout);
        end
        // Check mdio is high-impedance (not driven by DUT)
        // We can check this by releasing our drive and seeing if mdio is 'z'
        // But since we control mdio_drive, we can check that DUT doesn't drive
        // by setting mdio_drive=0 and checking mdio is 'z'
        mdio_drive = 1'b0;
        @(posedge mdc);
        if (mdio !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: mdio not high-impedance after reset (got %b)", scenario, mdio);
        end
        // Release reset
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Task to drive a complete MDIO write frame to put DUT in a known active state
    task automatic drive_write_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        integer i;
        // Preamble: 32 ones
        mdio_drive = 1'b1;
        for (i = 0; i < 32; i = i + 1) begin
            mdio_out = 1'b1;
            @(posedge mdc);
        end
        // Start of frame: 01
        mdio_out = 1'b0; @(posedge mdc);
        mdio_out = 1'b1; @(posedge mdc);
        // Opcode: write = 01
        mdio_out = 1'b0; @(posedge mdc);
        mdio_out = 1'b1; @(posedge mdc);
        // PHY address (5 bits, MSB first)
        for (i = 4; i >= 0; i = i - 1) begin
            mdio_out = phy_addr[i];
            @(posedge mdc);
        end
        // Register address (5 bits, MSB first)
        for (i = 4; i >= 0; i = i - 1) begin
            mdio_out = reg_addr_val[i];
            @(posedge mdc);
        end
        // Turnaround: 10 for write
        mdio_out = 1'b1; @(posedge mdc);
        mdio_out = 1'b0; @(posedge mdc);
        // Data (16 bits, MSB first)
        for (i = 15; i >= 0; i = i - 1) begin
            mdio_out = data[i];
            @(posedge mdc);
        end
        // Release MDIO
        mdio_drive = 1'b0;
        @(posedge mdc);
    endtask

    // Task to drive a complete MDIO read frame to put DUT in a known active state
    task automatic drive_read_frame(input [4:0] phy_addr, input [4:0] reg_addr_val);
        integer i;
        // Preamble: 32 ones
        mdio_drive = 1'b1;
        for (i = 0; i < 32; i = i + 1) begin
            mdio_out = 1'b1;
            @(posedge mdc);
        end
        // Start of frame: 01
        mdio_out = 1'b0; @(posedge mdc);
        mdio_out = 1'b1; @(posedge mdc);
        // Opcode: read = 10
        mdio_out = 1'b1; @(posedge mdc);
        mdio_out = 1'b0; @(posedge mdc);
        // PHY address (5 bits, MSB first)
        for (i = 4; i >= 0; i = i - 1) begin
            mdio_out = phy_addr[i];
            @(posedge mdc);
        end
        // Register address (5 bits, MSB first)
        for (i = 4; i >= 0; i = i - 1) begin
            mdio_out = reg_addr_val[i];
            @(posedge mdc);
        end
        // Turnaround: Z0 for read (we release, DUT drives 0 then data)
        mdio_drive = 1'b0;
        @(posedge mdc); // TA bit 1 (DUT may drive 0)
        @(posedge mdc); // TA bit 2 (DUT may drive 0)
        // Data (16 bits) - DUT drives, we just clock
        for (i = 0; i < 16; i = i + 1) begin
            @(posedge mdc);
        end
        // Release MDIO (already released)
        @(posedge mdc);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1'b0;
        mdc = 1'b0;
        dev_addr = 5'b00001; // DUT address
        reg_din = 16'h0000;
        mdio_drive = 1'b0;
        mdio_out = 1'b0;

        // Wait for initial stabilization
        #2;

        // ============================================
        // Test 1: reset_active (basic reset from idle)
        // ============================================
        $display("Test 1: reset_active");
        // Apply reset
        reset = 1'b1;
        @(posedge mdc);
        // Check state while reset is active
        check_reset_state("reset_active");

        // ============================================
        // Test 2: reset_active_mdio_high
        // ============================================
        $display("Test 2: reset_active_mdio_high");
        // First, put DUT in active state with a write frame
        // Set dev_addr to match
        dev_addr = 5'b00001;
        // Drive a write frame
        drive_write_frame(5'b00001, 5'b00010, 16'hABCD);
        // Now DUT should have internal state set
        // Verify DUT is not in reset state (reg_write should have pulsed)
        // We don't check exact timing, just that it was active
        // Now apply reset while mdio is high
        mdio_drive = 1'b1;
        mdio_out = 1'b1;
        @(posedge mdc);
        reset = 1'b1;
        @(posedge mdc);
        // Check state while reset is active with mdio high
        check_reset_state("reset_active_mdio_high");

        // ============================================
        // Test 3: reset_active_mdio_low
        // ============================================
        $display("Test 3: reset_active_mdio_low");
        // Put DUT in active state with a read frame
        dev_addr = 5'b00001;
        drive_read_frame(5'b00001, 5'b00011);
        // Now apply reset while mdio is low
        mdio_drive = 1'b1;
        mdio_out = 1'b0;
        @(posedge mdc);
        reset = 1'b1;
        @(posedge mdc);
        // Check state while reset is active with mdio low
        check_reset_state("reset_active_mdio_low");

        // ============================================
        // Additional checks: Verify internal state clearing
        // by checking that after reset, DUT does not respond
        // to partial frames (state machine is in idle)
        // ============================================
        $display("Test 4: Verify state machine returns to idle after reset");
        // Apply reset
        reset = 1'b1;
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
        // Now try to start a frame but don't complete preamble
        // DUT should remain idle and not assert any outputs
        mdio_drive = 1'b1;
        mdio_out = 1'b1;
        @(posedge mdc);
        @(posedge mdc);
        // Check that reg_read and reg_write are still deasserted
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] State machine not in idle: reg_read asserted after partial frame");
        end
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] State machine not in idle: reg_write asserted after partial frame");
        end
        // Release mdio
        mdio_drive = 1'b0;
        @(posedge mdc);

        // ============================================
        // Test 5: Verify reset clears during active write operation
        // ============================================
        $display("Test 5: Reset during active write operation");
        // Start a write frame but reset in the middle
        dev_addr = 5'b00001;
        mdio_drive = 1'b1;
        // Preamble: 32 ones
        for (int i = 0; i < 32; i = i + 1) begin
            mdio_out = 1'b1;
            @(posedge mdc);
        end
        // Start of frame: 01
        mdio_out = 1'b0; @(posedge mdc);
        mdio_out = 1'b1; @(posedge mdc);
        // Opcode: write = 01
        mdio_out = 1'b0; @(posedge mdc);
        mdio_out = 1'b1; @(posedge mdc);
        // PHY address (first 3 bits)
        mdio_out = 1'b0; @(posedge mdc); // bit 4
        mdio_out = 1'b0; @(posedge mdc); // bit 3
        mdio_out = 1'b0; @(posedge mdc); // bit 2
        // Now assert reset in the middle of frame
        reset = 1'b1;
        @(posedge mdc);
        // Check state
        check_reset_state("reset_during_write_frame");
        // Release reset
        reset = 1'b0;
        @(posedge mdc);

        // ============================================
        // Test 6: Verify reset clears during active read operation
        // ============================================
        $display("Test 6: Reset during active read operation");
        // Start a read frame but reset in the middle
        dev_addr = 5'b00001;
        mdio_drive = 1'b1;
        // Preamble: 32 ones
        for (int i = 0; i < 32; i = i + 1) begin
            mdio_out = 1'b1;
            @(posedge mdc);
        end
        // Start of frame: 01
        mdio_out = 1'b0; @(posedge mdc);
        mdio_out = 1'b1; @(posedge mdc);
        // Opcode: read = 10
        mdio_out = 1'b1; @(posedge mdc);
        mdio_out = 1'b0; @(posedge mdc);
        // PHY address (first 3 bits)
        mdio_out = 1'b0; @(posedge mdc); // bit 4
        mdio_out = 1'b0; @(posedge mdc); // bit 3
        mdio_out = 1'b0; @(posedge mdc); // bit 2
        // Now assert reset in the middle of frame
        reset = 1'b1;
        @(posedge mdc);
        // Check state
        check_reset_state("reset_during_read_frame");
        // Release reset
        reset = 1'b0;
        @(posedge mdc);

        // ============================================
        // Test 7: Verify reset clears reg_dout to zero
        // ============================================
        $display("Test 7: Verify reg_dout cleared after reset");
        // First, perform a write to set internal state
        dev_addr = 5'b00001;
        drive_write_frame(5'b00001, 5'b00100, 16'hFFFF);
        // Now apply reset
        reset = 1'b1;
        @(posedge mdc);
        // Check reg_dout is cleared
        if (reg_dout !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] reg_dout not cleared after reset (got %h)", reg_dout);
        end
        reset = 1'b0;
        @(posedge mdc);

        // ============================================
        // Test 8: Verify all enable signals are deasserted
        // by checking that no outputs are active after reset
        // ============================================
        $display("Test 8: Verify all enable signals deasserted after reset");
        // Apply reset
        reset = 1'b1;
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
        // Check that reg_read, reg_write are deasserted
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reg_read not deasserted after reset");
        end
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] reg_write not deasserted after reset");
        end
        // Check that mdio is not driven (high-impedance)
        mdio_drive = 1'b0;
        @(posedge mdc);
        if (mdio !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_RESET] mdio not high-impedance after reset (enable signals not deasserted)");
        end

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
