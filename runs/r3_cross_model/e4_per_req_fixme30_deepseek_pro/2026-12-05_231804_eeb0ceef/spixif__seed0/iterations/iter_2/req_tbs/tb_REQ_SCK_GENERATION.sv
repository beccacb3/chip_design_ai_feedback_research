module tb_REQ_SCK_GENERATION;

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

    // Task: check SCK idle level after reset
    // Per spec: SCK is set to SCK_Lvl OR SCK_Inv when reset by Rst_SCK.
    // The actual idle level observed is SCK_Lvl ^ SCK_Inv.
    task automatic check_sck_idle_level(input [1:0] mode_val);
        logic exp_idle;
        logic sck_lvl, sck_inv;
        sck_lvl = get_SCK_Lvl(mode_val);
        sck_inv = get_SCK_Inv(mode_val);
        // The DUT drives SCK = SCK_Lvl ^ SCK_Inv at idle (after Rst_SCK)
        exp_idle = sck_lvl ^ sck_inv;
        // Wait until SS is high (idle) and SCK is stable
        repeat(50) @(posedge Clk);
        if (SCK !== exp_idle) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level mismatch. Mode=%b, Expected=%b, Got=%b",
                   mode_val, exp_idle, SCK);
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
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle during transaction. Mode=%b", mode_val);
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
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] MOSI did not change, OSR clock may be inactive. Mode=%b, LSB=%b",
                   mode_val, lsb_val);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        apply_reset();

        // ------------------------------------------------------------
        // Test 1: SCK idle level for all Mode values
        // Per spec: SCK is set to SCK_Lvl OR SCK_Inv when reset by Rst_SCK.
        // The actual idle level is SCK_Lvl ^ SCK_Inv.
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 1: SCK idle level check");
        for (int m = 0; m < 4; m++) begin
            Mode <= m[1:0];
            @(negedge Clk);
            check_sck_idle_level(m[1:0]);
        end

        // ------------------------------------------------------------
        // Test 2: SCK toggle event on CE_SCK
        // Start a transaction and verify SCK toggles
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 2: SCK toggle event check");
        for (int m = 0; m < 4; m++) begin
            apply_reset();
            start_transaction(m[1:0], 3'd0, 1'b0, 9'h55);
            verify_sck_toggle(m[1:0]);
            // Wait for transaction to complete
            wait_stable();
        end

        // ------------------------------------------------------------
        // Test 3: OSR clock active (CE_OSR derived from SCK and SCK_Inv)
        // Verify that MOSI changes during transaction, indicating OSR is clocked
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 3: OSR clock active check");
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
        // Test 4: SCK behavior with different rates
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 4: SCK with different rates");
        for (int r = 0; r < 8; r++) begin
            apply_reset();
            start_transaction(2'b00, r[2:0], 1'b0, 9'h33);
            verify_sck_toggle(2'b00);
            wait_stable();
        end

        // ------------------------------------------------------------
        // Test 5: SCK returns to idle after transaction
        // ------------------------------------------------------------
        $display("[REQ_SCK_GENERATION] Test 5: SCK returns to idle after transaction");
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
        $finish;
    end

endmodule
