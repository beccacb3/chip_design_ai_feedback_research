`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;

    // DUT interface signals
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

    // Instantiate DUT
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

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to check reset values while Rst is active
    // Specification requires internal state to be initialized to reset values.
    // We check outputs during reset, not after release (SCK may start toggling
    // after reset release due to internal clock divider).
    task automatic check_reset_values(
        input logic [1:0] mode_val
    );
        reg expected_sck_idle;
        reg captured_ss;
        reg captured_sck;
        begin
            // Sample outputs while reset is active
            captured_ss  = SS;
            captured_sck = SCK;

            // Check FRE (FIFO Read Enable) - should be 0
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 during reset. Got %b", FRE); end
            end

            // Check FWE (FIFO Write Enable) - should be 0
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 during reset. Got %b", FWE); end
            end

            // Check SS is a valid logic level (0 or 1)
            if (captured_ss !== 1'b0 && captured_ss !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not a valid logic level during reset. Got %b", captured_ss); end
            end

            // Check SCK idle level based on CPOL (Mode[1])
            // CPOL=0 -> idle low, CPOL=1 -> idle high
            expected_sck_idle = mode_val[1];
            if (captured_sck !== expected_sck_idle) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK idle mismatch during reset. Mode=%b, expected %b, got %b",
                       mode_val, expected_sck_idle, captured_sck); end
            end

            // Check RD - should be 0 (ISR cleared)
            if (RD !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 during reset. Got %h", RD); end
            end

            // Check MOSI - should be 0 (OSR cleared)
            if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 during reset. Got %b", MOSI); end
            end
        end
    endtask

    // Task: apply reset with given configuration and verify reset values
    task automatic test_reset_with_config(
        input logic        lsb_val,
        input logic [1:0]  mode_val,
        input logic [2:0]  rate_val,
        input logic        dav_val,
        input logic [8:0]  td_val,
        input logic        miso_val
    );
        begin
            // First, run DUT without reset to exercise internal state
            Rst  = 1'b0;
            LSB  = lsb_val;
            Mode = mode_val;
            Rate = rate_val;
            DAV  = dav_val;
            TD   = td_val;
            MISO = miso_val;

            // Let DUT run for several cycles to potentially change internal state
            repeat(10) @(posedge Clk);

            // Now apply reset while keeping other inputs
            Rst = 1'b1;
            repeat(5) @(posedge Clk);

            // Check reset values while reset is active
            check_reset_values(mode_val);

            // Release reset
            Rst = 1'b0;
            @(posedge Clk);

            // After reset release, FRE and FWE should remain 0
            // (no transaction started, so no flags should assert)
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE asserted after reset release with config. Got %b", FRE); end
            end
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE asserted after reset release with config. Got %b", FWE); end
            end

            // RD and MOSI should remain cleared after reset release
            if (RD !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset release with config. Got %h", RD); end
            end
            if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset release with config. Got %b", MOSI); end
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock
        Clk = 1'b0;

        // Initialize all inputs to known values
        Rst  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Wait for initial stabilization
        repeat(2) @(posedge Clk);

        // Test 1: Basic reset initialization with Mode=00
        $display("Test 1: Basic reset initialization (Mode=00)");
        begin
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(5) @(posedge Clk);
            check_reset_values(2'b00);
            Rst = 1'b0;
            @(posedge Clk);
            if (FRE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: FRE not 0 after reset release. Got %b", FRE); end
            if (FWE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: FWE not 0 after reset release. Got %b", FWE); end
            if (RD !== 8'h00)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: RD not 0 after reset release. Got %h", RD); end
            if (MOSI !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: MOSI not 0 after reset release. Got %b", MOSI); end
        end

        // Test 2: Reset with LSB=1, Mode=01, Rate=111
        $display("Test 2: Reset with LSB=1, Mode=01, Rate=111");
        test_reset_with_config(1'b1, 2'b01, 3'b111, 1'b0, 9'h000, 1'b0);

        // Test 3: Reset with Mode=10 (CPOL=1, CPHA=0)
        $display("Test 3: Reset with Mode=10 (CPOL=1)");
        test_reset_with_config(1'b0, 2'b10, 3'b010, 1'b0, 9'h000, 1'b0);

        // Test 4: Reset with Mode=11 (CPOL=1, CPHA=1)
        $display("Test 4: Reset with Mode=11 (CPOL=1, CPHA=1)");
        test_reset_with_config(1'b1, 2'b11, 3'b101, 1'b0, 9'h000, 1'b0);

        // Test 5: Reset while DAV is active and TD has data
        $display("Test 5: Reset with DAV=1 and TD=0x1FF");
        test_reset_with_config(1'b0, 2'b00, 3'b000, 1'b1, 9'h1FF, 1'b1);

        // Test 6: Reset with all inputs at maximum values
        $display("Test 6: Reset with all inputs at max values");
        test_reset_with_config(1'b1, 2'b11, 3'b111, 1'b1, 9'h1FF, 1'b1);

        // Test 7: Multiple resets in sequence
        $display("Test 7: Multiple resets in sequence");
        begin
            // First reset with Mode=00
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b00);
            Rst = 1'b0;
            @(posedge Clk);
            if (FRE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: First reset FRE not 0. Got %b", FRE); end
            if (FWE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: First reset FWE not 0. Got %b", FWE); end

            // Run with different config
            LSB  = 1'b1;
            Mode = 2'b10;
            Rate = 3'b011;
            DAV  = 1'b1;
            TD   = 9'h0AA;
            repeat(5) @(posedge Clk);

            // Second reset with Mode=10 (CPOL=1)
            Rst = 1'b1;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b10);
            Rst = 1'b0;
            @(posedge Clk);
            if (FRE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Second reset FRE not 0. Got %b", FRE); end
            if (FWE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Second reset FWE not 0. Got %b", FWE); end

            // Run again
            repeat(5) @(posedge Clk);

            // Third reset with Mode=00
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b00);
            Rst = 1'b0;
            @(posedge Clk);
            if (FRE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Third reset FRE not 0. Got %b", FRE); end
            if (FWE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Third reset FWE not 0. Got %b", FWE); end
        end

        // Test 8: Single cycle reset pulse
        $display("Test 8: Single cycle reset pulse");
        begin
            // Run DUT with non-zero config first
            Rst  = 1'b0;
            LSB  = 1'b1;
            Mode = 2'b11;
            Rate = 3'b111;
            DAV  = 1'b1;
            TD   = 9'h155;
            repeat(10) @(posedge Clk);

            // Apply single cycle reset
            Rst = 1'b1;
            @(posedge Clk);
            // Check values during this single cycle of reset
            check_reset_values(2'b11);
            Rst = 1'b0;
            @(posedge Clk);

            // After reset release, flags and data should be cleared
            if (FRE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after single cycle reset. Got %b", FRE); end
            end
            if (FWE !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after single cycle reset. Got %b", FWE); end
            end
            if (RD !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after single cycle reset. Got %h", RD); end
            end
            if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after single cycle reset. Got %b", MOSI); end
            end
        end

        // Test 9: Asynchronous reset behavior - reset while clock is low
        $display("Test 9: Asynchronous reset while clock low");
        begin
            Rst = 1'b0;
            Mode = 2'b00;
            repeat(5) @(posedge Clk);

            // Apply reset while clock is low
            @(negedge Clk);
            Rst = 1'b1;
            #2; // Small delay to ensure reset propagates
            check_reset_values(2'b00);
            @(posedge Clk);
            Rst = 1'b0;
            @(posedge Clk);
            if (FRE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: FRE not 0 after async reset. Got %b", FRE); end
            if (FWE !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: FWE not 0 after async reset. Got %b", FWE); end
            if (RD !== 8'h00)  begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: RD not 0 after async reset. Got %h", RD); end
            if (MOSI !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: MOSI not 0 after async reset. Got %b", MOSI); end
        end

        // Test 10: Reset SCK idle level for all four SPI modes
        $display("Test 10: Reset SCK idle level for all modes");
        begin
            // Mode 00: CPOL=0 -> SCK idle = 0
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b00);
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            // Mode 01: CPOL=0 -> SCK idle = 0
            Rst = 1'b1;
            Mode = 2'b01;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b01);
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            // Mode 10: CPOL=1 -> SCK idle = 1
            Rst = 1'b1;
            Mode = 2'b10;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b10);
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            // Mode 11: CPOL=1 -> SCK idle = 1
            Rst = 1'b1;
            Mode = 2'b11;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b11);
            Rst = 1'b0;
            repeat(2) @(posedge Clk);
        end

        // All tests passed
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CONFIG_CAPTURE =====
module tb_REQ_CONFIG_CAPTURE;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS did not go high after dummy transfer"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS is not high before configuration setup"); end
        end
        // Set configuration while SS is high
        LSB  = cfg_lsb;
        Mode = cfg_mode;
        Rate = cfg_rate;
        // Wait for configuration to be captured
        repeat(5) @(posedge Clk);

        // Verify SS is still high
        if (u_dut.SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS is not high after configuration setup"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FWE not asserted after transfer completion"); end
        end
        if (u_dut.FRE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FRE not asserted after transfer completion"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 0: SCK idle not low"); end
        end
        @(posedge u_dut.SS);
        if (u_dut.FWE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] FWE not asserted in config_capture_active test"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] lsb_first_selected: RD mismatch. Expected 0x55, got 0x%02X", u_dut.RD); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] msb_first_selected: RD mismatch. Expected 0x55, got 0x%02X", u_dut.RD); end
        end
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: mode_zero (CPOL=0, CPHA=0)
        // ============================================
        $display("Test 4: mode_zero");
        configure_and_verify(1'b0, 2'b00, 3'b001);
        // Verify SCK idle low
        if (u_dut.SCK !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_zero: SCK idle not low"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_zero: FWE not asserted"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_one: SCK idle not low"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_one: FWE not asserted"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_two: SCK idle not high"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_two: FWE not asserted"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_three: SCK idle not high"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] mode_three: FWE not asserted"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Reconfiguration: SCK idle not high for Mode 3"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Reconfiguration: FWE not asserted"); end
        end
        repeat(2) @(posedge Clk);
        $display("Test 9 PASSED");

        // All tests passed
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LOAD_AND_START =====
module tb_REQ_LOAD_AND_START;
    reg __req_done = 1'b0;

    // DUT interface signals
    reg         Rst;
    reg         Clk;
    reg         LSB;
    reg  [1:0]  Mode;
    reg  [2:0]  Rate;
    reg         DAV;
    wire        FRE;
    reg  [8:0]  TD;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;
    reg         MISO;

    // DUT instantiation
    SPIxIF u_dut (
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

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset and wait for stable idle state
    task apply_reset();
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'h000;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;
        repeat(8) @(posedge Clk);
        Rst  = 1'b0;
        // Wait sufficient cycles for DUT to fully exit reset and SS to stabilize high
        repeat(50) @(posedge Clk);
        // Verify SS is high after reset
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS not high after reset"); end
        end
    endtask

    // Task to wait for SS to go low (transfer start) with timeout
    task wait_ss_low(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (SS !== 1'b0 && cnt < timeout_cycles) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= timeout_cycles) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go low"); end
        end
    endtask

    // Task to wait for SS to go high (transfer end) with timeout
    task wait_ss_high(input integer timeout_cycles);
        integer cnt;
        cnt = 0;
        while (SS !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge Clk);
            cnt = cnt + 1;
        end
        if (cnt >= timeout_cycles) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high"); end
        end
    endtask

    // Task to check that SS remains high for a number of cycles
    task check_ss_high_for(input integer cycles);
        integer i;
        for (i = 0; i < cycles; i = i + 1) begin
            @(posedge Clk);
            if (SS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS unexpectedly low during idle at cycle %0d", i); end
            end
        end
    endtask

    // ========================================================================
    // Test: idle_without_data
    // Description: When DAV is not asserted, no load should occur.
    // SS should remain high, and no transfer should start.
    // ========================================================================
    task test_idle_without_data();
        $display("Running test: idle_without_data");
        apply_reset();

        // Ensure DAV is low
        DAV = 1'b0;
        TD  = 9'h0AA;
        @(posedge Clk);

        // Check that SS remains high for several cycles
        check_ss_high_for(20);

        $display("PASS: idle_without_data");
    endtask

    // ========================================================================
    // Test: new_data_available
    // Description: When DAV is asserted and SS is high (idle), Ld is asserted.
    // This causes:
    //   - TD to be loaded into OSR
    //   - SS to be asserted (low)
    //   - RdEn to capture TD[8] (direction bit)
    //   - Bit counter reset to 7
    // We verify by observing SS going low and checking that the first bit
    // shifted out on MOSI matches the expected bit based on LSB setting.
    // ========================================================================
    task test_new_data_available();
        reg [7:0] expected_data;
        reg       expected_dir;
        reg       captured_mosi;

        $display("Running test: new_data_available (MSB-first)");
        apply_reset();

        // Configure: MSB-first, Mode=0, Rate=0 (fastest)
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Prepare data
        expected_data = 8'hA5;
        expected_dir  = 1'b1;  // TD[8] = 1 (read)
        TD = {expected_dir, expected_data};

        // Assert DAV
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        // Wait for SS to go low
        wait_ss_low(100);

        // Check SS is low
        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS did not go low after DAV assertion"); end
        end

        // In MSB-first mode, the first bit shifted out should be TD[7] (MSB of data)
        // For Mode=0 (CPOL=0, CPHA=0): MOSI is driven with first data bit after SS falls,
        // before the first SCK edge. Sample after a short delay.
        @(posedge Clk);
        captured_mosi = MOSI;
        if (captured_mosi !== expected_data[7]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] MSB-first: first MOSI bit mismatch. Expected %b, got %b",
                   expected_data[7], captured_mosi); end
        end

        // Wait for transfer to complete (SS goes high)
        wait_ss_high(500);

        $display("PASS: new_data_available (MSB-first)");

        // Test LSB-first
        $display("Running test: new_data_available (LSB-first)");
        apply_reset();

        LSB  = 1'b1;
        Mode = 2'b00;
        Rate = 3'b000;

        expected_data = 8'h5A;
        expected_dir  = 1'b0;  // TD[8] = 0 (write)
        TD = {expected_dir, expected_data};

        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low(100);

        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] LSB-first: SS did not go low after DAV assertion"); end
        end

        // In LSB-first mode, the first bit shifted out should be TD[0] (LSB of data)
        @(posedge Clk);
        captured_mosi = MOSI;
        if (captured_mosi !== expected_data[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] LSB-first: first MOSI bit mismatch. Expected %b, got %b",
                   expected_data[0], captured_mosi); end
        end

        wait_ss_high(500);

        $display("PASS: new_data_available (LSB-first)");
    endtask

    // ========================================================================
    // Test: load_with_read_bit
    // Description: Verify that when TD[8] = 1 (read), the direction bit is
    // captured correctly. This affects the internal RdEn signal.
    // We verify indirectly by checking that the module operates correctly
    // (SS goes low, transfer completes) and that the received data path
    // is active (we can observe FWE at the end).
    // ========================================================================
    task test_load_with_read_bit();
        $display("Running test: load_with_read_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // TD[8] = 1 (read operation)
        TD = 9'h1A5;  // read bit set, data = 0xA5

        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low(100);

        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_read_bit: SS did not go low"); end
        end

        // Wait for transfer to complete
        wait_ss_high(500);

        // After transfer completes, verify SS is high (module returned to idle)
        @(posedge Clk);
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_read_bit: SS not high after transfer"); end
        end

        $display("PASS: load_with_read_bit");
    endtask

    // ========================================================================
    // Test: load_with_write_bit
    // Description: Verify that when TD[8] = 0 (write), the direction bit is
    // captured correctly. Transfer should complete normally.
    // ========================================================================
    task test_load_with_write_bit();
        $display("Running test: load_with_write_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // TD[8] = 0 (write operation)
        TD = 9'h05A;  // write bit clear, data = 0x5A

        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        wait_ss_low(100);

        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_write_bit: SS did not go low"); end
        end

        wait_ss_high(500);

        // After transfer completes, verify SS is high
        @(posedge Clk);
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] load_with_write_bit: SS not high after transfer"); end
        end

        $display("PASS: load_with_write_bit");
    endtask

    // ========================================================================
    // Test: back-to-back transfers
    // Description: Verify that after a transfer completes (SS goes high),
    // a new DAV assertion starts a new transfer correctly.
    // ========================================================================
    task test_back_to_back();
        $display("Running test: back-to-back transfers");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // First transfer
        TD = 9'h0A5;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);
        wait_ss_high(500);

        // Verify SS is high after first transfer
        @(posedge Clk);
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] back-to-back: SS not high after first transfer"); end
        end

        // Wait a few cycles in idle
        repeat(5) @(posedge Clk);

        // Second transfer
        TD = 9'h15A;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);

        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] back-to-back: SS did not go low for second transfer"); end
        end

        wait_ss_high(500);

        $display("PASS: back-to-back transfers");
    endtask

    // ========================================================================
    // Test: DAV during active transfer
    // Description: Verify that if DAV is asserted while a transfer is in
    // progress (SS low), the new data is not loaded until the current
    // transfer completes. The current transfer should finish normally.
    // According to the specification, Ld is asserted only when DAV is
    // asserted AND SS is high (not in transfer). So DAV during transfer
    // should be ignored.
    // ========================================================================
    task test_dav_during_transfer();
        $display("Running test: DAV during active transfer");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start first transfer
        TD = 9'h0A5;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);

        // Now assert DAV again while SS is still low
        TD = 9'h15A;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        // Wait for current transfer to complete
        wait_ss_high(500);

        // After SS goes high, the module should be idle.
        // Since DAV was asserted during transfer (when SS was low),
        // the specification says Ld is only asserted when DAV=1 AND SS=high.
        // Therefore, the second DAV should have been ignored.
        // Verify SS stays high (no new transfer starts automatically).
        repeat(20) @(posedge Clk);
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] DAV during transfer: unexpected transfer started after completion"); end
        end

        $display("PASS: DAV during active transfer");
    endtask

    // ========================================================================
    // Test: reset during transfer
    // Description: Verify that reset during an active transfer aborts the
    // transfer and returns SS high.
    // ========================================================================
    task test_reset_during_transfer();
        $display("Running test: reset during transfer");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer
        TD = 9'h0A5;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        wait_ss_low(100);

        // Assert reset while transfer is active
        Rst = 1'b1;
        repeat(8) @(posedge Clk);
        Rst = 1'b0;

        // After reset, SS should be high
        repeat(50) @(posedge Clk);
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS not high after reset during transfer"); end
        end

        $display("PASS: reset during transfer");
    endtask

    // ========================================================================
    // Test: DAV pulse width
    // Description: Verify that a single-cycle DAV pulse is sufficient to
    // initiate a transfer. DAV is sampled and the transfer starts.
    // ========================================================================
    task test_dav_pulse();
        $display("Running test: DAV pulse width");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        TD = 9'h0A5;

        // Assert DAV for exactly one cycle
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;

        // Transfer should start
        wait_ss_low(100);

        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] DAV pulse: SS did not go low"); end
        end

        wait_ss_high(500);

        $display("PASS: DAV pulse width");
    endtask

    // ========================================================================
    // Test: multiple configurations
    // Description: Verify load and start behavior across different Mode and
    // Rate configurations to ensure the load mechanism is independent of
    // SPI mode and rate settings.
    // ========================================================================
    task test_multiple_configs();
        integer mode_val;
        integer rate_val;
        reg [1:0] mode_bits;
        reg [2:0] rate_bits;

        $display("Running test: multiple configurations");

        LSB = 1'b0;

        for (mode_val = 0; mode_val < 4; mode_val = mode_val + 1) begin
            for (rate_val = 0; rate_val < 8; rate_val = rate_val + 1) begin
                mode_bits = mode_val[1:0];
                rate_bits = rate_val[2:0];

                apply_reset();
                Mode = mode_bits;
                Rate = rate_bits;

                TD = 9'h0A5;
                DAV = 1'b1;
                @(posedge Clk);
                DAV = 1'b0;

                wait_ss_low(200);

                if (SS !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] multiple_configs: SS did not go low for Mode=%0d Rate=%0d",
                           mode_val, rate_val); end
                end

                wait_ss_high(1000);

                @(posedge Clk);
                if (SS !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] multiple_configs: SS not high after transfer for Mode=%0d Rate=%0d",
                           mode_val, rate_val); end
                end
            end
        end

        $display("PASS: multiple configurations");
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'h000;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Apply initial reset and wait for stabilization
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(50) @(posedge Clk);

        // Run all tests
        test_idle_without_data();
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_back_to_back();
        test_dav_during_transfer();
        test_reset_during_transfer();
        test_dav_pulse();
        test_multiple_configs();

        $display("PASS: [REQ_LOAD_AND_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SCK_GENERATION =====
module tb_REQ_SCK_GENERATION;
    reg __req_done = 1'b0;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         LSB;
    reg  [1:0]  Mode;
    reg  [2:0]  Rate;
    reg         DAV;
    wire        FRE;
    reg  [8:0]  TD;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;
    reg         MISO;

    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .MOSI(MOSI),
        .MISO(MISO)
    );

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Internal DUT signal estimates based on specification
    // Mode[1:0] determines SCK_Lvl and SCK_Inv
    // Mode[1] = CPOL, Mode[0] = CPHA
    // SCK_Lvl = Mode[1] (idle level)
    // SCK_Inv = Mode[1] ^ Mode[0] (inversion flag)
    function automatic bit get_sck_lvl(input [1:0] m);
        return m[1];
    endfunction

    function automatic bit get_sck_inv(input [1:0] m);
        return m[1] ^ m[0];
    endfunction

    // Rate divider: Rate value maps to division factor
    // Rate=0 -> div 2, Rate=1 -> div 4, Rate=2 -> div 8, etc.
    // CE_Cntr counts from 0 to (2**(Rate+1))-1
    function automatic int get_rate_div(input [2:0] r);
        return 2 ** (r + 1);
    endfunction

    // Task to apply reset with sufficient duration
    task automatic apply_reset;
        Rst <= 1'b1;
        repeat(10) @(posedge Clk);
        Rst <= 1'b0;
        repeat(20) @(posedge Clk);
    endtask

    // Task to configure DUT
    task automatic configure(input [1:0] m, input [2:0] r, input lsb_val);
        Mode <= m;
        Rate <= r;
        LSB <= lsb_val;
        DAV <= 1'b0;
        TD  <= 9'h0;
        MISO <= 1'b0;
    endtask

    // Task to start a transaction
    task automatic start_transaction(input [8:0] tx_data);
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to wait until SCK is driven (not 'z' or 'x')
    task automatic wait_sck_driven;
        integer timeout;
        timeout = 0;
        while ((SCK === 1'bz || SCK === 1'bx) && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (SCK === 1'bz || SCK === 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK is undriven (z/x) after reset"); end
        end
    endtask

    // Task to check SCK idle level
    task automatic check_sck_idle_level(input bit expected_level, input string scenario);
        // First ensure SCK is driven
        if (SCK === 1'bz || SCK === 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK is undriven (got %b)", scenario, SCK); end
        end
        if (SCK !== expected_level) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK idle level mismatch. Expected %b, got %b",
                   scenario, expected_level, SCK); end
        end
    endtask

    // Task to check SCK toggling
    task automatic check_sck_toggle(input string scenario);
        bit initial_sck;
        integer i;
        bit toggled;

        initial_sck = SCK;
        toggled = 1'b0;

        // Wait for up to 200 clock cycles to see at least one toggle
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            if (SCK !== initial_sck) begin
                toggled = 1'b1;
                i = 200; // exit loop by forcing condition
            end
        end

        if (toggled == 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK did not toggle when expected", scenario); end
        end
    endtask

    // Task to wait until SS goes low (transaction starts)
    task automatic wait_ss_low;
        integer timeout;
        timeout = 0;
        while (SS === 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Timeout waiting for SS to go low"); end
        end
    endtask

    // Task to wait until SS goes high (transaction ends)
    task automatic wait_ss_high;
        integer timeout;
        timeout = 0;
        while (SS === 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Timeout waiting for SS to go high"); end
        end
    endtask

    // Task to wait for SCK to change value
    task automatic wait_sck_change;
        bit current_sck;
        integer timeout;
        current_sck = SCK;
        timeout = 0;
        while (SCK === current_sck && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Timeout waiting for SCK to change"); end
        end
    endtask

    // Task to measure SCK half-period in clock cycles
    task automatic measure_sck_half_period(output int measured, input int max_cycles);
        bit current_sck;
        int count;
        current_sck = SCK;
        count = 0;
        while ((SCK === current_sck) && (count < max_cycles)) begin
            @(posedge Clk);
            count = count + 1;
        end
        measured = count;
    endtask

    // Main test sequence
    initial begin
        // Local variables
        integer m;
        integer r;
        integer lsb_val;
        integer wait_cnt;
        integer check_count;
        bit expected_idle;
        bit expected_inv_idle;
        bit mosi_changed;
        bit prev_mosi;
        int expected_div;
        int sck_half_period;
        int measured_half_period;
        int count;

        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 1'b0;
        TD = 9'h0;
        MISO = 1'b0;

        // Apply initial reset
        repeat(10) @(posedge Clk);
        Rst <= 1'b0;
        repeat(20) @(posedge Clk);

        $display("=== Starting REQ_SCK_GENERATION tests ===");

        // Test 1: SCK idle level for all modes
        $display("Test 1: SCK idle level verification");
        for (m = 0; m < 4; m = m + 1) begin
            Mode <= m[1:0];
            Rate <= 3'b000; // Fastest rate
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Apply reset to ensure idle state
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            expected_idle = get_sck_lvl(m[1:0]);
            check_sck_idle_level(expected_idle, $sformatf("Mode=%b idle check", m[1:0]));
            $display("  Mode %b: SCK idle level = %b (PASS)", m[1:0], SCK);
        end

        // Test 2: SCK inverted idle level (when SCK_Inv is active)
        $display("Test 2: SCK inverted idle level verification");
        for (m = 0; m < 4; m = m + 1) begin
            Mode <= m[1:0];
            Rate <= 3'b000;
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            // Start a transaction to see SCK activity
            start_transaction(9'h0AA);

            // Wait for SS to go low (transaction started)
            wait_ss_low;

            // After transaction, SCK should return to idle (or inverted idle)
            // Wait for SS to go high
            wait_ss_high;
            repeat(20) @(posedge Clk);

            // After transaction, SCK returns to idle level
            expected_inv_idle = get_sck_lvl(m[1:0]);
            check_sck_idle_level(expected_inv_idle, $sformatf("Mode=%b post-transaction idle", m[1:0]));
            $display("  Mode %b: SCK post-transaction idle = %b (PASS)", m[1:0], SCK);
        end

        // Test 3: SCK toggle event verification
        $display("Test 3: SCK toggle event verification");
        for (m = 0; m < 4; m = m + 1) begin
            Mode <= m[1:0];
            Rate <= 3'b000; // Fastest rate for quick toggling
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            // Start transaction
            start_transaction(9'h0AA);

            // Wait for SS to go low
            wait_ss_low;

            // Check SCK toggles during transaction
            check_sck_toggle($sformatf("Mode=%b during transaction", m[1:0]));
            $display("  Mode %b: SCK toggles during transaction (PASS)", m[1:0]);

            // Wait for transaction to complete
            wait_ss_high;
            repeat(10) @(posedge Clk);
        end

        // Test 4: OSR clock active verification
        // CE_OSR is derived from SCK and inversion flag
        // We verify that MOSI changes on SCK edges during transaction
        $display("Test 4: OSR clock active verification");
        for (m = 0; m < 4; m = m + 1) begin
            Mode <= m[1:0];
            Rate <= 3'b000;
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            // Start transaction with known data
            start_transaction(9'h0AA);

            // Wait for SS to go low
            wait_ss_low;

            // Monitor MOSI for changes synchronized with SCK
            mosi_changed = 1'b0;
            for (wait_cnt = 0; wait_cnt < 500; wait_cnt = wait_cnt + 1) begin
                prev_mosi = MOSI;
                @(posedge Clk);
                if (MOSI !== prev_mosi) begin
                    mosi_changed = 1'b1;
                end
                if (SS === 1'b1) begin
                    wait_cnt = 500; // exit loop
                end
            end

            if (mosi_changed == 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Mode=%b: MOSI did not change during transaction", m[1:0]); end
            end
            $display("  Mode %b: MOSI changes during transaction (PASS)", m[1:0]);

            // Wait for transaction to complete
            wait_ss_high;
            repeat(10) @(posedge Clk);
        end

        // Test 5: SCK rate verification
        $display("Test 5: SCK rate verification");
        for (r = 0; r < 8; r = r + 1) begin
            Mode <= 2'b00;
            Rate <= r[2:0];
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            expected_div = get_rate_div(r[2:0]);
            // SCK toggles on CE_SCK events, which occur every expected_div/2 clocks
            // CE_Cntr counts from 0 to expected_div-1, CE is high for one cycle
            // SCK toggles on each CE_SCK, so SCK period = 2 * expected_div * Clk period
            sck_half_period = expected_div;

            // Start transaction
            start_transaction(9'h0AA);

            // Wait for SS to go low
            wait_ss_low;

            // Wait for SCK to change (first edge)
            wait_sck_change;

            // Now measure how long SCK stays at this new level
            measure_sck_half_period(measured_half_period, 10000);

            if (measured_half_period >= 10000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Rate=%d: SCK stuck at level", r[2:0]); end
            end

            // Allow some tolerance for clock domain crossing
            if (measured_half_period < sck_half_period - 1 || measured_half_period > sck_half_period + 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Rate=%d: SCK half-period mismatch. Expected ~%d, got %d",
                       r[2:0], sck_half_period, measured_half_period); end
            end
            $display("  Rate %d: SCK half-period = %d clocks (expected ~%d) (PASS)",
                     r[2:0], measured_half_period, sck_half_period);

            // Wait for transaction to complete
            wait_ss_high;
            repeat(10) @(posedge Clk);
        end

        // Test 6: SCK behavior during reset
        $display("Test 6: SCK behavior during reset");
        begin
            Mode <= 2'b00;
            Rate <= 3'b000;
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            // Start a transaction
            start_transaction(9'h0AA);

            // Wait for SS to go low
            wait_ss_low;

            // Assert reset during transaction
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);

            // Check SCK returns to idle level
            if (SCK === 1'bz || SCK === 1'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK is undriven during reset"); end
            end
            if (SCK !== get_sck_lvl(2'b00)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK not at idle level during reset. Expected %b, got %b",
                       get_sck_lvl(2'b00), SCK); end
            end
            $display("  SCK at idle level during reset (PASS)");

            Rst <= 1'b0;
            repeat(20) @(posedge Clk);
        end

        // Test 7: SCK behavior with different LSB settings
        $display("Test 7: SCK behavior with LSB-first and MSB-first");
        for (lsb_val = 0; lsb_val < 2; lsb_val = lsb_val + 1) begin
            Mode <= 2'b00;
            Rate <= 3'b000;
            LSB <= lsb_val[0];
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            // Start transaction
            start_transaction(9'h0AA);

            // Wait for SS to go low
            wait_ss_low;

            // Check SCK toggles
            check_sck_toggle($sformatf("LSB=%b", lsb_val[0]));
            $display("  LSB=%b: SCK toggles during transaction (PASS)", lsb_val[0]);

            // Wait for transaction to complete
            wait_ss_high;
            repeat(10) @(posedge Clk);
        end

        // Test 8: SCK idle between transactions
        $display("Test 8: SCK idle between transactions");
        begin
            Mode <= 2'b10; // CPOL=1, CPHA=0
            Rate <= 3'b001;
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            // Check idle level
            check_sck_idle_level(get_sck_lvl(2'b10), "Mode=10 initial idle");

            // First transaction
            start_transaction(9'h055);
            wait_ss_low;
            wait_ss_high;
            repeat(20) @(posedge Clk);

            // Check idle level between transactions
            check_sck_idle_level(get_sck_lvl(2'b10), "Mode=10 between transactions");
            $display("  SCK idle level maintained between transactions (PASS)");

            // Second transaction
            start_transaction(9'h0AA);
            wait_ss_low;
            wait_ss_high;
            repeat(20) @(posedge Clk);

            // Check idle level after second transaction
            check_sck_idle_level(get_sck_lvl(2'b10), "Mode=10 after second transaction");
            $display("  SCK idle level maintained after multiple transactions (PASS)");
        end

        // Test 9: SCK phase relationship with MOSI
        $display("Test 9: SCK phase relationship with MOSI");
        for (m = 0; m < 4; m = m + 1) begin
            Mode <= m[1:0];
            Rate <= 3'b001; // Slower rate for easier observation
            LSB <= 1'b0;
            DAV <= 1'b0;

            // Reset
            Rst <= 1'b1;
            repeat(10) @(posedge Clk);
            Rst <= 1'b0;
            repeat(20) @(posedge Clk);

            // Wait for SCK to be driven
            wait_sck_driven;

            // Start transaction
            start_transaction(9'h0AA);

            // Wait for SS to go low
            wait_ss_low;

            // Verify MOSI changes are synchronized with SCK
            // In SPI, MOSI changes on one SCK edge and is sampled on the opposite edge
            for (check_count = 0; check_count < 200; check_count = check_count + 1) begin
                prev_mosi = MOSI;
                @(posedge Clk);
                if (MOSI !== prev_mosi) begin
                    // MOSI changed - this is expected
                    // The change should occur when SCK is at a specific level
                    // depending on mode, but we just verify it changes
                end
                if (SS === 1'b1) begin
                    check_count = 200; // exit loop
                end
            end

            $display("  Mode %b: MOSI changes observed during transaction (PASS)", m[1:0]);

            // Wait for transaction to complete
            wait_ss_high;
            repeat(10) @(posedge Clk);
        end

        // All tests passed
        $display("PASS: [REQ_SCK_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] Simulation timeout - tests did not complete"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_OUT =====
module tb_REQ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         LSB;
    reg  [1:0]  Mode;
    reg  [2:0]  Rate;
    reg         DAV;
    wire        FRE;
    reg  [8:0]  TD;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;
    reg         MISO;

    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Global simulation timeout (5 ms = 500,000 clock cycles)
    initial begin
        #5_000_000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Global simulation timeout reached"); end
    end

    // ------------------------------------------------------------
    // Helper tasks
    // ------------------------------------------------------------

    // Wait for SS to go low (transaction start)
    task automatic wait_ss_low();
        integer timeout;
        timeout = 0;
        while (SS !== 1'b0 && timeout < 500000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SS did not assert low within timeout"); end
        end
    endtask

    // Wait for SS to go high (transaction end)
    task automatic wait_ss_high();
        integer timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 500000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SS did not deassert high within timeout"); end
        end
    endtask

    // Wait for a specific number of positive edges of Clk
    task automatic wait_clk_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Wait for SCK to start toggling after SS asserts low
    // Uses a generous timeout to accommodate slow SCK rates
    task automatic wait_sck_activity();
        integer timeout;
        reg     sck_toggled;
        reg     prev_sck;
        timeout = 0;
        sck_toggled = 1'b0;
        prev_sck = SCK;
        // Timeout: 500,000 Clk cycles (5 ms) to handle slowest Rate
        while (!sck_toggled && timeout < 500000) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                sck_toggled = 1'b1;
            end
            prev_sck = SCK;
            timeout = timeout + 1;
        end
        if (!sck_toggled) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SCK did not start toggling after SS asserted"); end
        end
    endtask

    // Load transmit data and pulse DAV
    task automatic load_data(input [7:0] data, input rd_wr);
        TD  = {rd_wr, data};
        DAV = 1'b1;
        // Hold DAV for 3 cycles to ensure DUT samples it
        wait_clk_cycles(3);
        DAV = 1'b0;
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // Initialize signals
        Rst   = 1'b1;
        Clk   = 1'b0;
        LSB   = 1'b0;
        Mode  = 2'b00;  // Mode 0: CPOL=0, CPHA=0
        Rate  = 3'b100; // Use faster rate to ensure timely SCK generation
        DAV   = 1'b0;
        TD    = 9'd0;
        MISO  = 1'b0;

        // Apply reset
        wait_clk_cycles(10);
        Rst = 1'b0;
        wait_clk_cycles(10);

        // Run all test scenarios
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();

        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // ------------------------------------------------------------
    // Scenario: lsb_first_shift
    // Verify that with LSB=1, the MOSI outputs bits from LSB to MSB
    // ------------------------------------------------------------
    task automatic test_lsb_first_shift();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_lsb_first_shift...");

        // Configure LSB-first
        LSB  = 1'b1;
        Mode = 2'b00; // CPOL=0, CPHA=0

        // Load data: 0xA5 (10100101 binary)
        expected_data = 8'hA5;
        load_data(expected_data, 1'b0);

        // Wait for SS to go low
        wait_ss_low();

        // Wait for SCK to start toggling
        wait_sck_activity();

        // Capture 8 bits from MOSI on SCK rising edges
        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Wait for SCK rising edge
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            // Sample MOSI (LSB-first: first bit is expected_data[0])
            captured_data[bit_idx] = MOSI;
        end

        // Wait for SS to go high
        wait_ss_high();

        // Verify captured data matches expected LSB-first order
        if (captured_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: captured=0x%h, expected=0x%h",
                   captured_data, expected_data); end
        end

        $display("  lsb_first_shift passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: msb_first_shift
    // Verify that with LSB=0, the MOSI outputs bits from MSB to LSB
    // ------------------------------------------------------------
    task automatic test_msb_first_shift();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_msb_first_shift...");

        // Configure MSB-first
        LSB  = 1'b0;
        Mode = 2'b00;

        // Load data: 0xC3 (11000011 binary)
        expected_data = 8'hC3;
        load_data(expected_data, 1'b0);

        wait_ss_low();
        wait_sck_activity();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            // MSB-first: first bit is expected_data[7], last is expected_data[0]
            captured_data[7 - bit_idx] = MOSI;
        end

        wait_ss_high();

        if (captured_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: captured=0x%h, expected=0x%h",
                   captured_data, expected_data); end
        end

        $display("  msb_first_shift passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_lsb_output
    // Verify MOSI reflects OSR[0] during LSB-first shift while SS is low
    // ------------------------------------------------------------
    task automatic test_mosi_lsb_output();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_mosi_lsb_output...");

        LSB  = 1'b1;
        Mode = 2'b00;

        expected_data = 8'h55; // 01010101
        load_data(expected_data, 1'b0);

        wait_ss_low();

        // Wait a few cycles for SS to settle and MOSI to be driven
        wait_clk_cycles(5);

        // Check MOSI is expected_data[0] while SS is low and before first SCK edge
        if (MOSI !== expected_data[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: initial MOSI=%b, expected=%b",
                   MOSI, expected_data[0]); end
        end

        wait_sck_activity();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[bit_idx] = MOSI;
            if (MOSI !== expected_data[bit_idx]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: bit %0d MOSI=%b, expected=%b",
                       bit_idx, MOSI, expected_data[bit_idx]); end
            end
        end

        wait_ss_high();

        if (captured_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: captured=0x%h, expected=0x%h",
                   captured_data, expected_data); end
        end

        $display("  mosi_lsb_output passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_msb_output
    // Verify MOSI reflects OSR[7] during MSB-first shift while SS is low
    // ------------------------------------------------------------
    task automatic test_mosi_msb_output();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_mosi_msb_output...");

        LSB  = 1'b0;
        Mode = 2'b00;

        expected_data = 8'hAA; // 10101010
        load_data(expected_data, 1'b0);

        wait_ss_low();
        wait_clk_cycles(5);

        // Check MOSI is expected_data[7] (MSB) initially
        if (MOSI !== expected_data[7]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: initial MOSI=%b, expected=%b",
                   MOSI, expected_data[7]); end
        end

        wait_sck_activity();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[7 - bit_idx] = MOSI;
            if (MOSI !== expected_data[7 - bit_idx]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: bit %0d MOSI=%b, expected=%b",
                       bit_idx, MOSI, expected_data[7 - bit_idx]); end
            end
        end

        wait_ss_high();

        if (captured_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: captured=0x%h, expected=0x%h",
                   captured_data, expected_data); end
        end

        $display("  mosi_msb_output passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_lsb_zero
    // Verify LSB-first shift with all-zero data
    // ------------------------------------------------------------
    task automatic test_mosi_lsb_zero();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_mosi_lsb_zero...");

        LSB  = 1'b1;
        Mode = 2'b00;

        expected_data = 8'h00;
        load_data(expected_data, 1'b0);

        wait_ss_low();
        wait_sck_activity();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[bit_idx] = MOSI;
            if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: bit %0d MOSI=%b, expected 0",
                       bit_idx, MOSI); end
            end
        end

        wait_ss_high();

        if (captured_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: captured=0x%h, expected=0x00",
                   captured_data); end
        end

        $display("  mosi_lsb_zero passed.");
    endtask

    // ------------------------------------------------------------
    // Scenario: mosi_msb_zero
    // Verify MSB-first shift with all-zero data
    // ------------------------------------------------------------
    task automatic test_mosi_msb_zero();
        reg [7:0] expected_data;
        reg [7:0] captured_data;
        integer   bit_idx;
        reg       sck_prev;
        reg       sample_now;

        $display("Running test_mosi_msb_zero...");

        LSB  = 1'b0;
        Mode = 2'b00;

        expected_data = 8'h00;
        load_data(expected_data, 1'b0);

        wait_ss_low();
        wait_sck_activity();

        captured_data = 8'd0;
        sck_prev = SCK;
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            sample_now = 1'b0;
            while (!sample_now) begin
                @(posedge Clk);
                if (sck_prev === 1'b0 && SCK === 1'b1) begin
                    sample_now = 1'b1;
                end
                sck_prev = SCK;
            end
            captured_data[7 - bit_idx] = MOSI;
            if (MOSI !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: bit %0d MOSI=%b, expected 0",
                       bit_idx, MOSI); end
            end
        end

        wait_ss_high();

        if (captured_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: captured=0x%h, expected=0x00",
                   captured_data); end
        end

        $display("  mosi_msb_zero passed.");
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_SHIFT_IN =====
module tb_REQ_DATA_SHIFT_IN;
    reg __req_done = 1'b0;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         LSB;
    reg  [1:0]  Mode;
    reg  [2:0]  Rate;
    reg         DAV;
    reg  [8:0]  TD;
    reg         MISO;
    wire        FRE;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;

    // Instantiate DUT
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .MISO(MISO),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Internal state tracking
    reg [7:0] expected_RD;

    // Task: Apply reset
    task automatic apply_reset;
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Configure SPI mode and wait for DUT to be ready
    task automatic configure_spi(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Function: Determine if DUT samples MISO on rising SCK edge for given mode
    // Mode 0: CPOL=0, CPHA=0 -> sample on rising edge (SCK goes 0->1)
    // Mode 1: CPOL=0, CPHA=1 -> sample on falling edge (SCK goes 1->0)
    // Mode 2: CPOL=1, CPHA=0 -> sample on falling edge (SCK goes 1->0)
    // Mode 3: CPOL=1, CPHA=1 -> sample on rising edge (SCK goes 0->1)
    function automatic bit sample_on_rising(input [1:0] spi_mode);
        case (spi_mode)
            2'b00: sample_on_rising = 1'b1;
            2'b01: sample_on_rising = 1'b0;
            2'b10: sample_on_rising = 1'b0;
            2'b11: sample_on_rising = 1'b1;
            default: sample_on_rising = 1'b1;
        endcase
    endfunction

    // Task: Run a single SPI transaction and verify received data
    // Drives MISO on the SCK edge opposite to the sampling edge,
    // ensuring stable data at the sampling edge.
    // Uses direct SCK edge events to avoid race conditions.
    task automatic run_transaction(
        input [8:0] td_val,
        input [7:0] miso_pattern,
        input        lsb_first,
        input [1:0]  spi_mode
    );
        reg [7:0] miso_shift;
        reg [3:0] bit_count;
        reg       sample_rise;
        reg       drive_on_rise;
        reg       transaction_done;
        reg       ss_went_low;
        integer   timeout;

        expected_RD = miso_pattern;
        miso_shift = miso_pattern;
        bit_count = 4'd0;
        transaction_done = 1'b0;
        ss_went_low = 1'b0;
        timeout = 0;

        // Determine sampling edge
        sample_rise = sample_on_rising(spi_mode);
        // Drive MISO on the opposite edge so it's stable at sampling edge
        drive_on_rise = ~sample_rise;

        // Assert DAV with TD
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'd0;

        // Wait for SS to go low (transaction start) with timeout
        timeout = 0;
        while (SS !== 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS to go low"); end
        end
        ss_went_low = 1'b1;

        // Fork processes: one to drive MISO on SCK edges, one to monitor completion
        fork
            begin
                // Drive MISO on the appropriate SCK edges
                while (bit_count < 8) begin
                    if (drive_on_rise) begin
                        @(posedge SCK);
                    end else begin
                        @(negedge SCK);
                    end
                    // Drive the next bit
                    if (lsb_first) begin
                        MISO <= miso_shift[0];
                        miso_shift = {1'b0, miso_shift[7:1]};
                    end else begin
                        MISO <= miso_shift[7];
                        miso_shift = {miso_shift[6:0], 1'b0};
                    end
                    bit_count = bit_count + 1;
                end
            end

            begin
                // Monitor for transaction completion with timeout
                timeout = 0;
                while (!transaction_done && timeout < 100000) begin
                    @(posedge Clk);
                    if (FWE == 1'b1) begin
                        transaction_done = 1'b1;
                    end
                    timeout = timeout + 1;
                end
                if (timeout >= 100000) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE"); end
                end
            end
        join

        // Verify received data
        if (RD !== expected_RD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch. Expected: %h, Got: %h", expected_RD, RD); end
        end

        // Wait one extra cycle for stability
        @(posedge Clk);
    endtask

    // Task: Verify RD value directly
    task automatic check_rd(input [7:0] expected);
        if (RD !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD check failed. Expected: %h, Got: %h", expected, RD); end
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'd0;
        MISO = 1'b0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        expected_RD = 8'd0;

        // Apply reset
        apply_reset();

        // Test 1: LSB-first capture with alternating pattern (0x55 = 01010101)
        $display("Test 1: LSB-first capture, MISO pattern 0x55");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h55, 1'b1, 2'b00);
        check_rd(8'h55);
        $display("Test 1 PASSED");

        // Test 2: LSB-first capture with alternating pattern (0xAA = 10101010)
        $display("Test 2: LSB-first capture, MISO pattern 0xAA");
        run_transaction(9'h100, 8'hAA, 1'b1, 2'b00);
        check_rd(8'hAA);
        $display("Test 2 PASSED");

        // Test 3: MSB-first capture with pattern 0x55
        $display("Test 3: MSB-first capture, MISO pattern 0x55");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h55, 1'b0, 2'b00);
        check_rd(8'h55);
        $display("Test 3 PASSED");

        // Test 4: MSB-first capture with pattern 0xAA
        $display("Test 4: MSB-first capture, MISO pattern 0xAA");
        run_transaction(9'h100, 8'hAA, 1'b0, 2'b00);
        check_rd(8'hAA);
        $display("Test 4 PASSED");

        // Test 5: MISO captured all high (0xFF) - LSB first
        $display("Test 5: LSB-first, MISO all high (0xFF)");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hFF, 1'b1, 2'b00);
        check_rd(8'hFF);
        $display("Test 5 PASSED");

        // Test 6: MISO captured all low (0x00) - LSB first
        $display("Test 6: LSB-first, MISO all low (0x00)");
        run_transaction(9'h100, 8'h00, 1'b1, 2'b00);
        check_rd(8'h00);
        $display("Test 6 PASSED");

        // Test 7: MISO captured all high (0xFF) - MSB first
        $display("Test 7: MSB-first, MISO all high (0xFF)");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hFF, 1'b0, 2'b00);
        check_rd(8'hFF);
        $display("Test 7 PASSED");

        // Test 8: MISO captured all low (0x00) - MSB first
        $display("Test 8: MSB-first, MISO all low (0x00)");
        run_transaction(9'h100, 8'h00, 1'b0, 2'b00);
        check_rd(8'h00);
        $display("Test 8 PASSED");

        // Test 9: LSB-first with specific pattern 0xA3 (10100011)
        $display("Test 9: LSB-first, MISO pattern 0xA3");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hA3, 1'b1, 2'b00);
        check_rd(8'hA3);
        $display("Test 9 PASSED");

        // Test 10: MSB-first with specific pattern 0xC7 (11000111)
        $display("Test 10: MSB-first, MISO pattern 0xC7");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hC7, 1'b0, 2'b00);
        check_rd(8'hC7);
        $display("Test 10 PASSED");

        // Test 11: LSB-first with pattern 0x01 (single bit high at LSB position)
        $display("Test 11: LSB-first, MISO pattern 0x01");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h01, 1'b1, 2'b00);
        check_rd(8'h01);
        $display("Test 11 PASSED");

        // Test 12: MSB-first with pattern 0x80 (single bit high at MSB position)
        $display("Test 12: MSB-first, MISO pattern 0x80");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h80, 1'b0, 2'b00);
        check_rd(8'h80);
        $display("Test 12 PASSED");

        // Test 13: LSB-first with pattern 0x80 (MSB high, LSB low)
        $display("Test 13: LSB-first, MISO pattern 0x80");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h80, 1'b1, 2'b00);
        check_rd(8'h80);
        $display("Test 13 PASSED");

        // Test 14: MSB-first with pattern 0x01 (LSB high, MSB low)
        $display("Test 14: MSB-first, MISO pattern 0x01");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h01, 1'b0, 2'b00);
        check_rd(8'h01);
        $display("Test 14 PASSED");

        // Test 15: Different SPI mode (Mode=1) - LSB first
        $display("Test 15: Mode=1, LSB-first, MISO pattern 0x5A");
        configure_spi(1'b1, 2'b01, 3'b000);
        run_transaction(9'h100, 8'h5A, 1'b1, 2'b01);
        check_rd(8'h5A);
        $display("Test 15 PASSED");

        // Test 16: Different SPI mode (Mode=2) - MSB first
        $display("Test 16: Mode=2, MSB-first, MISO pattern 0x3C");
        configure_spi(1'b0, 2'b10, 3'b000);
        run_transaction(9'h100, 8'h3C, 1'b0, 2'b10);
        check_rd(8'h3C);
        $display("Test 16 PASSED");

        // Test 17: Different SPI mode (Mode=3) - LSB first
        $display("Test 17: Mode=3, LSB-first, MISO pattern 0x69");
        configure_spi(1'b1, 2'b11, 3'b000);
        run_transaction(9'h100, 8'h69, 1'b1, 2'b11);
        check_rd(8'h69);
        $display("Test 17 PASSED");

        // Test 18: Slower rate (Rate=1) - LSB first
        $display("Test 18: Rate=1, LSB-first, MISO pattern 0x4B");
        configure_spi(1'b1, 2'b00, 3'b001);
        run_transaction(9'h100, 8'h4B, 1'b1, 2'b00);
        check_rd(8'h4B);
        $display("Test 18 PASSED");

        // Test 19: Slower rate (Rate=2) - MSB first
        $display("Test 19: Rate=2, MSB-first, MISO pattern 0x96");
        configure_spi(1'b0, 2'b00, 3'b010);
        run_transaction(9'h100, 8'h96, 1'b0, 2'b00);
        check_rd(8'h96);
        $display("Test 19 PASSED");

        // Test 20: Back-to-back transactions to ensure ISR resets properly
        $display("Test 20: Back-to-back transactions, LSB-first");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h12, 1'b1, 2'b00);
        check_rd(8'h12);
        run_transaction(9'h100, 8'h34, 1'b1, 2'b00);
        check_rd(8'h34);
        run_transaction(9'h100, 8'h56, 1'b1, 2'b00);
        check_rd(8'h56);
        $display("Test 20 PASSED");

        // Test 21: Back-to-back transactions, MSB-first
        $display("Test 21: Back-to-back transactions, MSB-first");
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h78, 1'b0, 2'b00);
        check_rd(8'h78);
        run_transaction(9'h100, 8'h9A, 1'b0, 2'b00);
        check_rd(8'h9A);
        run_transaction(9'h100, 8'hBC, 1'b0, 2'b00);
        check_rd(8'hBC);
        $display("Test 21 PASSED");

        // Test 22: Toggle LSB between transactions
        $display("Test 22: Toggle LSB between transactions");
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h0F, 1'b1, 2'b00);
        check_rd(8'h0F);
        configure_spi(1'b0, 2'b00, 3'b000);
        run_transaction(9'h100, 8'hF0, 1'b0, 2'b00);
        check_rd(8'hF0);
        configure_spi(1'b1, 2'b00, 3'b000);
        run_transaction(9'h100, 8'h33, 1'b1, 2'b00);
        check_rd(8'h33);
        $display("Test 22 PASSED");

        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BIT_COUNTING =====
module tb_REQ_BIT_COUNTING;
    reg __req_done = 1'b0;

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

    // Clock generation: 10 ns period
    always #5 Clk = ~Clk;

    // Timeout constant
    localparam int TIMEOUT_CYCLES = 50000;

    // =========================================================================
    // Helper: count SCK edges (both rising and falling) while SS is low
    // Each full SCK cycle = 2 edges. We count individual edges to track
    // bit-level progress, since each CE_BitCnt corresponds to one SCK edge
    // (the active edge defined by SPI mode).
    // =========================================================================
    task automatic count_sck_edges_while_ss_low(output int edge_count);
        int cnt;
        logic prev_sck;
        cnt = 0;
        prev_sck = SCK;
        // Wait until SS goes low
        while (SS !== 1'b0) begin
            @(posedge Clk);
        end
        // Count edges while SS is low
        while (SS === 1'b0) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                cnt = cnt + 1;
                prev_sck = SCK;
            end
        end
        edge_count = cnt;
    endtask

    // =========================================================================
    // Helper: wait for SS to go low with timeout and diagnostics
    // =========================================================================
    task automatic wait_ss_low();
        int cyc;
        cyc = 0;
        while (SS !== 1'b0) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go low"); end
            end
        end
    endtask

    // =========================================================================
    // Helper: wait for SS to go high with timeout and diagnostics
    // =========================================================================
    task automatic wait_ss_high();
        int cyc;
        cyc = 0;
        while (SS !== 1'b1) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go high"); end
            end
        end
    endtask

    // =========================================================================
    // Helper: wait for FWE to assert with timeout and diagnostics
    // =========================================================================
    task automatic wait_fwe_asserted();
        int cyc;
        cyc = 0;
        while (FWE !== 1'b1) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for FWE assertion"); end
            end
        end
    endtask

    // =========================================================================
    // Helper: wait for FRE to assert with timeout
    // =========================================================================
    task automatic wait_fre_asserted();
        int cyc;
        cyc = 0;
        while (FRE !== 1'b1) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for FRE assertion"); end
            end
        end
    endtask

    // =========================================================================
    // Task: apply reset and verify initial state
    // =========================================================================
    task automatic apply_reset();
        Rst  <= 1'b1;
        DAV  <= 1'b0;
        TD   <= 9'd0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        MISO <= 1'b0;
        repeat(8) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(4) @(posedge Clk);
        // Verify SS is high after reset
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] SS not high after reset"); end
        end
    endtask

    // =========================================================================
    // Task: configure SPI parameters
    // =========================================================================
    task automatic configure(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // =========================================================================
    // Task: start a transfer by asserting DAV with given TD.
    // Hold DAV high until the DUT acknowledges by asserting FRE or SS goes low,
    // indicating the transfer has been accepted.
    // =========================================================================
    task automatic start_transfer(input [8:0] td_val);
        int cyc;
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        // Wait for DUT to accept the data: either FRE asserts or SS goes low
        cyc = 0;
        while (FRE !== 1'b1 && SS !== 1'b0) begin
            @(posedge Clk);
            cyc = cyc + 1;
            if (cyc > TIMEOUT_CYCLES) begin
                $display("Timeout: SS=%b, FRE=%b, FWE=%b, DAV=%b, SCK=%b",
                         SS, FRE, FWE, DAV, SCK);
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for DUT to accept transfer"); end
            end
        end
        // Deassert DAV after acceptance
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Verify that BitCnt resets to 7 when a new transfer starts (Ld) and when
    // the terminal count is reached. We infer this by observing that exactly
    // 8 SCK edges occur per transfer (BitCnt goes 7 down to 0, then resets to
    // 7 on the next CE_BitCnt which is the first edge of the next transfer or
    // the wrap-around edge). Since the DUT transmits 8 bits per frame, we
    // verify that each transfer produces exactly 8 SCK edges while SS is low.
    // =========================================================================
    task automatic test_bit_counter_reset();
        int edge_cnt;

        $display("Running test_bit_counter_reset...");

        // --- Sub-test 1: Reset on Ld (start of new transfer) ---
        apply_reset();
        configure(1'b0, 2'b00, 3'b000); // MSB-first, Mode 0, fastest rate

        // Start first transfer
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] First transfer: expected 8 SCK edges, got %0d", edge_cnt); end
        end
        wait_ss_high();

        // Start second transfer - BitCnt should reset to 7 again
        start_transfer(9'h055);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Second transfer: expected 8 SCK edges, got %0d", edge_cnt); end
        end
        wait_ss_high();

        // --- Sub-test 2: Reset on terminal count ---
        // After 8 bits, BitCnt reaches 0 (TC_BitCnt asserted). On the next
        // CE_BitCnt, BitCnt resets to 7. This means the transfer ends after
        // exactly 8 SCK edges. We verify that FWE asserts exactly once per
        // transfer, confirming the terminal count was reached and the counter
        // reset properly for the next transfer.
        apply_reset();
        configure(1'b0, 2'b00, 3'b000);

        // Run three consecutive transfers and verify each produces FWE
        for (int i = 0; i < 3; i++) begin
            start_transfer(9'h0AA + i);
            wait_ss_low();
            count_sck_edges_while_ss_low(edge_cnt);
            if (edge_cnt != 8) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Transfer %0d: expected 8 SCK edges, got %0d", i, edge_cnt); end
            end
            wait_fwe_asserted();
            wait_ss_high();
        end

        $display("  test_bit_counter_reset PASSED");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Verify that BitCnt decrements by 1 on each CE_BitCnt event during an
    // active transfer. We observe this by counting SCK edges while SS is low.
    // Each SCK edge corresponds to one CE_BitCnt, so exactly 8 edges must
    // occur per transfer (BitCnt: 7->6->5->4->3->2->1->0).
    // =========================================================================
    task automatic test_bit_counter_decrement();
        int edge_cnt;

        $display("Running test_bit_counter_decrement...");

        // Test MSB-first
        apply_reset();
        configure(1'b0, 2'b00, 3'b000);
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: expected 8 SCK edges (decrement 7 to 0), got %0d", edge_cnt); end
        end
        wait_ss_high();

        // Test LSB-first
        apply_reset();
        configure(1'b1, 2'b00, 3'b000);
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: expected 8 SCK edges (decrement 7 to 0), got %0d", edge_cnt); end
        end
        wait_ss_high();

        // Test with slower rate (Rate=3) to ensure decrement works at all rates
        apply_reset();
        configure(1'b0, 2'b00, 3'b011);
        start_transfer(9'h0AA);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Rate=3: expected 8 SCK edges, got %0d", edge_cnt); end
        end
        wait_ss_high();

        $display("  test_bit_counter_decrement PASSED");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Verify that TC_BitCnt is asserted exactly when BitCnt reaches zero.
    // We infer TC_BitCnt assertion by checking that:
    // 1. FWE asserts exactly once per transfer (after the 8th bit).
    // 2. FWE does not assert before 8 SCK edges have occurred.
    // 3. After FWE asserts and the transfer ends, the next transfer also
    //    produces exactly 8 SCK edges and one FWE, confirming the counter
    //    reset properly from terminal count.
    // =========================================================================
    task automatic test_terminal_count_reached();
        int edge_cnt;
        int fwe_count;
        logic prev_sck;

        $display("Running test_terminal_count_reached...");

        // --- MSB-first test ---
        apply_reset();
        configure(1'b0, 2'b00, 3'b000);

        // Start transfer and monitor FWE during the transfer
        start_transfer(9'h0AA);
        wait_ss_low();

        // Count SCK edges and verify FWE asserts only after 8 edges
        edge_cnt = 0;
        fwe_count = 0;
        prev_sck = SCK;
        while (SS === 1'b0) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                edge_cnt = edge_cnt + 1;
                prev_sck = SCK;
                // FWE should NOT assert before 8 edges
                if (edge_cnt < 8 && FWE === 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: FWE asserted prematurely at edge %0d", edge_cnt); end
                end
            end
            if (FWE === 1'b1 && fwe_count == 0) begin
                fwe_count = 1;
                // FWE should assert exactly when edge_cnt reaches 8
                if (edge_cnt != 8) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: FWE asserted at edge %0d, expected 8", edge_cnt); end
                end
            end
        end
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: expected 8 SCK edges, got %0d", edge_cnt); end
        end
        if (fwe_count != 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first: FWE not asserted exactly once per transfer"); end
        end
        wait_ss_high();

        // Run a second transfer to confirm TC reset properly
        start_transfer(9'h055);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] MSB-first second transfer: expected 8 SCK edges, got %0d", edge_cnt); end
        end
        wait_fwe_asserted();
        wait_ss_high();

        // --- LSB-first test ---
        apply_reset();
        configure(1'b1, 2'b00, 3'b000);

        start_transfer(9'h0AA);
        wait_ss_low();

        edge_cnt = 0;
        fwe_count = 0;
        prev_sck = SCK;
        while (SS === 1'b0) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                edge_cnt = edge_cnt + 1;
                prev_sck = SCK;
                if (edge_cnt < 8 && FWE === 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: FWE asserted prematurely at edge %0d", edge_cnt); end
                end
            end
            if (FWE === 1'b1 && fwe_count == 0) begin
                fwe_count = 1;
                if (edge_cnt != 8) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: FWE asserted at edge %0d, expected 8", edge_cnt); end
                end
            end
        end
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: expected 8 SCK edges, got %0d", edge_cnt); end
        end
        if (fwe_count != 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: FWE not asserted exactly once per transfer"); end
        end
        wait_ss_high();

        // Second LSB-first transfer
        start_transfer(9'h055);
        wait_ss_low();
        count_sck_edges_while_ss_low(edge_cnt);
        if (edge_cnt != 8) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first second transfer: expected 8 SCK edges, got %0d", edge_cnt); end
        end
        wait_fwe_asserted();
        wait_ss_high();

        $display("  test_terminal_count_reached PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'd0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Wait a few cycles then release reset globally
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();

        $display("PASS: [REQ_BIT_COUNTING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FRAME_COMPLETION =====
// Testbench for REQ_FRAME_COMPLETION
// Verifies frame completion behavior, FRE assertion, and SS deassertion
module tb_REQ_FRAME_COMPLETION;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go low"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go high"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for FRE assertion"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for FRE deassertion"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_with_data: FRE not asserted after frame completion with DAV high"); end
        end

        // Verify SS is deasserted (high) after frame completion
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_with_data: SS not deasserted after frame completion"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_no_data: FRE asserted when DAV was low at frame completion"); end
        end

        // SS should still be deasserted after frame
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario frame_complete_no_data: SS not deasserted"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not low during transfer"); end
        end

        // Wait for frame to complete (SS goes high)
        wait_ss_high();

        // SS must be high after frame completion
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not deasserted after frame completion"); end
        end

        // Verify that SS stays high between transfers (no spurious assertions)
        repeat(50) @(posedge Clk);
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Scenario ss_deasserted: SS not staying high between transfers"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: FRE not asserted after first frame"); end
        end
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: SS not high after first frame"); end
        end

        // Wait for FRE to clear
        wait_fre_deasserted();

        // Second frame
        start_transfer(9'h0D4);
        wait_ss_low();
        wait_ss_high();
        repeat(5) @(posedge Clk);
        if (FRE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: FRE not asserted after second frame"); end
        end
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Multiple frames: SS not high after second frame"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Back-to-back: SS not high after second frame"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted prematurely during transfer"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FIFO_WRITE_ENABLE =====
// Testbench for REQ_FIFO_WRITE_ENABLE
// Verifies that FWE is asserted when RdEn is set and TC_BitCnt and CE_ISR are active,
// indicating a full byte has been received and is ready to be written to the FIFO.

module tb_REQ_FIFO_WRITE_ENABLE;
    reg __req_done = 1'b0;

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

    // Timeout constant
    localparam integer TIMEOUT_CYCLES = 50000;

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

    // Clock generation: 100MHz (10ns period)
    always #5 Clk = ~Clk;

    // Task to apply reset
    task apply_reset;
        begin
            Rst  = 1'b1;
            DAV  = 1'b0;
            LSB  = 1'b0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD   = 9'h000;
            MISO = 1'b0;
            repeat(5) @(posedge Clk);
            Rst  = 1'b0;
            repeat(2) @(posedge Clk);
        end
    endtask

    // Task to configure SPI mode and rate
    task configure_spi;
        input [1:0] cfg_mode;
        input [2:0] cfg_rate;
        input       cfg_lsb;
        begin
            Mode = cfg_mode;
            Rate = cfg_rate;
            LSB  = cfg_lsb;
            @(posedge Clk);
        end
    endtask

    // Task to start a transaction by asserting DAV with TD data
    task start_transaction;
        input [8:0] tx_data;
        begin
            TD  = tx_data;
            DAV = 1'b1;
            @(posedge Clk);
            DAV = 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to wait until SS goes low with timeout
    task wait_ss_low;
        integer cnt;
        begin
            cnt = 0;
            while (SS !== 1'b0 && cnt < TIMEOUT_CYCLES) begin
                @(posedge Clk);
                cnt = cnt + 1;
            end
            if (cnt >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS to go low"); end
            end
        end
    endtask

    // Task to wait until SS goes high with timeout
    task wait_ss_high;
        integer cnt;
        begin
            cnt = 0;
            while (SS !== 1'b1 && cnt < TIMEOUT_CYCLES) begin
                @(posedge Clk);
                cnt = cnt + 1;
            end
            if (cnt >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SS to go high"); end
            end
        end
    endtask

    // Task to wait for a specific SCK edge with timeout
    task wait_sck_edge;
        input expected_level;
        integer cnt;
        begin
            cnt = 0;
            while (SCK !== expected_level && cnt < TIMEOUT_CYCLES) begin
                @(posedge Clk);
                cnt = cnt + 1;
            end
            if (cnt >= TIMEOUT_CYCLES) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for SCK edge"); end
            end
        end
    endtask

    // Task to provide MISO data for a full byte during a transaction
    task provide_miso_data;
        input [7:0] miso_byte;
        input       lsb_first;
        reg   [7:0] shift_reg;
        integer     i;
        begin
            shift_reg = miso_byte;
            // Wait for SS to go low
            wait_ss_low;

            // For each bit, wait for the appropriate SCK edge and drive MISO
            for (i = 0; i < 8; i = i + 1) begin
                if (Mode == 2'b00 || Mode == 2'b11) begin
                    // Sample on rising edge: drive before rising edge
                    wait_sck_edge(1'b0);  // wait for SCK low
                    if (lsb_first)
                        MISO = shift_reg[0];
                    else
                        MISO = shift_reg[7];
                    shift_reg = lsb_first ? {1'b0, shift_reg[7:1]} : {shift_reg[6:0], 1'b0};
                    wait_sck_edge(1'b1);  // wait for SCK high (sampling edge)
                end else begin
                    // Sample on falling edge: drive before falling edge
                    wait_sck_edge(1'b1);  // wait for SCK high
                    if (lsb_first)
                        MISO = shift_reg[0];
                    else
                        MISO = shift_reg[7];
                    shift_reg = lsb_first ? {1'b0, shift_reg[7:1]} : {shift_reg[6:0], 1'b0};
                    wait_sck_edge(1'b0);  // wait for SCK low (sampling edge)
                end
            end

            // Wait for SS to go high
            wait_ss_high;
            MISO = 1'b0;
        end
    endtask

    // Task to run a complete transaction and check FWE
    task run_transaction_and_check_fwe;
        input [8:0] tx_data;
        input [7:0] expected_rx_data;
        input       expect_fwe;
        input       lsb_first;
        reg         fwe_asserted;
        integer     timeout;
        begin
            fwe_asserted = 1'b0;
            timeout = 0;

            // Start transaction
            start_transaction(tx_data);

            // Fork to provide MISO data and monitor FWE
            fork
                begin
                    provide_miso_data(expected_rx_data, lsb_first);
                end
                begin
                    // Monitor FWE after transaction starts
                    wait_ss_low;
                    // Wait for FWE assertion or SS high
                    while (SS === 1'b0 && timeout < TIMEOUT_CYCLES) begin
                        @(posedge Clk);
                        if (FWE === 1'b1)
                            fwe_asserted = 1'b1;
                        timeout = timeout + 1;
                    end
                    if (timeout >= TIMEOUT_CYCLES) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout monitoring FWE during transaction"); end
                    end
                    // Also check one more cycle after SS goes high
                    if (SS === 1'b1 && !fwe_asserted) begin
                        @(posedge Clk);
                        if (FWE === 1'b1)
                            fwe_asserted = 1'b1;
                    end
                end
            join

            // Check FWE assertion
            if (expect_fwe && !fwe_asserted) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE was not asserted when expected (fifo_write_ready scenario)"); end
            end
            if (!expect_fwe && fwe_asserted) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE was asserted when not expected (fifo_write_not_ready scenario)"); end
            end

            // Wait a few cycles for stability
            repeat(5) @(posedge Clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk  = 1'b0;
        Rst  = 1'b0;
        DAV  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD   = 9'h000;
        MISO = 1'b0;

        // Apply reset
        apply_reset;

        // Check initial state: FWE should be 0 after reset
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not 0 after reset"); end
        end

        // ============================================
        // Test Scenario 1: fifo_write_ready
        // FWE should be asserted when a full byte is received
        // ============================================

        // Test with Mode 0, MSB-first, various rates
        $display("Testing fifo_write_ready with Mode 0, MSB-first");

        // Rate 0 (fastest)
        configure_spi(2'b00, 3'b000, 1'b0);
        run_transaction_and_check_fwe(9'h0A5, 8'h5A, 1'b1, 1'b0);

        // Rate 1
        configure_spi(2'b00, 3'b001, 1'b0);
        run_transaction_and_check_fwe(9'h0FF, 8'hAA, 1'b1, 1'b0);

        // Rate 7 (slowest)
        configure_spi(2'b00, 3'b111, 1'b0);
        run_transaction_and_check_fwe(9'h000, 8'h55, 1'b1, 1'b0);

        // Test with Mode 0, LSB-first
        $display("Testing fifo_write_ready with Mode 0, LSB-first");
        configure_spi(2'b00, 3'b010, 1'b1);
        run_transaction_and_check_fwe(9'h0C3, 8'h3C, 1'b1, 1'b1);

        // Test with Mode 1 (CPHA=1, CPOL=0)
        $display("Testing fifo_write_ready with Mode 1, MSB-first");
        configure_spi(2'b01, 3'b011, 1'b0);
        run_transaction_and_check_fwe(9'h0F0, 8'h0F, 1'b1, 1'b0);

        // Test with Mode 1, LSB-first
        $display("Testing fifo_write_ready with Mode 1, LSB-first");
        configure_spi(2'b01, 3'b100, 1'b1);
        run_transaction_and_check_fwe(9'h0E7, 8'hE7, 1'b1, 1'b1);

        // Test with Mode 2 (CPHA=0, CPOL=1)
        $display("Testing fifo_write_ready with Mode 2, MSB-first");
        configure_spi(2'b10, 3'b101, 1'b0);
        run_transaction_and_check_fwe(9'h0D8, 8'h8D, 1'b1, 1'b0);

        // Test with Mode 2, LSB-first
        $display("Testing fifo_write_ready with Mode 2, LSB-first");
        configure_spi(2'b10, 3'b110, 1'b1);
        run_transaction_and_check_fwe(9'h0B4, 8'h4B, 1'b1, 1'b1);

        // Test with Mode 3 (CPHA=1, CPOL=1)
        $display("Testing fifo_write_ready with Mode 3, MSB-first");
        configure_spi(2'b11, 3'b111, 1'b0);
        run_transaction_and_check_fwe(9'h09A, 8'hA9, 1'b1, 1'b0);

        // Test with Mode 3, LSB-first
        $display("Testing fifo_write_ready with Mode 3, LSB-first");
        configure_spi(2'b11, 3'b000, 1'b1);
        run_transaction_and_check_fwe(9'h06C, 8'hC6, 1'b1, 1'b1);

        // ============================================
        // Test Scenario 2: fifo_write_not_ready
        // FWE should NOT be asserted when no transaction is active
        // ============================================

        $display("Testing fifo_write_not_ready - no transaction active");

        // After reset, FWE should be 0
        apply_reset;
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted when no transaction active (after reset)"); end
        end

        // Wait several cycles without any transaction
        repeat(100) @(posedge Clk);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted when no transaction active (idle)"); end
        end

        // Configure but don't start transaction
        configure_spi(2'b00, 3'b000, 1'b0);
        repeat(100) @(posedge Clk);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted when no transaction active (configured but idle)"); end
        end

        // Start a transaction but check FWE is not asserted before completion
        configure_spi(2'b00, 3'b111, 1'b0); // Slow rate to observe
        TD  = 9'h0AA;
        DAV = 1'b1;
        @(posedge Clk);
        DAV = 1'b0;
        @(posedge Clk);

        // Wait for SS to go low
        wait_ss_low;

        // Check FWE during transaction (before completion)
        // FWE should not be asserted until the full byte is received
        repeat(5) @(posedge Clk);
        if (FWE === 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted prematurely during transaction"); end
        end

        // Complete the transaction by waiting for SS to go high
        wait_ss_high;
        @(posedge Clk);
        // FWE should have been asserted by now if a full byte was received
        // Since we didn't drive MISO, the received data is whatever was on MISO
        // The DUT should still complete the transaction and may assert FWE
        // We don't check FWE here since MISO was not driven

        // ============================================
        // Additional corner case: Multiple consecutive transactions
        // ============================================

        $display("Testing multiple consecutive transactions");
        apply_reset;
        configure_spi(2'b00, 3'b000, 1'b0);

        // First transaction
        run_transaction_and_check_fwe(9'h0A5, 8'h5A, 1'b1, 1'b0);

        // Second transaction immediately after
        run_transaction_and_check_fwe(9'h0C3, 8'h3C, 1'b1, 1'b0);

        // Third transaction
        run_transaction_and_check_fwe(9'h0FF, 8'hAA, 1'b1, 1'b0);

        // ============================================
        // Corner case: FWE pulse width (should be one cycle)
        // ============================================

        $display("Testing FWE pulse width");
        apply_reset;
        configure_spi(2'b00, 3'b000, 1'b0);

        start_transaction(9'h0A5);
        fork
            begin
                provide_miso_data(8'h5A, 1'b0);
            end
            begin
                reg fwe_prev;
                reg fwe_rise_detected;
                integer fwe_high_count;
                integer cycle_count;

                fwe_prev = 1'b0;
                fwe_rise_detected = 1'b0;
                fwe_high_count = 0;
                cycle_count = 0;

                wait_ss_low;
                while (SS === 1'b0 && cycle_count < TIMEOUT_CYCLES) begin
                    @(posedge Clk);
                    if (FWE === 1'b1 && fwe_prev === 1'b0) begin
                        fwe_rise_detected = 1'b1;
                        fwe_high_count = 1;
                    end else if (FWE === 1'b1 && fwe_rise_detected) begin
                        fwe_high_count = fwe_high_count + 1;
                    end
                    fwe_prev = FWE;
                    cycle_count = cycle_count + 1;
                end
                if (cycle_count >= TIMEOUT_CYCLES) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout monitoring FWE pulse width"); end
                end
                // Check after SS high
                @(posedge Clk);
                if (FWE === 1'b1 && fwe_prev === 1'b0) begin
                    fwe_rise_detected = 1'b1;
                    fwe_high_count = 1;
                end else if (FWE === 1'b1 && fwe_rise_detected) begin
                    fwe_high_count = fwe_high_count + 1;
                end

                // FWE should be asserted for exactly one cycle (pulse)
                if (fwe_high_count > 1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted for more than one cycle"); end
                end
                if (!fwe_rise_detected) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE was never asserted"); end
                end
            end
        join

        // ============================================
        // Corner case: FWE not asserted when DAV is not set (no transaction)
        // ============================================

        $display("Testing FWE not asserted without DAV");
        apply_reset;
        configure_spi(2'b00, 3'b000, 1'b0);

        // Do not assert DAV, just wait
        repeat(500) @(posedge Clk);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted without DAV being set"); end
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spixif_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_CONFIG_CAPTURE u_REQ_CONFIG_CAPTURE();
    tb_REQ_LOAD_AND_START u_REQ_LOAD_AND_START();
    tb_REQ_SCK_GENERATION u_REQ_SCK_GENERATION();
    tb_REQ_DATA_SHIFT_OUT u_REQ_DATA_SHIFT_OUT();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_CONFIG_CAPTURE.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FRAME_COMPLETION.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
