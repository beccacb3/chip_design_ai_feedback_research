module tb_REQ_RESET_INIT;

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
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after reset, got %b", FRE);
        end
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after reset, got %b", FWE);
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] SS not 1 after reset, got %b", SS);
        end
        if (SCK !== 1'b0) begin
            // With Mode=0, SCK should be 0 after reset
            $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not 0 after reset, got %b", SCK);
        end
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset, got %b", MOSI);
        end
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset, got %h", RD);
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
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 during active reset, got %b", FRE);
        end
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 during active reset, got %b", FWE);
        end
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] SS not 1 during active reset, got %b", SS);
        end
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not 0 during active reset, got %b", SCK);
        end
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 during active reset, got %b", MOSI);
        end
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 during active reset, got %h", RD);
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
        $finish;
    end

endmodule
