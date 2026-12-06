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
    task automatic wait_clk;
        input int n;
        repeat (n) @(posedge Clk);
    endtask

    // Helper: apply reset
    task automatic apply_reset;
        begin
            Rst <= 1'b1;
            wait_clk(3);
            Rst <= 1'b0;
            wait_clk(2);
        end
    endtask

    // Helper: start a transaction by pulsing DAV high for one cycle
    task automatic start_transaction;
        input [2:0] rate_val;
        begin
            @(posedge Clk);
            Rate <= rate_val;
            DAV  <= 1'b1;
            TD   <= 9'h0;  // data doesn't matter for clock divider test
            @(posedge Clk);
            DAV  <= 1'b0;
        end
    endtask

    // Helper: wait until SS goes low, with timeout
    task automatic wait_ss_low;
        input int timeout_cycles;
        integer cnt;
        begin
            cnt = 0;
            while (SS !== 1'b0 && cnt < timeout_cycles) begin
                @(posedge Clk);
                cnt = cnt + 1;
            end
            if (SS !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SS did not go low within %0d cycles", timeout_cycles);
            end
        end
    endtask

    // Task: measure SCK period (time between two consecutive rising edges)
    // Returns number of Clk cycles between rising edges via output argument
    task automatic measure_sck_period;
        input  int max_wait;
        output int period;
        integer clk_count;
        integer waited;
        begin
            period = -1;

            // Wait for first rising edge of SCK
            waited = 0;
            while (SCK !== 1'b1 && waited < max_wait) begin
                @(posedge Clk);
                waited = waited + 1;
            end
            if (SCK !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK did not rise within %0d cycles", max_wait);
            end

            // Move past the edge
            @(posedge Clk);

            // Count cycles until next rising edge
            clk_count = 0;
            waited = 0;
            while (SCK !== 1'b1 && waited < max_wait) begin
                @(posedge Clk);
                clk_count = clk_count + 1;
                waited = waited + 1;
            end
            if (SCK !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] SCK did not rise again within %0d cycles", max_wait);
            end

            period = clk_count;
        end
    endtask

    // Task: check that SCK toggles within a given number of cycles
    task automatic check_sck_toggles;
        input int  max_cycles;
        input int  test_id;  // 0=rate_zero, 1=rate_max, 2=counter_dec, 3=counter_zero, 4=ce_on_ld
        integer i;
        reg prev_sck;
        reg toggled;
        begin
            prev_sck = SCK;
            toggled = 1'b0;
            i = 0;
            while (i < max_cycles && !toggled) begin
                @(posedge Clk);
                if (SCK !== prev_sck) begin
                    toggled = 1'b1;
                end
                prev_sck = SCK;
                i = i + 1;
            end
            if (!toggled) begin
                case (test_id)
                    0: $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: SCK did not toggle within %0d cycles", max_cycles);
                    1: $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: SCK did not toggle within %0d cycles", max_cycles);
                    2: $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: SCK did not toggle within %0d cycles", max_cycles);
                    3: $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: SCK did not toggle within %0d cycles", max_cycles);
                    4: $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] test_ce_on_ld: SCK did not toggle within %0d cycles", max_cycles);
                    default: $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] Unknown test: SCK did not toggle within %0d cycles", max_cycles);
                endcase
            end
        end
    endtask

    // Test: rate_zero_reload
    // When Rate = 0, rRate = 0. Counter reloads with 0, reaches 0 immediately.
    // CE should be asserted every clock cycle when SS is low.
    // SCK should toggle at maximum rate (every Clk cycle when CE is high).
    task automatic test_rate_zero_reload;
        integer period;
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
            wait_ss_low(20);

            // With Rate=0, counter reloads with 0, CE asserts every cycle.
            // SCK toggles on each CE. In mode 0, SCK period = 2 Clk cycles.
            // Measure SCK period
            measure_sck_period(50, period);
            if (period < 1 || period > 3) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_zero_reload: Unexpected SCK period %0d (expected ~2)", period);
            end

            $display("PASS: test_rate_zero_reload");
        end
    endtask

    // Test: rate_max_reload
    // When Rate = 7 (max), rRate = 7. Counter reloads with 7.
    // CE asserted when counter reaches 0 (after 7 decrements, so every 8 cycles).
    // SCK period = 2 * (Rate+1) = 16 Clk cycles.
    task automatic test_rate_max_reload;
        integer period;
        begin
            $display("Running test_rate_max_reload...");
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;

            // Start transaction with Rate = 7
            start_transaction(3'b111);

            // Wait for SS to go low
            wait_ss_low(20);

            // With Rate=7, CE period = 8 Clk cycles.
            // SCK toggles on CE, so SCK period = 16 Clk cycles.
            measure_sck_period(100, period);
            if (period < 14 || period > 18) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] rate_max_reload: Unexpected SCK period %0d (expected ~16)", period);
            end

            $display("PASS: test_rate_max_reload");
        end
    endtask

    // Test: counter_decrementing
    // Verify that the counter decrements each clock cycle when SS is low.
    // With Rate=3, counter reloads with 3. CE period = 4 Clk cycles.
    // SCK period = 8 Clk cycles.
    task automatic test_counter_decrementing;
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
            wait_ss_low(20);

            // Measure SCK period
            measure_sck_period(50, period);
            if (period < 6 || period > 10) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_decrementing: Unexpected SCK period %0d (expected ~8)", period);
            end

            $display("PASS: test_counter_decrementing");
        end
    endtask

    // Test: counter_reached_zero
    // Verify that CE is asserted when counter reaches zero.
    // With Rate=1, counter reloads with 1, decrements: 1,0 -> CE.
    // CE period = 2 Clk cycles. SCK period = 4 Clk cycles.
    task automatic test_counter_reached_zero;
        integer period;
        begin
            $display("Running test_counter_reached_zero...");
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;

            // Start transaction with Rate = 1
            start_transaction(3'b001);

            // Wait for SS to go low
            wait_ss_low(20);

            // Measure SCK period
            measure_sck_period(50, period);
            if (period < 2 || period > 6) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] counter_reached_zero: Unexpected SCK period %0d (expected ~4)", period);
            end

            $display("PASS: test_counter_reached_zero");
        end
    endtask

    // Test: CE assertion when Ld is set (during DAV pulse)
    // The spec says: "CE is asserted when the counter reaches zero or Ld is set."
    // Ld is set when DAV is high and module is idle (SS high).
    // We verify that SCK starts toggling shortly after DAV pulse (because Ld causes CE).
    task automatic test_ce_on_ld;
        begin
            $display("Running test_ce_on_ld...");
            apply_reset();

            Mode <= 2'b00;
            LSB  <= 1'b0;
            MISO <= 1'b0;
            Rate <= 3'b111; // slow rate to distinguish from free-running

            // Ensure idle
            wait_clk(5);
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_CLOCK_DIVIDER] test_ce_on_ld: SS not high in idle");
            end

            // Pulse DAV
            @(posedge Clk);
            DAV <= 1'b1;
            TD  <= 9'h0;
            @(posedge Clk);
            DAV <= 1'b0;

            // After DAV, Ld should be set, causing CE assertion.
            // SS should go low, and SCK should start toggling.
            // Check that SCK toggles within a reasonable number of cycles.
            check_sck_toggles(20, 4);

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
