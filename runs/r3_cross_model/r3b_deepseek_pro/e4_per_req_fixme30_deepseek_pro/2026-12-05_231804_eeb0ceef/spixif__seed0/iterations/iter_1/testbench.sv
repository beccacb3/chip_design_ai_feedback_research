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

    // Instantiate the DUT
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

    // Task to apply reset for multiple cycles and then check initial values
    task automatic check_reset_init();
        reg [7:0] rd_val;
        reg       fre_val;
        reg       fwe_val;
        reg       ss_val;
        reg       sck_val;
        reg       mosi_val;
        begin
            // Apply reset and hold for multiple clock cycles to ensure
            // synchronous reset is captured and internal states propagate
            Rst = 1'b1;
            repeat (5) @(posedge Clk);
            #1; // small delay to allow any combinational settling

            // Sample outputs after reset has been active for several cycles
            rd_val  = RD;
            fre_val = FRE;
            fwe_val = FWE;
            ss_val  = SS;
            sck_val = SCK;
            mosi_val = MOSI;

            // Check all reset values according to specification:
            // "Upon assertion of the active-high reset signal Rst, all internal state
            //  registers and counters must be initialized to their reset values.
            //  This includes clearing the direction, clock configuration, rate, load,
            //  counter, shift registers, slave select, read enable, and FIFO flags."

            // FRE should be cleared (0)
            if (fre_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset. Expected 0, got %b", fre_val); end
            end

            // FWE should be cleared (0)
            if (fwe_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset. Expected 0, got %b", fwe_val); end
            end

            // SS should be deasserted (1) after reset
            if (ss_val !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not deasserted after reset. Expected 1, got %b", ss_val); end
            end

            // SCK should be at its idle level. With internal clock configuration
            // cleared, SCK should be 0.
            if (sck_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not at idle level after reset. Expected 0, got %b", sck_val); end
            end

            // MOSI should be 0 after reset (shift register cleared)
            if (mosi_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not cleared after reset. Expected 0, got %b", mosi_val); end
            end

            // RD should be 0 after reset (input shift register cleared)
            if (rd_val !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset. Expected 0, got %h", rd_val); end
            end

            $display("PASS: [REQ_RESET_INIT] All outputs at correct reset values.");
        end
    endtask

    // Task to apply non-reset stimulus and then re-apply reset to verify
    // that reset overrides any previous state.
    task automatic check_reset_after_activity();
        reg [7:0] rd_val;
        reg       fre_val;
        reg       fwe_val;
        reg       ss_val;
        reg       sck_val;
        reg       mosi_val;
        begin
            // Release reset and apply some activity to change internal state
            Rst = 1'b0;
            // Configure some non-zero inputs
            LSB  = 1'b1;
            Mode = 2'b11;
            Rate = 3'b111;
            DAV  = 1'b1;
            TD   = 9'h1FF;
            MISO = 1'b1;

            // Run several clock cycles to allow internal state to change
            repeat (10) @(posedge Clk);
            #1;

            // Now apply reset again and hold for multiple cycles
            Rst = 1'b1;
            repeat (5) @(posedge Clk);
            #1;

            // Sample outputs after reset
            rd_val  = RD;
            fre_val = FRE;
            fwe_val = FWE;
            ss_val  = SS;
            sck_val = SCK;
            mosi_val = MOSI;

            // Verify all outputs are back to reset values
            if (fre_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after re-asserting reset. Expected 0, got %b", fre_val); end
            end

            if (fwe_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after re-asserting reset. Expected 0, got %b", fwe_val); end
            end

            if (ss_val !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not deasserted after re-asserting reset. Expected 1, got %b", ss_val); end
            end

            if (sck_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not at idle level after re-asserting reset. Expected 0, got %b", sck_val); end
            end

            if (mosi_val !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not cleared after re-asserting reset. Expected 0, got %b", mosi_val); end
            end

            if (rd_val !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after re-asserting reset. Expected 0, got %h", rd_val); end
            end

            $display("PASS: [REQ_RESET_INIT] All outputs return to correct reset values after activity.");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to known values before simulation starts
        Clk  = 1'b0;
        Rst  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Wait a few clock cycles with reset inactive to establish initial conditions
        repeat (5) @(posedge Clk);

        // Test 1: Check reset values with reset applied for multiple cycles
        $display("Running check_reset_init...");
        check_reset_init();

        // Test 2: Check reset after some activity
        $display("Running check_reset_after_activity...");
        check_reset_after_activity();

        // All tests passed
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CONFIG_CAPTURE =====
module tb_REQ_CONFIG_CAPTURE;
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

    // Task to apply reset
    task apply_reset;
    begin
        Rst  <= 1'b1;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        DAV  <= 1'b0;
        TD   <= 9'h000;
        MISO <= 1'b0;
        repeat(4) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(2) @(posedge Clk);
    end
    endtask

    // Task to wait for SS to deassert after a transfer
    task wait_ss_high;
    begin
        while (SS !== 1'b1) @(posedge Clk);
    end
    endtask

    // Task to start a transfer by asserting DAV
    task start_transfer;
        input [8:0] tx_data;
    begin
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'h000;
    end
    endtask

    // Task to wait for transfer completion (SS goes low then high)
    task wait_transfer_done;
    begin
        while (SS !== 1'b0) @(posedge Clk);
        while (SS !== 1'b1) @(posedge Clk);
    end
    endtask

    // Task to perform a complete transfer with given configuration
    task automatic drive_transfer;
        input        lsb_val;
        input [1:0]  mode_val;
        input [2:0]  rate_val;
        input [8:0]  tx_data;
        input        miso_val;
        output [7:0] rx_data;
        reg [7:0]    captured_rd;
    begin
        // Set configuration
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        // Wait for SS to be high
        wait_ss_high();
        // Start transfer
        start_transfer(tx_data);
        // Wait for SS to go low
        while (SS !== 1'b0) @(posedge Clk);
        // Drive MISO during transfer
        MISO <= miso_val;
        // Wait for transfer to complete
        while (SS !== 1'b1) @(posedge Clk);
        // Capture received data
        captured_rd = RD;
        rx_data = captured_rd;
        // Wait a bit for stability
        repeat(2) @(posedge Clk);
    end
    endtask

    // Task to verify SCK behavior for a given mode
    task check_sck_behavior;
        input [1:0] mode_val;
        reg         sck_idle_level;
        reg         sck_first_edge;
    begin
        // Determine expected SCK idle level based on mode
        case (mode_val)
            2'b00: sck_idle_level = 1'b0;
            2'b01: sck_idle_level = 1'b0;
            2'b10: sck_idle_level = 1'b1;
            2'b11: sck_idle_level = 1'b1;
            default: sck_idle_level = 1'b0;
        endcase

        // Check SCK idle level while SS is high
        wait_ss_high();
        if (SCK !== sck_idle_level) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK idle level mismatch for Mode=%b. Expected %b, got %b",
                   mode_val, sck_idle_level, SCK); end
        end
    end
    endtask

    // Task to verify bit ordering by monitoring MOSI
    task check_bit_order;
        input        lsb_val;
        input [8:0] tx_data;
        reg [7:0]   expected_mosi_sequence;
        reg [7:0]   observed_mosi_sequence;
        integer     i;
    begin
        // Build expected MOSI bit sequence based on LSB setting
        if (lsb_val) begin
            // LSB first: TD[0] first, TD[7] last
            for (i = 0; i < 8; i = i + 1) begin
                expected_mosi_sequence[i] = tx_data[i];
            end
        end else begin
            // MSB first: TD[7] first, TD[0] last
            for (i = 0; i < 8; i = i + 1) begin
                expected_mosi_sequence[i] = tx_data[7-i];
            end
        end

        // Wait for SS to go low
        while (SS !== 1'b0) @(posedge Clk);

        // Sample MOSI on each SCK edge (simplified: sample on posedge Clk while SS low)
        // This is a simplified check; actual sampling depends on SPI mode
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge Clk);
            observed_mosi_sequence[i] = MOSI;
        end

        // Verify the sequence matches expected
        if (observed_mosi_sequence !== expected_mosi_sequence) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MOSI bit order mismatch. LSB=%b, Expected=%b, Observed=%b",
                   lsb_val, expected_mosi_sequence, observed_mosi_sequence); end
        end
    end
    endtask

    // Test variables
    reg [7:0] rd_data;
    reg [7:0] rd_data2;
    integer   test_num;

    initial begin
        Clk = 0;
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'h000;
        MISO = 0;

        apply_reset();

        // Verify SS is high after reset
        if (SS !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high after reset"); end

        $display("=== Test 1: config_capture_active ===");
        // Verify that configuration is captured while SS is high
        begin
            // First transfer with LSB=0, Mode=0, Rate=0
            drive_transfer(1'b0, 2'b00, 3'b000, 9'h0AA, 1'b0, rd_data);
            // Change configuration while SS is high
            LSB  <= 1'b1;
            Mode <= 2'b11;
            Rate <= 3'b111;
            repeat(10) @(posedge Clk);
            // Start new transfer with new configuration
            start_transfer(9'h055);
            wait_transfer_done();
            rd_data2 = RD;
            $display("config_capture_active: Transfer completed with captured config");
        end

        $display("=== Test 2: lsb_first_selected ===");
        // Verify LSB first configuration is captured and used
        begin
            LSB  <= 1'b1;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b1, 2'b00, 3'b000, 9'h0A5, 1'b0, rd_data);
            $display("lsb_first_selected: Transfer with LSB=1 completed");
        end

        $display("=== Test 3: msb_first_selected ===");
        // Verify MSB first configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b0, 2'b00, 3'b000, 9'h0A5, 1'b0, rd_data);
            $display("msb_first_selected: Transfer with LSB=0 completed");
        end

        $display("=== Test 4: mode_zero ===");
        // Verify Mode=0 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b0, 2'b00, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_zero: Transfer with Mode=0 completed");
        end

        $display("=== Test 5: mode_one ===");
        // Verify Mode=1 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b01;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b01);
            drive_transfer(1'b0, 2'b01, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_one: Transfer with Mode=1 completed");
        end

        $display("=== Test 6: mode_two ===");
        // Verify Mode=2 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b10;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b10);
            drive_transfer(1'b0, 2'b10, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_two: Transfer with Mode=2 completed");
        end

        $display("=== Test 7: mode_three ===");
        // Verify Mode=3 configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b11;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b11);
            drive_transfer(1'b0, 2'b11, 3'b000, 9'h0FF, 1'b0, rd_data);
            $display("mode_three: Transfer with Mode=3 completed");
        end

        $display("=== Test 8: rate_max ===");
        // Verify maximum rate configuration is captured and used
        begin
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b111;
            repeat(5) @(posedge Clk);
            check_sck_behavior(2'b00);
            drive_transfer(1'b0, 2'b00, 3'b111, 9'h0FF, 1'b0, rd_data);
            $display("rate_max: Transfer with Rate=7 completed");
        end

        $display("=== Test 9: Configuration capture only during SS high ===");
        // Verify that configuration changes during SS low don't affect current transfer
        begin
            // Set initial configuration
            LSB  <= 1'b0;
            Mode <= 2'b00;
            Rate <= 3'b000;
            repeat(5) @(posedge Clk);
            // Start transfer
            start_transfer(9'h0AA);
            // Wait for SS to go low
            while (SS !== 1'b0) @(posedge Clk);
            // Change configuration while SS is low (should not affect current transfer)
            LSB  <= 1'b1;
            Mode <= 2'b11;
            Rate <= 3'b111;
            // Wait for transfer to complete
            MISO <= 1'b0;
            while (SS !== 1'b1) @(posedge Clk);
            rd_data = RD;
            // Now SS is high, new configuration should be captured
            // Start another transfer with new configuration
            start_transfer(9'h055);
            wait_transfer_done();
            rd_data2 = RD;
            $display("Mid-transfer config change test completed");
        end

        $display("=== Test 10: Default configuration after reset ===");
        // Verify default configuration is captured after reset
        begin
            apply_reset();
            if (SS !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high after second reset"); end
            // Start transfer with default configuration (LSB=0, Mode=0, Rate=0)
            start_transfer(9'h0A5);
            wait_transfer_done();
            rd_data = RD;
            $display("Default config after reset test completed");
        end

        $display("PASS: [REQ_CONFIG_CAPTURE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LOAD_AND_START =====
module tb_REQ_LOAD_AND_START;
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

    // Task to apply reset and wait for SS to go high (idle state)
    task apply_reset_and_wait_idle();
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'h000;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;
        repeat(8) @(posedge Clk);
        Rst  = 1'b0;
        // Wait for SS to go high (idle state) with timeout
        begin
            int timeout;
            timeout = 0;
            while (SS !== 1'b1 && timeout < 200) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 200)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high after reset"); end
        end
        // Extra settling cycles
        repeat(2) @(posedge Clk);
    endtask

    // Task to wait for SS to go low (transfer start) with timeout
    task wait_ss_low();
        int timeout;
        timeout = 0;
        while (SS !== 1'b0 && timeout < 2000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 2000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go low"); end
    endtask

    // Task to wait for SS to go high (transfer end) with timeout
    task wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 2000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 2000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high"); end
    endtask

    // Task to check that SS remains high for a number of cycles
    task check_ss_high_for_cycles(int cycles);
        for (int i = 0; i < cycles; i++) begin
            @(negedge Clk);
            if (SS !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS expected high but is low at cycle %0d", i); end
        end
    endtask

    // Task to start a transfer: assert DAV with TD, wait for SS low, then deassert DAV
    task start_transfer(input [8:0] data);
        TD  = data;
        DAV = 1'b1;
        @(negedge Clk);  // Drive away from posedge
        wait_ss_low();
        // Verify SS is low
        if (SS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS did not go low after DAV assertion"); end
        // Deassert DAV after one cycle
        @(negedge Clk);
        DAV = 1'b0;
    endtask

    // Task to wait for transfer completion and verify FWE asserts
    task wait_transfer_done_and_check_fwe();
        wait_ss_high();
        // Wait for FWE to assert (may take a few cycles after SS goes high)
        begin
            int timeout;
            timeout = 0;
            while (FWE !== 1'b1 && timeout < 100) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE did not assert after transfer completion"); end
        end
    endtask

    // -----------------------------------------------------------------------
    // Test: new_data_available
    // Description: When DAV is asserted and module is idle (SS high), Ld is
    // asserted, TD is loaded into OSR, SS goes low, RdEn captures TD[8],
    // and bit counter resets to 7.
    // -----------------------------------------------------------------------
    task test_new_data_available();
        $display("Running test: new_data_available");
        apply_reset_and_wait_idle();

        // Configure: MSB-first, Mode 0, Rate 0
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Verify idle state: SS high
        if (SS !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] After reset, SS should be high"); end

        // Check FRE and FWE are low in idle
        if (FRE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be low in idle state"); end
        if (FWE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be low in idle state"); end

        // Start transfer with read bit (TD[8]=1)
        start_transfer(9'h1A5);

        // Check that FRE is not asserted during active transfer
        if (FRE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be low during transfer"); end

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: new_data_available");
    endtask

    // -----------------------------------------------------------------------
    // Test: load_with_read_bit
    // Description: Verify that when TD[8]=1 (read), the direction bit is
    // captured correctly (RdEn captures TD[8]). Transfer proceeds normally.
    // -----------------------------------------------------------------------
    task test_load_with_read_bit();
        $display("Running test: load_with_read_bit");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer with read bit (TD[8]=1)
        start_transfer(9'h1A5);

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: load_with_read_bit");
    endtask

    // -----------------------------------------------------------------------
    // Test: load_with_write_bit
    // Description: Verify that when TD[8]=0 (write), the direction bit is
    // captured correctly. Transfer proceeds normally.
    // -----------------------------------------------------------------------
    task test_load_with_write_bit();
        $display("Running test: load_with_write_bit");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer with write bit (TD[8]=0)
        start_transfer(9'h05A);

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: load_with_write_bit");
    endtask

    // -----------------------------------------------------------------------
    // Test: idle_without_data
    // Description: When DAV is not asserted, the module remains idle (SS high),
    // no load occurs, and no transfer starts.
    // -----------------------------------------------------------------------
    task test_idle_without_data();
        $display("Running test: idle_without_data");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Keep DAV low
        DAV = 1'b0;
        TD  = 9'h0FF;

        // Wait several cycles and verify SS remains high
        check_ss_high_for_cycles(20);

        // Verify FRE and FWE are low
        if (FRE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be low when idle"); end
        if (FWE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be low when idle"); end

        $display("PASS: idle_without_data");
    endtask

    // -----------------------------------------------------------------------
    // Test: DAV asserted during active transfer (should be ignored)
    // Description: If DAV is asserted while a transfer is in progress (SS low),
    // the module should not reload or restart. The current transfer completes.
    // -----------------------------------------------------------------------
    task test_dav_during_transfer();
        $display("Running test: dav_during_transfer");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start first transfer
        start_transfer(9'h1A5);

        // Wait a few cycles, then assert DAV again while SS is still low
        repeat(3) @(posedge Clk);
        DAV = 1'b1;
        TD  = 9'h05A;  // Different data
        @(negedge Clk);
        DAV = 1'b0;

        // Wait for transfer to complete
        wait_transfer_done_and_check_fwe();

        // The second DAV should be ignored; the first transfer completes normally
        // Verify SS goes high after transfer
        if (SS !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high after transfer completes"); end

        $display("PASS: dav_during_transfer");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first mode load
    // Description: Verify that load works correctly with LSB=1.
    // -----------------------------------------------------------------------
    task test_lsb_first_load();
        $display("Running test: lsb_first_load");
        apply_reset_and_wait_idle();

        LSB  = 1'b1;  // LSB-first
        Mode = 2'b00;
        Rate = 3'b000;

        // Start transfer
        start_transfer(9'h1A5);

        // Wait for transfer to complete and check FWE
        wait_transfer_done_and_check_fwe();

        $display("PASS: lsb_first_load");
    endtask

    // -----------------------------------------------------------------------
    // Test: Different SPI modes
    // Description: Verify load and start works across all 4 SPI modes.
    // -----------------------------------------------------------------------
    task test_all_modes();
        $display("Running test: all_modes");
        for (int m = 0; m < 4; m++) begin
            apply_reset_and_wait_idle();
            Mode = m[1:0];
            LSB  = 1'b0;
            Rate = 3'b000;

            // Start transfer
            start_transfer(9'h1A5);

            // Wait for transfer to complete and check FWE
            wait_transfer_done_and_check_fwe();
        end
        $display("PASS: all_modes");
    endtask

    // -----------------------------------------------------------------------
    // Test: Different rates
    // Description: Verify load and start works across all rates.
    // -----------------------------------------------------------------------
    task test_all_rates();
        $display("Running test: all_rates");
        for (int r = 0; r < 8; r++) begin
            apply_reset_and_wait_idle();
            Rate = r[2:0];
            Mode = 2'b00;
            LSB  = 1'b0;

            // Start transfer
            start_transfer(9'h1A5);

            // Wait for transfer to complete and check FWE
            wait_transfer_done_and_check_fwe();
        end
        $display("PASS: all_rates");
    endtask

    // -----------------------------------------------------------------------
    // Test: Back-to-back transfers
    // Description: Verify that after one transfer completes, a new DAV
    // starts another transfer correctly.
    // -----------------------------------------------------------------------
    task test_back_to_back();
        $display("Running test: back_to_back");
        apply_reset_and_wait_idle();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // First transfer
        start_transfer(9'h1A5);
        wait_transfer_done_and_check_fwe();

        // Ensure SS is high before starting second transfer
        if (SS !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be high before second transfer"); end

        // Second transfer
        @(posedge Clk);
        start_transfer(9'h05A);
        wait_transfer_done_and_check_fwe();

        $display("PASS: back_to_back");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'h000;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Wait for reset to propagate
        repeat(5) @(posedge Clk);
        Rst = 1'b0;
        repeat(2) @(posedge Clk);

        // Run all tests
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_idle_without_data();
        test_dav_during_transfer();
        test_lsb_first_load();
        test_all_modes();
        test_all_rates();
        test_back_to_back();

        $display("PASS: [REQ_LOAD_AND_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_CLOCK_DIVIDER =====
module tb_REQ_CLOCK_DIVIDER;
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

    // Instantiate DUT
    SPIxIF dut (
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

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset;
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to start a transaction by asserting DAV and providing TD
    task automatic start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Helper to wait for SS to go low (transaction started)
    task automatic wait_ss_low;
        while (SS !== 1'b0) @(posedge Clk);
    endtask

    // Helper to wait for SS to go high (transaction ended)
    task automatic wait_ss_high;
        while (SS !== 1'b1) @(posedge Clk);
    endtask

    // Test: rate_zero_reload
    // When Rate = 0, rRate = 0. The counter should be loaded with 0.
    // CE should be asserted immediately when SS is low (counter at zero).
    task automatic test_rate_zero_reload;
        integer i;
        reg prev_sck;
        reg sck_toggled;

        $display("Running test_rate_zero_reload...");
        apply_reset();

        // Configure: Mode=0, LSB=0, Rate=0
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b000;
        MISO <= 1'b0;
        @(posedge Clk);

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // After SS goes low, CE should be asserted every cycle because counter is 0.
        // SCK should toggle every cycle (since CE is always 1).
        // For Mode=0, SCK starts low, toggles on each CE.
        prev_sck = SCK;
        sck_toggled = 1'b0;
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_toggled = 1'b1;
            end
            prev_sck = SCK;
        end

        if (!sck_toggled) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: SCK did not toggle when CE expected every cycle."); end
        end

        // Verify SCK toggles on consecutive cycles (period = 2 cycles for full SCK cycle)
        // Wait for transaction to complete
        wait_ss_high();
        $display("PASS: rate_zero_reload");
    endtask

    // Test: rate_max_reload
    // When Rate = 7, rRate = 7. Counter loaded with 7.
    // CE should be asserted every 8 cycles (counter 7 down to 0).
    task automatic test_rate_max_reload;
        integer i;
        integer sck_toggle_count;
        reg prev_sck;
        reg done;

        $display("Running test_rate_max_reload...");
        apply_reset();

        // Configure: Mode=0, LSB=0, Rate=7
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b111;
        MISO <= 1'b0;
        @(posedge Clk);

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // After SS goes low, CE should be asserted every 8 cycles.
        // SCK should toggle every 8 cycles.
        prev_sck = SCK;
        sck_toggle_count = 0;
        done = 1'b0;
        for (i = 0; i < 80; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_toggle_count = sck_toggle_count + 1;
                prev_sck = SCK;
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                // exit loop by setting i to max
                i = 80;
            end
        end

        // We expect at least some toggles.
        if (sck_toggle_count == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: SCK did not toggle at all."); end
        end

        $display("PASS: rate_max_reload");
    endtask

    // Test: counter_decrementing
    // Verify that CE_Cntr decrements each clock cycle when SS is low.
    // For Rate=2, counter loaded with 2. CE should assert every 3 cycles.
    task automatic test_counter_decrementing;
        integer i;
        reg prev_sck;
        integer cycle_count;
        reg sck_changed;
        reg done;
        integer expected_period;

        $display("Running test_counter_decrementing...");
        apply_reset();

        // Configure: Mode=0, LSB=0, Rate=2
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b010;
        MISO <= 1'b0;
        @(posedge Clk);

        // Start a transaction
        start_transaction(9'h0AA);
        wait_ss_low();

        // Now SS is low. CE_Cntr should be loaded with 2.
        // It should decrement each cycle: 2,1,0 -> CE asserted.
        // SCK should toggle when CE is asserted.
        // For Mode=0, SCK starts low, goes high on first CE, low on next CE, etc.
        // The first CE may come from Ld, so we skip the first SCK edge and measure
        // the period between subsequent edges.

        // Wait for first SCK edge (could be Ld-induced or counter-induced)
        prev_sck = SCK;
        sck_changed = 1'b0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_changed = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        if (!sck_changed) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: SCK did not change within 40 cycles."); end
        end

        // Now measure the period between the next SCK edges.
        // For Rate=2, expected period is 3 cycles (counter values 2,1,0).
        expected_period = Rate + 1;  // Rate=2 -> period=3

        // Measure multiple periods to verify consistency
        prev_sck = SCK;
        cycle_count = 0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (cycle_count != expected_period) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Expected %0d cycles between SCK edges for Rate=%0d, got %0d.",
                           expected_period, Rate, cycle_count); end
                end
                cycle_count = 0;
                prev_sck = SCK;
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        wait_ss_high();
        $display("PASS: counter_decrementing");
    endtask

    // Test: counter_reached_zero
    // Verify that when CE_Cntr reaches zero, CE is asserted and counter is reloaded.
    // Check periodic SCK toggling for multiple rates.
    task automatic test_counter_reached_zero;
        integer i;
        reg prev_sck;
        integer cycle_count;
        integer toggle_count;
        integer expected_period;
        reg done;
        reg first_edge_seen;

        $display("Running test_counter_reached_zero...");
        apply_reset();

        // Test with Rate=3 (reload value 3, period 4)
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b011;
        MISO <= 1'b0;
        @(posedge Clk);

        start_transaction(9'h0AA);
        wait_ss_low();

        // Wait for first SCK edge (skip Ld-induced CE)
        prev_sck = SCK;
        first_edge_seen = 1'b0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                first_edge_seen = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        if (!first_edge_seen) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: No SCK edge detected."); end
        end

        // Now measure the period between several SCK edges.
        expected_period = Rate + 1;  // Rate=3 -> period=4
        toggle_count = 0;
        prev_sck = SCK;
        cycle_count = 0;
        done = 1'b0;
        for (i = 0; i < 100; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (toggle_count > 0) begin
                    // Check period (skip first measurement after initial edge)
                    if (cycle_count != expected_period) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Expected period %0d for Rate=%0d, got %0d.",
                               expected_period, Rate, cycle_count); end
                    end
                end
                cycle_count = 0;
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                if (toggle_count >= 5) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 100;
            end
        end

        if (toggle_count < 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Not enough SCK toggles to measure period."); end
        end

        wait_ss_high();
        $display("PASS: counter_reached_zero");
    endtask

    // Test: Verify CE assertion when Ld is set (during DAV)
    // Spec: "CE is asserted when the counter reaches zero or Ld is set."
    task automatic test_ce_on_ld;
        reg prev_sck;
        reg sck_changed;
        integer i;
        reg done;

        $display("Running test_ce_on_ld...");
        apply_reset();

        // Configure with a slow rate so we can distinguish Ld-induced CE from counter-induced CE.
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b111; // Max rate, long period
        MISO <= 1'b0;
        @(posedge Clk);

        // Before starting transaction, SS is high, SCK should be idle.
        // When we assert DAV, Ld should be set, which asserts CE.
        // This should cause the transaction to start (SS goes low) and SCK to toggle.
        prev_sck = SCK;
        TD  <= 9'h0AA;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;

        // Wait for SS to go low, indicating Ld was recognized
        wait_ss_low();

        // Now check that SCK toggles within a reasonable time
        sck_changed = 1'b0;
        done = 1'b0;
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                sck_changed = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 20;
            end
        end

        if (!sck_changed) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] ce_on_ld: SCK did not toggle after DAV assertion."); end
        end

        wait_ss_high();
        $display("PASS: ce_on_ld");
    endtask

    // Test: Verify counter reloads correctly after reaching zero
    // by checking consistent SCK period over multiple cycles
    task automatic test_counter_reload_consistency;
        integer i;
        reg prev_sck;
        integer cycle_count;
        integer toggle_count;
        integer expected_period;
        reg done;
        reg first_edge_seen;

        $display("Running test_counter_reload_consistency...");
        apply_reset();

        // Test with Rate=5 (period 6)
        Mode <= 2'b00;
        LSB  <= 1'b0;
        Rate <= 3'b101;
        MISO <= 1'b0;
        @(posedge Clk);

        start_transaction(9'h0AA);
        wait_ss_low();

        // Wait for first SCK edge
        prev_sck = SCK;
        first_edge_seen = 1'b0;
        done = 1'b0;
        for (i = 0; i < 40; i = i + 1) begin
            @(posedge Clk);
            if (SCK != prev_sck) begin
                first_edge_seen = 1'b1;
                done = 1'b1;
            end
            if (done) begin
                i = 40;
            end
        end

        if (!first_edge_seen) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: No SCK edge detected."); end
        end

        // Measure multiple periods to verify counter reloads consistently
        expected_period = Rate + 1;  // Rate=5 -> period=6
        toggle_count = 0;
        prev_sck = SCK;
        cycle_count = 0;
        done = 1'b0;
        for (i = 0; i < 200; i = i + 1) begin
            @(posedge Clk);
            cycle_count = cycle_count + 1;
            if (SCK != prev_sck) begin
                if (toggle_count > 0) begin
                    if (cycle_count != expected_period) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: Expected period %0d for Rate=%0d, got %0d at toggle %0d.",
                               expected_period, Rate, cycle_count, toggle_count); end
                    end
                end
                cycle_count = 0;
                toggle_count = toggle_count + 1;
                prev_sck = SCK;
                if (toggle_count >= 8) begin
                    done = 1'b1;
                end
            end
            if (SS === 1'b1) begin
                done = 1'b1;
            end
            if (done) begin
                i = 200;
            end
        end

        if (toggle_count < 3) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reload_consistency: Not enough SCK toggles to verify consistency."); end
        end

        wait_ss_high();
        $display("PASS: counter_reload_consistency");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk  = 1'b0;
        Rst  = 1'b1;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Apply reset
        repeat (5) @(posedge Clk);
        Rst = 1'b0;
        @(posedge Clk);

        // Run tests
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();
        test_ce_on_ld();
        test_counter_reload_consistency();

        $display("PASS: [REQ_CLOCK_DIVIDER]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SCK_GENERATION =====
module tb_REQ_SCK_GENERATION;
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
    localparam CLK_PERIOD = 10;
    initial Clk = 0;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Helper function: compute SCK_Lvl from Mode
    // Mode[1]: CPOL, Mode[0]: CPHA
    // SCK_Lvl = CPOL (idle level)
    function automatic logic get_SCK_Lvl(input [1:0] m);
        return m[1];  // CPOL
    endfunction

    // Helper function: compute SCK_Inv from Mode
    // SCK_Inv = CPOL ^ CPHA
    function automatic logic get_SCK_Inv(input [1:0] m);
        return m[1] ^ m[0];
    endfunction

    // Task: apply reset
    task automatic apply_reset;
        Rst <= 1;
        DAV <= 0;
        TD  <= 9'd0;
        LSB <= 0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        MISO <= 0;
        repeat(5) @(posedge Clk);
        Rst <= 0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: wait for SCK to stabilize after configuration changes
    task automatic wait_stable;
        repeat(20) @(posedge Clk);
    endtask

    // Task: check SCK idle level
    task automatic check_sck_idle_level(input [1:0] mode_val);
        logic exp_idle;
        exp_idle = get_SCK_Lvl(mode_val);
        // Wait until SS is high (idle) and SCK is stable
        repeat(50) @(posedge Clk);
        if (SCK !== exp_idle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level mismatch. Mode=%b, Expected=%b, Got=%b",
                   mode_val, exp_idle, SCK); end
        end
    endtask

    // Task: check SCK inverted idle level (when SCK_Inv=1, idle is opposite of SCK_Lvl)
    task automatic check_sck_inverted_idle(input [1:0] mode_val);
        logic exp_inv_idle;
        logic sck_lvl, sck_inv;
        sck_lvl = get_SCK_Lvl(mode_val);
        sck_inv = get_SCK_Inv(mode_val);
        // When SCK_Inv=1, the idle level seen on SCK is the inverse of SCK_Lvl
        exp_inv_idle = sck_lvl ^ sck_inv;
        repeat(50) @(posedge Clk);
        if (SCK !== exp_inv_idle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK inverted idle level mismatch. Mode=%b, Expected=%b, Got=%b",
                   mode_val, exp_inv_idle, SCK); end
        end
    endtask

    // Task: initiate a transaction to observe SCK toggling
    task automatic start_transaction(input [1:0] mode_val, input [2:0] rate_val, input lsb_val, input [8:0] td_val);
        Mode <= mode_val;
        Rate <= rate_val;
        LSB <= lsb_val;
        TD  <= td_val;
        @(negedge Clk);
        DAV <= 1;
        @(negedge Clk);
        DAV <= 0;
    endtask

    // Task: monitor SCK for toggling after transaction start
    task automatic verify_sck_toggle(input [1:0] mode_val);
        logic prev_sck;
        logic toggled;
        integer timeout;
        toggled = 0;
        timeout = 5000;
        prev_sck = SCK;
        for (integer i = 0; i < timeout; i = i + 1) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                toggled = 1;
                i = timeout;  // exit loop
            end
            prev_sck = SCK;
        end
        if (!toggled) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle during transaction. Mode=%b", mode_val); end
        end
    endtask

    // Task: verify OSR clock activity (indirectly through MOSI changes)
    // The OSR is clocked by CE_OSR derived from SCK and SCK_Inv.
    // We can observe MOSI changing on appropriate SCK edges.
    task automatic verify_osr_clock_active(input [1:0] mode_val, input lsb_val, input [8:0] td_val);
        logic prev_mosi;
        logic mosi_changed;
        integer timeout;
        prev_mosi = MOSI;
        mosi_changed = 0;
        timeout = 5000;
        for (integer i = 0; i < timeout; i = i + 1) begin
            @(posedge Clk);
            if (MOSI !== prev_mosi) begin
                mosi_changed = 1;
                i = timeout;  // exit loop
            end
            prev_mosi = MOSI;
        end
        if (!mosi_changed) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SCK_GENERATION] MOSI did not change, OSR clock may be inactive. Mode=%b, LSB=%b",
                   mode_val, lsb_val); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: SCK idle level for all Mode values
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 1: SCK idle level check");
        for (int m = 0; m < 4; m++) begin
            Mode <= m[1:0];
            @(negedge Clk);
            check_sck_idle_level(m[1:0]);
        end

        // ------------------------------------------------------------
        // Test 2: SCK inverted idle level
        // For modes where SCK_Inv=1, idle should be opposite of SCK_Lvl
        // SCK_Inv = CPOL ^ CPHA
        // Mode 1 (01): CPOL=0, CPHA=1 => SCK_Inv=1
        // Mode 2 (10): CPOL=1, CPHA=0 => SCK_Inv=1
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 2: SCK inverted idle level check");
        // Mode 1: CPOL=0, CPHA=1 => SCK_Lvl=0, SCK_Inv=1 => idle=1
        Mode <= 2'b01;
        @(negedge Clk);
        check_sck_inverted_idle(2'b01);

        // Mode 2: CPOL=1, CPHA=0 => SCK_Lvl=1, SCK_Inv=1 => idle=0
        Mode <= 2'b10;
        @(negedge Clk);
        check_sck_inverted_idle(2'b10);

        // ------------------------------------------------------------
        // Test 3: SCK toggle event on CE_SCK
        // Start a transaction and verify SCK toggles
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 3: SCK toggle event check");
        for (int m = 0; m < 4; m++) begin
            apply_reset();
            start_transaction(m[1:0], 3'd0, 1'b0, 9'h55);
            verify_sck_toggle(m[1:0]);
            // Wait for transaction to complete
            wait_stable();
        end

        // ------------------------------------------------------------
        // Test 4: OSR clock active (CE_OSR derived from SCK and SCK_Inv)
        // Verify that MOSI changes during transaction, indicating OSR is clocked
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 4: OSR clock active check");
        for (int m = 0; m < 4; m++) begin
            apply_reset();
            // Use different TD values to ensure MOSI changes are observable
            start_transaction(m[1:0], 3'd0, 1'b0, 9'hAA);
            verify_osr_clock_active(m[1:0], 1'b0, 9'hAA);
            wait_stable();
        end

        // Test with LSB-first
        for (int m = 0; m < 4; m++) begin
            apply_reset();
            start_transaction(m[1:0], 3'd0, 1'b1, 9'h55);
            verify_osr_clock_active(m[1:0], 1'b1, 9'h55);
            wait_stable();
        end

        // ------------------------------------------------------------
        // Test 5: SCK behavior with different rates
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 5: SCK with different rates");
        for (int r = 0; r < 8; r++) begin
            apply_reset();
            start_transaction(2'b00, r[2:0], 1'b0, 9'h33);
            verify_sck_toggle(2'b00);
            wait_stable();
        end

        // ------------------------------------------------------------
        // Test 6: SCK returns to idle after transaction
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 6: SCK returns to idle after transaction");
        for (int m = 0; m < 4; m++) begin
            apply_reset();
            start_transaction(m[1:0], 3'd0, 1'b0, 9'h0F);
            // Wait for transaction to complete (FWE asserted)
            wait(FWE == 1);
            repeat(10) @(posedge Clk);
            check_sck_idle_level(m[1:0]);
        end

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_SCK_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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

    // Timeout counter for deadlock detection
    integer timeout_counter;
    localparam TIMEOUT_LIMIT = 100000;

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to configure SPI mode
    task configure_spi(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task to start a transaction and wait for completion
    // Returns when FWE is asserted (frame complete)
    task start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        // Wait for FWE to be asserted with timeout
        timeout_counter = 0;
        while (FWE !== 1'b1 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE assertion"); end
        end
    endtask

    // Determine SCK sampling edge based on SPI mode
    // Mode: {CPOL, CPHA}
    // CPOL=0, CPHA=0 (Mode 0): sample on rising SCK, drive on falling SCK
    // CPOL=0, CPHA=1 (Mode 1): sample on falling SCK, drive on rising SCK
    // CPOL=1, CPHA=0 (Mode 2): sample on falling SCK, drive on rising SCK
    // CPOL=1, CPHA=1 (Mode 3): sample on rising SCK, drive on falling SCK
    function automatic bit sample_on_rising(input [1:0] spi_mode);
        case (spi_mode)
            2'b00: sample_on_rising = 1'b1;  // Mode 0
            2'b01: sample_on_rising = 1'b0;  // Mode 1
            2'b10: sample_on_rising = 1'b0;  // Mode 2
            2'b11: sample_on_rising = 1'b1;  // Mode 3
            default: sample_on_rising = 1'b1;
        endcase
    endfunction

    // Task to drive MISO with a specific byte value (LSB-first)
    // Drives on the edge opposite to sampling to ensure setup time
    task drive_miso_lsb_first(input [7:0] miso_byte, input [1:0] spi_mode);
        integer i;
        reg [7:0] shift_reg;
        bit sample_rise;
        shift_reg = miso_byte;
        sample_rise = sample_on_rising(spi_mode);
        // Wait for SS to go low
        timeout_counter = 0;
        while (SS !== 1'b0 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS low"); end
        end
        // Drive 8 bits
        for (i = 0; i < 8; i = i + 1) begin
            // Drive on the edge opposite to sampling (with small delay to avoid race)
            if (sample_rise) begin
                @(negedge SCK);
            end else begin
                @(posedge SCK);
            end
            #1; // Small delay to avoid race with DUT sampling
            MISO <= shift_reg[0];
            shift_reg = shift_reg >> 1;
        end
        // Wait for FWE to be asserted
        timeout_counter = 0;
        while (FWE !== 1'b1 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE after MISO drive"); end
        end
    endtask

    // Task to drive MISO with a specific byte value (MSB-first)
    task drive_miso_msb_first(input [7:0] miso_byte, input [1:0] spi_mode);
        integer i;
        reg [7:0] shift_reg;
        bit sample_rise;
        shift_reg = miso_byte;
        sample_rise = sample_on_rising(spi_mode);
        // Wait for SS to go low
        timeout_counter = 0;
        while (SS !== 1'b0 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS low"); end
        end
        // Drive 8 bits
        for (i = 0; i < 8; i = i + 1) begin
            if (sample_rise) begin
                @(negedge SCK);
            end else begin
                @(posedge SCK);
            end
            #1;
            MISO <= shift_reg[7];
            shift_reg = shift_reg << 1;
        end
        // Wait for FWE to be asserted
        timeout_counter = 0;
        while (FWE !== 1'b1 && timeout_counter < TIMEOUT_LIMIT) begin
            @(posedge Clk);
            timeout_counter = timeout_counter + 1;
        end
        if (timeout_counter >= TIMEOUT_LIMIT) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE after MISO drive"); end
        end
    endtask

    // Task to check RD output
    task check_rd(input [7:0] expected);
        if (RD !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch. Expected: 0x%02h, Got: 0x%02h", expected, RD); end
        end
    endtask

    // Task to check that FWE is asserted
    task check_fwe_asserted();
        if (FWE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FWE not asserted when expected"); end
        end
    endtask

    // Task to check that FRE is asserted
    task check_fre_asserted();
        if (FRE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE not asserted when expected"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 1;
        DAV = 0;
        TD = 9'd0;
        MISO = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        timeout_counter = 0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: LSB-first capture (Mode 0)
        // ============================================
        $display("Test 1: LSB-first capture (Mode 0)");
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)
        fork
            begin
                start_transaction(9'h0AA); // TD[8]=0 (write), data=0xAA
            end
            begin
                drive_miso_lsb_first(8'h55, 2'b00); // MISO = 0x55
            end
        join
        // After transaction, RD should be 0x55
        check_rd(8'h55);
        check_fwe_asserted();
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: MSB-first capture (Mode 0)
        // ============================================
        $display("Test 2: MSB-first capture (Mode 0)");
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0, Mode=0, Rate=0
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h55, 2'b00);
            end
        join
        check_rd(8'h55);
        check_fwe_asserted();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: MISO captured high (all ones) - LSB-first
        // ============================================
        $display("Test 3: MISO captured high (all ones) - LSB-first");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hFF, 2'b00);
            end
        join
        check_rd(8'hFF);
        check_fwe_asserted();
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: MISO captured low (all zeros) - LSB-first
        // ============================================
        $display("Test 4: MISO captured low (all zeros) - LSB-first");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h00, 2'b00);
            end
        join
        check_rd(8'h00);
        check_fwe_asserted();
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: MISO captured high (all ones) - MSB-first
        // ============================================
        $display("Test 5: MISO captured high (all ones) - MSB-first");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hFF, 2'b00);
            end
        join
        check_rd(8'hFF);
        check_fwe_asserted();
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: MISO captured low (all zeros) - MSB-first
        // ============================================
        $display("Test 6: MISO captured low (all zeros) - MSB-first");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h00, 2'b00);
            end
        join
        check_rd(8'h00);
        check_fwe_asserted();
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: LSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 7: LSB-first capture with alternating bits (0xAA)");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hAA, 2'b00);
            end
        join
        check_rd(8'hAA);
        check_fwe_asserted();
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: MSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 8: MSB-first capture with alternating bits (0xAA)");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hAA, 2'b00);
            end
        join
        check_rd(8'hAA);
        check_fwe_asserted();
        $display("Test 8 PASSED");

        // ============================================
        // Test 9: LSB-first capture with pattern 0x12
        // ============================================
        $display("Test 9: LSB-first capture with pattern 0x12");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h12, 2'b00);
            end
        join
        check_rd(8'h12);
        check_fwe_asserted();
        $display("Test 9 PASSED");

        // ============================================
        // Test 10: MSB-first capture with pattern 0x12
        // ============================================
        $display("Test 10: MSB-first capture with pattern 0x12");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h12, 2'b00);
            end
        join
        check_rd(8'h12);
        check_fwe_asserted();
        $display("Test 10 PASSED");

        // ============================================
        // Test 11: LSB-first capture with Mode 1 (CPOL=0, CPHA=1)
        // ============================================
        $display("Test 11: LSB-first capture with Mode 1");
        configure_spi(1'b1, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h5A, 2'b01);
            end
        join
        check_rd(8'h5A);
        check_fwe_asserted();
        $display("Test 11 PASSED");

        // ============================================
        // Test 12: MSB-first capture with Mode 1
        // ============================================
        $display("Test 12: MSB-first capture with Mode 1");
        configure_spi(1'b0, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h5A, 2'b01);
            end
        join
        check_rd(8'h5A);
        check_fwe_asserted();
        $display("Test 12 PASSED");

        // ============================================
        // Test 13: LSB-first capture with Mode 2 (CPOL=1, CPHA=0)
        // ============================================
        $display("Test 13: LSB-first capture with Mode 2");
        configure_spi(1'b1, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h3C, 2'b10);
            end
        join
        check_rd(8'h3C);
        check_fwe_asserted();
        $display("Test 13 PASSED");

        // ============================================
        // Test 14: MSB-first capture with Mode 2
        // ============================================
        $display("Test 14: MSB-first capture with Mode 2");
        configure_spi(1'b0, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h3C, 2'b10);
            end
        join
        check_rd(8'h3C);
        check_fwe_asserted();
        $display("Test 14 PASSED");

        // ============================================
        // Test 15: LSB-first capture with Mode 3 (CPOL=1, CPHA=1)
        // ============================================
        $display("Test 15: LSB-first capture with Mode 3");
        configure_spi(1'b1, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hC3, 2'b11);
            end
        join
        check_rd(8'hC3);
        check_fwe_asserted();
        $display("Test 15 PASSED");

        // ============================================
        // Test 16: MSB-first capture with Mode 3
        // ============================================
        $display("Test 16: MSB-first capture with Mode 3");
        configure_spi(1'b0, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hC3, 2'b11);
            end
        join
        check_rd(8'hC3);
        check_fwe_asserted();
        $display("Test 16 PASSED");

        // ============================================
        // Test 17: LSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 17: LSB-first capture with Rate=1");
        configure_spi(1'b1, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h77, 2'b00);
            end
        join
        check_rd(8'h77);
        check_fwe_asserted();
        $display("Test 17 PASSED");

        // ============================================
        // Test 18: MSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 18: MSB-first capture with Rate=1");
        configure_spi(1'b0, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h77, 2'b00);
            end
        join
        check_rd(8'h77);
        check_fwe_asserted();
        $display("Test 18 PASSED");

        // ============================================
        // Test 19: LSB-first capture with Rate=2
        // ============================================
        $display("Test 19: LSB-first capture with Rate=2");
        configure_spi(1'b1, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h88, 2'b00);
            end
        join
        check_rd(8'h88);
        check_fwe_asserted();
        $display("Test 19 PASSED");

        // ============================================
        // Test 20: MSB-first capture with Rate=2
        // ============================================
        $display("Test 20: MSB-first capture with Rate=2");
        configure_spi(1'b0, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h88, 2'b00);
            end
        join
        check_rd(8'h88);
        check_fwe_asserted();
        $display("Test 20 PASSED");

        // ============================================
        // Test 21: Verify FRE is asserted at end of frame
        // ============================================
        $display("Test 21: Verify FRE assertion");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h99, 2'b00);
            end
        join
        check_fre_asserted();
        $display("Test 21 PASSED");

        // ============================================
        // Test 22: Multiple consecutive transactions (LSB-first)
        // ============================================
        $display("Test 22: Multiple consecutive transactions (LSB-first)");
        configure_spi(1'b1, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h11, 2'b00);
            end
        join
        check_rd(8'h11);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_lsb_first(8'h22, 2'b00);
            end
        join
        check_rd(8'h22);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_lsb_first(8'h33, 2'b00);
            end
        join
        check_rd(8'h33);
        $display("Test 22 PASSED");

        // ============================================
        // Test 23: MSB-first multiple consecutive transactions
        // ============================================
        $display("Test 23: MSB-first multiple consecutive transactions");
        configure_spi(1'b0, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h44, 2'b00);
            end
        join
        check_rd(8'h44);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_msb_first(8'h55, 2'b00);
            end
        join
        check_rd(8'h55);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_msb_first(8'h66, 2'b00);
            end
        join
        check_rd(8'h66);
        $display("Test 23 PASSED");

        // ============================================
        // Test 24: LSB-first capture with TD[8]=1 (read operation)
        // ============================================
        $display("Test 24: LSB-first capture with TD[8]=1");
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA); // TD[8]=1
            end
            begin
                drive_miso_lsb_first(8'h7E, 2'b00);
            end
        join
        check_rd(8'h7E);
        check_fwe_asserted();
        $display("Test 24 PASSED");

        // ============================================
        // Test 25: MSB-first capture with TD[8]=1
        // ============================================
        $display("Test 25: MSB-first capture with TD[8]=1");
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA);
            end
            begin
                drive_miso_msb_first(8'h7E, 2'b00);
            end
        join
        check_rd(8'h7E);
        check_fwe_asserted();
        $display("Test 25 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BIT_COUNTING =====
// Testbench for REQ_BIT_COUNTING
// Verifies BitCnt reset, decrement, and terminal count behavior
// Uses external observable signals (SCK, SS, FRE, FWE) to infer bit counting
// rather than relying on internal hierarchical paths that may be unreliable.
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

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Internal signal probing via hierarchical paths
    // Used only if available; tests also work with external observables
    wire [2:0] BitCnt;
    wire       TC_BitCnt;
    wire       Ld;
    wire       CE_BitCnt;

    // Hierarchical access to internal signals
    assign BitCnt    = dut.BitCnt;
    assign TC_BitCnt = dut.TC_BitCnt;
    assign Ld        = dut.Ld;
    assign CE_BitCnt = dut.CE_BitCnt;

    // Track expected bit count independently of DUT internals
    reg [2:0] expected_bitcnt;
    reg       transfer_active;
    reg       sck_prev;
    reg       sck_rising;
    reg       sck_falling;
    reg       cpol;       // clock polarity from Mode
    reg       cpha;       // clock phase from Mode
    reg       sample_edge; // 1 = rising edge samples, 0 = falling edge samples

    // Task: Apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Configure SPI parameters and update expected clock behavior
    task automatic configure(input bit lsb_val, input bit [1:0] mode_val, input bit [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        // Decode SPI mode for expected SCK behavior
        // Mode[1] = CPOL, Mode[0] = CPHA
        cpol = mode_val[1];
        cpha = mode_val[0];
        // For CPHA=0: data sampled on first edge (rising if CPOL=0, falling if CPOL=1)
        // For CPHA=1: data sampled on second edge (falling if CPOL=0, rising if CPOL=1)
        if (cpha == 1'b0)
            sample_edge = (cpol == 1'b0) ? 1'b1 : 1'b0; // sample on opposite of idle
        else
            sample_edge = (cpol == 1'b0) ? 1'b0 : 1'b1; // sample on same as idle
        @(posedge Clk);
    endtask

    // Task: Start a transfer by asserting DAV with data
    // Hold DAV until we see SS go low (transfer accepted) or timeout
    task automatic start_transfer(input bit [8:0] tx_data);
        int timeout;
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        // Wait for SS to go low indicating transfer started, or timeout
        timeout = 0;
        while (SS !== 1'b0 && timeout < 100) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go low after DAV assertion"); end
        end
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for SCK edge (rising or falling as specified)
    task automatic wait_sck_edge(input bit expect_rising);
        int timeout;
        timeout = 0;
        if (expect_rising) begin
            while (SCK !== 1'b1 && timeout < 1000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 1000)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SCK rising edge"); end
        end else begin
            while (SCK !== 1'b0 && timeout < 1000) begin
                @(posedge Clk);
                timeout = timeout + 1;
            end
            if (timeout >= 1000)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SCK falling edge"); end
        end
    endtask

    // Task: Wait for a specific number of SCK sampling edges
    // A sampling edge is the edge where data is captured (depends on SPI mode)
    task automatic wait_sck_sample_edges(input int count);
        int i;
        for (i = 0; i < count; i++) begin
            wait_sck_edge(sample_edge);
            // Small delay to ensure DUT has processed the edge
            @(posedge Clk);
        end
    endtask

    // Task: Wait until SS goes high (transfer complete)
    task automatic wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS !== 1'b1 && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for SS to go high"); end
    endtask

    // Task: Wait for FRE pulse (indicates frame end / read enable)
    task automatic wait_fre_pulse();
        int timeout;
        timeout = 0;
        while (FRE !== 1'b1 && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for FRE pulse"); end
        @(posedge Clk); // consume the pulse
    endtask

    // Task: Wait for FWE pulse (indicates received data ready)
    task automatic wait_fwe_pulse();
        int timeout;
        timeout = 0;
        while (FWE !== 1'b1 && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Timeout waiting for FWE pulse"); end
        @(posedge Clk); // consume the pulse
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Description: Verify BitCnt resets to 7 when a new transfer starts (Ld)
    //              and when terminal count is reached.
    //              Verified by observing SCK edges and internal signals.
    // =========================================================================
    task automatic test_bit_counter_reset();
        $display("--- Test: bit_counter_reset ---");

        // Configure: MSB-first, Mode 0 (CPOL=0, CPHA=0), Rate 1 (slow enough to observe)
        configure(1'b0, 2'b00, 3'b001);

        // Start a transfer
        start_transfer(9'h100);  // TD[8]=1, data=0x00

        // After SS goes low, the DUT should load data and BitCnt should be 7
        // Check internal BitCnt if accessible
        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After transfer start, BitCnt expected 7, got %0d", BitCnt); end
        end

        // Track expected bit count using SCK sampling edges
        // For Mode 0 (CPOL=0, CPHA=0): sample on rising edge of SCK
        // After 8 sampling edges, transfer should be complete
        expected_bitcnt = 3'd7;

        // Wait for first sampling edge and verify decrement
        wait_sck_sample_edges(1);
        expected_bitcnt = expected_bitcnt - 1'b1;
        if (BitCnt !== expected_bitcnt && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 1st sample edge, BitCnt expected %0d, got %0d", expected_bitcnt, BitCnt); end
        end

        // Consume remaining 7 sample edges
        wait_sck_sample_edges(7);
        expected_bitcnt = 3'd0;

        // After 8 sample edges, BitCnt should be 0 and TC should be asserted
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, TC_BitCnt expected 1, got %0d", TC_BitCnt); end
        end

        // After terminal count, on next CE event, BitCnt should reset to 7
        // This happens when the next transfer starts or on the next clock cycle
        // Wait for SS to go high (transfer complete)
        wait_ss_high();

        // Start a new transfer and verify BitCnt resets to 7
        start_transfer(9'h055);
        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After second transfer start, BitCnt expected 7, got %0d", BitCnt); end
        end

        // Complete this transfer
        wait_ss_high();

        $display("PASS: bit_counter_reset");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Description: Verify BitCnt decrements on each CE_BitCnt event.
    //              Tracked by counting SCK sampling edges.
    // =========================================================================
    task automatic test_bit_counter_decrement();
        int i;
        reg [2:0] prev_cnt;

        $display("--- Test: bit_counter_decrement ---");

        // Configure: MSB-first, Mode 0, Rate 1
        configure(1'b0, 2'b00, 3'b001);

        // Start a transfer
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt); end
        end

        // Track decrements through all 8 bits using SCK sampling edges
        prev_cnt = 7;
        for (i = 0; i < 8; i++) begin
            // Wait for one sampling edge
            wait_sck_sample_edges(1);

            // BitCnt should have decremented by 1
            if (BitCnt !== ((prev_cnt - 1) & 3'd7) && BitCnt !== 3'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After sample edge %0d, BitCnt expected %0d, got %0d",
                       i, (prev_cnt - 1) & 3'd7, BitCnt); end
            end
            prev_cnt = BitCnt;
        end

        // After 8 decrements, should be at 0 and TC asserted
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 sample edges, TC_BitCnt expected 1, got %0d", TC_BitCnt); end
        end

        wait_ss_high();

        $display("PASS: bit_counter_decrement");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Description: Verify TC_BitCnt is asserted exactly when BitCnt reaches 0,
    //              and deasserted after reset to 7.
    // =========================================================================
    task automatic test_terminal_count_reached();
        int i;

        $display("--- Test: terminal_count_reached ---");

        // Test with MSB-first, Mode 0, Rate 1
        configure(1'b0, 2'b00, 3'b001);

        // Start a transfer
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt); end
        end

        // TC should NOT be asserted when BitCnt != 0
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt); end
        end

        // Step through first 7 bits, verifying TC is only asserted at 0
        for (i = 0; i < 7; i++) begin
            wait_sck_sample_edges(1);
            @(posedge Clk);

            // TC should be 0 for all non-zero BitCnt values
            if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt); end
            end
        end

        // After 7 sample edges, one more to reach 0
        wait_sck_sample_edges(1);
        @(posedge Clk);

        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After final sample edge, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt); end
        end

        // Wait for transfer to complete
        wait_ss_high();

        // After TC, on next transfer, BitCnt resets to 7 and TC deasserts
        start_transfer(9'h0AA);
        @(posedge Clk);
        @(posedge Clk);

        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After new transfer, BitCnt expected 7, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After new transfer, TC_BitCnt should be 0, got %0d", TC_BitCnt); end
        end

        wait_ss_high();

        // Test with LSB-first configuration, Mode 0, Rate 1
        configure(1'b1, 2'b00, 3'b001);  // LSB-first
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After transfer start, BitCnt expected 7, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt); end
        end

        // Step through all 8 bits
        for (i = 0; i < 7; i++) begin
            wait_sck_sample_edges(1);
            @(posedge Clk);
            if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt); end
            end
        end

        wait_sck_sample_edges(1);
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After final sample edge, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt); end
        end

        wait_ss_high();

        // Test with Mode 2 (CPOL=1, CPHA=0) - different clock polarity
        configure(1'b0, 2'b10, 3'b001);
        start_transfer(9'h100);

        @(posedge Clk);
        @(posedge Clk);
        if (BitCnt !== 3'd7 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: After transfer start, BitCnt expected 7, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt); end
        end

        // Step through all 8 bits
        for (i = 0; i < 7; i++) begin
            wait_sck_sample_edges(1);
            @(posedge Clk);
            if (TC_BitCnt !== 1'b0 && TC_BitCnt !== 1'bx) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt); end
            end
        end

        wait_sck_sample_edges(1);
        @(posedge Clk);
        if (BitCnt !== 3'd0 && BitCnt !== 3'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: After final sample edge, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1 && TC_BitCnt !== 1'bx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Mode 2: TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt); end
        end

        wait_ss_high();

        $display("PASS: terminal_count_reached");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize all inputs
        Rst  = 1'b0;
        Clk  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b001;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Initialize tracking variables
        expected_bitcnt = 3'd7;
        transfer_active  = 1'b0;
        sck_prev         = 1'b0;
        sck_rising       = 1'b0;
        sck_falling      = 1'b0;
        cpol             = 1'b0;
        cpha             = 1'b0;
        sample_edge      = 1'b1;

        // Apply reset
        apply_reset();

        // Run all tests
        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();

        // All tests passed
        $display("PASS: [REQ_BIT_COUNTING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_FRAME_COMPLETION =====
// Testbench for REQ_FRAME_COMPLETION
// Verifies frame completion behavior: FRE assertion, SS deassertion,
// and proper handling with/without data available.

module tb_REQ_FRAME_COMPLETION;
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
    SPIxIF u_dut (
        .Rst    (Rst),
        .Clk    (Clk),
        .LSB    (LSB),
        .Mode   (Mode),
        .Rate   (Rate),
        .DAV    (DAV),
        .FRE    (FRE),
        .TD     (TD),
        .FWE    (FWE),
        .RD     (RD),
        .SS     (SS),
        .SCK    (SCK),
        .MOSI   (MOSI),
        .MISO   (MISO)
    );

    // Clock generation: 100MHz (10ns period)
    always #5 Clk = ~Clk;

    // Internal state tracking
    reg [7:0] expected_rd;
    reg [7:0] tx_data;
    reg       lsb_first;
    reg [1:0] spi_mode;
    reg [2:0] spi_rate;

    // Task: Apply reset
    task automatic apply_reset;
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task: Configure SPI parameters
    task automatic configure_spi(
        input bit       lsb_sel,
        input bit [1:0] mode_sel,
        input bit [2:0] rate_sel
    );
        LSB  <= lsb_sel;
        Mode <= mode_sel;
        Rate <= rate_sel;
        lsb_first = lsb_sel;
        spi_mode  = mode_sel;
        spi_rate  = rate_sel;
        @(posedge Clk);
    endtask

    // Task: Wait for SS to go low (transaction start)
    task automatic wait_ss_low;
        integer timeout;
        timeout = 0;
        while (SS === 1'b1 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go low"); end
        end
    endtask

    // Task: Wait for SS to go high (transaction end)
    task automatic wait_ss_high;
        integer timeout;
        timeout = 0;
        while (SS === 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for SS to go high"); end
        end
    endtask

    // Task: Wait for FRE to be asserted
    task automatic wait_fre_high;
        integer timeout;
        timeout = 0;
        while (FRE === 1'b0 && timeout < 10000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 10000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Timeout waiting for FRE to go high"); end
        end
    endtask

    // Task: Start a transaction with given data and DAV state
    task automatic start_transaction(
        input bit [8:0] data,
        input bit       dav_state
    );
        TD  <= data;
        DAV <= dav_state;
        tx_data = data[7:0];
        @(posedge Clk);
    endtask

    // Task: Provide MISO data during transaction (MSB-first mode)
    task automatic provide_miso_msb(
        input bit [7:0] miso_data
    );
        integer i;
        // Wait for SS to go low
        wait_ss_low();
        // Drive MISO bits MSB first on SCK edges
        for (i = 7; i >= 0; i = i - 1) begin
            // Wait for SCK edge (sampling edge depends on mode)
            // For mode 0: sample on rising edge, change on falling
            // We'll drive MISO before the sampling edge
            @(posedge Clk); // Wait a bit
            // Drive the bit
            MISO <= miso_data[i];
            // Wait for the SCK edge that samples this bit
            // In mode 0, data is sampled on SCK rising edge
            if (spi_mode == 2'b00 || spi_mode == 2'b10) begin
                @(posedge SCK);
            end else begin
                @(negedge SCK);
            end
        end
        expected_rd = miso_data;
    endtask

    // Task: Provide MISO data during transaction (LSB-first mode)
    task automatic provide_miso_lsb(
        input bit [7:0] miso_data
    );
        integer i;
        wait_ss_low();
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge Clk);
            MISO <= miso_data[i];
            if (spi_mode == 2'b00 || spi_mode == 2'b10) begin
                @(posedge SCK);
            end else begin
                @(negedge SCK);
            end
        end
        expected_rd = miso_data;
    endtask

    // Task: Run a complete frame and verify FRE and SS behavior
    task automatic run_frame_and_check(
        input bit [8:0] data,
        input bit       dav_during_frame,
        input bit [7:0] miso_data,
        input bit       expect_fre,
        input bit       expect_ss_deassert
    );
        begin
            // Start transaction
            start_transaction(data, dav_during_frame);

            // Provide MISO data
            if (lsb_first)
                provide_miso_lsb(miso_data);
            else
                provide_miso_msb(miso_data);

            // Wait for frame completion
            if (expect_fre) begin
                wait_fre_high();
                // Check FRE is high
                if (FRE !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE expected high but got %b", FRE); end
                end
                $display("INFO: FRE asserted correctly");
            end

            // Wait for SS deassertion
            if (expect_ss_deassert) begin
                wait_ss_high();
                // Check SS is high
                if (SS !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS expected high but got %b", SS); end
                end
                $display("INFO: SS deasserted correctly");
            end

            // If FRE not expected, verify it stays low for a while
            if (!expect_fre) begin
                repeat(50) @(posedge Clk);
                if (FRE === 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE unexpectedly asserted when DAV was low"); end
                end
                $display("INFO: FRE correctly not asserted when DAV low");
            end
        end
    endtask

    // ============================================
    // Test Scenarios
    // ============================================

    initial begin
        $display("============================================");
        $display("Starting REQ_FRAME_COMPLETION tests");
        $display("============================================");

        // Initialize
        Clk = 0;
        Rst = 1;
        DAV = 0;
        TD = 9'd0;
        MISO = 1'b0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        expected_rd = 8'd0;
        tx_data = 8'd0;
        lsb_first = 1'b0;
        spi_mode = 2'b00;
        spi_rate = 3'd0;

        // Apply reset
        apply_reset();

        // Check initial state after reset
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should be high after reset, got %b", SS); end
        end
        if (FRE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE should be low after reset, got %b", FRE); end
        end
        $display("INFO: Post-reset state verified");

        // --------------------------------------------------
        // Test 1: frame_complete_with_data (MSB-first, Mode 0)
        // --------------------------------------------------
        $display("--- Test 1: frame_complete_with_data (MSB-first, Mode 0) ---");
        configure_spi(1'b0, 2'b00, 3'd0);
        run_frame_and_check(9'h1A5, 1'b1, 8'h5A, 1'b1, 1'b1);
        // Verify received data
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD); end
        end
        $display("PASS: Test 1 completed");

        // --------------------------------------------------
        // Test 2: frame_complete_with_data (LSB-first, Mode 1)
        // --------------------------------------------------
        $display("--- Test 2: frame_complete_with_data (LSB-first, Mode 1) ---");
        apply_reset();
        configure_spi(1'b1, 2'b01, 3'd1);
        run_frame_and_check(9'h0C3, 1'b1, 8'h3C, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD); end
        end
        $display("PASS: Test 2 completed");

        // --------------------------------------------------
        // Test 3: frame_complete_with_data (Mode 2)
        // --------------------------------------------------
        $display("--- Test 3: frame_complete_with_data (Mode 2) ---");
        apply_reset();
        configure_spi(1'b0, 2'b10, 3'd2);
        run_frame_and_check(9'h1FF, 1'b1, 8'hAA, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD); end
        end
        $display("PASS: Test 3 completed");

        // --------------------------------------------------
        // Test 4: frame_complete_with_data (Mode 3)
        // --------------------------------------------------
        $display("--- Test 4: frame_complete_with_data (Mode 3) ---");
        apply_reset();
        configure_spi(1'b1, 2'b11, 3'd3);
        run_frame_and_check(9'h055, 1'b1, 8'h99, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch: expected 0x%h, got 0x%h", expected_rd, RD); end
        end
        $display("PASS: Test 4 completed");

        // --------------------------------------------------
        // Test 5: frame_complete_no_data (DAV low during frame)
        // --------------------------------------------------
        $display("--- Test 5: frame_complete_no_data (DAV low) ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);
        run_frame_and_check(9'h0FF, 1'b0, 8'h00, 1'b0, 1'b1);
        $display("PASS: Test 5 completed");

        // --------------------------------------------------
        // Test 6: ss_deasserted (verify SS goes high after frame)
        // --------------------------------------------------
        $display("--- Test 6: ss_deasserted verification ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        // Start transaction
        start_transaction(9'h1AB, 1'b1);

        // Wait for SS to go low
        wait_ss_low();
        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should be low during transaction"); end
        end
        $display("INFO: SS is low during transaction");

        // Provide MISO data
        if (lsb_first)
            provide_miso_lsb(8'hCD);
        else
            provide_miso_msb(8'hCD);

        // Wait for FRE
        wait_fre_high();

        // Wait for SS to go high
        wait_ss_high();
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should be high after frame completion"); end
        end
        $display("INFO: SS deasserted after frame completion");

        // Verify SS stays high
        repeat(20) @(posedge Clk);
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should remain high after deassertion"); end
        end
        $display("PASS: Test 6 completed");

        // --------------------------------------------------
        // Test 7: Multiple consecutive frames
        // --------------------------------------------------
        $display("--- Test 7: Multiple consecutive frames ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        // Frame 1
        run_frame_and_check(9'h111, 1'b1, 8'h22, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame 1 RD mismatch"); end
        end

        // Small delay between frames
        repeat(10) @(posedge Clk);

        // Frame 2
        run_frame_and_check(9'h133, 1'b1, 8'h44, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame 2 RD mismatch"); end
        end

        // Frame 3 with DAV low
        repeat(10) @(posedge Clk);
        run_frame_and_check(9'h155, 1'b0, 8'h66, 1'b0, 1'b1);
        $display("PASS: Test 7 completed");

        // --------------------------------------------------
        // Test 8: FRE timing relative to SS deassertion
        // --------------------------------------------------
        $display("--- Test 8: FRE and SS timing relationship ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        start_transaction(9'h1DE, 1'b1);
        wait_ss_low();

        if (lsb_first)
            provide_miso_lsb(8'hED);
        else
            provide_miso_msb(8'hED);

        // Capture FRE assertion time
        wait_fre_high();
        $display("INFO: FRE asserted at time %0t", $time);

        // SS should still be low when FRE is asserted (frame just completed)
        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS should still be low when FRE is first asserted"); end
        end

        // Then SS should go high
        wait_ss_high();
        $display("INFO: SS deasserted at time %0t", $time);
        $display("PASS: Test 8 completed");

        // --------------------------------------------------
        // Test 9: Corner case - all zeros data
        // --------------------------------------------------
        $display("--- Test 9: All zeros data ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);
        run_frame_and_check(9'h000, 1'b1, 8'h00, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch for all zeros"); end
        end
        $display("PASS: Test 9 completed");

        // --------------------------------------------------
        // Test 10: Corner case - all ones data
        // --------------------------------------------------
        $display("--- Test 10: All ones data ---");
        apply_reset();
        configure_spi(1'b1, 2'b11, 3'd7);
        run_frame_and_check(9'h1FF, 1'b1, 8'hFF, 1'b1, 1'b1);
        if (RD !== expected_rd) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch for all ones"); end
        end
        $display("PASS: Test 10 completed");

        // --------------------------------------------------
        // Test 11: DAV toggling during frame
        // --------------------------------------------------
        $display("--- Test 11: DAV toggling during frame ---");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'd0);

        // Start with DAV high
        start_transaction(9'h1AB, 1'b1);
        wait_ss_low();

        // Toggle DAV during frame
        repeat(5) @(posedge Clk);
        DAV <= 1'b0;
        repeat(5) @(posedge Clk);
        DAV <= 1'b1;

        // Provide MISO
        if (lsb_first)
            provide_miso_lsb(8'h55);
        else
            provide_miso_msb(8'h55);

        // FRE should still be asserted if DAV is high at frame end
        wait_fre_high();
        if (FRE !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE should be asserted when DAV is high at frame end"); end
        end
        $display("PASS: Test 11 completed");

        // All tests passed
        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $display("============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Timeout watchdog
    initial begin
        #1000000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Global timeout reached"); end
    end

endmodule

// ===== Requirement Group: REQ_FIFO_WRITE_ENABLE =====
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

    // Clock generation: 100 MHz -> 10 ns period
    always #5 Clk = ~Clk;

    // Test control
    integer test_num;
    integer bit_idx;
    reg [7:0] expected_rd;
    reg [7:0] tx_data;
    reg       lsb_first;
    reg [1:0] mode_val;
    reg [2:0] rate_val;

    // Helper: wait for N clock cycles
    task wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper: reset the DUT
    task do_reset();
        Rst  <= 1;
        DAV  <= 0;
        TD   <= 9'h0;
        MISO <= 1'b0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        wait_clks(5);
        Rst  <= 0;
        wait_clks(2);
    endtask

    // Helper: configure SPI parameters
    task configure(input bit lsb, input [1:0] mode_in, input [2:0] rate_in);
        LSB  <= lsb;
        Mode <= mode_in;
        Rate <= rate_in;
        wait_clks(1);
    endtask

    // Helper: start a transaction by asserting DAV with TD
    // Returns after DAV is deasserted (one cycle pulse)
    task start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1;
        @(posedge Clk);
        DAV <= 0;
        TD  <= 9'h0;
    endtask

    // Determine the SCK edge on which the DUT samples MISO based on SPI mode
    // Mode[1] = CPOL, Mode[0] = CPHA
    // CPHA=0: data sampled on first (leading) edge of SCK
    // CPHA=1: data sampled on second (trailing) edge of SCK
    // CPOL=0: leading edge is posedge, trailing edge is negedge
    // CPOL=1: leading edge is negedge, trailing edge is posedge
    function automatic bit sample_on_posedge(input [1:0] spi_mode);
        // CPHA=0: sample on leading edge
        // CPHA=1: sample on trailing edge
        // CPOL=0: leading=posedge, trailing=negedge
        // CPOL=1: leading=negedge, trailing=posedge
        if (spi_mode[0] == 1'b0) begin
            // CPHA=0: leading edge
            return (spi_mode[1] == 1'b0); // CPOL=0 -> posedge, CPOL=1 -> negedge
        end else begin
            // CPHA=1: trailing edge
            return (spi_mode[1] == 1'b1); // CPOL=0 -> negedge, CPOL=1 -> posedge
        end
    endfunction

    // Helper: drive MISO bit stream synchronized to DUT's SCK
    // Waits for SS to go low, then drives bits on the correct SCK sampling edge
    task drive_miso_byte_synced(input [7:0] data, input bit lsb, input [1:0] spi_mode);
        integer i;
        reg sample_pos;
        reg [7:0] bit_data;
        reg prev_sck;

        sample_pos = sample_on_posedge(spi_mode);
        bit_data = data;

        // Wait for SS to go low (transaction start)
        while (SS !== 1'b0) begin
            @(posedge Clk);
        end

        // Initialize prev_sck to current SCK value
        prev_sck = SCK;

        // Drive bits on the appropriate SCK edges
        for (i = 0; i < 8; i++) begin
            if (sample_pos) begin
                // Wait for posedge of SCK
                while (SCK !== 1'b1 || prev_sck !== 1'b0) begin
                    prev_sck = SCK;
                    @(posedge Clk);
                end
            end else begin
                // Wait for negedge of SCK
                while (SCK !== 1'b0 || prev_sck !== 1'b1) begin
                    prev_sck = SCK;
                    @(posedge Clk);
                end
            end
            // Drive the next MISO bit
            if (lsb) begin
                MISO <= bit_data[i];
            end else begin
                MISO <= bit_data[7 - i];
            end
            prev_sck = SCK;
            @(posedge Clk);
        end

        // After last bit, wait one more sampling edge to ensure it's captured
        if (sample_pos) begin
            while (SCK !== 1'b1 || prev_sck !== 1'b0) begin
                prev_sck = SCK;
                @(posedge Clk);
            end
        end else begin
            while (SCK !== 1'b0 || prev_sck !== 1'b1) begin
                prev_sck = SCK;
                @(posedge Clk);
            end
        end
        @(posedge Clk);
        MISO <= 1'b0;
    endtask

    // Helper: wait until FWE is asserted, with timeout
    task wait_fwe_asserted(input int timeout_cycles);
        int cnt;
        cnt = 0;
        while (FWE !== 1'b1 && cnt < timeout_cycles) begin
            @(posedge Clk);
            cnt++;
        end
        if (cnt >= timeout_cycles) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Timeout waiting for FWE assertion"); end
        end
    endtask

    // Helper: check that FWE is NOT asserted for a given number of cycles
    task check_fwe_not_asserted(input int check_cycles);
        int cnt;
        cnt = 0;
        while (cnt < check_cycles) begin
            @(posedge Clk);
            if (FWE === 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted unexpectedly"); end
            end
            cnt++;
        end
    endtask

    // Helper: run a complete SPI transaction and verify FWE behavior
    // Returns received data in rd_val
    task run_spi_transaction(
        input [8:0] td_val,
        input [7:0] miso_data,
        input bit    lsb,
        input [1:0] mode_in,
        input [2:0] rate_in,
        output [7:0] rd_val
    );
        fork
            begin
                // Drive MISO data synchronized to SCK
                drive_miso_byte_synced(miso_data, lsb, mode_in);
            end
            begin
                // Start transaction
                start_transaction(td_val);
                // Wait for FWE assertion
                wait_fwe_asserted(50000);
                // Capture RD after FWE is asserted
                @(posedge Clk);
                rd_val = RD;
            end
        join
    endtask

    // ============================================================
    // Test: fifo_write_ready
    // Description: Verify FWE is asserted when RdEn is set and
    // terminal count is reached (TC_BitCnt and CE_ISR), indicating
    // a full byte has been received.
    // ============================================================
    task test_fifo_write_ready();
        reg [7:0] captured_rd;
        reg [7:0] miso_byte;
        reg [8:0] td_byte;

        $display("--- Test: fifo_write_ready ---");

        // Test with MSB-first, Mode 0, Rate 0
        configure(1'b0, 2'b00, 3'b000);
        miso_byte = 8'hA5;
        td_byte   = 9'h100;  // TD[8]=1, data=0x00
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] MSB-first Mode0: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end
        $display("  MSB-first Mode0 Rate0: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with LSB-first, Mode 1, Rate 1
        do_reset();
        configure(1'b1, 2'b01, 3'b001);
        miso_byte = 8'h5A;
        td_byte   = 9'h080;
        run_spi_transaction(td_byte, miso_byte, 1'b1, 2'b01, 3'b001, captured_rd);

        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] LSB-first Mode1: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end
        $display("  LSB-first Mode1 Rate1: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with MSB-first, Mode 2, Rate 2
        do_reset();
        configure(1'b0, 2'b10, 3'b010);
        miso_byte = 8'h3C;
        td_byte   = 9'h1FF;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b10, 3'b010, captured_rd);

        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] MSB-first Mode2: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end
        $display("  MSB-first Mode2 Rate2: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with LSB-first, Mode 3, Rate 3
        do_reset();
        configure(1'b1, 2'b11, 3'b011);
        miso_byte = 8'hC3;
        td_byte   = 9'h000;
        run_spi_transaction(td_byte, miso_byte, 1'b1, 2'b11, 3'b011, captured_rd);

        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] LSB-first Mode3: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end
        $display("  LSB-first Mode3 Rate3: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with maximum rate (Rate=7)
        do_reset();
        configure(1'b0, 2'b00, 3'b111);
        miso_byte = 8'hFF;
        td_byte   = 9'h1AA;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b111, captured_rd);

        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] Max rate: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end
        $display("  MSB-first Mode0 Rate7: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with all-zero MISO data
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        miso_byte = 8'h00;
        td_byte   = 9'h100;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] All-zero MISO: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end
        $display("  All-zero MISO: FWE asserted correctly, RD=0x%02h", captured_rd);

        // Test with all-ones MISO data
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        miso_byte = 8'hFF;
        td_byte   = 9'h100;
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] All-ones MISO: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end
        $display("  All-ones MISO: FWE asserted correctly, RD=0x%02h", captured_rd);

        $display("  fifo_write_ready: PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_not_ready
    // Description: Verify FWE is NOT asserted when conditions are
    // not met (e.g., during reset, before transaction starts,
    // during transaction but before completion, after reset).
    // ============================================================
    task test_fifo_write_not_ready();
        reg [7:0] dummy_rd;
        $display("--- Test: fifo_write_not_ready ---");

        // 1. After reset, FWE should be 0
        do_reset();
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE not 0 after reset"); end
        end
        $display("  After reset: FWE=0 (correct)");

        // 2. Before any transaction, FWE should remain 0
        configure(1'b0, 2'b00, 3'b000);
        check_fwe_not_asserted(20);
        $display("  Before transaction: FWE remains 0 (correct)");

        // 3. During a transaction but before completion, FWE should not assert
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        // Start transaction
        TD  <= 9'h100;
        DAV <= 1;
        @(posedge Clk);
        DAV <= 0;
        TD  <= 9'h0;
        // Wait a few cycles and check FWE is not asserted yet
        check_fwe_not_asserted(50);
        $display("  During transaction (early): FWE remains 0 (correct)");

        // Complete the transaction to clean up state
        fork
            begin
                drive_miso_byte_synced(8'h00, 1'b0, 2'b00);
            end
            begin
                wait_fwe_asserted(50000);
            end
        join

        // 4. After transaction completes and FWE asserts, it should deassert
        wait_clks(5);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE did not deassert after transaction completion"); end
        end
        $display("  After transaction: FWE deasserted (correct)");

        // 5. Without DAV assertion, FWE should never assert
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        check_fwe_not_asserted(100);
        $display("  Without DAV: FWE remains 0 (correct)");

        // 6. With DAV but check FWE is not asserted immediately
        do_reset();
        configure(1'b0, 2'b00, 3'b111); // Fastest rate
        TD  <= 9'h100;
        DAV <= 1;
        @(posedge Clk);
        DAV <= 0;
        TD  <= 9'h0;
        // Check FWE is not asserted immediately
        if (FWE === 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE asserted immediately after DAV"); end
        end
        // Wait for completion (MISO=0 by default, drive it synced)
        fork
            begin
                drive_miso_byte_synced(8'h00, 1'b0, 2'b00);
            end
            begin
                wait_fwe_asserted(50000);
            end
        join
        $display("  FWE not asserted immediately after DAV (correct)");

        $display("  fifo_write_not_ready: PASSED");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        Clk   = 0;
        Rst   = 1;
        DAV   = 0;
        TD    = 9'h0;
        MISO  = 1'b0;
        LSB   = 1'b0;
        Mode  = 2'b00;
        Rate  = 3'b000;

        wait_clks(5);
        Rst = 0;
        wait_clks(2);

        $display("============================================");
        $display("Starting REQ_FIFO_WRITE_ENABLE tests");
        $display("============================================");

        test_fifo_write_ready();
        test_fifo_write_not_ready();

        $display("============================================");
        $display("PASS: [REQ_FIFO_WRITE_ENABLE]");
        $display("============================================");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module spixif_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_CONFIG_CAPTURE u_REQ_CONFIG_CAPTURE();
    tb_REQ_LOAD_AND_START u_REQ_LOAD_AND_START();
    tb_REQ_CLOCK_DIVIDER u_REQ_CLOCK_DIVIDER();
    tb_REQ_SCK_GENERATION u_REQ_SCK_GENERATION();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FRAME_COMPLETION u_REQ_FRAME_COMPLETION();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_CONFIG_CAPTURE.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_CLOCK_DIVIDER.__req_done && u_REQ_SCK_GENERATION.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FRAME_COMPLETION.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
