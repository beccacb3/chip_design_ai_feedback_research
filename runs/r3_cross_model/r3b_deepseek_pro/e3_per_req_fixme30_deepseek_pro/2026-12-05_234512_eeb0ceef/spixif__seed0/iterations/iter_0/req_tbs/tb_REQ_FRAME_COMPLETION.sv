// Testbench for REQ_FRAME_COMPLETION
// Verifies frame completion behavior, FRE assertion, and SS deassertion
module tb_REQ_FRAME_COMPLETION;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    // DUT instantiation
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    // Clock generation: 100MHz -> 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset();
        Rst  <= 1'b1;
        DAV  <= 1'b0;
        TD   <= 9'd0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        MISO <= 1'b0;
        repeat(4) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to configure SPI parameters
    task automatic configure_spi(
        input bit        lsb_val,
        input bit [1:0]  mode_val,
        input bit [2:0]  rate_val
    );
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task to wait for SS to go low (start of frame)
    task automatic wait_ss_low();
        int timeout;
        timeout = 0;
        while (SS === 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go low");
        end
    endtask

    // Task to wait for SS to go high (end of frame)
    task automatic wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS === 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go high");
        end
    endtask

    // Task to wait for FRE to be asserted
    task automatic wait_fre_asserted();
        int timeout;
        timeout = 0;
        while (FRE !== 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 10000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for FRE assertion");
        end
    endtask

    // Task to initiate a transfer by asserting DAV with data
    task automatic start_transfer(
        input bit [8:0] data
    );
        TD  <= data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to run a complete transfer and check FRE and SS behavior
    task automatic run_transfer_and_check(
        input bit [8:0] data,
        input bit       expect_fre
    );
        // Start the transfer
        start_transfer(data);

        // Wait for SS to go low
        wait_ss_low();

        // Wait for SS to go high (frame end)
        wait_ss_high();

        // After SS goes high, check FRE if DAV was high during frame
        // The spec says: FRE is asserted if DAV is high when TC_BitCnt and CE_OSR
        // We need to check FRE after the frame completes
        if (expect_fre) begin
            // FRE should be asserted at some point during/after frame completion
            // Check that FRE was asserted
            if (FRE !== 1'b1) begin
                // Wait a few cycles for FRE to appear
                repeat(5) @(posedge Clk);
                if (FRE !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted when DAV was high during frame");
                end
            end
        end else begin
            // FRE should not be asserted
            repeat(5) @(posedge Clk);
            if (FRE === 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted when DAV was not high");
            end
        end
    endtask

    // =============================================
    // Test scenarios
    // =============================================

    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'd0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        MISO = 1'b0;

        // Apply reset
        apply_reset();

        // Check initial state after reset
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not high after reset");
        end
        if (FRE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not low after reset");
        end

        // Configure for MSB-first, Mode 0, Rate 0 (fastest)
        configure_spi(1'b0, 2'b00, 3'd0);

        // --------------------------------------------------
        // Scenario 1: frame_complete_with_data
        // Description: When a full byte has been transmitted and received,
        // and DAV is high, FRE is asserted. SS is deasserted when Ld_OSR
        // is asserted.
        // --------------------------------------------------
        $display("Running: frame_complete_with_data");
        // Start a transfer with DAV high
        start_transfer(9'h1A5); // TD[8]=1, data=0xA5

        // Wait for SS to go low
        wait_ss_low();

        // Wait for the frame to complete (SS goes high)
        wait_ss_high();

        // After SS goes high, check that FRE was asserted
        // FRE should be high at this point or within a few cycles
        repeat(2) @(posedge Clk);
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_with_data: FRE not asserted after frame completion with DAV high");
        end

        // Verify SS is deasserted (high) after frame completion
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_with_data: SS not deasserted after frame completion");
        end

        // Clear FRE by waiting (it should clear on next cycle or when DAV goes low)
        repeat(10) @(posedge Clk);

        $display("PASS: frame_complete_with_data");

        // --------------------------------------------------
        // Scenario 2: frame_complete_no_data
        // Description: When a full byte has been transmitted and received,
        // but DAV is not high, FRE is not asserted.
        // --------------------------------------------------
        $display("Running: frame_complete_no_data");

        // We need to trigger a frame without DAV being high.
        // According to the spec, DAV must be high to load data.
        // To test frame_complete_no_data, we can start a transfer
        // with DAV high, then deassert DAV before the frame completes.
        // However, the spec says FRE is asserted if DAV is high when
        // TC_BitCnt and CE_OSR occur. So we need DAV low at that moment.

        // Start a transfer
        TD  <= 9'h0A5;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);

        // Wait for SS to go low
        wait_ss_low();

        // DAV is already low, so when frame completes, FRE should not assert
        wait_ss_high();

        // Check FRE is not asserted
        repeat(5) @(posedge Clk);
        if (FRE === 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_no_data: FRE asserted when DAV was low");
        end

        // SS should still be deasserted
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_no_data: SS not deasserted");
        end

        $display("PASS: frame_complete_no_data");

        // --------------------------------------------------
        // Scenario 3: ss_deasserted
        // Description: SS is deasserted (high) when the load signal
        // Ld_OSR is asserted, ending the transfer.
        // --------------------------------------------------
        $display("Running: ss_deasserted");

        // Start a new transfer
        start_transfer(9'h1B4);

        // Wait for SS to go low
        wait_ss_low();

        // SS should be low during transfer
        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not low during transfer");
        end

        // Wait for frame to complete
        wait_ss_high();

        // SS must be high after frame completion
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not deasserted after frame completion");
        end

        // Verify that SS stays high until next transfer
        repeat(20) @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not staying high between transfers");
        end

        $display("PASS: ss_deasserted");

        // --------------------------------------------------
        // Additional corner case: Multiple consecutive frames
        // --------------------------------------------------
        $display("Running: multiple_consecutive_frames");

        // First frame
        start_transfer(9'h1C3);
        wait_ss_low();
        wait_ss_high();
        repeat(2) @(posedge Clk);
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: FRE not asserted after first frame");
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: SS not high after first frame");
        end

        // Wait for FRE to clear
        repeat(10) @(posedge Clk);

        // Second frame
        start_transfer(9'h0D4);
        wait_ss_low();
        wait_ss_high();
        repeat(2) @(posedge Clk);
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: FRE not asserted after second frame");
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: SS not high after second frame");
        end

        $display("PASS: multiple_consecutive_frames");

        // --------------------------------------------------
        // Additional corner case: SS behavior with back-to-back DAV
        // --------------------------------------------------
        $display("Running: ss_behavior_back_to_back");

        // Start first transfer
        start_transfer(9'h1E5);
        wait_ss_low();

        // Before first frame completes, assert DAV again for next transfer
        // This tests SS behavior when new data is available
        TD  <= 9'h1F6;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;

        // Wait for SS to go high (first frame ends)
        wait_ss_high();

        // SS should go high, then possibly low again for next frame
        repeat(5) @(posedge Clk);

        // SS should eventually go low for the second transfer
        // Wait for it
        wait_ss_low();

        // Now wait for second frame to complete
        wait_ss_high();

        // SS must be high after second frame
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Back-to-back: SS not high after second frame");
        end

        $display("PASS: ss_behavior_back_to_back");

        // All tests passed
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end

endmodule
