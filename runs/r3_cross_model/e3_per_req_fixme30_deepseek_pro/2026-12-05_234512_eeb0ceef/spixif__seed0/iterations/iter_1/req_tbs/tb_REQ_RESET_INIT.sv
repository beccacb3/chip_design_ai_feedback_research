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

    // Task to apply reset and check initial values
    // The spec requires internal state to be initialized to reset values.
    // It does NOT specify the exact reset value of SS (could be 0 or 1).
    // We record SS after reset and verify it remains stable until a transaction.
    task automatic check_reset_init();
        reg captured_ss;
        reg captured_sck;
        begin
            // Apply reset with known input configuration
            Rst  = 1'b1;
            LSB  = 1'b0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV  = 1'b0;
            TD   = 9'h000;
            MISO = 1'b0;

            // Wait a few clock cycles with reset active
            repeat(5) @(posedge Clk);

            // Capture SS and SCK values after reset
            captured_ss  = SS;
            captured_sck = SCK;

            // Check FRE (FIFO Read Enable) - should be 0 after reset
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after reset. Got %b", FRE);
            end

            // Check FWE (FIFO Write Enable) - should be 0 after reset
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after reset. Got %b", FWE);
            end

            // Check SS is a valid logic level (0 or 1)
            if (captured_ss !== 1'b0 && captured_ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS not a valid logic level after reset. Got %b", captured_ss);
            end

            // Check SCK - should be at its idle level based on mode
            // Mode=00: CPOL=0, so SCK idle = 0
            if (captured_sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not 0 after reset with Mode=00. Got %b", captured_sck);
            end

            // Check RD - should be 0 after reset (ISR cleared)
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset. Got %h", RD);
            end

            // Check MOSI - should be 0 after reset (OSR cleared)
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset. Got %b", MOSI);
            end

            // Release reset and verify outputs remain stable until next operation
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            // After reset release, outputs should still be in initial state
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE changed after reset release. Got %b", FRE);
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE changed after reset release. Got %b", FWE);
            end
            if (SS !== captured_ss) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS changed after reset release. Expected %b, got %b", captured_ss, SS);
            end
            if (SCK !== captured_sck) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK changed after reset release. Expected %b, got %b", captured_sck, SCK);
            end
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD changed after reset release. Got %h", RD);
            end
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI changed after reset release. Got %b", MOSI);
            end
        end
    endtask

    // Task to test reset with different configurations
    task automatic test_reset_with_config(
        input logic        lsb_val,
        input logic [1:0]  mode_val,
        input logic [2:0]  rate_val,
        input logic        dav_val,
        input logic [8:0]  td_val,
        input logic        miso_val
    );
        reg captured_ss;
        reg captured_sck;
        reg expected_sck_idle;
        begin
            // Apply non-reset configuration
            Rst  = 1'b0;
            LSB  = lsb_val;
            Mode = mode_val;
            Rate = rate_val;
            DAV  = dav_val;
            TD   = td_val;
            MISO = miso_val;

            // Let DUT run for a few cycles to potentially change internal state
            repeat(10) @(posedge Clk);

            // Now apply reset while keeping other inputs
            Rst = 1'b1;
            repeat(5) @(posedge Clk);

            // Capture post-reset values
            captured_ss  = SS;
            captured_sck = SCK;

            // Check reset values
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after reset with config. Got %b", FRE);
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after reset with config. Got %b", FWE);
            end

            // SS must be a valid logic level
            if (captured_ss !== 1'b0 && captured_ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS not valid logic level after reset with config. Got %b", captured_ss);
            end

            // SCK idle level depends on mode
            // Mode[1] = CPOL: 0 -> idle low, 1 -> idle high
            expected_sck_idle = mode_val[1];
            if (captured_sck !== expected_sck_idle) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK idle mismatch after reset. Mode=%b, expected %b, got %b",
                       mode_val, expected_sck_idle, captured_sck);
            end

            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset with config. Got %h", RD);
            end
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset with config. Got %b", MOSI);
            end

            // Release reset and verify stability
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE changed after reset release with config. Got %b", FRE);
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE changed after reset release with config. Got %b", FWE);
            end
            if (SS !== captured_ss) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS changed after reset release with config. Expected %b, got %b", captured_ss, SS);
            end
            if (SCK !== captured_sck) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK changed after reset release with config. Expected %b, got %b", captured_sck, SCK);
            end
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD changed after reset release with config. Got %h", RD);
            end
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI changed after reset release with config. Got %b", MOSI);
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

        // Test 1: Basic reset initialization
        $display("Test 1: Basic reset initialization");
        check_reset_init();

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
            reg captured_ss_1, captured_ss_2, captured_ss_3;
            reg captured_sck_1, captured_sck_2, captured_sck_3;

            // First reset
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(3) @(posedge Clk);
            captured_ss_1  = SS;
            captured_sck_1 = SCK;
            if (FRE !== 1'b0 || FWE !== 1'b0 || RD !== 8'h00 || MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] First reset failed");
            end
            if (captured_ss_1 !== 1'b0 && captured_ss_1 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] First reset SS invalid: %b", captured_ss_1);
            end

            // Release reset and run
            Rst = 1'b0;
            LSB  = 1'b1;
            Mode = 2'b10;
            Rate = 3'b011;
            DAV  = 1'b1;
            TD   = 9'h0AA;
            repeat(5) @(posedge Clk);

            // Second reset
            Rst = 1'b1;
            repeat(3) @(posedge Clk);
            captured_ss_2  = SS;
            captured_sck_2 = SCK;
            if (FRE !== 1'b0 || FWE !== 1'b0 || RD !== 8'h00 || MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Second reset failed");
            end
            if (captured_ss_2 !== 1'b0 && captured_ss_2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Second reset SS invalid: %b", captured_ss_2);
            end
            // SCK idle should match CPOL=1 for Mode=10
            if (captured_sck_2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Second reset SCK not 1 for Mode=10. Got %b", captured_sck_2);
            end

            // Release and run again
            Rst = 1'b0;
            repeat(5) @(posedge Clk);

            // Third reset
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(3) @(posedge Clk);
            captured_ss_3  = SS;
            captured_sck_3 = SCK;
            if (FRE !== 1'b0 || FWE !== 1'b0 || RD !== 8'h00 || MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Third reset failed");
            end
            if (captured_ss_3 !== 1'b0 && captured_ss_3 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Third reset SS invalid: %b", captured_ss_3);
            end
            if (captured_sck_3 !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Third reset SCK not 0 for Mode=00. Got %b", captured_sck_3);
            end
        end

        // Test 8: Reset pulse width - single cycle reset
        $display("Test 8: Single cycle reset pulse");
        begin
            reg captured_ss, captured_sck;

            Rst = 1'b0;
            LSB  = 1'b1;
            Mode = 2'b11;
            Rate = 3'b111;
            DAV  = 1'b1;
            TD   = 9'h155;
            repeat(10) @(posedge Clk);

            // Apply single cycle reset
            Rst = 1'b1;
            @(posedge Clk);
            Rst = 1'b0;
            @(posedge Clk);

            // Check reset values after single cycle reset
            captured_ss  = SS;
            captured_sck = SCK;

            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after single cycle reset. Got %b", FRE);
            end
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after single cycle reset. Got %b", FWE);
            end
            if (captured_ss !== 1'b0 && captured_ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS invalid after single cycle reset. Got %b", captured_ss);
            end
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after single cycle reset. Got %h", RD);
            end
            if (MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after single cycle reset. Got %b", MOSI);
            end
            // Mode=11 -> CPOL=1 -> SCK idle = 1
            if (captured_sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not 1 after single cycle reset with Mode=11. Got %b", captured_sck);
            end
        end

        // Test 9: Asynchronous reset behavior - reset while clock is low
        $display("Test 9: Asynchronous reset while clock low");
        begin
            reg captured_ss, captured_sck;

            Rst = 1'b0;
            Mode = 2'b00;
            repeat(5) @(posedge Clk);

            // Apply reset while clock is low
            @(negedge Clk);
            Rst = 1'b1;
            #2; // Small delay to ensure reset propagates
            captured_ss  = SS;
            captured_sck = SCK;
            if (FRE !== 1'b0 || FWE !== 1'b0 || RD !== 8'h00 || MOSI !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Reset while clock low failed");
            end
            if (captured_ss !== 1'b0 && captured_ss !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Reset while clock low SS invalid: %b", captured_ss);
            end
            if (captured_sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] Reset while clock low SCK not 0 for Mode=00. Got %b", captured_sck);
            end
            @(posedge Clk);
            Rst = 1'b0;
        end

        // Test 10: Reset SCK idle level for all modes
        $display("Test 10: Reset SCK idle level for all modes");
        begin
            reg captured_sck;

            // Mode 00: CPOL=0, CPHA=0 -> SCK idle = 0
            Rst = 1'b1;
            Mode = 2'b00;
            repeat(3) @(posedge Clk);
            captured_sck = SCK;
            if (captured_sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK idle not 0 for Mode=00. Got %b", captured_sck);
            end
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            // Mode 01: CPOL=0, CPHA=1 -> SCK idle = 0
            Rst = 1'b1;
            Mode = 2'b01;
            repeat(3) @(posedge Clk);
            captured_sck = SCK;
            if (captured_sck !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK idle not 0 for Mode=01. Got %b", captured_sck);
            end
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            // Mode 10: CPOL=1, CPHA=0 -> SCK idle = 1
            Rst = 1'b1;
            Mode = 2'b10;
            repeat(3) @(posedge Clk);
            captured_sck = SCK;
            if (captured_sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK idle not 1 for Mode=10. Got %b", captured_sck);
            end
            Rst = 1'b0;
            repeat(2) @(posedge Clk);

            // Mode 11: CPOL=1, CPHA=1 -> SCK idle = 1
            Rst = 1'b1;
            Mode = 2'b11;
            repeat(3) @(posedge Clk);
            captured_sck = SCK;
            if (captured_sck !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK idle not 1 for Mode=11. Got %b", captured_sck);
            end
            Rst = 1'b0;
            repeat(2) @(posedge Clk);
        end

        // All tests passed
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

endmodule
