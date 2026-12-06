module tb_REQ_CLOCK_DIVIDER;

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

    // Helper: wait for N positive edges of Clk
    task automatic wait_clk(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper: apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        wait_clk(3);
        Rst <= 1'b0;
        wait_clk(2);
    endtask

    // Helper: configure DUT for a test
    // We set LSB, Mode, Rate, DAV, TD, MISO to known values.
    // For clock divider tests, we mainly care about Rate and SS behavior.
    // We need to trigger SS low to see the counter in action.
    // SS goes low when DAV is high and Ld is asserted internally.
    // Ld is asserted when DAV is high and the module is idle (SS high).
    // So we pulse DAV high for one cycle to load TD and start transaction.
    task automatic start_transaction(input [2:0] rate_val);
        // Ensure SS is high (idle) before starting
        @(posedge Clk);
        Rate <= rate_val;
        DAV  <= 1'b1;
        TD   <= 9'h0;  // data doesn't matter for clock divider test
        @(posedge Clk);
        DAV  <= 1'b0;
    endtask

    // Test: rate_zero_reload
    // When Rate = 0, rRate = 0. The counter should reload with 0.
    // CE should be asserted immediately when SS goes low (counter reaches zero immediately).
    // We can observe SCK toggling at maximum rate (every Clk cycle when CE is high).
    task automatic test_rate_zero_reload();
        integer i;
        reg prev_sck;
        reg sck_toggled;
        begin
            $display("Running test_rate_zero_reload...");
            apply_reset();

            // Configure Mode = 0 (CPOL=0, CPHA=0), LSB = 0
            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;

            // Start transaction with Rate = 0
            start_transaction(3'b000);

            // Wait for SS to go low
            wait_clk(1);
            if (SS !== 1'b0) begin
                // SS might not be low yet, wait a bit more
                repeat (5) @(posedge Clk);
            end
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: SS did not go low after DAV pulse");
            end

            // Now SS is low, counter should be active.
            // With Rate=0, CE should be asserted every clock cycle (counter reloads with 0, reaches 0 immediately).
            // SCK should toggle every Clk cycle (since CE is high every cycle).
            // Check SCK toggling for a few cycles.
            sck_toggled = 1'b0;
            prev_sck = SCK;
            for (i = 0; i < 4; i++) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    sck_toggled = 1'b1;
                end
                prev_sck = SCK;
            end
            if (!sck_toggled) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: SCK did not toggle when Rate=0 and SS low");
            end

            $display("PASS: test_rate_zero_reload");
        end
    endtask

    // Test: rate_max_reload
    // When Rate = 7 (max), rRate = 7. Counter reloads with 7.
    // CE should be asserted when counter reaches 0 (after 7 decrements).
    // SCK should toggle at a slower rate.
    task automatic test_rate_max_reload();
        integer i;
        reg prev_sck;
        reg sck_toggled;
        integer sck_toggle_count;
        begin
            $display("Running test_rate_max_reload...");
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;

            // Start transaction with Rate = 7
            start_transaction(3'b111);

            // Wait for SS to go low
            wait_clk(1);
            if (SS !== 1'b0) begin
                repeat (5) @(posedge Clk);
            end
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: SS did not go low after DAV pulse");
            end

            // With Rate=7, CE should be asserted every 8 Clk cycles (counter: 7,6,5,4,3,2,1,0 -> CE).
            // SCK should toggle at a slower rate.
            // We'll count SCK toggles over 32 Clk cycles. Expect ~4 toggles (32/8 = 4).
            sck_toggle_count = 0;
            prev_sck = SCK;
            for (i = 0; i < 32; i++) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    sck_toggle_count = sck_toggle_count + 1;
                end
                prev_sck = SCK;
            end
            // Allow some tolerance: expect at least 2 toggles (if counter works) and at most 6.
            if (sck_toggle_count < 2 || sck_toggle_count > 6) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Unexpected SCK toggle count %0d (expected ~4)", sck_toggle_count);
            end

            $display("PASS: test_rate_max_reload");
        end
    endtask

    // Test: counter_decrementing
    // Verify that the counter decrements each clock cycle when SS is low.
    // We can't directly observe CE_Cntr, but we can infer its behavior from SCK.
    // With Rate=3, counter reloads with 3. CE asserted when counter reaches 0.
    // SCK toggles every 4 Clk cycles.
    // We'll check that SCK period is consistent with Rate=3.
    task automatic test_counter_decrementing();
        integer i;
        reg prev_sck;
        integer clk_count;
        integer period;
        begin
            $display("Running test_counter_decrementing...");
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;

            // Start transaction with Rate = 3
            start_transaction(3'b011);

            // Wait for SS to go low
            wait_clk(1);
            if (SS !== 1'b0) begin
                repeat (5) @(posedge Clk);
            end
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: SS did not go low after DAV pulse");
            end

            // Measure SCK period: time between two consecutive rising edges (or falling, depending on mode).
            // Mode=0: CPOL=0, CPHA=0. SCK idles low, data sampled on rising edge, shifted on falling edge.
            // We'll measure from one rising edge to the next rising edge.
            // Wait for first rising edge of SCK.
            while (SCK !== 1'b1) @(posedge Clk);
            // Now count Clk cycles until next rising edge.
            clk_count = 0;
            @(posedge Clk); // move past the edge
            while (SCK !== 1'b1) begin
                @(posedge Clk);
                clk_count = clk_count + 1;
            end
            // With Rate=3, counter reloads with 3, decrements to 0 in 3 cycles, CE on 4th cycle.
            // SCK toggles on CE. So SCK half-period = 4 Clk cycles? Actually depends on mode.
            // In mode 0, SCK toggles on CE. CE asserted when counter=0.
            // Counter: load 3, then decrement each Clk: 3,2,1,0 -> CE. So CE period = 4 Clk cycles.
            // SCK toggles on each CE, so SCK period = 8 Clk cycles.
            // Expected clk_count between rising edges = 8.
            if (clk_count < 7 || clk_count > 9) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Unexpected SCK period %0d (expected ~8)", clk_count);
            end

            $display("PASS: test_counter_decrementing");
        end
    endtask

    // Test: counter_reached_zero
    // Verify that CE is asserted when counter reaches zero.
    // We can check that SCK toggles exactly when expected.
    // With Rate=1, counter reloads with 1, decrements to 0 in 1 cycle, CE on next cycle.
    // SCK period = 4 Clk cycles.
    task automatic test_counter_reached_zero();
        integer i;
        reg prev_sck;
        integer clk_count;
        begin
            $display("Running test_counter_reached_zero...");
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;

            // Start transaction with Rate = 1
            start_transaction(3'b001);

            // Wait for SS to go low
            wait_clk(1);
            if (SS !== 1'b0) begin
                repeat (5) @(posedge Clk);
            end
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: SS did not go low after DAV pulse");
            end

            // Measure SCK period
            while (SCK !== 1'b1) @(posedge Clk);
            clk_count = 0;
            @(posedge Clk);
            while (SCK !== 1'b1) begin
                @(posedge Clk);
                clk_count = clk_count + 1;
            end
            // Rate=1: counter reloads with 1, decrements: 1,0 -> CE. CE period = 2 Clk cycles.
            // SCK toggles on CE, so SCK period = 4 Clk cycles.
            if (clk_count < 3 || clk_count > 5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Unexpected SCK period %0d (expected ~4)", clk_count);
            end

            $display("PASS: test_counter_reached_zero");
        end
    endtask

    // Additional check: CE assertion when Ld is set (during DAV pulse)
    // The spec says: "CE is asserted when the counter reaches zero or Ld is set."
    // Ld is set when DAV is high and module is idle (SS high).
    // We can verify that SCK starts toggling immediately after DAV pulse (because Ld causes CE).
    task automatic test_ce_on_ld();
        integer i;
        reg prev_sck;
        begin
            $display("Running test_ce_on_ld...");
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;
            Rate <= 3'b111; // slow rate to distinguish

            // Ensure idle
            wait_clk(5);
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] test_ce_on_ld: SS not high in idle");
            end

            // Pulse DAV
            DAV <= 1'b1;
            TD  <= 9'h0;
            @(posedge Clk);
            DAV <= 1'b0;

            // After DAV, Ld should be set, causing CE assertion.
            // SS should go low, and SCK should start toggling.
            // Check that SCK toggles within a few cycles.
            prev_sck = SCK;
            for (i = 0; i < 10; i++) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    break;
                end
                prev_sck = SCK;
            end
            if (i == 10) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] test_ce_on_ld: SCK did not toggle after DAV pulse (Ld not causing CE?)");
            end

            $display("PASS: test_ce_on_ld");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        Rst  = 1'b0;
        Clk  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h0;
        MISO = 1'b0;

        // Apply reset first
        Rst = 1'b1;
        wait_clk(5);
        Rst = 1'b0;
        wait_clk(3);

        // Run tests
        test_rate_zero_reload();
        test_rate_max_reload();
        test_counter_decrementing();
        test_counter_reached_zero();
        test_ce_on_ld();

        $display("PASS: [REQ_CLOCK_DIVIDER]");
        $finish;
    end

endmodule
