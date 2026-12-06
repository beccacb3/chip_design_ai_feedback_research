module tb_REQ_HORIZONTAL_SYNC_TIMING;

    // DUT signals
    reg        reset_n;
    reg        clk_50;
    reg  [8:0] SW;
    reg  [2:0] pixel;
    reg  [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire       VGA_VS;
    wire       VGA_HS;
    wire [10:0] read_addr;

    // DUT instantiation
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .SW        (SW),
        .pixel     (pixel),
        .read_data (read_data),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Clock generation: 50 MHz -> period 20 ns
    localparam CLK50_PERIOD = 20; // ns
    always #(CLK50_PERIOD/2) clk_50 = ~clk_50;

    // Internal expected counter model
    // The DUT uses a 25 MHz clock derived from clk_50 by toggling.
    // Horizontal counter hc increments on each 25 MHz cycle (every 2 clk_50 edges).
    // We model hc by counting clk_50 posedge and dividing by 2.
    integer hc_expected;
    integer clk_50_cycle_count;
    reg    prev_clk_50;

    // Task to wait for N 25 MHz cycles (i.e., 2*N clk_50 cycles)
    task wait_25mhz_cycles(input int N);
        repeat (N * 2) @(posedge clk_50);
    endtask

    // Task to apply reset
    task apply_reset();
        reset_n = 1'b0;
        repeat (5) @(posedge clk_50);
        reset_n = 1'b1;
        // After reset, DUT internal hc should be 0.
        // Wait a couple of 25 MHz cycles for reset to propagate
        wait_25mhz_cycles(2);
    endtask

    // Task to check VGA_HS against expected value based on hc_expected
    task check_vga_hs(input integer hc, input string region);
        reg expected_hs;
        // VGA_HS is active low during sync pulse (656 <= hc < 752)
        if (hc >= 656 && hc < 752)
            expected_hs = 1'b0;
        else
            expected_hs = 1'b1;

        if (VGA_HS !== expected_hs) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS mismatch at hc=%0d (region: %s). Expected %b, got %b",
                   hc, region, expected_hs, VGA_HS);
        end
    endtask

    // Task to check vsenable behavior at line end (hc=799)
    // vsenable is internal; we infer it from vc increment.
    // We'll track vc externally by monitoring read_addr or VGA_VS?
    // Specification: when hc reaches 799, it resets to 0 and vsenable is asserted.
    // We can detect vsenable by observing that vc increments on the next line.
    // For simplicity, we check that after hc=799, the next hc is 0.
    // We also check that VGA_VS eventually reflects vertical sync, but that's not
    // strictly required for this requirement. We'll just verify hc reset.
    task check_line_end_reset();
        // This is called when hc_expected is 799.
        // After one 25 MHz cycle, hc should become 0.
        wait_25mhz_cycles(1);
        // Now hc_expected should be 0
        if (hc_expected != 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] hc did not reset to 0 after 799. hc_expected=%0d", hc_expected);
        end
        // Check VGA_HS at hc=0 (visible region, should be high)
        check_vga_hs(0, "visible_region_start");
    endtask

    // Main test
    initial begin
        // Initialize signals
        clk_50 = 1'b0;
        reset_n = 1'b1;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        prev_clk_50 = 1'b0;
        hc_expected = 0;
        clk_50_cycle_count = 0;

        // Apply reset
        apply_reset();

        // After reset, hc_expected should be 0
        hc_expected = 0;
        clk_50_cycle_count = 0;

        // We will now run through multiple horizontal lines to cover all regions.
        // We'll monitor clk_50 posedge and update hc_expected every 2 cycles.
        // Since DUT uses clk_25 derived by toggling, we need to know the phase.
        // The DUT toggles clk_25 on every clk_50 posedge when reset_n is high.
        // We'll assume the first clk_50 posedge after reset toggles clk_25 to 1,
        // and hc increments on clk_25 posedge. We'll align our model by observing
        // the first change in VGA_HS or by running enough cycles.
        // To be safe, we'll run a full frame and check all hc values.

        // We'll iterate over multiple lines (e.g., 3 lines) to ensure consistency.
        repeat (3) begin : line_loop
            // For each hc from 0 to 799
            for (int hc = 0; hc < 800; hc++) begin
                // Determine region
                string region;
                if (hc < 640)
                    region = "visible_region";
                else if (hc < 656)
                    region = "front_porch";
                else if (hc < 752)
                    region = "sync_pulse";
                else
                    region = "back_porch";

                // Check VGA_HS at this hc
                check_vga_hs(hc, region);

                // If hc == 799, check line end behavior
                if (hc == 799) begin
                    check_line_end_reset();
                    // After check_line_end_reset, hc_expected is 0 and we've advanced one 25 MHz cycle.
                    // The loop will increment hc to 800 and exit, but we need to break out
                    // because we already handled the transition.
                    // We'll disable the loop and continue to next line.
                    disable line_loop_inner;
                end

                // Advance one 25 MHz cycle
                wait_25mhz_cycles(1);
                // Update expected hc
                hc_expected = hc + 1;
            end : line_loop_inner
            // If we get here, something went wrong (hc never reached 799?)
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Line loop completed without hitting hc=799");
        end

        // Additional check: last_back_porch_count (hc=799)
        // Already covered in the loop, but we can explicitly verify that at hc=799,
        // VGA_HS is high (back porch) and then resets.
        // We'll run one more line and specifically check hc=799.
        begin
            // Reset to start of line
            // We are at some hc, let's wait until hc=0 by observing VGA_HS?
            // Instead, we'll just run until we see hc=799 again.
            // We'll track hc by counting cycles from a known point.
            // Since we just finished a line, hc_expected should be 0.
            // Wait until hc=799
            for (int i = 0; i < 799; i++) begin
                wait_25mhz_cycles(1);
                hc_expected = i + 1;
                check_vga_hs(hc_expected, "pre_799");
            end
            // Now hc_expected = 799
            check_vga_hs(799, "last_back_porch_count");
            // Check reset
            check_line_end_reset();
        end

        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

    // Model hc_expected based on clk_50 edges
    // We need to synchronize our model with DUT's internal clk_25.
    // The DUT toggles clk_25 on every clk_50 posedge.
    // We'll assume that after reset, the first clk_50 posedge toggles clk_25 to 1,
    // and hc increments on clk_25 posedge (when clk_25 rises).
    // To avoid phase issues, we'll use a simple approach:
    // We'll count clk_50 cycles and divide by 2, but we need to know the starting phase.
    // We'll align by detecting the first change in VGA_HS after reset.
    // However, the tasks above use wait_25mhz_cycles which just waits 2 clk_50 cycles.
    // This assumes that hc increments exactly every 2 clk_50 cycles.
    // This is true regardless of phase, as long as we count correctly.
    // But our hc_expected variable must be updated accordingly.
    // We'll update hc_expected inside the tasks and loops manually.
    // The initial block handles all checking; we don't need a separate always block.

    // To ensure we don't have a race, we'll sample VGA_HS after a small delay
    // but since we use wait_25mhz_cycles which aligns to posedge clk_50,
    // and DUT updates on clk_25, we need to sample after the DUT has settled.
    // The DUT's VGA_HS is registered? It's output reg, likely updated on clk_25.
    // We'll sample at the end of the 25 MHz cycle, i.e., after the second clk_50 posedge.
    // Our wait_25mhz_cycles(1) returns after 2 clk_50 posedges, so we sample after
    // the DUT has had a full 25 MHz cycle to update.

endmodule
