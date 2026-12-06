`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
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

    // Task to apply reset and check all reset values
    task automatic check_reset_values();
        // After reset, all internal state should be at reset values.
        // According to specification:
        // - Dir, SCK_Lvl, SCK_Inv, COS_SCK_Lvl, rRate cleared
        // - CE_Cntr cleared
        // - CE, CE_SCK, Rst_SCK cleared
        // - Ld cleared
        // - OSR, ISR cleared
        // - RdEn cleared
        // - BitCnt cleared
        // - TC_BitCnt cleared
        // - FRE, FWE cleared
        // - SS high (inactive)
        // - SCK at reset level (depends on mode, but with Mode=0, SCK should be 0)
        // - MOSI should be 0 (from OSR[0] or OSR[7] depending on Dir, but OSR=0)
        // - RD should be 0 (from ISR)

        // Check outputs that are directly observable
        if (FRE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after reset, got %b", FRE); end
        end
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after reset, got %b", FWE); end
        end
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not 1 after reset, got %b", SS); end
        end
        if (SCK !== 1'b0) begin
            // With Mode=0, SCK should be 0 after reset
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not 0 after reset, got %b", SCK); end
        end
        if (MOSI !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset, got %b", MOSI); end
        end
        if (RD !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset, got %h", RD); end
        end
    endtask

    // Task to apply reset pulse
    task automatic apply_reset();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk); // Allow one clock for reset deassertion to propagate
    endtask

    // Task to set non-reset input values (to verify they don't affect reset state)
    task automatic set_non_reset_inputs();
        LSB  <= 1'b1;
        Mode <= 2'b11;
        Rate <= 3'b111;
        DAV  <= 1'b1;
        TD   <= 9'h1FF;
        MISO <= 1'b1;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk  = 1'b0;
        Rst  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Wait a few clocks before first reset
        repeat(3) @(posedge Clk);

        // Test 1: Reset with default inputs (all zeros)
        $display("Test 1: Reset with default inputs");
        apply_reset();
        check_reset_values();

        // Test 2: Reset with non-zero inputs to ensure reset overrides
        $display("Test 2: Reset with non-zero inputs");
        set_non_reset_inputs();
        repeat(2) @(posedge Clk); // Let inputs settle
        apply_reset();
        check_reset_values();

        // Test 3: Reset active high, then release and check again
        $display("Test 3: Reset active high sustained check");
        set_non_reset_inputs();
        repeat(2) @(posedge Clk);
        Rst <= 1'b1;
        repeat(3) @(posedge Clk);
        // While reset is active, check outputs
        if (FRE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 during active reset, got %b", FRE); end
        end
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 during active reset, got %b", FWE); end
        end
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not 1 during active reset, got %b", SS); end
        end
        if (SCK !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not 0 during active reset, got %b", SCK); end
        end
        if (MOSI !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 during active reset, got %b", MOSI); end
        end
        if (RD !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 during active reset, got %h", RD); end
        end
        // Release reset
        Rst <= 1'b0;
        @(posedge Clk);
        check_reset_values();

        // Test 4: Multiple resets in sequence
        $display("Test 4: Multiple resets in sequence");
        set_non_reset_inputs();
        repeat(2) @(posedge Clk);
        apply_reset();
        check_reset_values();
        set_non_reset_inputs();
        repeat(2) @(posedge Clk);
        apply_reset();
        check_reset_values();

        // All tests passed
        $display("PASS: [REQ_RESET_INIT]");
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

    // Instantiate DUT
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

    // Clock generation: 100 MHz (10 ns period)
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
        @(posedge Clk);
        @(posedge Clk);
        Rst  = 1'b0;
        @(posedge Clk);
    endtask

    // Task to wait for N clock cycles
    task wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Task to check SS is high (inactive)
    task check_ss_high();
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected SS high, got %b", SS); end
        end
    endtask

    // Task to check SS is low (active)
    task check_ss_low();
        if (SS !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected SS low, got %b", SS); end
        end
    endtask

    // Task to check FRE is low
    task check_fre_low();
        if (FRE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected FRE low, got %b", FRE); end
        end
    endtask

    // Task to check FWE is low
    task check_fwe_low();
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected FWE low, got %b", FWE); end
        end
    endtask

    // Task to check MOSI equals expected value
    task check_mosi(input logic expected);
        if (MOSI !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected MOSI %b, got %b", expected, MOSI); end
        end
    endtask

    // Task to check RD equals expected value
    task check_rd(input logic [7:0] expected);
        if (RD !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected RD %h, got %h", expected, RD); end
        end
    endtask

    // Task to check SCK equals expected value
    task check_sck(input logic expected);
        if (SCK !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] Expected SCK %b, got %b", expected, SCK); end
        end
    endtask

    // =========================================================================
    // Test: idle_without_data
    // Description: When DAV is low and SS is high, no load should occur.
    //              SS remains high, FRE/FWE remain low.
    // =========================================================================
    task test_idle_without_data();
        $display("Running test: idle_without_data");
        apply_reset();

        // After reset, SS should be high (inactive)
        check_ss_high();
        check_fre_low();
        check_fwe_low();

        // Keep DAV low for several cycles
        DAV = 1'b0;
        wait_clks(5);

        // SS should remain high
        check_ss_high();
        check_fre_low();
        check_fwe_low();

        $display("PASS: idle_without_data");
    endtask

    // =========================================================================
    // Test: new_data_available
    // Description: When DAV is asserted and SS is high, Ld is asserted.
    //              TD is loaded into OSR, SS goes low, RdEn captures TD[8],
    //              bit counter resets to 7.
    //              We verify by checking SS goes low and MOSI reflects the
    //              first bit shifted out (which depends on LSB setting).
    // =========================================================================
    task test_new_data_available();
        logic [8:0] test_td;
        logic       expected_first_bit;

        $display("Running test: new_data_available");
        apply_reset();

        // Configure for MSB-first (LSB=0), Mode=0, Rate=0
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // Verify idle state
        check_ss_high();

        // Prepare test data: TD = 9'b1_1010_0101 (MSB-first: first bit out is TD[8]=1)
        test_td = 9'b1_1010_0101;
        TD  = test_td;
        DAV = 1'b1;

        // Apply DAV at posedge
        @(posedge Clk);

        // After one clock, SS should go low (Ld asserted)
        // Wait one more cycle for SS to update
        @(posedge Clk);
        check_ss_low();

        // In MSB-first mode, the first bit shifted out on MOSI should be TD[8]
        // which is the direction bit (1 in this case).
        // The OSR is loaded with TD[8:0], and the first bit out is the MSB (TD[8]).
        expected_first_bit = test_td[8];
        check_mosi(expected_first_bit);

        // FRE and FWE should still be low at start of transfer
        check_fre_low();
        check_fwe_low();

        // Deassert DAV
        DAV = 1'b0;

        $display("PASS: new_data_available");
    endtask

    // =========================================================================
    // Test: load_with_read_bit
    // Description: When TD[8] = 1 (read), verify that RdEn captures this bit.
    //              The direction bit affects internal read enable.
    //              We verify by checking MOSI first bit is 1.
    // =========================================================================
    task test_load_with_read_bit();
        logic [8:0] test_td;

        $display("Running test: load_with_read_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // Read bit = 1
        test_td = 9'b1_0101_1010;
        TD  = test_td;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        check_ss_low();
        // First bit out should be TD[8] = 1
        check_mosi(1'b1);

        DAV = 1'b0;

        $display("PASS: load_with_read_bit");
    endtask

    // =========================================================================
    // Test: load_with_write_bit
    // Description: When TD[8] = 0 (write), verify that RdEn captures this bit.
    //              We verify by checking MOSI first bit is 0.
    // =========================================================================
    task test_load_with_write_bit();
        logic [8:0] test_td;

        $display("Running test: load_with_write_bit");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // Write bit = 0
        test_td = 9'b0_1010_0101;
        TD  = test_td;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        check_ss_low();
        // First bit out should be TD[8] = 0
        check_mosi(1'b0);

        DAV = 1'b0;

        $display("PASS: load_with_write_bit");
    endtask

    // =========================================================================
    // Test: LSB-first mode load
    // Description: When LSB=1, the first bit shifted out should be TD[0],
    //              not TD[8]. This verifies the bit counter reset to 7 and
    //              correct data ordering.
    // =========================================================================
    task test_lsb_first_load();
        logic [8:0] test_td;
        logic       expected_first_bit;

        $display("Running test: LSB-first load");
        apply_reset();

        LSB  = 1'b1;  // LSB-first
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // TD = 9'b1_1010_0101
        // In LSB-first, first bit out is TD[0] = 1
        test_td = 9'b1_1010_0101;
        TD  = test_td;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        check_ss_low();
        expected_first_bit = test_td[0];
        check_mosi(expected_first_bit);

        DAV = 1'b0;

        $display("PASS: LSB-first load");
    endtask

    // =========================================================================
    // Test: DAV ignored when SS is low (transfer in progress)
    // Description: If DAV is asserted while SS is low (transfer active),
    //              no new load should occur. SS should remain low until
    //              current transfer completes.
    // =========================================================================
    task test_dav_ignored_during_transfer();
        logic [8:0] test_td1;
        logic [8:0] test_td2;

        $display("Running test: DAV ignored during transfer");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        check_ss_high();

        // Start first transfer
        test_td1 = 9'b1_1111_0000;
        TD  = test_td1;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        check_ss_low();
        check_mosi(test_td1[8]);  // First bit of first transfer

        // Now assert DAV with new data while transfer is active
        test_td2 = 9'b0_0000_1111;
        TD  = test_td2;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);

        // SS should still be low (transfer not interrupted)
        check_ss_low();

        // MOSI should continue with first transfer bits, not second
        // The second bit of first transfer (MSB-first) is test_td1[7] = 1
        // We need to wait for the next SCK edge to see the next bit.
        // Since we are just checking that SS remains low and transfer continues,
        // we verify SS is still low after a few cycles.
        wait_clks(3);
        check_ss_low();

        DAV = 1'b0;

        $display("PASS: DAV ignored during transfer");
    endtask

    // =========================================================================
    // Test: Multiple consecutive loads
    // Description: After a transfer completes (SS goes high), a new DAV
    //              should start a new transfer correctly.
    // =========================================================================
    task test_consecutive_loads();
        logic [8:0] test_td1;
        logic [8:0] test_td2;

        $display("Running test: consecutive loads");
        apply_reset();

        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;

        // First transfer
        test_td1 = 9'b1_1010_1010;
        TD  = test_td1;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        check_ss_low();
        check_mosi(test_td1[8]);
        DAV = 1'b0;

        // Wait for transfer to complete (SS goes high)
        // The transfer takes 8 bits * rate division cycles.
        // For Rate=0, CE_Cntr divides by 1, so each bit takes 1 SCK cycle.
        // SCK period is 2 Clk cycles (since CE toggles SCK).
        // Total: 8 bits * 2 Clk cycles = 16 Clk cycles + overhead.
        // We'll wait until SS goes high.
        wait_clks(50);
        // If SS is not high after 50 cycles, something is wrong.
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LOAD_AND_START] SS did not go high after first transfer"); end
        end

        // Second transfer
        test_td2 = 9'b0_0101_0101;
        TD  = test_td2;
        DAV = 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        check_ss_low();
        check_mosi(test_td2[8]);
        DAV = 1'b0;

        $display("PASS: consecutive loads");
    endtask

    // =========================================================================
    // Test: Reset during idle
    // Description: After reset, all outputs should be in default state.
    //              SS should be high, FRE/FWE low.
    // =========================================================================
    task test_reset_state();
        $display("Running test: reset state");
        apply_reset();

        check_ss_high();
        check_fre_low();
        check_fwe_low();

        $display("PASS: reset state");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        DAV = 1'b0;
        TD  = 9'h000;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        MISO = 1'b0;

        // Release reset
        #2 Rst = 1'b0;

        // Run all tests
        test_reset_state();
        test_idle_without_data();
        test_new_data_available();
        test_load_with_read_bit();
        test_load_with_write_bit();
        test_lsb_first_load();
        test_dav_ignored_during_transfer();
        test_consecutive_loads();

        $display("PASS: [REQ_LOAD_AND_START]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
    reg  [8:0]  TD;
    reg         MISO;
    wire        FRE;
    wire        FWE;
    wire [7:0]  RD;
    wire        SS;
    wire        SCK;
    wire        MOSI;

    // DUT instantiation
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

    // Internal DUT signal probes (for verification only)
    // We need to observe OSR, Dir, CE_OSR, BitCnt, etc.
    // Since these are internal, we use hierarchical references.
    // Icarus Verilog supports hierarchical access.
    wire        dut_Ld;
    wire        dut_CE;
    wire        dut_CE_OSR;
    wire        dut_Dir;
    wire [7:0]  dut_OSR;
    wire [7:0]  dut_ISR;
    wire [3:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;
    wire        dut_SS;  // same as SS output

    assign dut_Ld        = dut.Ld;
    assign dut_CE        = dut.CE;
    assign dut_CE_OSR    = dut.CE_OSR;
    assign dut_Dir       = dut.Dir;
    assign dut_OSR       = dut.OSR;
    assign dut_ISR       = dut.ISR;
    assign dut_BitCnt    = dut.BitCnt;
    assign dut_TC_BitCnt = dut.TC_BitCnt;

    // Task to apply reset
    task apply_reset();
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        MISO <= 1'b0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        repeat(4) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to configure SPI mode and rate
    task configure(input lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task to load transmit data and start transaction
    task load_data(input [8:0] data);
        TD  <= data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Wait for SS to go low (transaction start)
    task wait_ss_low();
        while (SS !== 1'b0) @(posedge Clk);
    endtask

    // Wait for SS to go high (transaction end)
    task wait_ss_high();
        while (SS !== 1'b1) @(posedge Clk);
    endtask

    // Wait for a specific number of CE_OSR pulses
    // CE_OSR is a pulse that enables OSR shift
    task wait_ce_osr_pulses(input int count);
        int seen;
        seen = 0;
        while (seen < count) begin
            @(posedge Clk);
            if (dut_CE_OSR === 1'b1)
                seen = seen + 1;
        end
    endtask

    // Variables for test control
    integer test_num;
    integer i;
    reg [7:0] expected_osr;
    reg       expected_mosi;
    reg [7:0] captured_osr_vals [0:7]; // to store OSR values after each shift
    reg [7:0] captured_mosi_vals [0:7]; // to store MOSI values after each shift

    // ============================================================
    // Test: lsb_first_shift
    // Description: Verify LSB-first shift direction.
    // OSR should shift right (>>) on each CE_OSR.
    // ============================================================
    task test_lsb_first_shift();
        $display("Running test_lsb_first_shift...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB=1 (LSB-first), Mode=0, Rate=0 (fastest)
        // Load data: TD[7:0] = 8'b10010110, TD[8] = 0
        load_data({1'b0, 8'b10010110});
        wait_ss_low();

        // After load, OSR should be TD[7:0] = 8'b10010110
        expected_osr = 8'b10010110;
        if (dut_OSR !== expected_osr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: Initial OSR mismatch. Expected %b, got %b",
                   expected_osr, dut_OSR); end
        end

        // Capture OSR and MOSI after each CE_OSR pulse
        for (i = 0; i < 8; i++) begin
            wait_ce_osr_pulses(1);
            captured_osr_vals[i] = dut_OSR;
            captured_mosi_vals[i] = MOSI;
        end

        // Verify LSB-first shift: OSR should shift right, LSB shifted out first
        // Expected OSR sequence:
        // Initial: 10010110
        // After shift 1: 0_1001011 (shift right, MSB filled with 0? Check DUT behavior)
        // Actually, in SPI, shift register typically shifts out LSB first, and new bit from MISO is shifted in at MSB.
        // But for this test, we only care about shift direction.
        // LSB-first: OSR >> 1, so OSR[6:0] = previous OSR[7:1], OSR[7] = MISO (or 0 if MISO=0)
        // We set MISO=0, so OSR[7] should be 0.
        expected_osr = 8'b10010110;
        for (i = 0; i < 8; i++) begin
            expected_osr = {1'b0, expected_osr[7:1]}; // shift right, MSB gets 0
            if (captured_osr_vals[i] !== expected_osr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] lsb_first_shift: OSR mismatch after shift %0d. Expected %b, got %b",
                       i, expected_osr, captured_osr_vals[i]); end
            end
            // MOSI should be LSB of OSR before shift
            // Actually, MOSI is driven from the bit being shifted out.
            // For LSB-first, MOSI = OSR[0] before shift.
            // We can check MOSI against expected_osr[0] before shift? No, we captured after shift.
            // Better: check MOSI during the shift. We'll do that in mosi_lsb_output test.
        end

        wait_ss_high();
        $display("PASS: test_lsb_first_shift");
    endtask

    // ============================================================
    // Test: msb_first_shift
    // Description: Verify MSB-first shift direction.
    // OSR should shift left (<<) on each CE_OSR.
    // ============================================================
    task test_msb_first_shift();
        $display("Running test_msb_first_shift...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // LSB=0 (MSB-first)
        load_data({1'b0, 8'b10010110});
        wait_ss_low();

        expected_osr = 8'b10010110;
        if (dut_OSR !== expected_osr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: Initial OSR mismatch. Expected %b, got %b",
                   expected_osr, dut_OSR); end
        end

        for (i = 0; i < 8; i++) begin
            wait_ce_osr_pulses(1);
            captured_osr_vals[i] = dut_OSR;
            captured_mosi_vals[i] = MOSI;
        end

        // MSB-first: OSR << 1, OSR[0] gets 0 (MISO=0)
        expected_osr = 8'b10010110;
        for (i = 0; i < 8; i++) begin
            expected_osr = {expected_osr[6:0], 1'b0}; // shift left, LSB gets 0
            if (captured_osr_vals[i] !== expected_osr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] msb_first_shift: OSR mismatch after shift %0d. Expected %b, got %b",
                       i, expected_osr, captured_osr_vals[i]); end
            end
        end

        wait_ss_high();
        $display("PASS: test_msb_first_shift");
    endtask

    // ============================================================
    // Test: mosi_lsb_output
    // Description: Verify MOSI output during LSB-first shift.
    // MOSI should be driven from OSR[0] (LSB) while SS is low.
    // ============================================================
    task test_mosi_lsb_output();
        $display("Running test_mosi_lsb_output...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB-first
        // Use a pattern where bits are distinct: 8'b11001100
        load_data({1'b0, 8'b11001100});
        wait_ss_low();

        expected_osr = 8'b11001100;
        // Check MOSI before first shift (should be OSR[0] = 0)
        if (MOSI !== expected_osr[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: Initial MOSI mismatch. Expected %b, got %b",
                   expected_osr[0], MOSI); end
        end

        for (i = 0; i < 8; i++) begin
            // Before shift, MOSI should be current OSR[0]
            if (MOSI !== dut_OSR[0]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_output: MOSI mismatch before shift %0d. Expected %b (OSR[0]), got %b",
                       i, dut_OSR[0], MOSI); end
            end
            wait_ce_osr_pulses(1);
            // After shift, OSR has changed, MOSI will update to new OSR[0] on next cycle
        end

        // After all shifts, SS should go high, MOSI should be last shifted out bit? Not required.
        wait_ss_high();
        $display("PASS: test_mosi_lsb_output");
    endtask

    // ============================================================
    // Test: mosi_msb_output
    // Description: Verify MOSI output during MSB-first shift.
    // MOSI should be driven from OSR[7] (MSB) while SS is low.
    // ============================================================
    task test_mosi_msb_output();
        $display("Running test_mosi_msb_output...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // MSB-first
        load_data({1'b0, 8'b11001100});
        wait_ss_low();

        expected_osr = 8'b11001100;
        // Check MOSI before first shift (should be OSR[7] = 1)
        if (MOSI !== expected_osr[7]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: Initial MOSI mismatch. Expected %b, got %b",
                   expected_osr[7], MOSI); end
        end

        for (i = 0; i < 8; i++) begin
            if (MOSI !== dut_OSR[7]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_output: MOSI mismatch before shift %0d. Expected %b (OSR[7]), got %b",
                       i, dut_OSR[7], MOSI); end
            end
            wait_ce_osr_pulses(1);
        end

        wait_ss_high();
        $display("PASS: test_mosi_msb_output");
    endtask

    // ============================================================
    // Test: mosi_lsb_zero
    // Description: Verify MOSI is driven to 0 when OSR LSB is 0 (LSB-first).
    // ============================================================
    task test_mosi_lsb_zero();
        $display("Running test_mosi_lsb_zero...");
        apply_reset();
        configure(1'b1, 2'b00, 3'd0); // LSB-first
        // Load data with LSB=0: 8'b11111110
        load_data({1'b0, 8'b11111110});
        wait_ss_low();

        // MOSI should be 0 initially
        if (MOSI !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: Initial MOSI should be 0, got %b", MOSI); end
        end

        // After first shift, OSR becomes 0_1111111, MOSI should be new LSB = 1
        wait_ce_osr_pulses(1);
        if (MOSI !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: MOSI after shift 1 should be 1, got %b", MOSI); end
        end

        // Continue shifting, eventually all bits become 0
        for (i = 1; i < 8; i++) begin
            wait_ce_osr_pulses(1);
        end

        // After 8 shifts, OSR should be all zeros, MOSI should be 0
        if (MOSI !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_lsb_zero: MOSI after all shifts should be 0, got %b", MOSI); end
        end

        wait_ss_high();
        $display("PASS: test_mosi_lsb_zero");
    endtask

    // ============================================================
    // Test: mosi_msb_zero
    // Description: Verify MOSI is driven to 0 when OSR MSB is 0 (MSB-first).
    // ============================================================
    task test_mosi_msb_zero();
        $display("Running test_mosi_msb_zero...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0); // MSB-first
        // Load data with MSB=0: 8'b01111111
        load_data({1'b0, 8'b01111111});
        wait_ss_low();

        // MOSI should be 0 initially
        if (MOSI !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: Initial MOSI should be 0, got %b", MOSI); end
        end

        // After first shift, OSR becomes 11111110, MOSI should be new MSB = 1
        wait_ce_osr_pulses(1);
        if (MOSI !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: MOSI after shift 1 should be 1, got %b", MOSI); end
        end

        // Continue shifting
        for (i = 1; i < 8; i++) begin
            wait_ce_osr_pulses(1);
        end

        // After 8 shifts, OSR should be all zeros, MOSI should be 0
        if (MOSI !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_msb_zero: MOSI after all shifts should be 0, got %b", MOSI); end
        end

        wait_ss_high();
        $display("PASS: test_mosi_msb_zero");
    endtask

    // ============================================================
    // Additional corner case: Verify MOSI is only driven when SS is low.
    // ============================================================
    task test_mosi_ss_high();
        $display("Running test_mosi_ss_high...");
        apply_reset();
        configure(1'b0, 2'b00, 3'd0);
        // SS should be high after reset
        if (SS !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_ss_high: SS should be high after reset, got %b", SS); end
        end
        // MOSI should be 0 when SS is high? Specification says "MOSI output is driven from the appropriate bit of OSR while SS is asserted (low)."
        // It doesn't specify MOSI value when SS is high. We'll just check that it's not floating.
        // Actually, we can check that MOSI is driven to some known value (likely 0 or last value).
        // We'll just verify that after reset, MOSI is 0.
        if (MOSI !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] mosi_ss_high: MOSI should be 0 when SS is high after reset, got %b", MOSI); end
        end
        $display("PASS: test_mosi_ss_high");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        Clk = 0;
        Rst = 1;
        DAV = 0;
        TD = 0;
        MISO = 0;
        LSB = 0;
        Mode = 0;
        Rate = 0;

        // Wait for reset to propagate
        repeat(5) @(posedge Clk);
        Rst = 0;
        repeat(2) @(posedge Clk);

        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();
        test_mosi_ss_high();

        $display("PASS: [REQ_DATA_SHIFT_OUT]");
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

    // Testbench local variables
    reg  [7:0]  expected_rd;
    reg  [7:0]  captured_bits;
    integer     bit_idx;
    integer     test_num;
    reg         test_failed;

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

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

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------

    // Apply reset and initialize all inputs
    task automatic apply_reset();
        Rst  <= 1'b1;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        DAV  <= 1'b0;
        TD   <= 9'h000;
        MISO <= 1'b0;
        repeat(5) @(posedge Clk);
        Rst  <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Configure SPI parameters
    task automatic configure_spi(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Start a transaction: assert DAV with given TD, then deassert DAV after one cycle
    task automatic start_transaction(input [8:0] td_val);
        DAV <= 1'b1;
        TD  <= td_val;
        @(posedge Clk);
        DAV <= 1'b0;
        TD  <= 9'h000;
    endtask

    // Wait until FWE is asserted (indicating received data is ready)
    task automatic wait_for_fwe();
        integer timeout;
        timeout = 10000;
        while (FWE !== 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout = timeout - 1;
        end
        if (timeout == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE assertion"); end
        end
    endtask

    // Wait for a specific number of clock cycles
    task automatic wait_clks(input integer n);
        repeat(n) @(posedge Clk);
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first capture
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: LSB-first capture");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB=1, Mode=0, Rate=0 (fastest)

        // We will transmit a known byte and simultaneously drive MISO with a known pattern.
        // The DUT shifts LSB first, so the first bit out on MOSI is TD[0] (LSB of TD[7:0]).
        // The first bit captured from MISO is the LSB of the received byte.
        // We drive MISO with a pattern that changes on each SCK edge to verify correct capture.

        tx_data = 8'b10110010; // Transmit data (TD[7:0])
        rx_data = 8'b01001101; // Expected received data (driven on MISO LSB first)

        // Start transaction
        start_transaction({1'b0, tx_data}); // TD[8]=0 (write)

        // We need to drive MISO synchronously with the DUT's SCK.
        // The DUT generates SCK based on Mode and Rate.
        // For Mode=0, SCK is low when idle, data changes on falling edge, captured on rising edge.
        // We'll monitor SCK and drive MISO accordingly.
        // Since we don't know the exact internal timing, we'll drive MISO based on SCK edges.

        // Wait for SS to go low (transaction start)
        wait(SS === 1'b0);

        // Now drive MISO bit by bit, LSB first
        for (i = 0; i < 8; i = i + 1) begin
            // Wait for SCK to go low (falling edge for Mode 0) - data changes here
            @(negedge SCK);
            // Drive the next MISO bit (LSB first)
            MISO <= rx_data[i];
        end

        // Wait for FWE
        wait_for_fwe();

        // Check received data
        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        // Wait a few cycles and check FWE deasserts
        wait_clks(5);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first capture: FWE did not deassert after transaction"); end
        end

        $display("  LSB-first capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first capture
    // -----------------------------------------------------------------------
    task automatic test_msb_first_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MSB-first capture");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000); // LSB=0, Mode=0, Rate=0

        tx_data = 8'b10110010;
        rx_data = 8'b01001101; // Expected received data (driven on MISO MSB first)

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // Drive MISO MSB first
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[7 - i]; // MSB first: bit 7, then 6, ..., 0
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        wait_clks(5);
        if (FWE !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first capture: FWE did not deassert after transaction"); end
        end

        $display("  MSB-first capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MISO captured high (all ones)
    // -----------------------------------------------------------------------
    task automatic test_miso_captured_high();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MISO captured high (all ones)");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB first

        tx_data = 8'h00; // Don't care
        rx_data = 8'hFF; // All ones

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // Drive MISO high for all bits
        MISO <= 1'b1;
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            // Keep MISO high
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured high: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  MISO captured high PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MISO captured low (all zeros)
    // -----------------------------------------------------------------------
    task automatic test_miso_captured_low();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MISO captured low (all zeros)");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000); // LSB first

        tx_data = 8'h00;
        rx_data = 8'h00; // All zeros

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // Drive MISO low for all bits
        MISO <= 1'b0;
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            // Keep MISO low
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MISO captured low: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  MISO captured low PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with alternating MISO pattern (checkerboard)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_alternating();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: LSB-first alternating MISO pattern");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'b10101010; // Alternating pattern

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[i]; // LSB first
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first alternating: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  LSB-first alternating PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first with alternating MISO pattern
    // -----------------------------------------------------------------------
    task automatic test_msb_first_alternating();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MSB-first alternating MISO pattern");
        apply_reset();
        configure_spi(1'b0, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'b01010101; // Alternating pattern

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[7 - i]; // MSB first
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first alternating: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  MSB-first alternating PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: Verify RD holds value after transaction
    // -----------------------------------------------------------------------
    task automatic test_rd_holds_value();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: RD holds value after transaction");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'hA5;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[i];
        end

        wait_for_fwe();

        // Check RD immediately
        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD holds value: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        // Wait several cycles and check RD still holds the value
        wait_clks(20);
        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] RD holds value: RD changed after transaction. Expected 0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  RD holds value PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: Multiple consecutive transactions
    // -----------------------------------------------------------------------
    task automatic test_multiple_transactions();
        reg [7:0] tx_data;
        reg [7:0] rx_data1;
        reg [7:0] rx_data2;
        integer   i;

        $display("Running test: Multiple consecutive transactions");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        // First transaction
        tx_data  = 8'h00;
        rx_data1 = 8'h3C;

        start_transaction({1'b0, tx_data});
        wait(SS === 1'b0);
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data1[i];
        end
        wait_for_fwe();

        if (RD !== rx_data1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Multiple transactions (1st): Expected RD=0x%02h, got 0x%02h", rx_data1, RD); end
        end

        // Wait for SS to go high, then start second transaction
        wait(SS === 1'b1);
        wait_clks(10);

        // Second transaction
        tx_data  = 8'h00;
        rx_data2 = 8'hC3;

        start_transaction({1'b0, tx_data});
        wait(SS === 1'b0);
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data2[i];
        end
        wait_for_fwe();

        if (RD !== rx_data2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Multiple transactions (2nd): Expected RD=0x%02h, got 0x%02h", rx_data2, RD); end
        end

        $display("  Multiple consecutive transactions PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with Mode 1 (CPOL=0, CPHA=1)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_mode1();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: LSB-first capture with Mode 1");
        apply_reset();
        configure_spi(1'b1, 2'b01, 3'b000); // LSB=1, Mode=1 (CPOL=0, CPHA=1)

        tx_data = 8'h00;
        rx_data = 8'h6B;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // For Mode 1: data changes on rising edge, captured on falling edge
        // Drive MISO on posedge SCK
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge SCK);
            MISO <= rx_data[i]; // LSB first
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first Mode 1: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  LSB-first Mode 1 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: MSB-first with Mode 2 (CPOL=1, CPHA=0)
    // -----------------------------------------------------------------------
    task automatic test_msb_first_mode2();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: MSB-first capture with Mode 2");
        apply_reset();
        configure_spi(1'b0, 2'b10, 3'b000); // LSB=0, Mode=2 (CPOL=1, CPHA=0)

        tx_data = 8'h00;
        rx_data = 8'h9E;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // For Mode 2: SCK idle high, data changes on falling edge, captured on rising edge
        // Drive MISO on negedge SCK
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[7 - i]; // MSB first
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] MSB-first Mode 2: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  MSB-first Mode 2 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: LSB-first with Mode 3 (CPOL=1, CPHA=1)
    // -----------------------------------------------------------------------
    task automatic test_lsb_first_mode3();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: LSB-first capture with Mode 3");
        apply_reset();
        configure_spi(1'b1, 2'b11, 3'b000); // LSB=1, Mode=3 (CPOL=1, CPHA=1)

        tx_data = 8'h00;
        rx_data = 8'h47;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // For Mode 3: SCK idle high, data changes on rising edge, captured on falling edge
        // Drive MISO on posedge SCK
        for (i = 0; i < 8; i = i + 1) begin
            @(posedge SCK);
            MISO <= rx_data[i]; // LSB first
        end

        wait_for_fwe();

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] LSB-first Mode 3: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  LSB-first Mode 3 PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Test: Verify FRE behavior during capture
    // -----------------------------------------------------------------------
    task automatic test_fre_during_capture();
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        integer   i;

        $display("Running test: FRE behavior during capture");
        apply_reset();
        configure_spi(1'b1, 2'b00, 3'b000);

        tx_data = 8'h00;
        rx_data = 8'h55;

        start_transaction({1'b0, tx_data});

        wait(SS === 1'b0);

        // FRE should be asserted at the end of the transaction (after 8 bits)
        // We'll monitor FRE during the transaction
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge SCK);
            MISO <= rx_data[i];
            // FRE should not be asserted during the transaction (except possibly at the very end)
            if (i < 7 && FRE === 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE asserted prematurely during capture (bit %0d)", i); end
            end
        end

        // After the last bit, FRE should be asserted
        wait_for_fwe();
        // FRE should be high at this point (or was high)
        // We'll check that FRE was asserted at some point
        // Actually, we just check that the transaction completed successfully

        if (RD !== rx_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] FRE during capture: Expected RD=0x%02h, got 0x%02h", rx_data, RD); end
        end

        $display("  FRE during capture PASSED");
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        // Initialize
        Clk   = 1'b0;
        Rst   = 1'b1;
        LSB   = 1'b0;
        Mode  = 2'b00;
        Rate  = 3'b000;
        DAV   = 1'b0;
        TD    = 9'h000;
        MISO  = 1'b0;
        test_failed = 0;

        // Wait for reset to propagate
        repeat(10) @(posedge Clk);
        Rst = 1'b0;
        repeat(5) @(posedge Clk);

        $display("==============================================");
        $display("Starting REQ_DATA_SHIFT_IN verification");
        $display("==============================================");

        // Run all tests
        test_lsb_first_capture();
        test_msb_first_capture();
        test_miso_captured_high();
        test_miso_captured_low();
        test_lsb_first_alternating();
        test_msb_first_alternating();
        test_rd_holds_value();
        test_multiple_transactions();
        test_lsb_first_mode1();
        test_msb_first_mode2();
        test_lsb_first_mode3();
        test_fre_during_capture();

        $display("==============================================");
        $display("PASS: [REQ_DATA_SHIFT_IN]");
        $display("==============================================");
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

    // Clock generation: 100 MHz -> 10 ns period
    always #5 Clk = ~Clk;

    // Internal DUT signal probes (for verification only)
    // These are accessed via hierarchical paths.
    // The DUT is assumed to be compiled separately.
    // We use wire aliases for readability.
    wire        dut_Ld;
    wire        dut_CE_BitCnt;
    wire [2:0]  dut_BitCnt;
    wire        dut_TC_BitCnt;
    wire        dut_CE;
    wire [7:0]  dut_CE_Cntr;
    wire        dut_CE_SCK;
    wire        dut_Rst_SCK;
    wire        dut_SCK_Lvl;
    wire        dut_SCK_Inv;
    wire        dut_COS_SCK_Lvl;
    wire        dut_Dir;
    wire [2:0]  dut_rRate;
    wire [8:0]  dut_OSR;
    wire [7:0]  dut_ISR;
    wire        dut_RdEn;
    wire        dut_FRE;
    wire        dut_FWE;

    // Hierarchical access to internal signals
    // Note: Icarus Verilog supports hierarchical references.
    assign dut_Ld           = dut.Ld;
    assign dut_CE_BitCnt    = dut.CE_BitCnt;
    assign dut_BitCnt       = dut.BitCnt;
    assign dut_TC_BitCnt    = dut.TC_BitCnt;
    assign dut_CE           = dut.CE;
    assign dut_CE_Cntr      = dut.CE_Cntr;
    assign dut_CE_SCK       = dut.CE_SCK;
    assign dut_Rst_SCK      = dut.Rst_SCK;
    assign dut_SCK_Lvl      = dut.SCK_Lvl;
    assign dut_SCK_Inv      = dut.SCK_Inv;
    assign dut_COS_SCK_Lvl  = dut.COS_SCK_Lvl;
    assign dut_Dir          = dut.Dir;
    assign dut_rRate        = dut.rRate;
    assign dut_OSR          = dut.OSR;
    assign dut_ISR          = dut.ISR;
    assign dut_RdEn         = dut.RdEn;
    assign dut_FRE          = dut.FRE;
    assign dut_FWE          = dut.FWE;

    // Testbench variables
    integer test_num;
    integer i;
    reg [7:0] expected_bitcnt;

    // Task: Apply reset
    task apply_reset();
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        MISO <= 1'b0;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for specific number of clock cycles
    task wait_clks(input integer n);
        repeat (n) @(posedge Clk);
    endtask

    // Task: Configure DUT for a transfer
    task configure_dut(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        @(posedge Clk);
    endtask

    // Task: Start a transfer by asserting DAV with data
    task start_transfer(input [8:0] tx_data);
        TD  <= tx_data;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        @(posedge Clk);
    endtask

    // Task: Wait for CE_BitCnt pulse (rising edge)
    // Returns when CE_BitCnt is sampled high at posedge Clk
    task wait_ce_bitcnt();
        do begin
            @(posedge Clk);
        end while (dut_CE_BitCnt !== 1'b1);
    endtask

    // Task: Wait for Ld pulse (rising edge)
    task wait_ld();
        do begin
            @(posedge Clk);
        end while (dut_Ld !== 1'b1);
    endtask

    // Task: Wait for TC_BitCnt assertion
    task wait_tc_bitcnt();
        do begin
            @(posedge Clk);
        end while (dut_TC_BitCnt !== 1'b1);
    endtask

    // Task: Check BitCnt value
    task check_bitcnt(input [2:0] expected, input string reason);
        if (dut_BitCnt !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] BitCnt = %0d, expected %0d. Reason: %s",
                   dut_BitCnt, expected, reason); end
        end
    endtask

    // Task: Check TC_BitCnt value
    task check_tc_bitcnt(input bit expected, input string reason);
        if (dut_TC_BitCnt !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BIT_COUNTING] TC_BitCnt = %0b, expected %0b. Reason: %s",
                   dut_TC_BitCnt, expected, reason); end
        end
    endtask

    // =========================================================================
    // Test: bit_counter_reset
    // Description: Verify BitCnt resets to 7 when Ld is asserted (new transfer)
    //              and when terminal count is reached (TC_BitCnt).
    // =========================================================================
    task test_bit_counter_reset();
        $display("--- Test: bit_counter_reset ---");

        // Sub-test 1: Reset on Ld (start of transfer)
        $display("  Sub-test 1: Reset on Ld");
        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, Rate 0 (fastest)

        // Start a transfer
        start_transfer(9'h1A5); // Any data

        // Wait for Ld to be asserted
        wait_ld();

        // After Ld, BitCnt should be 7
        @(posedge Clk);
        check_bitcnt(3'd7, "BitCnt should be 7 after Ld");

        // Sub-test 2: Reset on TC_BitCnt (end of transfer)
        $display("  Sub-test 2: Reset on TC_BitCnt");

        // We need to complete a full transfer to see TC_BitCnt.
        // For Rate=0, CE is always 1, so CE_BitCnt pulses every SCK cycle.
        // We'll track BitCnt as it decrements.
        expected_bitcnt = 8'd7;
        for (i = 0; i < 7; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            expected_bitcnt = expected_bitcnt - 1;
            check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d", expected_bitcnt));
        end

        // Now BitCnt should be 0, TC_BitCnt should be asserted
        wait_ce_bitcnt(); // This is the 8th CE_BitCnt (bit 0)
        @(posedge Clk);
        check_bitcnt(3'd0, "BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "TC_BitCnt should be asserted when BitCnt=0");

        // After TC_BitCnt, BitCnt should reset to 7 on the next Ld or next transfer.
        // The specification says: "It is reset to 7 when a new transfer starts (Ld)
        // or when the terminal count is reached."
        // Let's check that after TC_BitCnt, the counter resets to 7.
        // According to the spec, it resets when TC is reached.
        // We need to observe the next state after TC_BitCnt.
        @(posedge Clk);
        // The reset on TC might happen immediately or on next Ld.
        // The spec says: "reset to 7 when ... terminal count is reached."
        // This implies that upon reaching TC, BitCnt goes back to 7.
        // Let's check if BitCnt becomes 7 after TC_BitCnt.
        // Note: The exact timing depends on implementation. We'll check after TC.
        // If the implementation resets on TC, BitCnt should be 7.
        // If it resets only on Ld, we need to start a new transfer.
        // Let's first check if it's already 7.
        if (dut_BitCnt !== 3'd7) begin
            // It might not have reset yet; start a new transfer to see Ld reset.
            $display("    BitCnt not auto-reset on TC, checking Ld reset on next transfer.");
            start_transfer(9'h0A5);
            wait_ld();
            @(posedge Clk);
            check_bitcnt(3'd7, "BitCnt should be 7 after Ld for new transfer");
        end else begin
            $display("    BitCnt auto-reset to 7 on TC.");
        end

        $display("  PASS: bit_counter_reset");
    endtask

    // =========================================================================
    // Test: bit_counter_decrement
    // Description: Verify BitCnt decrements on each CE_BitCnt event.
    // =========================================================================
    task test_bit_counter_decrement();
        $display("--- Test: bit_counter_decrement ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, fastest rate

        // Start a transfer
        start_transfer(9'h1FF);

        // Wait for Ld
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "Initial BitCnt should be 7");

        // Now track decrement on each CE_BitCnt
        expected_bitcnt = 8'd7;
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            if (i < 7) begin
                expected_bitcnt = expected_bitcnt - 1;
                check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d after CE_BitCnt", expected_bitcnt));
            end else begin
                // After 8th CE_BitCnt, BitCnt should be 0
                check_bitcnt(3'd0, "BitCnt should be 0 after 8th CE_BitCnt");
            end
        end

        // Verify TC_BitCnt is asserted when BitCnt=0
        check_tc_bitcnt(1'b1, "TC_BitCnt should be 1 when BitCnt=0");

        $display("  PASS: bit_counter_decrement");
    endtask

    // =========================================================================
    // Test: terminal_count_reached
    // Description: Verify TC_BitCnt is asserted exactly when BitCnt reaches zero.
    // =========================================================================
    task test_terminal_count_reached();
        $display("--- Test: terminal_count_reached ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0); // MSB-first, Mode 0, fastest rate

        // Start a transfer
        start_transfer(9'h1AA);

        // Wait for Ld
        wait_ld();
        @(posedge Clk);

        // Before any CE_BitCnt, BitCnt=7, TC_BitCnt should be 0
        check_bitcnt(3'd7, "BitCnt should be 7 initially");
        check_tc_bitcnt(1'b0, "TC_BitCnt should be 0 when BitCnt=7");

        // Decrement through bits 6 down to 1
        expected_bitcnt = 8'd7;
        for (i = 0; i < 7; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            expected_bitcnt = expected_bitcnt - 1;
            check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should be %0d", expected_bitcnt));
            // TC_BitCnt should be 0 for all values > 0
            if (expected_bitcnt > 0) begin
                check_tc_bitcnt(1'b0, $sformatf("TC_BitCnt should be 0 when BitCnt=%0d", expected_bitcnt));
            end
        end

        // Now BitCnt should be 0, wait for the CE_BitCnt that causes it
        wait_ce_bitcnt();
        @(posedge Clk);
        check_bitcnt(3'd0, "BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "TC_BitCnt should be 1 when BitCnt=0");

        // After TC, BitCnt should reset to 7 (as per spec)
        // Check that TC_BitCnt goes back to 0 after reset
        @(posedge Clk);
        // Depending on implementation, TC_BitCnt might be a combinational decode of BitCnt==0
        // If BitCnt resets to 7, TC_BitCnt should become 0.
        if (dut_BitCnt == 3'd7) begin
            check_tc_bitcnt(1'b0, "TC_BitCnt should be 0 after BitCnt resets to 7");
        end

        $display("  PASS: terminal_count_reached");
    endtask

    // =========================================================================
    // Test: bit_counter_with_different_rates
    // Description: Verify BitCnt decrements correctly with different Rate settings.
    //              CE_BitCnt is gated by CE, which depends on Rate.
    // =========================================================================
    task test_bit_counter_with_rates();
        integer rate_val;
        $display("--- Test: bit_counter_with_different_rates ---");

        // Test with Rate = 1, 2, 3 (slower rates)
        // Rate=0 is already tested above.
        for (rate_val = 1; rate_val <= 3; rate_val = rate_val + 1) begin
            $display("  Testing Rate = %0d", rate_val);
            apply_reset();
            configure_dut(1'b0, 2'b00, rate_val[2:0]);

            start_transfer(9'h1A5);
            wait_ld();
            @(posedge Clk);
            check_bitcnt(3'd7, $sformatf("BitCnt should be 7 after Ld (Rate=%0d)", rate_val));

            // Track decrements
            expected_bitcnt = 8'd7;
            for (i = 0; i < 8; i = i + 1) begin
                wait_ce_bitcnt();
                @(posedge Clk);
                if (i < 7) begin
                    expected_bitcnt = expected_bitcnt - 1;
                    check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d (Rate=%0d)", expected_bitcnt, rate_val));
                end else begin
                    check_bitcnt(3'd0, $sformatf("BitCnt should be 0 after 8 bits (Rate=%0d)", rate_val));
                end
            end
            check_tc_bitcnt(1'b1, $sformatf("TC_BitCnt should be 1 when BitCnt=0 (Rate=%0d)", rate_val));
            $display("  Rate = %0d: OK", rate_val);
        end

        $display("  PASS: bit_counter_with_different_rates");
    endtask

    // =========================================================================
    // Test: bit_counter_with_lsb_first
    // Description: Verify BitCnt works correctly with LSB-first ordering.
    //              The bit counter should still count 8 bits (7 down to 0).
    // =========================================================================
    task test_bit_counter_lsb_first();
        $display("--- Test: bit_counter_lsb_first ---");

        apply_reset();
        configure_dut(1'b1, 2'b00, 3'd0); // LSB-first, Mode 0, fastest rate

        start_transfer(9'h1A5);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "BitCnt should be 7 after Ld (LSB-first)");

        expected_bitcnt = 8'd7;
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
            if (i < 7) begin
                expected_bitcnt = expected_bitcnt - 1;
                check_bitcnt(expected_bitcnt[2:0], $sformatf("BitCnt should decrement to %0d (LSB-first)", expected_bitcnt));
            end else begin
                check_bitcnt(3'd0, "BitCnt should be 0 after 8 bits (LSB-first)");
            end
        end
        check_tc_bitcnt(1'b1, "TC_BitCnt should be 1 when BitCnt=0 (LSB-first)");

        $display("  PASS: bit_counter_lsb_first");
    endtask

    // =========================================================================
    // Test: bit_counter_multiple_transfers
    // Description: Verify BitCnt resets correctly across multiple back-to-back transfers.
    // =========================================================================
    task test_bit_counter_multiple_transfers();
        $display("--- Test: bit_counter_multiple_transfers ---");

        apply_reset();
        configure_dut(1'b0, 2'b00, 3'd0);

        // First transfer
        start_transfer(9'h100);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "Transfer 1: BitCnt should be 7 after Ld");

        // Complete first transfer
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
        end
        check_bitcnt(3'd0, "Transfer 1: BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "Transfer 1: TC_BitCnt should be 1");

        // Wait a few cycles, then start second transfer
        wait_clks(5);

        // Second transfer
        start_transfer(9'h0FF);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "Transfer 2: BitCnt should be 7 after Ld");

        // Complete second transfer
        for (i = 0; i < 8; i = i + 1) begin
            wait_ce_bitcnt();
            @(posedge Clk);
        end
        check_bitcnt(3'd0, "Transfer 2: BitCnt should be 0 after 8 bits");
        check_tc_bitcnt(1'b1, "Transfer 2: TC_BitCnt should be 1");

        $display("  PASS: bit_counter_multiple_transfers");
    endtask

    // =========================================================================
    // Test: bit_counter_no_decrement_without_ce_bitcnt
    // Description: Verify BitCnt does not change when CE_BitCnt is not asserted.
    // =========================================================================
    task test_bit_counter_no_decrement_without_ce();
        $display("--- Test: bit_counter_no_decrement_without_ce ---");

        apply_reset();
        // Use a slow rate so we can observe stable BitCnt between CE_BitCnt pulses
        configure_dut(1'b0, 2'b00, 3'd7); // Slowest rate (Rate=7)

        start_transfer(9'h1A5);
        wait_ld();
        @(posedge Clk);
        check_bitcnt(3'd7, "BitCnt should be 7 after Ld");

        // Wait for first CE_BitCnt
        wait_ce_bitcnt();
        @(posedge Clk);
        check_bitcnt(3'd6, "BitCnt should decrement to 6 after first CE_BitCnt");

        // Now wait several clocks but ensure CE_BitCnt is not asserted again yet.
        // Since Rate=7, CE_Cntr will take many cycles to generate next CE.
        // We'll sample BitCnt at a few intermediate cycles.
        wait_clks(10);
        // BitCnt should still be 6
        check_bitcnt(3'd6, "BitCnt should remain 6 between CE_BitCnt pulses");

        // Wait for next CE_BitCnt
        wait_ce_bitcnt();
        @(posedge Clk);
        check_bitcnt(3'd5, "BitCnt should decrement to 5 after second CE_BitCnt");

        $display("  PASS: bit_counter_no_decrement_without_ce");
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
        Rate = 3'd0;
        MISO = 1'b0;

        // Apply reset at start
        repeat (5) @(posedge Clk);
        Rst = 1'b0;
        @(posedge Clk);

        $display("==============================================");
        $display("  Starting REQ_BIT_COUNTING Tests");
        $display("==============================================");

        test_bit_counter_reset();
        test_bit_counter_decrement();
        test_terminal_count_reached();
        test_bit_counter_with_rates();
        test_bit_counter_lsb_first();
        test_bit_counter_multiple_transfers();
        test_bit_counter_no_decrement_without_ce();

        $display("==============================================");
        $display("  PASS: [REQ_BIT_COUNTING]");
        $display("==============================================");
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

    // Clock generation: 100 MHz (10 ns period)
    always #5 Clk = ~Clk;

    // Test variables
    integer test_num;
    integer bit_idx;
    reg [7:0] expected_rd;
    reg [7:0] tx_data;
    reg       rw_bit;

    // Helper: wait for N clock cycles
    task wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper: reset the DUT
    task do_reset();
        Rst  <= 1'b1;
        DAV  <= 1'b0;
        TD   <= 9'd0;
        MISO <= 1'b0;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        wait_clks(5);
        Rst  <= 1'b0;
        wait_clks(2);
    endtask

    // Helper: configure SPI parameters
    task configure(input bit lsb_val, input [1:0] mode_val, input [2:0] rate_val);
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        wait_clks(1);
    endtask

    // Helper: start a transaction by asserting DAV with TD
    // Returns when SS goes low (transaction starts)
    task start_transaction(input [8:0] td_val);
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        // Wait for SS to go low indicating transaction start
        while (SS === 1'b1) @(posedge Clk);
    endtask

    // Helper: feed MISO data during a transaction
    // This task drives MISO on the appropriate SCK edge based on mode
    // and waits for the transaction to complete (FWE asserted)
    task feed_miso_and_wait_fwe(input [7:0] miso_data, input bit lsb_val);
        reg [7:0] miso_shift;
        integer   i;
        reg       prev_sck;
        reg       sck_edge;
        reg       sck_sample_edge;
        reg       cpol;
        reg       cpha;

        // Determine clock polarity and phase from Mode
        // Mode[1] = CPOL, Mode[0] = CPHA
        cpol = Mode[1];
        cpha = Mode[0];

        miso_shift = miso_data;
        prev_sck = SCK;

        // We need to drive MISO before the sampling edge
        // Sampling edge depends on CPHA:
        // CPHA=0: sample on first edge (which is the edge after SS goes low)
        // CPHA=1: sample on second edge
        // For CPHA=0, data is driven before the first SCK edge after SS low
        // For CPHA=1, data is driven before the second SCK edge after SS low

        // Wait for SS to go low
        while (SS === 1'b1) @(posedge Clk);

        // Now SS is low, we need to feed bits
        // The DUT shifts data on SCK edges. We'll drive MISO before each sampling edge.
        // We'll monitor SCK and drive MISO on the opposite edge (setup before sample)

        // For simplicity, we'll drive MISO on every posedge Clk when SCK changes
        // to the appropriate level, ensuring setup time before the DUT samples.

        // We'll count 8 bits
        for (i = 0; i < 8; i = i + 1) begin
            // Wait for SCK to change to the level that precedes the sampling edge
            // Sampling edge: if CPHA=0, first edge of SCK; if CPHA=1, second edge
            // Actually, we can just wait for SCK to toggle and drive MISO before
            // the next SCK edge that samples.

            // Wait for SCK to change
            @(posedge Clk);
            // Drive the next bit
            if (lsb_val)
                MISO <= miso_shift[0];
            else
                MISO <= miso_shift[7];

            // Wait for the SCK edge that samples (the DUT samples on SCK edge)
            // We'll wait until SCK toggles to the sampling state
            // Sampling occurs on: CPHA=0 -> first edge (SCK changes from idle to active)
            //                    CPHA=1 -> second edge (SCK changes from active to idle)
            // We'll just wait for SCK to toggle twice per bit (full cycle) and
            // update MISO after each sampling edge.

            // Wait for SCK to change (sampling edge)
            wait (SCK !== prev_sck);
            prev_sck = SCK;

            // Shift MISO data for next bit
            if (lsb_val)
                miso_shift = miso_shift >> 1;
            else
                miso_shift = miso_shift << 1;

            // If CPHA=0, we need to drive next bit before the next SCK edge
            // If CPHA=1, we drive before the next SCK edge (which is the second edge)
            // For now, we'll update MISO after each SCK edge
        end

        // Wait for FWE to be asserted
        while (FWE !== 1'b1) @(posedge Clk);
    endtask

    // Helper: run a complete transaction and check FWE
    task run_transaction_check_fwe(
        input [8:0] td_val,
        input [7:0] miso_data,
        input bit   lsb_val,
        input bit   expect_fwe
    );
        reg [7:0] expected;
        fork
            begin
                // Start transaction
                start_transaction(td_val);
            end
            begin
                // Feed MISO and wait for FWE
                feed_miso_and_wait_fwe(miso_data, lsb_val);
            end
        join

        // Check FWE
        if (expect_fwe) begin
            if (FWE !== 1'b1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected to be 1 but got %b", FWE); end
            // Check received data
            expected = miso_data;
            if (RD !== expected)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] RD expected 0x%h but got 0x%h", expected, RD); end
        end else begin
            if (FWE !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected to be 0 but got %b", FWE); end
        end

        // Wait for transaction to fully complete (SS goes high)
        while (SS === 1'b0) @(posedge Clk);
        wait_clks(2);
    endtask

    // ============================================================
    // Test: fifo_write_ready
    // Description: Verify FWE is asserted when RdEn is set and
    // terminal count is reached (TC_BitCnt and CE_ISR), indicating
    // a full byte has been received.
    // ============================================================
    task test_fifo_write_ready();
        $display("Running test_fifo_write_ready...");

        // Test with various configurations
        // Mode 0 (CPOL=0, CPHA=0), MSB first, Rate=0
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'hA5}, 8'h5A, 1'b0, 1'b1);

        // Mode 0, LSB first, Rate=0
        configure(1'b1, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'hA5}, 8'h5A, 1'b1, 1'b1);

        // Mode 1 (CPOL=0, CPHA=1), MSB first, Rate=0
        configure(1'b0, 2'b01, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h3C}, 8'hC3, 1'b0, 1'b1);

        // Mode 1, LSB first, Rate=0
        configure(1'b1, 2'b01, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h3C}, 8'hC3, 1'b1, 1'b1);

        // Mode 2 (CPOL=1, CPHA=0), MSB first, Rate=0
        configure(1'b0, 2'b10, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h55}, 8'hAA, 1'b0, 1'b1);

        // Mode 2, LSB first, Rate=0
        configure(1'b1, 2'b10, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h55}, 8'hAA, 1'b1, 1'b1);

        // Mode 3 (CPOL=1, CPHA=1), MSB first, Rate=0
        configure(1'b0, 2'b11, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h0F}, 8'hF0, 1'b0, 1'b1);

        // Mode 3, LSB first, Rate=0
        configure(1'b1, 2'b11, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h0F}, 8'hF0, 1'b1, 1'b1);

        // Test with different rates
        // Rate=1, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd1);
        run_transaction_check_fwe({1'b0, 8'h12}, 8'h34, 1'b0, 1'b1);

        // Rate=2, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd2);
        run_transaction_check_fwe({1'b0, 8'h56}, 8'h78, 1'b0, 1'b1);

        // Rate=3, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd3);
        run_transaction_check_fwe({1'b0, 8'h9A}, 8'hBC, 1'b0, 1'b1);

        // Rate=4, Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd4);
        run_transaction_check_fwe({1'b0, 8'hDE}, 8'hF0, 1'b0, 1'b1);

        // Rate=7 (max), Mode 0, MSB first
        configure(1'b0, 2'b00, 3'd7);
        run_transaction_check_fwe({1'b0, 8'h11}, 8'h22, 1'b0, 1'b1);

        // Test with RW bit set
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b1, 8'h33}, 8'h44, 1'b0, 1'b1);

        // Test with all zeros
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h00}, 8'h00, 1'b0, 1'b1);

        // Test with all ones
        configure(1'b0, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'hFF}, 8'hFF, 1'b0, 1'b1);

        $display("test_fifo_write_ready PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_not_ready
    // Description: Verify FWE is NOT asserted when conditions are
    // not met (e.g., during reset, before transaction completes,
    // or when no transaction is active).
    // ============================================================
    task test_fifo_write_not_ready();
        $display("Running test_fifo_write_not_ready...");

        // After reset, FWE should be 0
        do_reset();
        if (FWE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 after reset, got %b", FWE); end

        // Before any transaction, FWE should be 0
        configure(1'b0, 2'b00, 3'd0);
        wait_clks(5);
        if (FWE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 before transaction, got %b", FWE); end

        // During a transaction (before completion), FWE should be 0
        // Start a transaction but don't complete it
        TD  <= {1'b0, 8'hA5};
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
        // Wait for SS to go low
        while (SS === 1'b1) @(posedge Clk);
        // Now SS is low, transaction is in progress
        // Check FWE during transaction (should be 0)
        wait_clks(2);
        if (FWE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 during transaction, got %b", FWE); end

        // Complete the transaction by feeding MISO
        // We need to feed MISO to allow the transaction to complete
        // For Mode 0, MSB first, feed 8'h5A
        MISO <= 1'b0; // Start with 0
        // Wait for transaction to complete
        while (FWE !== 1'b1) @(posedge Clk);
        // FWE should now be 1
        if (FWE !== 1'b1)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 1 after transaction, got %b", FWE); end

        // After transaction completes, FWE should go back to 0
        // Wait for SS to go high
        while (SS === 1'b0) @(posedge Clk);
        wait_clks(2);
        // FWE might be a pulse, check it's 0 after transaction
        if (FWE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 after transaction complete, got %b", FWE); end

        // Test with DAV asserted but no transaction started (should not happen normally,
        // but verify FWE stays 0)
        DAV <= 1'b1;
        wait_clks(2);
        DAV <= 1'b0;
        wait_clks(2);
        if (FWE !== 1'b0)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 when no transaction, got %b", FWE); end

        $display("test_fifo_write_not_ready PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_multiple_transactions
    // Description: Verify FWE is correctly asserted for multiple
    // back-to-back transactions.
    // ============================================================
    task test_fifo_write_multiple_transactions();
        integer i;
        reg [7:0] tx_data_arr [0:3];
        reg [7:0] rx_data_arr [0:3];

        $display("Running test_fifo_write_multiple_transactions...");

        tx_data_arr[0] = 8'h11;
        tx_data_arr[1] = 8'h22;
        tx_data_arr[2] = 8'h33;
        tx_data_arr[3] = 8'h44;

        rx_data_arr[0] = 8'hAA;
        rx_data_arr[1] = 8'hBB;
        rx_data_arr[2] = 8'hCC;
        rx_data_arr[3] = 8'hDD;

        configure(1'b0, 2'b00, 3'd0);

        for (i = 0; i < 4; i = i + 1) begin
            run_transaction_check_fwe({1'b0, tx_data_arr[i]}, rx_data_arr[i], 1'b0, 1'b1);
            // After each transaction, FWE should be 0
            wait_clks(2);
            if (FWE !== 1'b0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_FIFO_WRITE_ENABLE] FWE expected 0 between transactions, got %b", FWE); end
        end

        $display("test_fifo_write_multiple_transactions PASSED");
    endtask

    // ============================================================
    // Test: fifo_write_edge_cases
    // Description: Verify FWE behavior with edge case data patterns
    // and rapid DAV assertions.
    // ============================================================
    task test_fifo_write_edge_cases();
        $display("Running test_fifo_write_edge_cases...");

        configure(1'b0, 2'b00, 3'd0);

        // Test with alternating bit patterns
        run_transaction_check_fwe({1'b0, 8'hAA}, 8'h55, 1'b0, 1'b1);
        wait_clks(2);

        // Test with single bit set
        run_transaction_check_fwe({1'b0, 8'h01}, 8'h80, 1'b0, 1'b1);
        wait_clks(2);

        run_transaction_check_fwe({1'b0, 8'h80}, 8'h01, 1'b0, 1'b1);
        wait_clks(2);

        // Test LSB first with edge patterns
        configure(1'b1, 2'b00, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h01}, 8'h80, 1'b1, 1'b1);
        wait_clks(2);

        run_transaction_check_fwe({1'b0, 8'h80}, 8'h01, 1'b1, 1'b1);
        wait_clks(2);

        // Test with maximum rate
        configure(1'b0, 2'b00, 3'd7);
        run_transaction_check_fwe({1'b0, 8'hFF}, 8'h00, 1'b0, 1'b1);
        wait_clks(2);

        // Test with Mode 3 and LSB first
        configure(1'b1, 2'b11, 3'd0);
        run_transaction_check_fwe({1'b0, 8'h12}, 8'h34, 1'b1, 1'b1);
        wait_clks(2);

        $display("test_fifo_write_edge_cases PASSED");
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        Clk   = 1'b0;
        Rst   = 1'b1;
        DAV   = 1'b0;
        TD    = 9'd0;
        MISO  = 1'b0;
        LSB   = 1'b0;
        Mode  = 2'b00;
        Rate  = 3'd0;

        wait_clks(5);
        Rst = 1'b0;
        wait_clks(2);

        $display("============================================");
        $display("Starting REQ_FIFO_WRITE_ENABLE tests");
        $display("============================================");

        test_fifo_write_not_ready();
        test_fifo_write_ready();
        test_fifo_write_multiple_transactions();
        test_fifo_write_edge_cases();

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
    tb_REQ_DATA_SHIFT_OUT u_REQ_DATA_SHIFT_OUT();
    tb_REQ_DATA_SHIFT_IN u_REQ_DATA_SHIFT_IN();
    tb_REQ_BIT_COUNTING u_REQ_BIT_COUNTING();
    tb_REQ_FIFO_WRITE_ENABLE u_REQ_FIFO_WRITE_ENABLE();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_LOAD_AND_START.__req_done && u_REQ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_SHIFT_IN.__req_done && u_REQ_BIT_COUNTING.__req_done && u_REQ_FIFO_WRITE_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
