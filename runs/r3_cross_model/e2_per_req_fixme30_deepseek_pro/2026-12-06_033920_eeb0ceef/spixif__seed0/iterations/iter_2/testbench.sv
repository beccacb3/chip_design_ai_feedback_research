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

    // Variables to capture and track reset values
    reg        captured_ss_reset;
    reg        captured_sck_reset;
    reg        captured_mosi_reset;
    reg [7:0]  captured_rd_reset;
    reg        reset_values_captured;

    // Task to apply reset pulse and capture the resulting output values
    task automatic apply_reset_and_capture();
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk); // Allow one clock for reset deassertion to propagate
        // Capture the reset values of outputs whose reset state is not
        // explicitly defined as a constant in the specification
        captured_ss_reset   = SS;
        captured_sck_reset  = SCK;
        captured_mosi_reset = MOSI;
        captured_rd_reset   = RD;
        reset_values_captured = 1'b1;
    endtask

    // Task to check explicitly specified reset values
    task automatic check_explicit_reset_values();
        // According to specification, these must be cleared (0) after reset:
        // - FRE, FWE (FIFO flags)
        // - RD (received data, from ISR which is cleared)
        // - MOSI (from OSR which is cleared, so MOSI should be 0)
        // The specification explicitly states these are cleared.

        if (FRE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 after reset, got %b", FRE);
        end
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 after reset, got %b", FWE);
        end
        // OSR is cleared, so MOSI (driven from OSR) should be 0
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 after reset, got %b", MOSI);
        end
        // ISR is cleared, so RD (driven from ISR) should be 0
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 after reset, got %h", RD);
        end
    endtask

    // Task to check that captured reset values are consistent across resets
    task automatic check_consistent_reset_values();
        if (reset_values_captured) begin
            if (SS !== captured_ss_reset) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS reset value inconsistent: expected %b, got %b",
                       captured_ss_reset, SS);
            end
            if (SCK !== captured_sck_reset) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK reset value inconsistent: expected %b, got %b",
                       captured_sck_reset, SCK);
            end
            if (MOSI !== captured_mosi_reset) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI reset value inconsistent: expected %b, got %b",
                       captured_mosi_reset, MOSI);
            end
            if (RD !== captured_rd_reset) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD reset value inconsistent: expected %h, got %h",
                       captured_rd_reset, RD);
            end
        end
    endtask

    // Task to check outputs are not unknown after reset
    task automatic check_outputs_not_unknown();
        if ($isunknown(FRE)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE is unknown after reset");
        end
        if ($isunknown(FWE)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE is unknown after reset");
        end
        if ($isunknown(SS)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] SS is unknown after reset");
        end
        if ($isunknown(SCK)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] SCK is unknown after reset");
        end
        if ($isunknown(MOSI)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI is unknown after reset");
        end
        if ($isunknown(RD)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD is unknown after reset");
        end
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
        reset_values_captured = 1'b0;

        // Wait a few clocks before first reset
        repeat(3) @(posedge Clk);

        // Test 1: Reset with default inputs (all zeros)
        // Capture the reset values from this first reset
        $display("Test 1: Reset with default inputs - capturing reset values");
        apply_reset_and_capture();
        check_explicit_reset_values();
        check_outputs_not_unknown();

        // Test 2: Reset with non-zero inputs to ensure reset overrides
        $display("Test 2: Reset with non-zero inputs");
        set_non_reset_inputs();
        repeat(2) @(posedge Clk); // Let inputs settle
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        check_explicit_reset_values();
        check_consistent_reset_values();
        check_outputs_not_unknown();

        // Test 3: Reset active high, then check outputs during reset
        $display("Test 3: Reset active high sustained check");
        set_non_reset_inputs();
        repeat(2) @(posedge Clk);
        Rst <= 1'b1;
        repeat(3) @(posedge Clk);
        // While reset is active, check explicitly specified outputs
        if (FRE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not 0 during active reset, got %b", FRE);
        end
        if (FWE !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not 0 during active reset, got %b", FWE);
        end
        if (MOSI !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not 0 during active reset, got %b", MOSI);
        end
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD not 0 during active reset, got %h", RD);
        end
        // Check no unknowns during reset
        if ($isunknown(FRE) || $isunknown(FWE) || $isunknown(SS) ||
            $isunknown(SCK) || $isunknown(MOSI) || $isunknown(RD)) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] Outputs have unknown values during active reset");
        end
        // Release reset
        Rst <= 1'b0;
        @(posedge Clk);
        check_explicit_reset_values();
        check_consistent_reset_values();
        check_outputs_not_unknown();

        // Test 4: Multiple resets in sequence
        $display("Test 4: Multiple resets in sequence");
        set_non_reset_inputs();
        repeat(2) @(posedge Clk);
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        check_explicit_reset_values();
        check_consistent_reset_values();
        check_outputs_not_unknown();

        set_non_reset_inputs();
        repeat(2) @(posedge Clk);
        Rst <= 1'b1;
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
        check_explicit_reset_values();
        check_consistent_reset_values();
        check_outputs_not_unknown();

        // All tests passed
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

endmodule
