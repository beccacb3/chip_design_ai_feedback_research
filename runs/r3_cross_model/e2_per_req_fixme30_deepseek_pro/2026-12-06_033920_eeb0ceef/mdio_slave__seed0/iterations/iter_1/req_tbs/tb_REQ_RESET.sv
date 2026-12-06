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
    reg        mdio_drive_en;
    reg        mdio_drive_val;
    assign mdio = mdio_drive_en ? mdio_drive_val : 1'bz;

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
        // After reset assertion, all outputs should be in known state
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
        if (reg_dout !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: reg_dout not cleared after reset (got %h)", scenario, reg_dout);
        end
        // Check mdio is high-impedance (not driven by DUT)
        // We can check by releasing our drive and seeing if mdio is Z
        // But we need to ensure we are not driving it
        mdio_drive_en = 1'b0;
        @(negedge mdc); // Wait for DUT to update
        // mdio should be high-Z if DUT is not driving
        // In simulation, we can check if mdio is 'z'
        if (mdio !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_RESET] %s: mdio not high-impedance after reset (got %b)", scenario, mdio);
        end
        $display("PASS: [REQ_RESET] %s: All outputs in reset state", scenario);
    endtask

    // Task to drive a complete MDIO frame to put DUT in a known active state
    // This is used to ensure internal state is non-zero before reset
    task automatic drive_write_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        integer i;
        // MDIO frame: 32 bits
        // Preamble: 32 ones (but we start from idle, DUT expects start of frame)
        // Actually, the DUT state machine expects a start condition (01) after preamble
        // We'll drive a full frame: 32 ones preamble, then start (01), then op (10 for write, 01 for read),
        // then phy_addr, reg_addr, turn-around, data
        // But for simplicity, we can just drive bits and let DUT capture them
        // We'll drive 32 bits: [31:0] = {preamble[31:0]}? No, MDIO frame is:
        // PRE (32 bits of 1) | ST (01) | OP (10=write, 01=read) | PHYAD (5) | REGAD (5) | TA (2) | DATA (16)
        // Total = 32+2+2+5+5+2+16 = 64 bits? No, standard MDIO frame is 64 bits total.
        // But the DUT uses cnt_32 (5-bit counter) to track 32 bits? Let's check spec:
        // "cnt_32: A 5-bit counter used to track the progress through the 32-bit MDIO frame."
        // This suggests the DUT only processes 32 bits after some start condition.
        // We'll drive a sequence that gets the DUT into a non-idle state.
        // First, ensure we are in idle by resetting, then release reset and drive.
        // We'll drive 32 bits of 1 (preamble) then start (01) then op (10) then phy_addr, reg_addr, TA, data
        // But DUT might only look at 32 bits after start. Let's just drive a full 64-bit frame.
        // Actually, let's just drive enough to get some internal registers loaded.
        // We'll drive: 32 ones, then 01 (start), then 10 (write), then phy_addr, reg_addr, 10 (TA), then data
        // Total bits: 32 + 2 + 2 + 5 + 5 + 2 + 16 = 64 bits.
        // We'll drive them on negedge mdc so DUT samples on posedge.
        // First, release reset and give a few cycles.
        reset = 1'b0;
        repeat(2) @(negedge mdc);
        // Drive 32 ones for preamble
        for (i = 0; i < 32; i++) begin
            mdio_drive_en = 1'b1;
            mdio_drive_val = 1'b1;
            @(negedge mdc);
        end
        // Start: 0
        mdio_drive_val = 1'b0;
        @(negedge mdc);
        // Start: 1
        mdio_drive_val = 1'b1;
        @(negedge mdc);
        // Op: write = 10
        mdio_drive_val = 1'b1;
        @(negedge mdc);
        mdio_drive_val = 1'b0;
        @(negedge mdc);
        // PHYAD: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            mdio_drive_val = phy_addr[i];
            @(negedge mdc);
        end
        // REGAD: 5 bits, MSB first
        for (i = 4; i >= 0; i--) begin
            mdio_drive_val = reg_addr_val[i];
            @(negedge mdc);
        end
        // TA: 2 bits (10 for write)
        mdio_drive_val = 1'b1;
        @(negedge mdc);
        mdio_drive_val = 1'b0;
        @(negedge mdc);
        // DATA: 16 bits, MSB first
        for (i = 15; i >= 0; i--) begin
            mdio_drive_val = data[i];
            @(negedge mdc);
        end
        // Release mdio
        mdio_drive_en = 1'b0;
        // Wait a few cycles for DUT to process
        repeat(5) @(posedge mdc);
    endtask

    // Task to drive a read frame to get DUT into read state
    task automatic drive_read_frame(input [4:0] phy_addr, input [4:0] reg_addr_val);
        integer i;
        reset = 1'b0;
        repeat(2) @(negedge mdc);
        // Preamble: 32 ones
        for (i = 0; i < 32; i++) begin
            mdio_drive_en = 1'b1;
            mdio_drive_val = 1'b1;
            @(negedge mdc);
        end
        // Start: 01
        mdio_drive_val = 1'b0;
        @(negedge mdc);
        mdio_drive_val = 1'b1;
        @(negedge mdc);
        // Op: read = 01
        mdio_drive_val = 1'b0;
        @(negedge mdc);
        mdio_drive_val = 1'b1;
        @(negedge mdc);
        // PHYAD
        for (i = 4; i >= 0; i--) begin
            mdio_drive_val = phy_addr[i];
            @(negedge mdc);
        end
        // REGAD
        for (i = 4; i >= 0; i--) begin
            mdio_drive_val = reg_addr_val[i];
            @(negedge mdc);
        end
        // TA: for read, master drives Z, then DUT drives 0 then data
        // We release mdio (high-Z) for TA
        mdio_drive_en = 1'b0;
        @(negedge mdc); // first TA bit (DUT may drive 0)
        @(negedge mdc); // second TA bit
        // Now DUT will drive data, we should not drive
        // Wait for 16 data bits
        repeat(16) @(negedge mdc);
        // Wait a few more cycles
        repeat(5) @(posedge mdc);
    endtask

    // Main test sequence
    initial begin
        // Local variables
        integer i;
        reg [4:0] temp_reg_addr;

        // Initialize signals
        reset = 1'b0;
        mdc = 1'b0;
        dev_addr = 5'b00001; // Some non-zero address
        reg_din = 16'h0000;
        mdio_drive_en = 1'b0;
        mdio_drive_val = 1'b0;

        // Wait for initial stabilization
        repeat(5) @(posedge mdc);

        // ============================================
        // Test 1: reset_active (basic reset from idle)
        // ============================================
        $display("Test 1: reset_active");
        // Apply reset while mdio is not driven (high-Z)
        mdio_drive_en = 1'b0;
        check_reset_state("reset_active");

        // ============================================
        // Test 2: reset_active_mdio_high
        // ============================================
        $display("Test 2: reset_active_mdio_high");
        // Release reset
        reset = 1'b0;
        repeat(2) @(posedge mdc);
        // Drive mdio high
        mdio_drive_en = 1'b1;
        mdio_drive_val = 1'b1;
        @(negedge mdc); // Ensure stable
        // Assert reset while mdio is high
        reset = 1'b1;
        @(posedge mdc);
        // Check state
        check_reset_state("reset_active_mdio_high");

        // ============================================
        // Test 3: reset_active_mdio_low
        // ============================================
        $display("Test 3: reset_active_mdio_low");
        // Release reset
        reset = 1'b0;
        repeat(2) @(posedge mdc);
        // Drive mdio low
        mdio_drive_en = 1'b1;
        mdio_drive_val = 1'b0;
        @(negedge mdc);
        // Assert reset while mdio is low
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_active_mdio_low");

        // ============================================
        // Test 4: Reset during active write operation
        // ============================================
        $display("Test 4: Reset during active write operation");
        // Release reset
        reset = 1'b0;
        mdio_drive_en = 1'b0;
        repeat(2) @(posedge mdc);
        // Start a write frame but interrupt with reset before completion
        // Drive preamble and start
        for (i = 0; i < 32; i++) begin
            mdio_drive_en = 1'b1;
            mdio_drive_val = 1'b1;
            @(negedge mdc);
        end
        // Start: 01
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b1; @(negedge mdc);
        // Op: write = 10
        mdio_drive_val = 1'b1; @(negedge mdc);
        mdio_drive_val = 1'b0; @(negedge mdc);
        // PHYAD: drive a few bits then reset
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b0; @(negedge mdc);
        // Now assert reset abruptly
        reset = 1'b1;
        @(posedge mdc);
        // Check that all outputs are reset
        check_reset_state("reset_during_write_frame");

        // ============================================
        // Test 5: Reset during active read operation
        // ============================================
        $display("Test 5: Reset during active read operation");
        // Release reset
        reset = 1'b0;
        mdio_drive_en = 1'b0;
        repeat(2) @(posedge mdc);
        // Start a read frame
        for (i = 0; i < 32; i++) begin
            mdio_drive_en = 1'b1;
            mdio_drive_val = 1'b1;
            @(negedge mdc);
        end
        // Start: 01
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b1; @(negedge mdc);
        // Op: read = 01
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b1; @(negedge mdc);
        // PHYAD: drive a few bits
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b0; @(negedge mdc);
        // Assert reset
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_during_read_frame");

        // ============================================
        // Test 6: Reset after complete write operation
        // ============================================
        $display("Test 6: Reset after complete write operation");
        // Release reset
        reset = 1'b0;
        mdio_drive_en = 1'b0;
        repeat(2) @(posedge mdc);
        // Perform a complete write frame with matching address
        dev_addr = 5'b00001;
        drive_write_frame(5'b00001, 5'b00010, 16'hABCD);
        // Check that reg_write was asserted (we can't easily check internal state, but we can check outputs)
        // Now assert reset
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_after_write");

        // ============================================
        // Test 7: Reset after complete read operation
        // ============================================
        $display("Test 7: Reset after complete read operation");
        // Release reset
        reset = 1'b0;
        mdio_drive_en = 1'b0;
        repeat(2) @(posedge mdc);
        // Set reg_din to some value (DUT will load it for read)
        reg_din = 16'h1234;
        // Perform a complete read frame with matching address
        drive_read_frame(5'b00001, 5'b00011);
        // Now assert reset
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_after_read");

        // ============================================
        // Test 8: Reset while mdio is driven by DUT (during read data phase)
        // ============================================
        $display("Test 8: Reset while DUT is driving mdio");
        // Release reset
        reset = 1'b0;
        mdio_drive_en = 1'b0;
        repeat(2) @(posedge mdc);
        // Start a read frame and let DUT start driving mdio
        for (i = 0; i < 32; i++) begin
            mdio_drive_en = 1'b1;
            mdio_drive_val = 1'b1;
            @(negedge mdc);
        end
        // Start: 01
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b1; @(negedge mdc);
        // Op: read = 01
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b1; @(negedge mdc);
        // PHYAD: matching address
        for (i = 4; i >= 0; i--) begin
            mdio_drive_val = dev_addr[i];
            @(negedge mdc);
        end
        // REGAD: use temporary variable to avoid part-select on constant
        temp_reg_addr = 5'b00011;
        for (i = 4; i >= 0; i--) begin
            mdio_drive_val = temp_reg_addr[i];
            @(negedge mdc);
        end
        // TA: release mdio (master drives Z)
        mdio_drive_en = 1'b0;
        @(negedge mdc); // first TA bit (DUT may drive 0)
        @(negedge mdc); // second TA bit
        // Now DUT should be driving data on mdio
        // Wait a couple of data bits
        @(negedge mdc);
        @(negedge mdc);
        // Assert reset while DUT is driving
        reset = 1'b1;
        @(posedge mdc);
        // Check that mdio is high-Z after reset
        check_reset_state("reset_while_dut_driving_mdio");

        // ============================================
        // Test 9: Reset pulse width (single cycle reset)
        // ============================================
        $display("Test 9: Single cycle reset pulse");
        // Release reset
        reset = 1'b0;
        mdio_drive_en = 1'b0;
        repeat(2) @(posedge mdc);
        // Put DUT in some active state
        drive_write_frame(5'b00001, 5'b00100, 16'h5555);
        // Apply reset for one cycle
        reset = 1'b1;
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
        // Check that state is cleared
        // Note: after reset deassertion, outputs should remain cleared until next operation
        if (reg_read !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] single_cycle_reset: reg_read not 0 after reset pulse (got %b)", reg_read);
        end
        if (reg_write !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] single_cycle_reset: reg_write not 0 after reset pulse (got %b)", reg_write);
        end
        if (reg_addr !== 5'b00000) begin
            $fatal(1, "FAIL: [REQ_RESET] single_cycle_reset: reg_addr not cleared after reset pulse (got %b)", reg_addr);
        end
        if (reg_dout !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] single_cycle_reset: reg_dout not cleared after reset pulse (got %h)", reg_dout);
        end
        mdio_drive_en = 1'b0;
        @(negedge mdc);
        if (mdio !== 1'bz) begin
            $fatal(1, "FAIL: [REQ_RESET] single_cycle_reset: mdio not high-impedance after reset pulse (got %b)", mdio);
        end
        $display("PASS: [REQ_RESET] single_cycle_reset: All outputs in reset state");

        // ============================================
        // Test 10: Reset with non-matching address in progress
        // ============================================
        $display("Test 10: Reset with non-matching address frame in progress");
        // Release reset
        reset = 1'b0;
        mdio_drive_en = 1'b0;
        repeat(2) @(posedge mdc);
        // Start a write frame with non-matching address
        dev_addr = 5'b00001;
        // Drive preamble and start
        for (i = 0; i < 32; i++) begin
            mdio_drive_en = 1'b1;
            mdio_drive_val = 1'b1;
            @(negedge mdc);
        end
        // Start: 01
        mdio_drive_val = 1'b0; @(negedge mdc);
        mdio_drive_val = 1'b1; @(negedge mdc);
        // Op: write = 10
        mdio_drive_val = 1'b1; @(negedge mdc);
        mdio_drive_val = 1'b0; @(negedge mdc);
        // PHYAD: non-matching (5'b11111)
        for (i = 4; i >= 0; i--) begin
            mdio_drive_val = 1'b1; // all ones, different from dev_addr=00001
            @(negedge mdc);
        end
        // Assert reset
        reset = 1'b1;
        @(posedge mdc);
        check_reset_state("reset_with_non_matching_addr");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
