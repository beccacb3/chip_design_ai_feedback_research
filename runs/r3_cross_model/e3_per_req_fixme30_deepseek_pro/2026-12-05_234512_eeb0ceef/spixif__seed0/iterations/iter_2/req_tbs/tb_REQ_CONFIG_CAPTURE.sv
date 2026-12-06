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

    // Task to apply reset and initialize the DUT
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
        repeat(3) @(posedge Clk);
    endtask

    // Task to perform a complete dummy transfer to bring SS high
    task initialize_ss_high();
        // Perform a dummy transfer to ensure SS goes through a complete cycle
        // and ends high
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        TD  = 9'h000;
        // Wait for SS to go low (transfer start)
        @(negedge u_dut.SS);
        // Wait for SS to go high (transfer complete)
        @(posedge u_dut.SS);
        // Verify SS is high after transfer
        if (u_dut.SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS did not go high after dummy transfer");
        end
        repeat(2) @(posedge Clk);
    endtask

    // Task to set configuration and verify it is captured while SS is high
    task configure_and_verify(
        input        cfg_lsb,
        input [1:0]  cfg_mode,
        input [2:0]  cfg_rate
    );
        // Verify SS is high before configuration
        if (u_dut.SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS is not high before configuration setup");
        end
        // Set configuration while SS is high
        LSB  = cfg_lsb;
        Mode = cfg_mode;
        Rate = cfg_rate;
        // Wait for configuration to be captured
        repeat(5) @(posedge Clk);

        // Verify SS is still high
        if (u_dut.SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS is not high after configuration setup");
        end
    endtask

    // Task to start a transfer and wait for completion
    task start_transfer_and_wait(
        input [8:0] tx_data
    );
        DAV = 1'b1;
        TD  = tx_data;
        @(posedge Clk);
        DAV = 1'b0;
        TD  = 9'h000;
        // Wait for SS to go low (transfer start)
        @(negedge u_dut.SS);
        // Wait for SS to go high (transfer complete)
        @(posedge u_dut.SS);
        // Verify FWE and FRE are asserted
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FWE not asserted after transfer completion");
        end
        if (u_dut.FRE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FRE not asserted after transfer completion");
        end
        repeat(2) @(posedge Clk);
    endtask

    // Task to drive MISO with a byte value according to LSB/MSB first
    // Mode 0: CPOL=0, CPHA=0 -> data changed on falling edge, sampled on rising edge
    task drive_miso_mode0(
        input [7:0] miso_byte,
        input       lsb_first
    );
        integer i;
        reg [7:0] bits;
        bits = miso_byte;
        @(negedge u_dut.SS);
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge u_dut.SCK);
            if (lsb_first) begin
                MISO = bits[0];
                bits = bits >> 1;
            end else begin
                MISO = bits[7];
                bits = bits << 1;
            end
        end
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

        // Initialize SS to high by performing a dummy transfer
        initialize_ss_high();

        // ============================================
        // Test 1: config_capture_active
        // Verify that configuration is captured while SS is high
        // ============================================
        $display("Test 1: config_capture_active");
        configure_and_verify(1'b0, 2'b00, 3'b001);
        // Start transfer and verify mode 0 behavior
        DAV = 1'b1;
        TD  = 9'h055;
        @(posedge Clk);
        DAV = 1'b0;
        @(negedge u_dut.SS);
        // Check SCK idle level (CPOL=0 -> idle low)
        if (u_dut.SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 0: SCK idle not low");
        end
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
        configure_and_verify(1'b1, 2'b00, 3'b001);
        // Drive MISO with 0x55 LSB first: 1,0,1,0,1,0,1,0
        fork
            begin
                drive_miso_mode0(8'h55, 1'b1);
            end
        join_none
        start_transfer_and_wait(9'h0AA);
        if (u_dut.RD !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] lsb_first_selected: RD mismatch. Expected 0x55, got 0x%02X", u_dut.RD);
        end
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: msb_first_selected
        // ============================================
        $display("Test 3: msb_first_selected");
        configure_and_verify(1'b0, 2'b00, 3'b001);
        // Drive MISO with 0x55 MSB first: 0,1,0,1,0,1,0,1
        fork
            begin
                drive_miso_mode0(8'h55, 1'b0);
            end
        join_none
        start_transfer_and_wait(9'h0AA);
        if (u_dut.RD !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] msb_first_selected: RD mismatch. Expected 0x55, got 0x%02X", u_dut.RD);
        end
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: mode_zero (CPOL=0, CPHA=0)
        // ============================================
        $display("Test 4: mode_zero");
        configure_and_verify(1'b0, 2'b00, 3'b001);
        // Verify SCK idle low
        if (u_dut.SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_zero: SCK idle not low");
        end
        DAV = 1'b1;
        TD  = 9'h000;
        @(posedge Clk);
        DAV = 1'b0;
        @(negedge u_dut.SS);
        // First edge should be rising (CPHA=0 -> first edge is rising for CPOL=0)
        @(posedge u_dut.SCK);
        @(posedge u_dut.SS);
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_zero: FWE not asserted");
        end
        repeat(2) @(posedge Clk);
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: mode_one (CPOL=0, CPHA=1)
        // ============================================
        $display("Test 5: mode_one");
        configure_and_verify(1'b0, 2'b01, 3'b001);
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
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_one: FWE not asserted");
        end
        repeat(2) @(posedge Clk);
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: mode_two (CPOL=1, CPHA=0)
        // ============================================
        $display("Test 6: mode_two");
        configure_and_verify(1'b0, 2'b10, 3'b001);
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
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_two: FWE not asserted");
        end
        repeat(2) @(posedge Clk);
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: mode_three (CPOL=1, CPHA=1)
        // ============================================
        $display("Test 7: mode_three");
        configure_and_verify(1'b0, 2'b11, 3'b001);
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
        if (u_dut.FWE !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_three: FWE not asserted");
        end
        repeat(2) @(posedge Clk);
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: rate_max
        // ============================================
        $display("Test 8: rate_max");
        configure_and_verify(1'b0, 2'b00, 3'b111);
        start_transfer_and_wait(9'h000);
        $display("Test 8 PASSED");

        // ============================================
        // Test 9: Reconfiguration while SS high
        // Verify new configuration is used for next transfer
        // ============================================
        $display("Test 9: Reconfiguration while SS high");
        // First transfer with Mode 0
        configure_and_verify(1'b0, 2'b00, 3'b001);
        start_transfer_and_wait(9'h000);

        // Now change to Mode 3 while SS is high
        configure_and_verify(1'b1, 2'b11, 3'b010);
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
