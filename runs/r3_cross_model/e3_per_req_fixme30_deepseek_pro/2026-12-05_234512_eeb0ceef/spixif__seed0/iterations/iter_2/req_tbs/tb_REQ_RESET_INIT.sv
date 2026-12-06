module tb_REQ_RESET_INIT;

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
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 during reset. Got %b", FRE);
            end

            // Check FWE (FIFO Write Enable) - should be 0
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 during reset. Got %b", FWE);
            end

            // Check SS is a valid logic level (0 or 1)
            if (captured_ss !== 1'b0 && captured_ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS not a valid logic level during reset. Got %b", captured_ss);
            end

            // Check SCK idle level based on CPOL (Mode[1])
            // CPOL=0 -> idle low, CPOL=1 -> idle high
            expected_sck_idle = mode_val[1];
            if (captured_sck !== expected_sck_idle) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK idle mismatch during reset. Mode=%b, expected %b, got %b",
                       mode_val, expected_sck_idle, captured_sck);
            end

            // Check RD - should be 0 (ISR cleared)
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 during reset. Got %h", RD);
            end

            // Check MOSI - should be 0 (OSR cleared)
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 during reset. Got %b", MOSI);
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
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE asserted after reset release with config. Got %b", FRE);
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE asserted after reset release with config. Got %b", FWE);
            end

            // RD and MOSI should remain cleared after reset release
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset release with config. Got %h", RD);
            end
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset release with config. Got %b", MOSI);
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
            if (FRE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: FRE not 0 after reset release. Got %b", FRE);
            if (FWE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: FWE not 0 after reset release. Got %b", FWE);
            if (RD !== 8'h00)  $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: RD not 0 after reset release. Got %h", RD);
            if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test1: MOSI not 0 after reset release. Got %b", MOSI);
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
            if (FRE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: First reset FRE not 0. Got %b", FRE);
            if (FWE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: First reset FWE not 0. Got %b", FWE);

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
            if (FRE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Second reset FRE not 0. Got %b", FRE);
            if (FWE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Second reset FWE not 0. Got %b", FWE);

            // Run again
            repeat(5) @(posedge Clk);

            // Third reset with Mode=00
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(3) @(posedge Clk);
            check_reset_values(2'b00);
            Rst = 1'b0;
            @(posedge Clk);
            if (FRE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Third reset FRE not 0. Got %b", FRE);
            if (FWE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test7: Third reset FWE not 0. Got %b", FWE);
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
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after single cycle reset. Got %b", FRE);
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after single cycle reset. Got %b", FWE);
            end
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after single cycle reset. Got %h", RD);
            end
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after single cycle reset. Got %b", MOSI);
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
            if (FRE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: FRE not 0 after async reset. Got %b", FRE);
            if (FWE !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: FWE not 0 after async reset. Got %b", FWE);
            if (RD !== 8'h00)  $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: RD not 0 after async reset. Got %h", RD);
            if (MOSI !== 1'b0) $fatal(1, "FAIL: [REQ_RESET_INIT] Test9: MOSI not 0 after async reset. Got %b", MOSI);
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
        $finish;
    end

endmodule
