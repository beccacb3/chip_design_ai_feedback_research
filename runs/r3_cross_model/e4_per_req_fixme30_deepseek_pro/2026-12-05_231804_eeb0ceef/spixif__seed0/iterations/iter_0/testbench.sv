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

    // Task to apply reset and check initial values
    task automatic check_reset_init();
        reg [7:0] rd_val;
        reg       fre_val;
        reg       fwe_val;
        reg       ss_val;
        reg       sck_val;
        reg       mosi_val;
        begin
            // Apply reset
            Rst = 1'b1;
            @(posedge Clk);
            #1; // small delay to allow outputs to settle

            // Sample outputs after reset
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

            // SCK should be at its idle level. According to SPI mode 0 (CPOL=0, CPHA=0),
            // SCK idle is low. Since Mode is 0 after reset, SCK should be 0.
            // However, the specification says "clearing the direction, clock configuration,
            // rate, load, counter, shift registers, slave select, read enable, and FIFO flags."
            // Mode is an input, but internal clock configuration registers are cleared.
            // SCK output should reflect the reset state of internal clock generation logic.
            // With internal clock configuration cleared, SCK should be 0.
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

            // Now apply reset again
            Rst = 1'b1;
            @(posedge Clk);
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
        // Initialize all inputs to known values
        Clk  = 1'b0;
        Rst  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Wait a few clock cycles before starting tests
        repeat (5) @(posedge Clk);

        // Test 1: Check reset values from power-up with reset active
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

    // Task to apply reset
    task apply_reset();
        Rst  = 1'b1;
        DAV  = 1'b0;
        TD   = 9'h000;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;
        repeat(4) @(posedge Clk);
        Rst  = 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to wait for SS to go low (transfer start)
    task wait_ss_low();
        int timeout;
        timeout = 0;
        while (SS === 1'b1 && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go low"); end
    endtask

    // Task to wait for SS to go high (transfer end)
    task wait_ss_high();
        int timeout;
        timeout = 0;
        while (SS === 1'b0 && timeout < 1000) begin
            @(posedge Clk);
            timeout = timeout + 1;
        end
        if (timeout >= 1000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Timeout waiting for SS to go high"); end
    endtask

    // Task to check that SS remains high for a number of cycles
    task check_ss_high_for_cycles(int cycles);
        for (int i = 0; i < cycles; i++) begin
            @(negedge Clk);
            if (SS !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS expected high but is low"); end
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
        apply_reset();

        // Configure: MSB-first, Mode 0, Rate 0
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Verify idle state: SS high
        if (SS !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] After reset, SS should be high"); end

        // Set up transmit data with read bit (TD[8]=1)
        TD  = 9'h1A5;  // TD[8]=1, data=0xA5
        DAV = 1'b1;
        @(negedge Clk);  // Drive away from edge

        // Wait for SS to go low
        wait_ss_low();

        // Check SS is low
        if (SS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS did not go low after DAV assertion"); end

        // Check that FRE is not asserted during active transfer
        if (FRE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FRE should be low during transfer"); end

        // Deassert DAV after one cycle
        @(negedge Clk);
        DAV = 1'b0;

        // Wait for transfer to complete (SS goes high)
        wait_ss_high();

        // After transfer, check that FWE is asserted (data received)
        // Note: FWE assertion timing depends on internal implementation.
        // We check that FWE eventually asserts after SS goes high.
        repeat(5) @(posedge Clk);
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after transfer completion"); end

        $display("PASS: new_data_available");
    endtask

    // -----------------------------------------------------------------------
    // Test: load_with_read_bit
    // Description: Verify that when TD[8]=1 (read), the direction bit is
    // captured correctly (RdEn captures TD[8]). This is observed indirectly
    // through the module behavior: the transfer proceeds normally.
    // -----------------------------------------------------------------------
    task test_load_with_read_bit();
        $display("Running test: load_with_read_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Set read bit (TD[8]=1)
        TD  = 9'h1A5;
        DAV = 1'b1;
        @(negedge Clk);

        wait_ss_low();

        if (SS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low for read transfer"); end

        // Deassert DAV
        @(negedge Clk);
        DAV = 1'b0;

        // Wait for transfer to complete
        wait_ss_high();

        // Verify FWE asserts (received data ready)
        repeat(5) @(posedge Clk);
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after read transfer"); end

        $display("PASS: load_with_read_bit");
    endtask

    // -----------------------------------------------------------------------
    // Test: load_with_write_bit
    // Description: Verify that when TD[8]=0 (write), the direction bit is
    // captured correctly. Transfer proceeds normally.
    // -----------------------------------------------------------------------
    task test_load_with_write_bit();
        $display("Running test: load_with_write_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Set write bit (TD[8]=0)
        TD  = 9'h05A;
        DAV = 1'b1;
        @(negedge Clk);

        wait_ss_low();

        if (SS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low for write transfer"); end

        @(negedge Clk);
        DAV = 1'b0;

        wait_ss_high();

        repeat(5) @(posedge Clk);
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after write transfer"); end

        $display("PASS: load_with_write_bit");
    endtask

    // -----------------------------------------------------------------------
    // Test: idle_without_data
    // Description: When DAV is not asserted, the module remains idle (SS high),
    // no load occurs, and no transfer starts.
    // -----------------------------------------------------------------------
    task test_idle_without_data();
        $display("Running test: idle_without_data");
        apply_reset();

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
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Start first transfer
        TD  = 9'h1A5;
        DAV = 1'b1;
        @(negedge Clk);

        wait_ss_low();
        @(negedge Clk);
        DAV = 1'b0;

        // Wait a few cycles, then assert DAV again while SS is still low
        repeat(3) @(posedge Clk);
        DAV = 1'b1;
        TD  = 9'h05A;  // Different data
        @(negedge Clk);
        DAV = 1'b0;

        // Wait for transfer to complete
        wait_ss_high();

        // The second DAV should be ignored; only one FWE should occur
        // (We can't easily check internal OSR, but we verify SS goes high
        // after the first transfer completes normally)
        repeat(5) @(posedge Clk);
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after transfer"); end

        $display("PASS: dav_during_transfer");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first mode load
    // Description: Verify that load works correctly with LSB=1.
    // -----------------------------------------------------------------------
    task test_lsb_first_load();
        $display("Running test: lsb_first_load");
        apply_reset();

        LSB  = 1'b1;  // LSB-first
        Mode = 2'b00;
        Rate = 3'b000;

        TD  = 9'h1A5;
        DAV = 1'b1;
        @(negedge Clk);

        wait_ss_low();

        if (SS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low for LSB-first transfer"); end

        @(negedge Clk);
        DAV = 1'b0;

        wait_ss_high();

        repeat(5) @(posedge Clk);
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after LSB-first transfer"); end

        $display("PASS: lsb_first_load");
    endtask

    // -----------------------------------------------------------------------
    // Test: Different SPI modes
    // Description: Verify load and start works across all 4 SPI modes.
    // -----------------------------------------------------------------------
    task test_all_modes();
        $display("Running test: all_modes");
        for (int m = 0; m < 4; m++) begin
            apply_reset();
            Mode = m[1:0];
            LSB  = 1'b0;
            Rate = 3'b000;

            TD  = 9'h1A5;
            DAV = 1'b1;
            @(negedge Clk);

            wait_ss_low();

            if (SS !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low for Mode %0d", m); end

            @(negedge Clk);
            DAV = 1'b0;

            wait_ss_high();

            repeat(5) @(posedge Clk);
            if (FWE !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted for Mode %0d", m); end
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
            apply_reset();
            Rate = r[2:0];
            Mode = 2'b00;
            LSB  = 1'b0;

            TD  = 9'h1A5;
            DAV = 1'b1;
            @(negedge Clk);

            wait_ss_low();

            if (SS !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low for Rate %0d", r); end

            @(negedge Clk);
            DAV = 1'b0;

            wait_ss_high();

            repeat(5) @(posedge Clk);
            if (FWE !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted for Rate %0d", r); end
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
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // First transfer
        TD  = 9'h1A5;
        DAV = 1'b1;
        @(negedge Clk);
        wait_ss_low();
        @(negedge Clk);
        DAV = 1'b0;
        wait_ss_high();

        // Wait for FWE
        repeat(5) @(posedge Clk);
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after first transfer"); end

        // Second transfer
        @(posedge Clk);
        TD  = 9'h05A;
        DAV = 1'b1;
        @(negedge Clk);
        wait_ss_low();
        if (SS !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS should be low for second transfer"); end
        @(negedge Clk);
        DAV = 1'b0;
        wait_ss_high();

        repeat(5) @(posedge Clk);
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] FWE should be asserted after second transfer"); end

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

    // Internal DUT signal tracking via hierarchical paths
    // (Icarus Verilog supports hierarchical access)
    wire        dut_Ld;
    wire        dut_CE;
    wire        dut_CE_ISR;
    wire        dut_Dir;
    wire [7:0]  dut_ISR;
    wire [3:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;
    wire        dut_FWE;
    wire        dut_FRE;
    wire        dut_SS;
    wire        dut_SCK;
    wire        dut_MOSI;

    // Hierarchical references to internal signals
    assign dut_Ld        = dut.Ld;
    assign dut_CE        = dut.CE;
    assign dut_CE_ISR    = dut.CE_ISR;
    assign dut_Dir       = dut.Dir;
    assign dut_ISR       = dut.ISR;
    assign dut_BitCnt    = dut.BitCnt;
    assign dut_TC_BitCnt = dut.TC_BitCnt;
    assign dut_FWE       = dut.FWE;
    assign dut_FRE       = dut.FRE;
    assign dut_SS        = dut.SS;
    assign dut_SCK       = dut.SCK;
    assign dut_MOSI      = dut.MOSI;

    // Test control
    integer test_pass;
    integer test_fail;
    integer test_count;

    // Expected values
    reg [7:0] expected_RD;
    reg [7:0] expected_ISR;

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
        // Wait for FWE to be asserted
        wait(FWE == 1'b1);
        @(posedge Clk);
    endtask

    // Task to drive MISO with a specific byte value (LSB-first or MSB-first)
    // This task must be called in parallel with the transaction
    // It monitors SCK edges to know when to change MISO
    task drive_miso_lsb_first(input [7:0] miso_byte);
        integer i;
        reg [7:0] shift_reg;
        shift_reg = miso_byte;
        // Wait for SS to go low
        wait(SS == 1'b0);
        // For LSB-first, MISO is sampled on specific SCK edges depending on mode
        // Mode 0: CPOL=0, CPHA=0 -> data sampled on SCK rising edge, changed on falling edge
        // Mode 1: CPOL=0, CPHA=1 -> data sampled on SCK falling edge, changed on rising edge
        // Mode 2: CPOL=1, CPHA=0 -> data sampled on SCK falling edge, changed on rising edge
        // Mode 3: CPOL=1, CPHA=1 -> data sampled on SCK rising edge, changed on falling edge
        // We'll drive MISO on the opposite edge of sampling
        // For simplicity, we'll drive MISO just before the sampling edge
        // We'll use a generic approach: wait for SCK to change, then drive next bit
        for (i = 0; i < 8; i = i + 1) begin
            // Wait for SCK edge (we'll drive on the edge opposite to sampling)
            // Since we don't know exact timing, we'll use a small delay after SCK changes
            @(SCK);
            MISO <= shift_reg[0];
            shift_reg = shift_reg >> 1;
        end
        // After 8 bits, wait for FWE
        wait(FWE == 1'b1);
        @(posedge Clk);
    endtask

    task drive_miso_msb_first(input [7:0] miso_byte);
        integer i;
        reg [7:0] shift_reg;
        shift_reg = miso_byte;
        wait(SS == 1'b0);
        for (i = 0; i < 8; i = i + 1) begin
            @(SCK);
            MISO <= shift_reg[7];
            shift_reg = shift_reg << 1;
        end
        wait(FWE == 1'b1);
        @(posedge Clk);
    endtask

    // Task to check RD output
    task check_rd(input [7:0] expected);
        if (RD !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD mismatch. Expected: 0x%02h, Got: 0x%02h", expected, RD); end
        end
    endtask

    // Task to check ISR internal value
    task check_isr(input [7:0] expected);
        if (dut_ISR !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] ISR mismatch. Expected: 0x%02h, Got: 0x%02h", expected, dut_ISR); end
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
        test_pass = 0;
        test_fail = 0;
        test_count = 0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: LSB-first capture (Mode 0)
        // ============================================
        $display("Test 1: LSB-first capture (Mode 0)");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)
        fork
            begin
                start_transaction(9'h0AA); // TD[8]=0 (write), data=0xAA
            end
            begin
                drive_miso_lsb_first(8'h55); // MISO = 0x55
            end
        join
        // After transaction, RD should be 0x55
        check_rd(8'h55);
        check_isr(8'h55);
        check_fwe_asserted();
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: MSB-first capture (Mode 0)
        // ============================================
        $display("Test 2: MSB-first capture (Mode 0)");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0, Mode=0, Rate=0
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h55);
            end
        join
        check_rd(8'h55);
        check_isr(8'h55);
        check_fwe_asserted();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: MISO captured high (all ones) - LSB-first
        // ============================================
        $display("Test 3: MISO captured high (all ones) - LSB-first");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hFF);
            end
        join
        check_rd(8'hFF);
        check_isr(8'hFF);
        check_fwe_asserted();
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: MISO captured low (all zeros) - LSB-first
        // ============================================
        $display("Test 4: MISO captured low (all zeros) - LSB-first");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h00);
            end
        join
        check_rd(8'h00);
        check_isr(8'h00);
        check_fwe_asserted();
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: MISO captured high (all ones) - MSB-first
        // ============================================
        $display("Test 5: MISO captured high (all ones) - MSB-first");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hFF);
            end
        join
        check_rd(8'hFF);
        check_isr(8'hFF);
        check_fwe_asserted();
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: MISO captured low (all zeros) - MSB-first
        // ============================================
        $display("Test 6: MISO captured low (all zeros) - MSB-first");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h00);
            end
        join
        check_rd(8'h00);
        check_isr(8'h00);
        check_fwe_asserted();
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: LSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 7: LSB-first capture with alternating bits (0xAA)");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hAA);
            end
        join
        check_rd(8'hAA);
        check_isr(8'hAA);
        check_fwe_asserted();
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: MSB-first capture with alternating bits (0xAA)
        // ============================================
        $display("Test 8: MSB-first capture with alternating bits (0xAA)");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hAA);
            end
        join
        check_rd(8'hAA);
        check_isr(8'hAA);
        check_fwe_asserted();
        $display("Test 8 PASSED");

        // ============================================
        // Test 9: LSB-first capture with pattern 0x12
        // ============================================
        $display("Test 9: LSB-first capture with pattern 0x12");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h12);
            end
        join
        check_rd(8'h12);
        check_isr(8'h12);
        check_fwe_asserted();
        $display("Test 9 PASSED");

        // ============================================
        // Test 10: MSB-first capture with pattern 0x12
        // ============================================
        $display("Test 10: MSB-first capture with pattern 0x12");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h12);
            end
        join
        check_rd(8'h12);
        check_isr(8'h12);
        check_fwe_asserted();
        $display("Test 10 PASSED");

        // ============================================
        // Test 11: LSB-first capture with Mode 1 (CPOL=0, CPHA=1)
        // ============================================
        $display("Test 11: LSB-first capture with Mode 1");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h5A);
            end
        join
        check_rd(8'h5A);
        check_isr(8'h5A);
        check_fwe_asserted();
        $display("Test 11 PASSED");

        // ============================================
        // Test 12: MSB-first capture with Mode 1
        // ============================================
        $display("Test 12: MSB-first capture with Mode 1");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b01, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h5A);
            end
        join
        check_rd(8'h5A);
        check_isr(8'h5A);
        check_fwe_asserted();
        $display("Test 12 PASSED");

        // ============================================
        // Test 13: LSB-first capture with Mode 2 (CPOL=1, CPHA=0)
        // ============================================
        $display("Test 13: LSB-first capture with Mode 2");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h3C);
            end
        join
        check_rd(8'h3C);
        check_isr(8'h3C);
        check_fwe_asserted();
        $display("Test 13 PASSED");

        // ============================================
        // Test 14: MSB-first capture with Mode 2
        // ============================================
        $display("Test 14: MSB-first capture with Mode 2");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b10, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h3C);
            end
        join
        check_rd(8'h3C);
        check_isr(8'h3C);
        check_fwe_asserted();
        $display("Test 14 PASSED");

        // ============================================
        // Test 15: LSB-first capture with Mode 3 (CPOL=1, CPHA=1)
        // ============================================
        $display("Test 15: LSB-first capture with Mode 3");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'hC3);
            end
        join
        check_rd(8'hC3);
        check_isr(8'hC3);
        check_fwe_asserted();
        $display("Test 15 PASSED");

        // ============================================
        // Test 16: MSB-first capture with Mode 3
        // ============================================
        $display("Test 16: MSB-first capture with Mode 3");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b11, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'hC3);
            end
        join
        check_rd(8'hC3);
        check_isr(8'hC3);
        check_fwe_asserted();
        $display("Test 16 PASSED");

        // ============================================
        // Test 17: LSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 17: LSB-first capture with Rate=1");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h77);
            end
        join
        check_rd(8'h77);
        check_isr(8'h77);
        check_fwe_asserted();
        $display("Test 17 PASSED");

        // ============================================
        // Test 18: MSB-first capture with slower rate (Rate=1)
        // ============================================
        $display("Test 18: MSB-first capture with Rate=1");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b001);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h77);
            end
        join
        check_rd(8'h77);
        check_isr(8'h77);
        check_fwe_asserted();
        $display("Test 18 PASSED");

        // ============================================
        // Test 19: LSB-first capture with Rate=2
        // ============================================
        $display("Test 19: LSB-first capture with Rate=2");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h88);
            end
        join
        check_rd(8'h88);
        check_isr(8'h88);
        check_fwe_asserted();
        $display("Test 19 PASSED");

        // ============================================
        // Test 20: MSB-first capture with Rate=2
        // ============================================
        $display("Test 20: MSB-first capture with Rate=2");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b010);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h88);
            end
        join
        check_rd(8'h88);
        check_isr(8'h88);
        check_fwe_asserted();
        $display("Test 20 PASSED");

        // ============================================
        // Test 21: Verify FRE is asserted at end of frame
        // ============================================
        $display("Test 21: Verify FRE assertion");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h99);
            end
        join
        check_fre_asserted();
        $display("Test 21 PASSED");

        // ============================================
        // Test 22: Multiple consecutive transactions
        // ============================================
        $display("Test 22: Multiple consecutive transactions");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_lsb_first(8'h11);
            end
        join
        check_rd(8'h11);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_lsb_first(8'h22);
            end
        join
        check_rd(8'h22);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_lsb_first(8'h33);
            end
        join
        check_rd(8'h33);
        $display("Test 22 PASSED");

        // ============================================
        // Test 23: MSB-first multiple consecutive transactions
        // ============================================
        $display("Test 23: MSB-first multiple consecutive transactions");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        // Transaction 1
        fork
            begin
                start_transaction(9'h0AA);
            end
            begin
                drive_miso_msb_first(8'h44);
            end
        join
        check_rd(8'h44);
        // Transaction 2
        fork
            begin
                start_transaction(9'h0BB);
            end
            begin
                drive_miso_msb_first(8'h55);
            end
        join
        check_rd(8'h55);
        // Transaction 3
        fork
            begin
                start_transaction(9'h0CC);
            end
            begin
                drive_miso_msb_first(8'h66);
            end
        join
        check_rd(8'h66);
        $display("Test 23 PASSED");

        // ============================================
        // Test 24: LSB-first capture with TD[8]=1 (read operation)
        // ============================================
        $display("Test 24: LSB-first capture with TD[8]=1");
        test_count = test_count + 1;
        configure_spi(1'b1, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA); // TD[8]=1
            end
            begin
                drive_miso_lsb_first(8'h7E);
            end
        join
        check_rd(8'h7E);
        check_isr(8'h7E);
        check_fwe_asserted();
        $display("Test 24 PASSED");

        // ============================================
        // Test 25: MSB-first capture with TD[8]=1
        // ============================================
        $display("Test 25: MSB-first capture with TD[8]=1");
        test_count = test_count + 1;
        configure_spi(1'b0, 2'b00, 3'b000);
        fork
            begin
                start_transaction(9'h1AA);
            end
            begin
                drive_miso_msb_first(8'h7E);
            end
        join
        check_rd(8'h7E);
        check_isr(8'h7E);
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
    // These are used to observe internal state for verification
    wire [2:0] BitCnt;
    wire       TC_BitCnt;
    wire       Ld;
    wire       CE_BitCnt;

    // Hierarchical access to internal signals
    // Note: Icarus Verilog supports hierarchical references
    assign BitCnt    = dut.BitCnt;
    assign TC_BitCnt = dut.TC_BitCnt;
    assign Ld        = dut.Ld;
    assign CE_BitCnt = dut.CE_BitCnt;

    // Task: Apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Configure SPI parameters
    task automatic configure(input bit lsb_val, input bit [1:0] mode_val, input bit [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task: Start a transfer by asserting DAV with data
    task automatic start_transfer(input bit [8:0] tx_data);
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for a specific number of CE_BitCnt events
    // Returns when the specified number of CE_BitCnt pulses have been observed
    task automatic wait_ce_bitcnt(input int count);
        int seen;
        seen = 0;
        while (seen < count) begin
            @(posedge Clk);
            if (CE_BitCnt === 1'b1)
                seen = seen + 1;
        end
    endtask

    // Task: Wait until Ld is asserted
    task automatic wait_ld();
        while (Ld !== 1'b1) begin
            @(posedge Clk);
        end
    endtask

    // Task: Wait until TC_BitCnt is asserted
    task automatic wait_tc();
        while (TC_BitCnt !== 1'b1) begin
            @(posedge Clk);
        end
    endtask

    // Task: Wait for a number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Description: Verify BitCnt resets to 7 when Ld is asserted (new transfer)
    //              and when terminal count is reached.
    // =========================================================================
    task automatic test_bit_counter_reset();
        $display("--- Test: bit_counter_reset ---");

        // Configure: MSB-first, Mode 0, Rate 0 (fastest)
        configure(1'b0, 2'b00, 3'b000);

        // Start a transfer
        start_transfer(9'h100);  // TD[8]=1, data=0x00

        // Wait for Ld to be asserted
        wait_ld();

        // After Ld, BitCnt should be 7
        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After Ld, BitCnt expected 7, got %0d", BitCnt); end
        end

        // Now wait for the transfer to complete (TC_BitCnt asserted)
        wait_tc();

        // At TC_BitCnt, BitCnt should be 0
        if (BitCnt !== 3'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] At TC_BitCnt, BitCnt expected 0, got %0d", BitCnt); end
        end

        // After TC_BitCnt, on the next CE_BitCnt, BitCnt should reset to 7
        // Wait for the next CE_BitCnt after TC
        wait_ce_bitcnt(1);

        // Now BitCnt should be 7 again (reset after terminal count)
        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After TC and next CE, BitCnt expected 7, got %0d", BitCnt); end
        end

        // Verify that starting another transfer also resets to 7
        // Wait for SS to go high (transfer complete)
        while (SS !== 1'b1) begin
            @(posedge Clk);
        end

        // Start a new transfer
        start_transfer(9'h055);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After second Ld, BitCnt expected 7, got %0d", BitCnt); end
        end

        $display("PASS: bit_counter_reset");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Description: Verify BitCnt decrements on each CE_BitCnt event.
    // =========================================================================
    task automatic test_bit_counter_decrement();
        int prev_cnt;
        int i;

        $display("--- Test: bit_counter_decrement ---");

        // Configure: MSB-first, Mode 0, Rate 0
        configure(1'b0, 2'b00, 3'b000);

        // Start a transfer
        start_transfer(9'h100);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt); end
        end

        // Track decrements through all 8 bits
        prev_cnt = 7;
        for (i = 0; i < 8; i++) begin
            // Wait for one CE_BitCnt event
            wait_ce_bitcnt(1);
            @(posedge Clk);

            // BitCnt should have decremented by 1
            if (BitCnt !== ((prev_cnt - 1) & 3'd7)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After CE_BitCnt %0d, BitCnt expected %0d, got %0d",
                       i, (prev_cnt - 1) & 3'd7, BitCnt); end
            end
            prev_cnt = BitCnt;
        end

        // After 8 decrements, should be at 0 and TC asserted
        if (BitCnt !== 3'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 CE_BitCnt events, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After 8 CE_BitCnt events, TC_BitCnt expected 1, got %0d", TC_BitCnt); end
        end

        $display("PASS: bit_counter_decrement");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Description: Verify TC_BitCnt is asserted exactly when BitCnt reaches 0.
    // =========================================================================
    task automatic test_terminal_count_reached();
        int i;

        $display("--- Test: terminal_count_reached ---");

        // Configure: MSB-first, Mode 0, Rate 0
        configure(1'b0, 2'b00, 3'b000);

        // Start a transfer
        start_transfer(9'h100);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] Initial BitCnt expected 7, got %0d", BitCnt); end
        end

        // TC should NOT be asserted when BitCnt != 0
        if (TC_BitCnt !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt); end
        end

        // Step through each bit, verifying TC is only asserted at 0
        for (i = 0; i < 7; i++) begin
            wait_ce_bitcnt(1);
            @(posedge Clk);

            // TC should be 0 for all non-zero BitCnt values
            if (TC_BitCnt !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt); end
            end
        end

        // After 7 decrements, BitCnt should be 0 and TC should be 1
        wait_ce_bitcnt(1);
        @(posedge Clk);

        if (BitCnt !== 3'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After final decrement, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt); end
        end

        // After TC, on next CE_BitCnt, BitCnt resets to 7 and TC deasserts
        wait_ce_bitcnt(1);
        @(posedge Clk);

        if (BitCnt !== 3'd7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After TC reset, BitCnt expected 7, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] After TC reset, TC_BitCnt should be 0, got %0d", TC_BitCnt); end
        end

        // Test with LSB-first configuration
        // Wait for current transfer to complete
        while (SS !== 1'b1) begin
            @(posedge Clk);
        end

        configure(1'b1, 2'b00, 3'b000);  // LSB-first
        start_transfer(9'h100);
        wait_ld();

        @(posedge Clk);
        if (BitCnt !== 3'd7) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After Ld, BitCnt expected 7, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=7, got %0d", TC_BitCnt); end
        end

        // Step through all bits
        for (i = 0; i < 7; i++) begin
            wait_ce_bitcnt(1);
            @(posedge Clk);
            if (TC_BitCnt !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 0 when BitCnt=%0d, got %0d", BitCnt, TC_BitCnt); end
            end
        end

        wait_ce_bitcnt(1);
        @(posedge Clk);
        if (BitCnt !== 3'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: After final decrement, BitCnt expected 0, got %0d", BitCnt); end
        end
        if (TC_BitCnt !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] LSB-first: TC_BitCnt should be 1 when BitCnt=0, got %0d", TC_BitCnt); end
        end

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
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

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

    // Helper: provide MISO bit stream for a full byte
    // Drives MISO on negedge Clk to avoid races with DUT sampling
    task drive_miso_byte(input [7:0] data, input bit lsb);
        integer i;
        if (lsb) begin
            for (i = 0; i < 8; i++) begin
                @(negedge Clk);
                MISO <= data[i];
            end
        end else begin
            for (i = 7; i >= 0; i--) begin
                @(negedge Clk);
                MISO <= data[i];
            end
        end
        // Return MISO to 0 after byte
        @(negedge Clk);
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
    // Returns received data in expected_rd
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
                // Drive MISO data
                drive_miso_byte(miso_data, lsb);
            end
            begin
                // Start transaction
                start_transaction(td_val);
                // Wait for FWE assertion
                wait_fwe_asserted(5000);
                // Capture RD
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
        td_byte   = 9'h100;  // TD[8]=1, data=0x00 (data doesn't matter for FWE)
        run_spi_transaction(td_byte, miso_byte, 1'b0, 2'b00, 3'b000, captured_rd);

        // Check received data
        if (captured_rd !== miso_byte) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] MSB-first Mode0: Expected RD=0x%02h, got 0x%02h",
                   miso_byte, captured_rd); end
        end

        // FWE should have been asserted (checked in run_spi_transaction)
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
        //    We'll start a transaction and check FWE during the first few SCK cycles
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
        // Drive MISO data to allow completion
        fork
            begin
                drive_miso_byte(8'h00, 1'b0);
            end
            begin
                wait_fwe_asserted(5000);
            end
        join

        // 4. After transaction completes and FWE asserts, it should deassert
        //    (FWE is a pulse, check it goes back to 0)
        wait_clks(5);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE did not deassert after transaction completion"); end
        end
        $display("  After transaction: FWE deasserted (correct)");

        // 5. Without DAV assertion, FWE should never assert
        do_reset();
        configure(1'b0, 2'b00, 3'b000);
        // Do not assert DAV, just wait
        check_fwe_not_asserted(100);
        $display("  Without DAV: FWE remains 0 (correct)");

        // 6. With DAV but no MISO clocking (MISO static), FWE should not assert
        //    until the full byte is received. Since we don't drive MISO properly,
        //    the transaction will still complete (MISO is sampled as 0).
        //    Actually, the DUT will still complete the transaction and assert FWE.
        //    To test "not ready", we check that FWE is not asserted BEFORE the
        //    terminal count is reached.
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
        // Wait for completion (MISO=0 by default, so transaction will complete)
        wait_fwe_asserted(5000);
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
    tb_REQ_LOAD_AND_START u_REQ_LOAD_AND_START();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
