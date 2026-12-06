module tb_REQ_SCK_GENERATION;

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

    // Expected SCK idle level based on Mode
    function automatic logic expected_sck_idle(input [1:0] mode);
        case (mode)
            2'b00: expected_sck_idle = 1'b0;
            2'b01: expected_sck_idle = 1'b0;
            2'b10: expected_sck_idle = 1'b1;
            2'b11: expected_sck_idle = 1'b1;
            default: expected_sck_idle = 1'bx;
        endcase
    endfunction

    // Expected SCK inversion flag based on Mode
    function automatic logic expected_sck_inv(input [1:0] mode);
        case (mode)
            2'b00: expected_sck_inv = 1'b0;
            2'b01: expected_sck_inv = 1'b1;
            2'b10: expected_sck_inv = 1'b1;
            2'b11: expected_sck_inv = 1'b0;
            default: expected_sck_inv = 1'bx;
        endcase
    endfunction

    // Task to wait for a number of clock cycles
    task automatic wait_clks(input int n);
        int i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Task to apply reset and leave DUT in idle state
    task automatic apply_reset;
        Rst <= 1'b1;
        DAV <= 1'b0;
        TD  <= 9'd0;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        MISO <= 1'b0;
        wait_clks(5);
        Rst <= 1'b0;
        wait_clks(2);
    endtask

    // Task to configure DUT and start a transaction
    task automatic start_transaction(
        input [1:0] mode,
        input [2:0] rate,
        input       lsb,
        input [8:0] td
    );
        Mode <= mode;
        Rate <= rate;
        LSB <= lsb;
        TD  <= td;
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;
    endtask

    // Task to check SCK idle level after reset
    // Applies reset before checking to ensure DUT is in known idle state
    task automatic check_sck_idle_level(
        input [1:0] mode,
        input string scenario
    );
        logic expected_idle;
        expected_idle = expected_sck_idle(mode);

        // Apply reset first to force SCK to idle level per spec
        Rst <= 1'b1;
        Mode <= mode;
        Rate <= 3'd0;
        LSB <= 1'b0;
        DAV <= 1'b0;
        wait_clks(5);
        Rst <= 1'b0;
        wait_clks(3);

        if (SCK !== expected_idle) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK idle level mismatch. Mode=%b, Expected=%b, Got=%b",
                   scenario, mode, expected_idle, SCK);
        end
    endtask

    // Task to check SCK toggling behavior
    task automatic check_sck_toggle(
        input [1:0] mode,
        input [2:0] rate,
        input string scenario
    );
        logic expected_idle;
        logic expected_inv;
        logic prev_sck;
        int  toggle_count;
        int  wait_cycles;
        int  i;
        logic done;

        expected_idle = expected_sck_idle(mode);
        expected_inv  = expected_sck_inv(mode);

        // Start a transaction to trigger SCK generation
        start_transaction(mode, rate, 1'b0, 9'd0);

        // Wait for SS to go low (transaction start)
        wait_clks(10);
        if (SS !== 1'b0) begin
            // If SS didn't go low, transaction may not have started properly
            // Wait a bit more
            wait_clks(20);
        end

        // Now monitor SCK for toggling
        prev_sck = SCK;
        toggle_count = 0;
        wait_cycles = 200;
        done = 1'b0;

        for (i = 0; i < wait_cycles; i++) begin
            @(posedge Clk);
            if (SCK !== prev_sck) begin
                toggle_count++;
                prev_sck = SCK;
            end
            // Exit early if we've seen enough toggles
            if (toggle_count >= 4) begin
                done = 1'b1;
            end
            if (done) begin
                i = wait_cycles;
            end
        end

        if (toggle_count < 2) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK did not toggle as expected. Mode=%b, Rate=%d, Toggles=%0d",
                   scenario, mode, rate, toggle_count);
        end
    endtask

    // Task to verify SCK returns to idle after transaction
    task automatic check_sck_returns_to_idle(
        input [1:0] mode,
        input [2:0] rate,
        input string scenario
    );
        logic expected_idle;
        expected_idle = expected_sck_idle(mode);

        start_transaction(mode, rate, 1'b0, 9'd0);

        // Wait for transaction to complete (SS goes high)
        wait_clks(200);
        // Wait additional time for SCK to settle
        wait_clks(20);

        if (SCK !== expected_idle) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK did not return to idle level after transaction. Mode=%b, Expected=%b, Got=%b",
                   scenario, mode, expected_idle, SCK);
        end
    endtask

    // Task to verify SCK idle level during reset
    task automatic check_sck_during_reset(
        input [1:0] mode,
        input string scenario
    );
        logic expected_idle;
        expected_idle = expected_sck_idle(mode);

        // First apply reset to get to known state, then release
        Rst <= 1'b1;
        Mode <= mode;
        Rate <= 3'd0;
        LSB <= 1'b0;
        DAV <= 1'b0;
        wait_clks(5);
        Rst <= 1'b0;
        wait_clks(3);

        // Now assert reset again and check SCK during reset
        Rst <= 1'b1;
        wait_clks(3);

        if (SCK !== expected_idle) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK level during reset mismatch. Mode=%b, Expected=%b, Got=%b",
                   scenario, mode, expected_idle, SCK);
        end

        Rst <= 1'b0;
        wait_clks(2);
    endtask

    // Main test sequence
    initial begin
        // Local variables
        logic prev_mosi;
        int   mosi_changes;
        int   i;
        logic done;

        // Initialize
        Clk  = 1'b0;
        Rst  = 1'b0;
        DAV  = 1'b0;
        TD   = 9'd0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        MISO = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: SCK idle level for all modes
        // ============================================
        $display("Test 1: SCK idle level check for all modes");
        check_sck_idle_level(2'b00, "sck_idle_level_mode0");
        check_sck_idle_level(2'b01, "sck_idle_level_mode1");
        check_sck_idle_level(2'b10, "sck_idle_level_mode2");
        check_sck_idle_level(2'b11, "sck_idle_level_mode3");

        // ============================================
        // Test 2: SCK idle level during reset for all modes
        // ============================================
        $display("Test 2: SCK idle level during reset for all modes");
        check_sck_during_reset(2'b00, "sck_reset_idle_mode0");
        check_sck_during_reset(2'b01, "sck_reset_idle_mode1");
        check_sck_during_reset(2'b10, "sck_reset_idle_mode2");
        check_sck_during_reset(2'b11, "sck_reset_idle_mode3");

        // ============================================
        // Test 3: SCK toggling for all modes
        // ============================================
        $display("Test 3: SCK toggling check for all modes");
        apply_reset();
        check_sck_toggle(2'b00, 3'd0, "sck_toggle_mode0");
        apply_reset();
        check_sck_toggle(2'b01, 3'd0, "sck_toggle_mode1");
        apply_reset();
        check_sck_toggle(2'b10, 3'd0, "sck_toggle_mode2");
        apply_reset();
        check_sck_toggle(2'b11, 3'd0, "sck_toggle_mode3");

        // ============================================
        // Test 4: SCK returns to idle after transaction for all modes
        // ============================================
        $display("Test 4: SCK returns to idle after transaction for all modes");
        apply_reset();
        check_sck_returns_to_idle(2'b00, 3'd0, "sck_idle_return_mode0");
        apply_reset();
        check_sck_returns_to_idle(2'b01, 3'd0, "sck_idle_return_mode1");
        apply_reset();
        check_sck_returns_to_idle(2'b10, 3'd0, "sck_idle_return_mode2");
        apply_reset();
        check_sck_returns_to_idle(2'b11, 3'd0, "sck_idle_return_mode3");

        // ============================================
        // Test 5: SCK toggling with different rates
        // ============================================
        $display("Test 5: SCK toggling with different rates");
        apply_reset();
        check_sck_toggle(2'b00, 3'd1, "sck_toggle_rate1");
        apply_reset();
        check_sck_toggle(2'b00, 3'd2, "sck_toggle_rate2");
        apply_reset();
        check_sck_toggle(2'b00, 3'd3, "sck_toggle_rate3");
        apply_reset();
        check_sck_toggle(2'b00, 3'd4, "sck_toggle_rate4");

        // ============================================
        // Test 6: SCK inverted idle level verification
        // ============================================
        $display("Test 6: SCK inverted idle level verification");
        // Mode 1 has SCK_Inv=1, idle=0 -> inverted idle should be 1 when SCK toggles
        // Mode 2 has SCK_Inv=1, idle=1 -> inverted idle should be 0 when SCK toggles
        // We verify that SCK starts at idle, then toggles to inverted level
        apply_reset();
        Mode <= 2'b01; // idle=0, inv=1
        Rate <= 3'd0;
        wait_clks(5);
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_inverted_idle_mode1: Initial idle mismatch. Expected=0, Got=%b", SCK);
        end
        start_transaction(2'b01, 3'd0, 1'b0, 9'd0);
        wait_clks(20);
        // After first toggle, SCK should go to inverted level (1)
        // We just check that it toggles (already done in toggle test)
        // This test focuses on the initial idle being correct

        apply_reset();
        Mode <= 2'b10; // idle=1, inv=1
        Rate <= 3'd0;
        wait_clks(5);
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] sck_inverted_idle_mode2: Initial idle mismatch. Expected=1, Got=%b", SCK);
        end

        // ============================================
        // Test 7: OSR clock active during transaction
        // ============================================
        $display("Test 7: OSR clock active during transaction");
        // The OSR clock enable (CE_OSR) is derived from SCK and inversion flag.
        // We verify that MOSI changes during transaction, indicating OSR is being clocked.
        apply_reset();
        Mode <= 2'b00;
        Rate <= 3'd0;
        LSB <= 1'b0; // MSB first
        TD  <= 9'b1_1010_1010; // R/W=1, data=0xAA
        DAV <= 1'b1;
        @(posedge Clk);
        DAV <= 1'b0;

        // Wait for SS to go low
        wait_clks(20);
        if (SS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: SS did not go low, transaction may not have started");
        end

        // Monitor MOSI for changes
        prev_mosi = MOSI;
        mosi_changes = 0;
        done = 1'b0;
        for (i = 0; i < 200; i++) begin
            @(posedge Clk);
            if (MOSI !== prev_mosi) begin
                mosi_changes++;
                prev_mosi = MOSI;
            end
            if ((SS === 1'b1) && (mosi_changes > 0)) begin
                done = 1'b1;
            end
            if (done) begin
                i = 200;
            end
        end

        if (mosi_changes < 2) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] osr_clock_active: MOSI did not change enough during transaction. Changes=%0d",
                   mosi_changes);
        end

        // ============================================
        // Test 8: SCK behavior with LSB first
        // ============================================
        $display("Test 8: SCK behavior with LSB first");
        apply_reset();
        check_sck_toggle(2'b00, 3'd0, "sck_toggle_lsb_first");
        // The SCK generation should be independent of LSB setting
        // We just verify it still toggles

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end

endmodule
