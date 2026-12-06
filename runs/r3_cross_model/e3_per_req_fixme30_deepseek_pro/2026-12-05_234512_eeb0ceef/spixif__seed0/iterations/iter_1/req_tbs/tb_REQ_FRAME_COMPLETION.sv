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

    // Task to apply reset and wait for stabilization
    task automatic apply_reset();
        Rst  <= 1'b1;
        DAV  <= 1'b0;
        TD   <= 9'd0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        MISO <= 1'b0;
        repeat(8) @(posedge Clk);
        Rst  <= 1'b0;
        // Wait sufficient cycles for internal state machines to stabilize
        // after reset deassertion before checking outputs
        repeat(20) @(posedge Clk);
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
        while (SS === 1'b1 && timeout < 100000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go low");
        end
    endtask

    // Task to wait for SS to go high (end of frame)
    task automatic wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS === 1'b0 && timeout < 100000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go high");
        end
    endtask

    // Task to wait for FRE to be asserted
    task automatic wait_fre_asserted();
        int timeout;
        timeout = 0;
        while (FRE !== 1'b1 && timeout < 100000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 100000) begin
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

    // Task to wait for FRE to deassert (return low)
    task automatic wait_fre_deasserted();
        int timeout;
        timeout = 0;
        while (FRE !== 1'b0 && timeout < 100000) begin
            @(posedge Clk);
            timeout++;
        end
        if (timeout >= 100000) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for FRE deassertion");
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

        // Apply reset and wait for full stabilization
        apply_reset();

        // Check initial state after reset and stabilization
        // SS should be deasserted (high) when no transfer is active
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
        // is asserted, ending the transfer.
        // --------------------------------------------------
        $display("Running: frame_complete_with_data");

        // Start a transfer with DAV high (TD[8]=1 indicates write)
        start_transfer(9'h1A5);

        // Wait for SS to go low (transfer begins)
        wait_ss_low();

        // Wait for the frame to complete (SS goes high)
        wait_ss_high();

        // After SS goes high, FRE should be asserted because DAV was high
        // when the frame completed. Wait a few cycles for FRE to propagate.
        repeat(5) @(posedge Clk);
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_with_data: FRE not asserted after frame completion with DAV high");
        end

        // Verify SS is deasserted (high) after frame completion
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_with_data: SS not deasserted after frame completion");
        end

        // Wait for FRE to clear before next test
        wait_fre_deasserted();

        $display("PASS: frame_complete_with_data");

        // --------------------------------------------------
        // Scenario 2: frame_complete_no_data
        // Description: When a full byte has been transmitted and received,
        // but DAV is not high at frame completion, FRE is not asserted.
        // --------------------------------------------------
        $display("Running: frame_complete_no_data");

        // Start a transfer with DAV high to load data, then DAV goes low
        // before the frame completes. This ensures DAV is low when
        // TC_BitCnt and CE_OSR occur.
        start_transfer(9'h0A5);

        // Wait for SS to go low
        wait_ss_low();

        // DAV is already low (deasserted after start_transfer pulse),
        // so when the frame completes, FRE should not assert.
        wait_ss_high();

        // Check FRE is not asserted
        repeat(10) @(posedge Clk);
        if (FRE === 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_no_data: FRE asserted when DAV was low at frame completion");
        end

        // SS should still be deasserted after frame
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_no_data: SS not deasserted");
        end

        $display("PASS: frame_complete_no_data");

        // --------------------------------------------------
        // Scenario 3: ss_deasserted
        // Description: SS is deasserted (high) when the load signal
        // Ld_OSR is asserted, ending the transfer. Verify SS behavior
        // throughout a complete transfer cycle.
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

        // Wait for frame to complete (SS goes high)
        wait_ss_high();

        // SS must be high after frame completion
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not deasserted after frame completion");
        end

        // Verify that SS stays high between transfers (no spurious assertions)
        repeat(50) @(posedge Clk);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not staying high between transfers");
        end

        // Wait for FRE to clear
        wait_fre_deasserted();

        $display("PASS: ss_deasserted");

        // --------------------------------------------------
        // Additional corner case: Multiple consecutive frames
        // Verify FRE and SS behavior across back-to-back transfers
        // --------------------------------------------------
        $display("Running: multiple_consecutive_frames");

        // First frame
        start_transfer(9'h1C3);
        wait_ss_low();
        wait_ss_high();
        repeat(5) @(posedge Clk);
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: FRE not asserted after first frame");
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: SS not high after first frame");
        end

        // Wait for FRE to clear
        wait_fre_deasserted();

        // Second frame
        start_transfer(9'h0D4);
        wait_ss_low();
        wait_ss_high();
        repeat(5) @(posedge Clk);
        if (FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: FRE not asserted after second frame");
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: SS not high after second frame");
        end

        // Wait for FRE to clear
        wait_fre_deasserted();

        $display("PASS: multiple_consecutive_frames");

        // --------------------------------------------------
        // Additional corner case: SS behavior with back-to-back DAV
        // Assert DAV for next transfer before current frame completes
        // --------------------------------------------------
        $display("Running: ss_behavior_back_to_back");

        // Start first transfer
        start_transfer(9'h1E5);
        wait_ss_low();

        // Before first frame completes, assert DAV again for next transfer
        // This tests SS behavior when new data is available during active transfer
        TD  <= 9'h1F6;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;

        // Wait for SS to go high (first frame ends)
        wait_ss_high();

        // SS should go high, then eventually go low again for the next transfer
        // Wait a few cycles then check for the second transfer starting
        repeat(10) @(posedge Clk);

        // SS should eventually go low for the second transfer
        wait_ss_low();

        // Now wait for second frame to complete
        wait_ss_high();

        // SS must be high after second frame
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Back-to-back: SS not high after second frame");
        end

        $display("PASS: ss_behavior_back_to_back");

        // --------------------------------------------------
        // Additional corner case: FRE assertion timing
        // Verify FRE asserts exactly when frame completes with DAV high,
        // and deasserts before next transfer
        // --------------------------------------------------
        $display("Running: fre_assertion_timing");

        // Ensure FRE is low before starting
        if (FRE !== 1'b0) begin
            wait_fre_deasserted();
        end

        // Start transfer with DAV high
        start_transfer(9'h155);

        // Wait for SS to go low
        wait_ss_low();

        // During transfer, FRE should remain low
        if (FRE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted prematurely during transfer");
        end

        // Wait for frame completion
        wait_ss_high();

        // FRE should assert after frame completion
        wait_fre_asserted();

        // After FRE asserts, it should eventually deassert
        wait_fre_deasserted();

        $display("PASS: fre_assertion_timing");

        // All tests passed
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end

endmodule
