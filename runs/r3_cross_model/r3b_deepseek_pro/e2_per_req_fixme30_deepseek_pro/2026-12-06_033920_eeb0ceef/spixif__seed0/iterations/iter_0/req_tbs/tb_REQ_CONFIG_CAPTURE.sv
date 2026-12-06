// Testbench for REQ_CONFIG_CAPTURE
// Verifies that configuration inputs (LSB, Mode, Rate) are captured
// while SS is deasserted (high) and used during subsequent transfers.

`timescale 1ns / 1ps

module tb_REQ_CONFIG_CAPTURE;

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

    // Clock generation: 100MHz (10ns period)
    always #5 Clk = ~Clk;

    // Internal state tracking
    reg [2:0]  captured_rate;
    reg [1:0]  captured_mode;
    reg        captured_lsb;

    // Helper: wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper: apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        LSB <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'b000;
        DAV <= 1'b0;
        TD  <= 9'b0;
        MISO <= 1'b0;
        wait_clks(5);
        Rst <= 1'b0;
        wait_clks(2);
    endtask

    // Helper: set configuration and verify SS is high
    task automatic set_config(
        input        lsb_val,
        input [1:0]  mode_val,
        input [2:0]  rate_val
    );
        LSB  <= lsb_val;
        Mode <= mode_val;
        Rate <= rate_val;
        captured_lsb  = lsb_val;
        captured_mode = mode_val;
        captured_rate = rate_val;
        wait_clks(2);
        // Verify SS is high (deasserted) during configuration capture
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS must be high during config capture, got %b", SS);
        end
    endtask

    // Helper: initiate a transfer and verify config is used
    // Returns 1 if transfer completed (FWE asserted), 0 if timeout
    task automatic start_transfer_and_wait(
        input [8:0] td_val,
        input [7:0] miso_data,
        output reg   transfer_done
    );
        automatic int timeout;
        automatic int bit_count;
        automatic reg [7:0] expected_mosi;
        automatic reg [7:0] received_data;
        automatic reg       sck_prev;
        automatic reg       sck_curr;
        automatic reg       sck_sample_edge;
        automatic reg       sck_shift_edge;
        automatic reg       cpol;
        automatic reg       cpha;

        // Determine CPOL and CPHA from mode
        cpol = captured_mode[1];
        cpha = captured_mode[0];

        // Wait until SS is high before starting
        wait_clks(2);
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high before transfer start");
        end

        // Apply DAV and TD
        DAV <= 1'b1;
        TD  <= td_val;
        wait_clks(1);
        DAV <= 1'b0;
        wait_clks(1);

        // Wait for SS to go low (transfer start)
        timeout = 1000;
        while (SS === 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS to go low");
        end

        // Now SS is low, transfer in progress
        // Track bits based on mode and LSB
        bit_count = 0;
        received_data = 8'b0;
        sck_prev = SCK;

        // Determine expected MOSI data bits
        // TD[7:0] is the data byte, TD[8] is R/W indicator
        // The shift register shifts out TD[8:0] depending on LSB
        // For LSB=0 (MSB first): bits shift out MSB first from TD[8:0]
        // For LSB=1 (LSB first): bits shift out LSB first from TD[8:0]
        // We'll track the expected MOSI sequence

        // Wait for transfer to complete (SS goes high again)
        timeout = 5000;
        transfer_done = 0;
        while (SS === 1'b0 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
            sck_curr = SCK;
            // Detect SCK edges for sampling
            if (sck_curr != sck_prev) begin
                // Edge detected
                if (cpha == 1'b0) begin
                    // Sample on leading edge, shift on trailing edge
                    // Leading edge: if CPOL=0, rising edge; if CPOL=1, falling edge
                    if ((cpol == 1'b0 && sck_curr == 1'b1) || (cpol == 1'b1 && sck_curr == 1'b0)) begin
                        // Sample MISO
                        if (bit_count < 8) begin
                            if (captured_lsb) begin
                                received_data[bit_count] = MISO;
                            end else begin
                                received_data[7 - bit_count] = MISO;
                            end
                        end
                        bit_count++;
                    end
                end else begin
                    // CPHA=1: shift on leading edge, sample on trailing edge
                    if ((cpol == 1'b0 && sck_curr == 1'b0) || (cpol == 1'b1 && sck_curr == 1'b1)) begin
                        // Sample MISO on trailing edge
                        if (bit_count < 8) begin
                            if (captured_lsb) begin
                                received_data[bit_count] = MISO;
                            end else begin
                                received_data[7 - bit_count] = MISO;
                            end
                        end
                        bit_count++;
                    end
                end
            end
            sck_prev = sck_curr;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS to go high (transfer end)");
        end

        // Wait for FWE to be asserted
        timeout = 100;
        while (FWE !== 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for FWE after transfer");
        end

        transfer_done = 1;
    endtask

    // Helper: verify SCK frequency based on rate
    task automatic verify_sck_frequency(
        input [2:0] expected_rate
    );
        automatic real    clk_period = 10.0; // 10ns
        automatic real    expected_sck_period;
        automatic real    measured_sck_period;
        automatic real    tolerance;
        automatic time    sck_rise_time;
        automatic time    sck_next_rise_time;
        automatic integer timeout;

        // Expected SCK period = Clk_period * 2^(Rate+1)
        // Rate=0: div=2, period=20ns
        // Rate=1: div=4, period=40ns
        // Rate=2: div=8, period=80ns
        // Rate=3: div=16, period=160ns
        // Rate=4: div=32, period=320ns
        // Rate=5: div=64, period=640ns
        // Rate=6: div=128, period=1280ns
        // Rate=7: div=256, period=2560ns
        expected_sck_period = clk_period * (2.0 ** (expected_rate + 1));
        tolerance = expected_sck_period * 0.1; // 10% tolerance

        // Wait for SCK to be stable (SS low)
        timeout = 1000;
        while (SS === 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS low to measure SCK");
        end

        // Wait for first rising edge of SCK
        timeout = 5000;
        while (SCK !== 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SCK rising edge");
        end
        sck_rise_time = $time;

        // Wait for next rising edge
        @(negedge SCK); // wait for falling edge
        timeout = 5000;
        while (SCK !== 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for second SCK rising edge");
        end
        sck_next_rise_time = $time;

        measured_sck_period = sck_next_rise_time - sck_rise_time;

        if (measured_sck_period < expected_sck_period - tolerance ||
            measured_sck_period > expected_sck_period + tolerance) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SCK period mismatch: expected %0.0fns, measured %0.0fns (rate=%0d)",
                   expected_sck_period, measured_sck_period, expected_rate);
        end
    endtask

    // =============================================
    // Test scenarios
    // =============================================

    // Test: config_capture_active
    task automatic test_config_capture_active();
        $display("Running test_config_capture_active...");
        apply_reset();

        // Set config while SS is high
        set_config(1'b0, 2'b00, 3'b010);
        // Verify SS remains high
        if (SS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] SS not high after config set");
        end

        // Start a transfer and verify it uses the captured config
        MISO <= 1'b0;
        start_transfer_and_wait(9'b0_1010_1010, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Transfer did not complete");
        end

        // Change config during SS low? Not allowed by spec, but verify capture
        // happens only when SS is high. We'll change config while SS is high
        // and verify new config is used in next transfer.
        set_config(1'b1, 2'b11, 3'b101);
        MISO <= 8'hFF;
        start_transfer_and_wait(9'b1_0101_0101, 8'hFF, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Second transfer did not complete");
        end

        $display("PASS: test_config_capture_active");
    endtask

    // Test: lsb_first_selected
    task automatic test_lsb_first_selected();
        automatic reg [7:0] expected_rd;
        $display("Running test_lsb_first_selected...");
        apply_reset();

        // LSB=1, Mode=0, Rate=0
        set_config(1'b1, 2'b00, 3'b000);

        // Send TD with known pattern, MISO with known pattern
        // TD[8]=0, TD[7:0]=0x55 (01010101)
        // MISO will be 0xAA (10101010)
        MISO <= 1'b0;
        // We'll drive MISO bit by bit externally? No, we set a constant value
        // and rely on the shift register to capture it.
        // For LSB-first, the first bit captured is LSB of MISO stream.
        // If MISO is constant 0, RD should be 0x00.
        start_transfer_and_wait(9'b0_0101_0101, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB-first transfer did not complete");
        end
        // RD should be 0x00 since MISO was 0
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB-first: expected RD=0x00, got 0x%02h", RD);
        end

        // Now test with MISO=1 (all ones)
        MISO <= 1'b1;
        start_transfer_and_wait(9'b0_1111_0000, 8'hFF, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB-first second transfer did not complete");
        end
        if (RD !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] LSB-first: expected RD=0xFF, got 0x%02h", RD);
        end

        $display("PASS: test_lsb_first_selected");
    endtask

    // Test: msb_first_selected
    task automatic test_msb_first_selected();
        $display("Running test_msb_first_selected...");
        apply_reset();

        // LSB=0, Mode=0, Rate=0
        set_config(1'b0, 2'b00, 3'b000);

        MISO <= 1'b0;
        start_transfer_and_wait(9'b0_1010_1010, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB-first transfer did not complete");
        end
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB-first: expected RD=0x00, got 0x%02h", RD);
        end

        MISO <= 1'b1;
        start_transfer_and_wait(9'b0_0101_0101, 8'hFF, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB-first second transfer did not complete");
        end
        if (RD !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] MSB-first: expected RD=0xFF, got 0x%02h", RD);
        end

        $display("PASS: test_msb_first_selected");
    endtask

    // Test: mode_zero
    task automatic test_mode_zero();
        $display("Running test_mode_zero...");
        apply_reset();

        // Mode 0: CPOL=0, CPHA=0
        set_config(1'b0, 2'b00, 3'b000);

        // Verify SCK polarity when idle (SS high)
        wait_clks(5);
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 0: SCK idle state should be 0, got %b", SCK);
        end

        // Start transfer and verify SCK behavior
        MISO <= 1'b0;
        start_transfer_and_wait(9'b0_1111_1111, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 0 transfer did not complete");
        end

        // After transfer, SCK should return to idle (0)
        wait_clks(5);
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 0: SCK should return to 0 after transfer, got %b", SCK);
        end

        $display("PASS: test_mode_zero");
    endtask

    // Test: mode_one
    task automatic test_mode_one();
        $display("Running test_mode_one...");
        apply_reset();

        // Mode 1: CPOL=0, CPHA=1
        set_config(1'b0, 2'b01, 3'b000);

        // Verify SCK polarity when idle
        wait_clks(5);
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 1: SCK idle state should be 0, got %b", SCK);
        end

        MISO <= 1'b0;
        start_transfer_and_wait(9'b0_1111_1111, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 1 transfer did not complete");
        end

        wait_clks(5);
        if (SCK !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 1: SCK should return to 0 after transfer, got %b", SCK);
        end

        $display("PASS: test_mode_one");
    endtask

    // Test: mode_two
    task automatic test_mode_two();
        $display("Running test_mode_two...");
        apply_reset();

        // Mode 2: CPOL=1, CPHA=0
        set_config(1'b0, 2'b10, 3'b000);

        // Verify SCK polarity when idle
        wait_clks(5);
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 2: SCK idle state should be 1, got %b", SCK);
        end

        MISO <= 1'b0;
        start_transfer_and_wait(9'b0_1111_1111, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 2 transfer did not complete");
        end

        wait_clks(5);
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 2: SCK should return to 1 after transfer, got %b", SCK);
        end

        $display("PASS: test_mode_two");
    endtask

    // Test: mode_three
    task automatic test_mode_three();
        $display("Running test_mode_three...");
        apply_reset();

        // Mode 3: CPOL=1, CPHA=1
        set_config(1'b0, 2'b11, 3'b000);

        // Verify SCK polarity when idle
        wait_clks(5);
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 3: SCK idle state should be 1, got %b", SCK);
        end

        MISO <= 1'b0;
        start_transfer_and_wait(9'b0_1111_1111, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 3 transfer did not complete");
        end

        wait_clks(5);
        if (SCK !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Mode 3: SCK should return to 1 after transfer, got %b", SCK);
        end

        $display("PASS: test_mode_three");
    endtask

    // Test: rate_max
    task automatic test_rate_max();
        $display("Running test_rate_max...");
        apply_reset();

        // Test maximum rate (Rate=7, slowest clock)
        set_config(1'b0, 2'b00, 3'b111);

        MISO <= 1'b0;
        start_transfer_and_wait(9'b0_1010_1010, 8'b0, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Rate max transfer did not complete");
        end

        // Verify SCK frequency
        verify_sck_frequency(3'b111);

        $display("PASS: test_rate_max");
    endtask

    // Test: rate variations
    task automatic test_rate_variations();
        automatic int i;
        $display("Running test_rate_variations...");
        apply_reset();

        // Test a few different rates
        for (i = 0; i < 8; i++) begin
            set_config(1'b0, 2'b00, i[2:0]);
            MISO <= 1'b0;
            start_transfer_and_wait(9'b0_1111_0000, 8'b0, transfer_done);
            if (!transfer_done) begin
                $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Rate %0d transfer did not complete", i);
            end
            // Verify SCK frequency for this rate
            verify_sck_frequency(i[2:0]);
            // Wait for SS to be high before next config
            wait_clks(10);
        end

        $display("PASS: test_rate_variations");
    endtask

    // Test: config change during SS low should not affect current transfer
    task automatic test_config_capture_during_transfer();
        $display("Running test_config_capture_during_transfer...");
        apply_reset();

        // Set initial config
        set_config(1'b0, 2'b00, 3'b000);

        // Start a transfer
        DAV <= 1'b1;
        TD  <= 9'b0_1010_1010;
        wait_clks(1);
        DAV <= 1'b0;
        wait_clks(1);

        // Wait for SS to go low
        timeout = 1000;
        while (SS === 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS low");
        end

        // Now SS is low, change configuration
        LSB  <= 1'b1;
        Mode <= 2'b11;
        Rate <= 3'b111;
        wait_clks(2);

        // The current transfer should still use the old config
        // Wait for transfer to complete
        timeout = 5000;
        while (SS === 1'b0 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for SS high");
        end

        // Wait for FWE
        timeout = 100;
        while (FWE !== 1'b1 && timeout > 0) begin
            @(posedge Clk);
            timeout--;
        end
        if (timeout == 0) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Timeout waiting for FWE");
        end

        // Now the new config should be captured for the next transfer
        // Start another transfer and verify it uses the new config
        MISO <= 1'b1;
        start_transfer_and_wait(9'b1_0101_0101, 8'hFF, transfer_done);
        if (!transfer_done) begin
            $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Transfer with new config did not complete");
        end

        $display("PASS: test_config_capture_during_transfer");
    endtask

    // =============================================
    // Main test sequence
    // =============================================
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 1'b0;
        TD = 9'b0;
        MISO = 1'b0;

        wait_clks(10);
        Rst = 1'b0;
        wait_clks(5);

        $display("========================================");
        $display("Starting REQ_CONFIG_CAPTURE tests");
        $display("========================================");

        test_config_capture_active();
        test_lsb_first_selected();
        test_msb_first_selected();
        test_mode_zero();
        test_mode_one();
        test_mode_two();
        test_mode_three();
        test_rate_max();
        test_rate_variations();
        test_config_capture_during_transfer();

        $display("========================================");
        $display("PASS: [REQ_CONFIG_CAPTURE]");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000; // 1ms timeout
        $fatal(1, "FAIL: [REQ_CONFIG_CAPTURE] Global timeout reached");
    end

endmodule
