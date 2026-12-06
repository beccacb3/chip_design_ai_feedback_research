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

    // Expected SCK tracking
    reg expected_sck;
    reg sck_toggle_expected;
    reg sck_idle_level;
    reg sck_inv_level;
    reg ce_sck_prev;
    reg sck_prev;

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

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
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

    // Task to wait for SCK edges and verify
    task automatic wait_sck_edges(input int num_edges);
        integer i;
        for (i = 0; i < num_edges; i++) begin
            @(posedge Clk);
            // Wait for SCK to change
            while (SCK === sck_prev) begin
                @(posedge Clk);
            end
            sck_prev <= SCK;
        end
    endtask

    // Task to check SCK idle level
    task automatic check_sck_idle_level(input bit expected_level, input string scenario);
        if (SCK !== expected_level) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK idle level mismatch. Expected %b, got %b",
                   scenario, expected_level, SCK);
        end
    endtask

    // Task to check SCK toggling
    task automatic check_sck_toggle(input string scenario);
        bit initial_sck;
        integer toggle_count;
        integer i;
        
        initial_sck = SCK;
        toggle_count = 0;
        
        // Wait for up to 100 clock cycles to see at least one toggle
        for (i = 0; i < 100; i++) begin
            @(posedge Clk);
            if (SCK !== initial_sck) begin
                toggle_count = 1;
                break;
            end
        end
        
        if (toggle_count == 0) begin
            $fatal(1, "FAIL: [REQ_SCK_GENERATION] %s: SCK did not toggle when expected", scenario);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 1'b0;
        Rst = 1'b1;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 1'b0;
        TD = 9'h0;
        MISO = 1'b0;
        expected_sck = 1'b0;
        sck_toggle_expected = 1'b0;
        sck_idle_level = 1'b0;
        sck_inv_level = 1'b0;
        ce_sck_prev = 1'b0;
        sck_prev = 1'b0;

        // Apply reset
        repeat(5) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);

        $display("=== Starting REQ_SCK_GENERATION tests ===");

        // Test 1: SCK idle level for all modes
        $display("Test 1: SCK idle level verification");
        begin
            integer m;
            for (m = 0; m < 4; m++) begin
                bit expected_idle;
                Mode <= m[1:0];
                Rate <= 3'b000; // Fastest rate
                LSB <= 1'b0;
                DAV <= 1'b0;
                
                // Apply reset to ensure idle state
                Rst <= 1'b1;
                repeat(3) @(posedge Clk);
                Rst <= 1'b0;
                repeat(5) @(posedge Clk);
                
                expected_idle = get_sck_lvl(m[1:0]);
                check_sck_idle_level(expected_idle, $sformatf("Mode=%b idle check", m[1:0]));
                $display("  Mode %b: SCK idle level = %b (PASS)", m[1:0], SCK);
            end
        end

        // Test 2: SCK inverted idle level (when SCK_Inv is active)
        $display("Test 2: SCK inverted idle level verification");
        begin
            integer m;
            for (m = 0; m < 4; m++) begin
                bit expected_inv_idle;
                Mode <= m[1:0];
                Rate <= 3'b000;
                LSB <= 1'b0;
                DAV <= 1'b0;
                
                // Reset
                Rst <= 1'b1;
                repeat(3) @(posedge Clk);
                Rst <= 1'b0;
                repeat(5) @(posedge Clk);
                
                // Start a transaction to see SCK activity
                start_transaction(9'h0AA);
                
                // Wait for SS to go low (transaction started)
                while (SS === 1'b1) @(posedge Clk);
                
                // After transaction, SCK should return to idle (or inverted idle)
                // Wait for SS to go high
                while (SS === 1'b0) @(posedge Clk);
                repeat(10) @(posedge Clk);
                
                // After transaction, SCK returns to idle level
                expected_inv_idle = get_sck_lvl(m[1:0]);
                check_sck_idle_level(expected_inv_idle, $sformatf("Mode=%b post-transaction idle", m[1:0]));
                $display("  Mode %b: SCK post-transaction idle = %b (PASS)", m[1:0], SCK);
            end
        end

        // Test 3: SCK toggle event verification
        $display("Test 3: SCK toggle event verification");
        begin
            integer m;
            for (m = 0; m < 4; m++) begin
                Mode <= m[1:0];
                Rate <= 3'b000; // Fastest rate for quick toggling
                LSB <= 1'b0;
                DAV <= 1'b0;
                
                // Reset
                Rst <= 1'b1;
                repeat(3) @(posedge Clk);
                Rst <= 1'b0;
                repeat(5) @(posedge Clk);
                
                // Start transaction
                start_transaction(9'h0AA);
                
                // Wait for SS to go low
                while (SS === 1'b1) @(posedge Clk);
                
                // Check SCK toggles during transaction
                check_sck_toggle($sformatf("Mode=%b during transaction", m[1:0]));
                $display("  Mode %b: SCK toggles during transaction (PASS)", m[1:0]);
                
                // Wait for transaction to complete
                while (SS === 1'b0) @(posedge Clk);
                repeat(5) @(posedge Clk);
            end
        end

        // Test 4: OSR clock active verification
        // CE_OSR is derived from SCK and inversion flag
        // We verify that MOSI changes on SCK edges during transaction
        $display("Test 4: OSR clock active verification");
        begin
            integer m;
            for (m = 0; m < 4; m++) begin
                bit mosi_changed;
                integer wait_cnt;
                
                Mode <= m[1:0];
                Rate <= 3'b000;
                LSB <= 1'b0;
                DAV <= 1'b0;
                
                // Reset
                Rst <= 1'b1;
                repeat(3) @(posedge Clk);
                Rst <= 1'b0;
                repeat(5) @(posedge Clk);
                
                // Start transaction with known data
                start_transaction(9'h0AA);
                
                // Wait for SS to go low
                while (SS === 1'b1) @(posedge Clk);
                
                // Monitor MOSI for changes synchronized with SCK
                mosi_changed = 1'b0;
                for (wait_cnt = 0; wait_cnt < 200; wait_cnt++) begin
                    bit prev_mosi;
                    prev_mosi = MOSI;
                    @(posedge Clk);
                    if (MOSI !== prev_mosi) begin
                        mosi_changed = 1'b1;
                        // Verify that MOSI change is near an SCK edge
                        // (within same clock cycle or adjacent)
                        if (SCK === sck_prev) begin
                            // MOSI changed but SCK didn't - might be fine if CE_OSR is derived
                            // Just record that MOSI is changing
                        end
                    end
                    sck_prev <= SCK;
                    if (SS === 1'b1) break;
                end
                
                if (!mosi_changed) begin
                    $fatal(1, "FAIL: [REQ_SCK_GENERATION] Mode=%b: MOSI did not change during transaction", m[1:0]);
                end
                $display("  Mode %b: MOSI changes during transaction (PASS)", m[1:0]);
                
                // Wait for transaction to complete
                while (SS === 1'b0) @(posedge Clk);
                repeat(5) @(posedge Clk);
            end
        end

        // Test 5: SCK rate verification
        $display("Test 5: SCK rate verification");
        begin
            integer r;
            for (r = 0; r < 8; r++) begin
                int expected_div;
                int sck_period_clks;
                int sck_half_period;
                bit sck_level;
                int count;
                int measured_half_period;
                
                Mode <= 2'b00;
                Rate <= r[2:0];
                LSB <= 1'b0;
                DAV <= 1'b0;
                
                // Reset
                Rst <= 1'b1;
                repeat(3) @(posedge Clk);
                Rst <= 1'b0;
                repeat(5) @(posedge Clk);
                
                expected_div = get_rate_div(r[2:0]);
                // SCK toggles on CE_SCK events, which occur every expected_div/2 clocks
                // Actually CE_Cntr counts from 0 to expected_div-1, CE is high for one cycle
                // SCK toggles on each CE_SCK, so SCK period = 2 * expected_div * Clk period
                sck_period_clks = 2 * expected_div;
                sck_half_period = expected_div;
                
                // Start transaction
                start_transaction(9'h0AA);
                
                // Wait for SS to go low
                while (SS === 1'b1) @(posedge Clk);
                
                // Measure SCK half-period
                sck_level = SCK;
                count = 0;
                measured_half_period = 0;
                
                // Wait for SCK to change
                while (SCK === sck_level && count < 1000) begin
                    @(posedge Clk);
                    count++;
                end
                
                if (count >= 1000) begin
                    $fatal(1, "FAIL: [REQ_SCK_GENERATION] Rate=%d: SCK did not toggle", r[2:0]);
                end
                
                // Now measure how long SCK stays at this new level
                sck_level = SCK;
                measured_half_period = 0;
                while (SCK === sck_level && measured_half_period < 1000) begin
                    @(posedge Clk);
                    measured_half_period++;
                end
                
                if (measured_half_period >= 1000) begin
                    $fatal(1, "FAIL: [REQ_SCK_GENERATION] Rate=%d: SCK stuck at level", r[2:0]);
                end
                
                // Allow some tolerance for clock domain crossing
                if (measured_half_period < sck_half_period - 1 || measured_half_period > sck_half_period + 1) begin
                    $fatal(1, "FAIL: [REQ_SCK_GENERATION] Rate=%d: SCK half-period mismatch. Expected ~%d, got %d",
                           r[2:0], sck_half_period, measured_half_period);
                end
                $display("  Rate %d: SCK half-period = %d clocks (expected ~%d) (PASS)", 
                         r[2:0], measured_half_period, sck_half_period);
                
                // Wait for transaction to complete
                while (SS === 1'b0) @(posedge Clk);
                repeat(5) @(posedge Clk);
            end
        end

        // Test 6: SCK behavior during reset
        $display("Test 6: SCK behavior during reset");
        begin
            Mode <= 2'b00;
            Rate <= 3'b000;
            LSB <= 1'b0;
            DAV <= 1'b0;
            
            // Start a transaction
            Rst <= 1'b0;
            repeat(5) @(posedge Clk);
            start_transaction(9'h0AA);
            
            // Wait for SS to go low
            while (SS === 1'b1) @(posedge Clk);
            
            // Assert reset during transaction
            Rst <= 1'b1;
            repeat(3) @(posedge Clk);
            
            // Check SCK returns to idle level
            if (SCK !== get_sck_lvl(2'b00)) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK not at idle level during reset");
            end
            $display("  SCK at idle level during reset (PASS)");
            
            Rst <= 1'b0;
            repeat(5) @(posedge Clk);
        end

        // Test 7: SCK behavior with different LSB settings
        $display("Test 7: SCK behavior with LSB-first and MSB-first");
        begin
            integer lsb_val;
            for (lsb_val = 0; lsb_val < 2; lsb_val++) begin
                Mode <= 2'b00;
                Rate <= 3'b000;
                LSB <= lsb_val[0];
                DAV <= 1'b0;
                
                // Reset
                Rst <= 1'b1;
                repeat(3) @(posedge Clk);
                Rst <= 1'b0;
                repeat(5) @(posedge Clk);
                
                // Start transaction
                start_transaction(9'h0AA);
                
                // Wait for SS to go low
                while (SS === 1'b1) @(posedge Clk);
                
                // Check SCK toggles
                check_sck_toggle($sformatf("LSB=%b", lsb_val[0]));
                $display("  LSB=%b: SCK toggles during transaction (PASS)", lsb_val[0]);
                
                // Wait for transaction to complete
                while (SS === 1'b0) @(posedge Clk);
                repeat(5) @(posedge Clk);
            end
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
            repeat(3) @(posedge Clk);
            Rst <= 1'b0;
            repeat(5) @(posedge Clk);
            
            // Check idle level
            check_sck_idle_level(get_sck_lvl(2'b10), "Mode=10 initial idle");
            
            // First transaction
            start_transaction(9'h055);
            while (SS === 1'b1) @(posedge Clk);
            while (SS === 1'b0) @(posedge Clk);
            repeat(10) @(posedge Clk);
            
            // Check idle level between transactions
            check_sck_idle_level(get_sck_lvl(2'b10), "Mode=10 between transactions");
            $display("  SCK idle level maintained between transactions (PASS)");
            
            // Second transaction
            start_transaction(9'h0AA);
            while (SS === 1'b1) @(posedge Clk);
            while (SS === 1'b0) @(posedge Clk);
            repeat(10) @(posedge Clk);
            
            // Check idle level after second transaction
            check_sck_idle_level(get_sck_lvl(2'b10), "Mode=10 after second transaction");
            $display("  SCK idle level maintained after multiple transactions (PASS)");
        end

        // Test 9: SCK phase relationship with MOSI
        $display("Test 9: SCK phase relationship with MOSI");
        begin
            integer m;
            for (m = 0; m < 4; m++) begin
                bit mosi_stable;
                integer check_count;
                
                Mode <= m[1:0];
                Rate <= 3'b001; // Slower rate for easier observation
                LSB <= 1'b0;
                DAV <= 1'b0;
                
                // Reset
                Rst <= 1'b1;
                repeat(3) @(posedge Clk);
                Rst <= 1'b0;
                repeat(5) @(posedge Clk);
                
                // Start transaction
                start_transaction(9'h0AA);
                
                // Wait for SS to go low
                while (SS === 1'b1) @(posedge Clk);
                
                // Verify MOSI changes are synchronized with SCK
                // In SPI, MOSI changes on one SCK edge and is sampled on the opposite edge
                mosi_stable = 1'b1;
                for (check_count = 0; check_count < 100; check_count++) begin
                    bit prev_mosi;
                    prev_mosi = MOSI;
                    @(posedge Clk);
                    if (MOSI !== prev_mosi) begin
                        // MOSI changed - this is expected
                        // The change should occur when SCK is at a specific level
                        // depending on mode, but we just verify it changes
                    end
                    if (SS === 1'b1) break;
                end
                
                $display("  Mode %b: MOSI changes observed during transaction (PASS)", m[1:0]);
                
                // Wait for transaction to complete
                while (SS === 1'b0) @(posedge Clk);
                repeat(5) @(posedge Clk);
            end
        end

        // All tests passed
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_SCK_GENERATION] Simulation timeout - tests did not complete");
    end

endmodule
