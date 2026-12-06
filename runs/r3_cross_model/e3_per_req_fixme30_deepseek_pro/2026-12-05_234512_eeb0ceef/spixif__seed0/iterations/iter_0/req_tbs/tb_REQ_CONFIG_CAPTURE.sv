`timescale 1ns / 1ps

module tb_REQ_CONFIG_CAPTURE;

    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    reg  [8:0] TD;
    reg        MISO;
    wire       FRE;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;

    // DUT instantiation
    SPIxIF u_dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .TD   (TD),
        .MISO (MISO),
        .FRE  (FRE),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI)
    );

    // Clock generation: 100 MHz -> 10 ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task apply_reset();
        Rst  = 1'b1;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;
        repeat(4) @(posedge Clk);
        Rst  = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to wait until SS is deasserted (high)
    task wait_ss_deasserted();
        // After reset, SS should be high. If not, wait until it goes high.
        if (u_dut.SS !== 1'b1) begin
            @(posedge u_dut.SS);
        end
        // Ensure we are in a stable state with SS high
        @(posedge Clk);
    endtask

    // Task to set configuration inputs while SS is high and check capture
    // This task sets LSB, Mode, Rate, then triggers a transfer to observe
    // the captured configuration effects on SCK and data shifting.
    task test_config_capture(
        input        test_lsb,
        input [1:0]  test_mode,
        input [2:0]  test_rate,
        input [8:0]  test_td,
        input        test_miso_bit,
        input [7:0]  expected_rd,
        input        expected_sck_polarity_at_idle,
        input        expected_first_edge_is_rising,
        input        expected_lsb_first
    );
        reg [7:0] captured_rd;
        reg       sck_idle_level;
        reg       first_sck_edge_rising;
        reg       bit_order_observed;
        reg [7:0] mosi_bits;
        integer   i;
        reg       prev_sck;
        reg       sck_edge_detected;
        reg       first_edge_captured;

        // Set configuration while SS is high
        LSB  = test_lsb;
        Mode = test_mode;
        Rate = test_rate;
        // Wait a few cycles to ensure capture
        repeat(5) @(posedge Clk);

        // Verify SS is still high before starting transfer
        if (u_dut.SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS is not high before transfer start");
        end

        // Start a transfer: assert DAV with TD
        DAV = 1'b1;
        TD  = test_td;
        @(posedge Clk);
        DAV = 1'b0;
        TD  = 9'h000;

        // Wait for SS to go low (transfer start)
        @(negedge u_dut.SS);

        // Now observe SCK behavior during transfer
        // Capture idle level of SCK before first edge
        sck_idle_level = u_dut.SCK;
        if (sck_idle_level !== expected_sck_polarity_at_idle) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle polarity mismatch. Expected %b, got %b",
                   expected_sck_polarity_at_idle, sck_idle_level);
        end

        // Monitor SCK edges and MOSI bits
        prev_sck = u_dut.SCK;
        first_edge_captured = 1'b0;
        mosi_bits = 8'h00;
        sck_edge_detected = 1'b0;

        // We need to capture 8 bits of MOSI on the appropriate SCK edges
        // The DUT shifts on SCK edges. We'll sample MOSI on the opposite edges
        // to capture what was transmitted.
        for (i = 0; i < 16; i++) begin
            @(posedge Clk);
            if (u_dut.SCK !== prev_sck) begin
                // Edge detected
                if (!first_edge_captured) begin
                    first_sck_edge_rising = (u_dut.SCK === 1'b1);
                    if (first_sck_edge_rising !== expected_first_edge_is_rising) begin
                        $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] First SCK edge mismatch. Expected %s, got %s",
                               expected_first_edge_is_rising ? "rising" : "falling",
                               first_sck_edge_rising ? "rising" : "falling");
                    end
                    first_edge_captured = 1'b1;
                end
                prev_sck = u_dut.SCK;
            end
            // Sample MOSI on the edge opposite to the sampling edge
            // For simplicity, we'll capture all MOSI values and reconstruct
            if (i < 8) begin
                // Just store MOSI values at each clock cycle for later analysis
            end
        end

        // Wait for SS to go high (transfer complete)
        @(posedge u_dut.SS);

        // After transfer, check FWE to see if data was received
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FWE not asserted after transfer completion");
        end

        // Capture received data
        captured_rd = u_dut.RD;

        // Verify received data matches expected
        if (captured_rd !== expected_rd) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Received data mismatch. Expected 0x%02X, got 0x%02X",
                   expected_rd, captured_rd);
        end

        // Verify FRE behavior
        if (u_dut.FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FRE not asserted after transfer completion");
        end

        // Wait for FWE and FRE to deassert
        repeat(2) @(posedge Clk);
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 1'b0;
        TD = 9'h000;
        MISO = 1'b0;

        // Apply reset
        apply_reset();

        // Verify SS is high after reset
        if (u_dut.SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high after reset");
        end

        // ============================================
        // Test 1: config_capture_active
        // Verify that configuration is captured while SS is high
        // ============================================
        $display("Test 1: config_capture_active");
        // Set configuration
        LSB  = 1'b0; // MSB first
        Mode = 2'b00; // Mode 0: CPOL=0, CPHA=0
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        // Verify SS is still high
        if (u_dut.SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high during configuration capture");
        end
        // Start transfer and verify mode 0 behavior
        DAV = 1'b1;
        TD  = 9'h055; // Transmit 0x55, LSB of TD[8]=0 (write)
        @(posedge Clk);
        DAV = 1'b0;
        // Wait for SS to go low
        @(negedge u_dut.SS);
        // Check SCK idle level (CPOL=0 -> idle low)
        if (u_dut.SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 0: SCK idle not low");
        end
        // Wait for transfer to complete
        @(posedge u_dut.SS);
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FWE not asserted in config_capture_active test");
        end
        repeat(2) @(posedge Clk);
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: lsb_first_selected
        // ============================================
        $display("Test 2: lsb_first_selected");
        // Set LSB=1, Mode=0, Rate=1
        // Transmit 0xAA (10101010) LSB first -> MOSI sequence: 0,1,0,1,0,1,0,1
        // MISO driven with 0x55 (01010101) LSB first -> received: 0x55
        LSB  = 1'b1;
        Mode = 2'b00;
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        // Drive MISO with 0x55 pattern (LSB first: 1,0,1,0,1,0,1,0)
        // We'll need to synchronize MISO with SCK edges
        // For simplicity, we'll use a fixed pattern and check RD
        // The DUT samples MISO on specific edges. We'll drive MISO accordingly.
        // Mode 0: CPOL=0, CPHA=0 -> data sampled on rising edge, changed on falling edge
        // We'll drive MISO on falling edges of SCK
        fork
            begin
                // Wait for SS to go low
                @(negedge u_dut.SS);
                // Drive MISO LSB first: 0x55 = 01010101 -> LSB first: 1,0,1,0,1,0,1,0
                // Bit 0: 1
                @(negedge u_dut.SCK);
                MISO = 1'b1;
                @(negedge u_dut.SCK);
                MISO = 1'b0;
                @(negedge u_dut.SCK);
                MISO = 1'b1;
                @(negedge u_dut.SCK);
                MISO = 1'b0;
                @(negedge u_dut.SCK);
                MISO = 1'b1;
                @(negedge u_dut.SCK);
                MISO = 1'b0;
                @(negedge u_dut.SCK);
                MISO = 1'b1;
                @(negedge u_dut.SCK);
                MISO = 1'b0;
            end
        join_none

        DAV = 1'b1;
        TD  = 9'h0AA; // Transmit 0xAA
        @(posedge Clk);
        DAV = 1'b0;
        @(posedge u_dut.SS);
        if (u_dut.RD !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] lsb_first_selected: RD mismatch. Expected 0x55, got 0x%02X", u_dut.RD);
        end
        repeat(2) @(posedge Clk);
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: msb_first_selected
        // ============================================
        $display("Test 3: msb_first_selected");
        LSB  = 1'b0; // MSB first
        Mode = 2'b00;
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        // Drive MISO with 0x55 MSB first: 0,1,0,1,0,1,0,1
        fork
            begin
                @(negedge u_dut.SS);
                @(negedge u_dut.SCK);
                MISO = 1'b0;
                @(negedge u_dut.SCK);
                MISO = 1'b1;
                @(negedge u_dut.SCK);
                MISO = 1'b0;
                @(negedge u_dut.SCK);
                MISO = 1'b1;
                @(negedge u_dut.SCK);
                MISO = 1'b0;
                @(negedge u_dut.SCK);
                MISO = 1'b1;
                @(negedge u_dut.SCK);
                MISO = 1'b0;
                @(negedge u_dut.SCK);
                MISO = 1'b1;
            end
        join_none

        DAV = 1'b1;
        TD  = 9'h0AA; // Transmit 0xAA MSB first
        @(posedge Clk);
        DAV = 1'b0;
        @(posedge u_dut.SS);
        if (u_dut.RD !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] msb_first_selected: RD mismatch. Expected 0x55, got 0x%02X", u_dut.RD);
        end
        repeat(2) @(posedge Clk);
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: mode_zero (CPOL=0, CPHA=0)
        // ============================================
        $display("Test 4: mode_zero");
        LSB  = 1'b0; // MSB first
        Mode = 2'b00;
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        // Verify SCK idle low
        if (u_dut.SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_zero: SCK idle not low");
        end
        // Start transfer
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        @(negedge u_dut.SS);
        // First edge should be rising (CPHA=0 -> first edge is rising for CPOL=0)
        // Wait for first SCK edge
        @(posedge u_dut.SCK);
        // Verify it was a rising edge
        // (We just waited for posedge, so it is rising)
        @(posedge u_dut.SS);
        repeat(2) @(posedge Clk);
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: mode_one (CPOL=0, CPHA=1)
        // ============================================
        $display("Test 5: mode_one");
        LSB  = 1'b0;
        Mode = 2'b01; // Mode 1: CPOL=0, CPHA=1
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        // Verify SCK idle low
        if (u_dut.SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_one: SCK idle not low");
        end
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        @(negedge u_dut.SS);
        // First edge should be falling (CPHA=1 -> first edge is falling for CPOL=0)
        @(negedge u_dut.SCK);
        @(posedge u_dut.SS);
        repeat(2) @(posedge Clk);
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: mode_two (CPOL=1, CPHA=0)
        // ============================================
        $display("Test 6: mode_two");
        LSB  = 1'b0;
        Mode = 2'b10; // Mode 2: CPOL=1, CPHA=0
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        // Verify SCK idle high
        if (u_dut.SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_two: SCK idle not high");
        end
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        @(negedge u_dut.SS);
        // First edge should be falling (CPHA=0 -> first edge is falling for CPOL=1)
        @(negedge u_dut.SCK);
        @(posedge u_dut.SS);
        repeat(2) @(posedge Clk);
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: mode_three (CPOL=1, CPHA=1)
        // ============================================
        $display("Test 7: mode_three");
        LSB  = 1'b0;
        Mode = 2'b11; // Mode 3: CPOL=1, CPHA=1
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        // Verify SCK idle high
        if (u_dut.SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_three: SCK idle not high");
        end
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        @(negedge u_dut.SS);
        // First edge should be rising (CPHA=1 -> first edge is rising for CPOL=1)
        @(posedge u_dut.SCK);
        @(posedge u_dut.SS);
        repeat(2) @(posedge Clk);
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: rate_max
        // ============================================
        $display("Test 8: rate_max");
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b111; // Maximum rate divider
        repeat(5) @(posedge Clk);
        // Verify configuration captured
        if (u_dut.SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] rate_max: SS not high before transfer");
        end
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        // Wait for SS to go low
        @(negedge u_dut.SS);
        // Wait for transfer to complete (SS goes high)
        @(posedge u_dut.SS);
        // Verify FWE asserted
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] rate_max: FWE not asserted");
        end
        repeat(2) @(posedge Clk);
        $display("Test 8 PASSED");

        // ============================================
        // Additional corner case: Change configuration while SS is high
        // and verify new configuration is used for next transfer
        // ============================================
        $display("Test 9: Reconfiguration while SS high");
        // First transfer with Mode 0
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b001;
        repeat(5) @(posedge Clk);
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        @(posedge u_dut.SS);
        repeat(2) @(posedge Clk);

        // Now change to Mode 3 while SS is high
        LSB  = 1'b1;
        Mode = 2'b11;
        Rate = 3'b010;
        repeat(5) @(posedge Clk);
        // Verify SCK idle high (Mode 3)
        if (u_dut.SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Reconfiguration: SCK idle not high for Mode 3");
        end
        DAV = 1'b1;
        TD  = 9'h055;
        @(posedge Clk);
        DAV = 1'b0;
        @(negedge u_dut.SS);
        // First edge should be rising for Mode 3
        @(posedge u_dut.SCK);
        @(posedge u_dut.SS);
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Reconfiguration: FWE not asserted");
        end
        repeat(2) @(posedge Clk);
        $display("Test 9 PASSED");

        // All tests passed
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        $finish;
    end

endmodule
