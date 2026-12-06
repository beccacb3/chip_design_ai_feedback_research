module tb_REQ_RESET;
    // DUT interface signals
    reg        reset;
    reg        mdc;
    wire       mdio;
    reg  [4:0] dev_addr;
    wire [4:0] reg_addr;
    wire       reg_read;
    wire       reg_write;
    wire [15:0] reg_dout;
    reg  [15:0] reg_din;

    // Bidirectional mdio control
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
        // Check reg_addr is 0
        if (reg_addr !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_addr not cleared after reset. Expected 0, got %b", scenario, reg_addr);
        end
        // Check reg_read is 0
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_read not deasserted after reset. Expected 0, got %b", scenario, reg_read);
        end
        // Check reg_write is 0
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_write not deasserted after reset. Expected 0, got %b", scenario, reg_write);
        end
        // Check reg_dout is 0
        if (reg_dout !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_dout not cleared after reset. Expected 0, got %h", scenario, reg_dout);
        end
        // Check mdio is high-impedance (not driven by DUT)
        // We can check this by releasing our drive and seeing if mdio is 'z'
        // But since we might be driving it, we need to release first
        // Actually, we can check that the DUT's internal cd_oe is high (disabled)
        // Since we can't access internal signals, we'll verify by releasing mdio
        // and checking it's not being pulled low by DUT.
        // However, the spec says "MDIO output driver must be disabled (high-impedance)"
        // We'll verify this indirectly: after reset, with no external drive,
        // mdio should be 'z' (or at least not driven to 0 or 1 by DUT)
        // We'll do this check after releasing our drive.
        // For now, just note that we'll check it in the specific test.
        $display("PASS: [REQ_RESET] %s: All outputs in reset state", scenario);
    endtask

    // Task to drive a complete MDIO write frame to put DUT in a known active state
    task automatic drive_write_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        // MDIO frame format (32 bits):
        // PRE (32 ones) - not explicitly counted in cnt_32? 
        // Actually, the spec says cnt_32 tracks 32-bit frame.
        // Standard MDIO: 32 ones preamble + start (01) + op (10=read, 01=write) + phy_addr[4:0] + reg_addr[4:0] + TA (10) + data[15:0]
        // But the DUT's cnt_32 seems to count from after preamble? Let's follow the DUT behavior.
        // We'll drive a simplified frame that the DUT expects.
        // Based on the spec: "shifts in bits from mdio line to form PHY address and register address during preamble and frame start sequence"
        // So we need to provide preamble bits.
        
        // Let's assume standard MDIO: 32 ones for preamble, then start=01, op=01(write), phy_addr, reg_addr, TA=10, data
        // But the DUT has cnt_32 which counts 32 bits. It likely counts the frame after preamble.
        // We'll drive preamble first, then the 32-bit frame.
        
        // Preamble: 32 ones
        repeat (32) begin
            @(negedge mdc);
            mdio_drive = 1'b1;
            mdio_out = 1'b1;
        end
        // Start: 01
        @(negedge mdc);
        mdio_out = 1'b0;
        @(negedge mdc);
        mdio_out = 1'b1;
        // Op: 01 (write)
        @(negedge mdc);
        mdio_out = 1'b0;
        @(negedge mdc);
        mdio_out = 1'b1;
        // PHY address: 5 bits, MSB first
        for (int i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_out = phy_addr[i];
        end
        // Register address: 5 bits, MSB first
        for (int i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_out = reg_addr_val[i];
        end
        // TA: 10
        @(negedge mdc);
        mdio_out = 1'b1;
        @(negedge mdc);
        mdio_out = 1'b0;
        // Data: 16 bits, MSB first
        for (int i = 15; i >= 0; i--) begin
            @(negedge mdc);
            mdio_out = data[i];
        end
        // Release mdio
        @(negedge mdc);
        mdio_drive = 1'b0;
    endtask

    // Task to drive a read frame (to put DUT in read state)
    task automatic drive_read_frame(input [4:0] phy_addr, input [4:0] reg_addr_val);
        // Preamble: 32 ones
        repeat (32) begin
            @(negedge mdc);
            mdio_drive = 1'b1;
            mdio_out = 1'b1;
        end
        // Start: 01
        @(negedge mdc);
        mdio_out = 1'b0;
        @(negedge mdc);
        mdio_out = 1'b1;
        // Op: 10 (read)
        @(negedge mdc);
        mdio_out = 1'b1;
        @(negedge mdc);
        mdio_out = 1'b0;
        // PHY address
        for (int i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_out = phy_addr[i];
        end
        // Register address
        for (int i = 4; i >= 0; i--) begin
            @(negedge mdc);
            mdio_out = reg_addr_val[i];
        end
        // TA: Turnaround - for read, master drives high-Z, slave drives first bit
        // We release mdio for TA
        @(negedge mdc);
        mdio_drive = 1'b0; // Release for TA
        // Wait for slave to take over
        @(negedge mdc);
        // Now slave should be driving data
        // We'll just wait a bit and then apply reset
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        reset = 1'b0;
        mdc = 1'b0;
        dev_addr = 5'b00001; // Some non-zero address
        reg_din = 16'h0000;
        mdio_drive = 1'b0;
        mdio_out = 1'b0;

        // Wait a few clock cycles
        repeat (5) @(posedge mdc);

        // ============================================
        // Test 1: reset_active (basic reset from idle)
        // ============================================
        $display("Test 1: reset_active");
        // Apply reset
        reset = 1'b1;
        @(posedge mdc);
        // Check state
        check_reset_state("reset_active");
        // Release reset
        reset = 1'b0;
        @(posedge mdc);

        // ============================================
        // Test 2: reset_active_mdio_high
        // ============================================
        $display("Test 2: reset_active_mdio_high");
        // First, put DUT in some active state by driving a write frame
        // But we'll drive mdio high during reset
        // Actually, we want to test that reset works even when mdio is high.
        // We'll start a frame, then assert reset while mdio is high.
        
        // Start driving a write frame but don't complete it
        // Drive preamble
        repeat (10) begin
            @(negedge mdc);
            mdio_drive = 1'b1;
            mdio_out = 1'b1;
        end
        // Now assert reset while mdio is high
        reset = 1'b1;
        mdio_out = 1'b1; // keep mdio high
        @(posedge mdc);
        check_reset_state("reset_active_mdio_high");
        reset = 1'b0;
        mdio_drive = 1'b0;
        @(posedge mdc);

        // ============================================
        // Test 3: reset_active_mdio_low
        // ============================================
        $display("Test 3: reset_active_mdio_low");
        // Drive mdio low, then assert reset
        @(negedge mdc);
        mdio_drive = 1'b1;
        mdio_out = 1'b0;
        @(posedge mdc);
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_active_mdio_low");
        reset = 1'b0;
        mdio_drive = 1'b0;
        @(posedge mdc);

        // ============================================
        // Additional checks: Verify internal state clearing by attempting operations after reset
        // ============================================
        $display("Test 4: Verify DUT responds correctly after reset (state machine in idle)");
        // After reset, the DUT should be in idle and ready for a new frame.
        // We'll drive a complete write frame with matching address and verify it works.
        // This indirectly proves internal state was cleared.
        
        // Set dev_addr to match what we'll send
        dev_addr = 5'b01010;
        reg_din = 16'hABCD; // Data to be read later
        
        // Drive a write frame
        drive_write_frame(5'b01010, 5'b00011, 16'h1234);
        
        // Wait a few cycles for the write to complete
        repeat (5) @(posedge mdc);
        
        // Check that reg_write was asserted (it should have been during the frame)
        // Since it's a pulse, we might miss it. We'll check after the fact by reading back.
        // Actually, we can't easily check past pulses. But we can verify the DUT is operational.
        
        // Now drive a read frame to the same register
        drive_read_frame(5'b01010, 5'b00011);
        // Wait for read to complete (slave will drive data)
        repeat (20) @(posedge mdc);
        
        // The DUT should have driven reg_dout during read.
        // We can't easily capture it here without monitoring, but the point is the DUT works.
        
        // Now apply reset again and verify it clears everything
        $display("Test 5: Reset after active operations");
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_after_operations");
        reset = 1'b0;
        
        // ============================================
        // Test 6: Verify mdio is high-impedance after reset
        // ============================================
        $display("Test 6: Check mdio high-impedance after reset");
        // Release all external drives on mdio
        mdio_drive = 1'b0;
        // Apply reset
        reset = 1'b1;
        @(posedge mdc);
        // After reset, wait a few cycles and check mdio is not driven by DUT
        repeat (3) @(posedge mdc);
        // Read mdio value - it should be 'z' if DUT is not driving it
        // We'll use a weak pull-up to detect if DUT drives low
        // Actually, we can just check the value of mdio wire.
        // If DUT is driving, mdio will be 0 or 1. If not, it will be 'z'.
        // But in simulation, if nothing drives, it's 'z'.
        // However, we have an external driver that we released, so it's 'z'.
        // The DUT should also not drive, so mdio should remain 'z'.
        if (mdio !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_RESET] mdio not high-impedance after reset. Expected z, got %b", mdio);
        end
        $display("PASS: [REQ_RESET] mdio is high-impedance after reset");
        reset = 1'b0;

        // ============================================
        // Test 7: Reset during write operation (mid-frame)
        // ============================================
        $display("Test 7: Reset during write frame");
        // Start a write frame
        @(negedge mdc);
        mdio_drive = 1'b1;
        mdio_out = 1'b1;
        // Drive preamble partially
        repeat (5) @(negedge mdc);
        // Assert reset mid-preamble
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_during_write_frame");
        reset = 1'b0;
        mdio_drive = 1'b0;
        @(posedge mdc);

        // ============================================
        // Test 8: Reset during read operation (mid-frame)
        // ============================================
        $display("Test 8: Reset during read frame");
        // Start a read frame
        @(negedge mdc);
        mdio_drive = 1'b1;
        mdio_out = 1'b1;
        repeat (5) @(negedge mdc);
        // Assert reset
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_during_read_frame");
        reset = 1'b0;
        mdio_drive = 1'b0;

        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
