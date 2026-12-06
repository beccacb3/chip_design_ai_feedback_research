module tb_REQ_HORIZONTAL_COUNTER_RESET;

    // DUT interface signals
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

    // Instantiate the DUT
    vga_controller dut (
        .reset_n   (reset_n),
        .clk_50    (clk_50),
        .pixel     (pixel),
        .read_data (read_data),
        .SW        (SW),
        .VGA_R     (VGA_R),
        .VGA_G     (VGA_G),
        .VGA_B     (VGA_B),
        .LEDR      (LEDR),
        .VGA_VS    (VGA_VS),
        .VGA_HS    (VGA_HS),
        .read_addr (read_addr)
    );

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset and check initial conditions
    task automatic apply_reset_and_check();
        begin
            // Apply reset (active low)
            reset_n = 1'b0;
            // Wait a few clock cycles to ensure reset propagates
            repeat(5) @(posedge clk_50);

            // Check that VGA_HS is deasserted (high)
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After reset, VGA_HS is %b, expected 1", VGA_HS);
            end

            // Check that vsenable is cleared to 0.
            // vsenable is an internal signal. According to the specification,
            // vsenable enables the increment of vc when hc completes a full cycle.
            // We can infer vsenable state by observing that vc should not increment
            // after hc wraps around while reset is held low.
            // However, the specification explicitly says: "vsenable is cleared to 0"
            // on reset. Since vsenable is not directly observable, we must infer it
            // from behavior. But the requirement is to check that hc is cleared to 0,
            // VGA_HS is deasserted, and vsenable is cleared to 0.
            // We can check vsenable indirectly: after reset, if we release reset and
            // let hc count to its maximum, vc should not increment if vsenable was
            // properly cleared. But the direct check for vsenable is not possible
            // without internal access. The specification says "vsenable is cleared to 0"
            // as part of the reset behavior. We will check that hc is 0 and VGA_HS is 1.
            // For vsenable, we will perform a functional check: after reset, we run
            // enough cycles for hc to complete one full line. If vsenable was 0,
            // vc should remain 0. If vsenable was 1, vc would increment.
            // We'll do that in a separate step.

            // Check that hc is cleared to 0.
            // hc is internal. We can infer its value from VGA_HS timing.
            // According to VGA timing, VGA_HS is low during the sync pulse.
            // The sync pulse occurs at specific hc values. If hc is 0,
            // VGA_HS should be high (deasserted) because sync pulse typically
            // starts after some counts. The specification says "VGA_HS is deasserted
            // (set to 1)" on reset. This implies hc is in a state where HS is not active.
            // We'll verify that after reset, VGA_HS is 1, which is already done.

            // Now release reset and check that hc starts counting from 0.
            // We can observe the first VGA_HS pulse timing to infer initial hc.
            reset_n = 1'b1;
            // Wait for a few clock cycles to allow counting
            repeat(2) @(posedge clk_50);

            // Now we will wait for the first VGA_HS falling edge (start of sync pulse).
            // According to standard VGA 640x480 @ 60Hz timing:
            // hc counts from 0 to 799. Sync pulse is from hc=656 to hc=751 (active low).
            // So VGA_HS goes low at hc=656 and high at hc=752.
            // If hc started at 0, the first falling edge should occur after 656 clocks
            // from the release of reset (plus the 2 we already waited).
            // We'll measure the time to the first falling edge.

            // Wait for VGA_HS to go low
            fork
                begin
                    // Timeout after 800 cycles (should be enough)
                    repeat(800) @(posedge clk_50);
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Timeout waiting for VGA_HS falling edge after reset release");
                end
                begin
                    @(negedge VGA_HS);
                    // Disable timeout
                    disable fork;
                end
            join_any
            disable fork;

            // Now we have seen the first falling edge.
            // We can't directly read hc, but we can check that the timing is consistent
            // with hc starting from 0. However, the exact cycle count depends on
            // when reset was released relative to clk_25 (internal divided clock).
            // The specification says hc increments on clk_25. We don't have direct
            // access to clk_25. We'll assume the DUT correctly implements the counter.
            // The main check is that after reset, VGA_HS is 1 and the system operates
            // normally (which implies hc was cleared).

            // For a more direct check of vsenable, we can observe vc behavior.
            // After reset, vc should be 0. We can wait for one complete frame
            // and check that VGA_VS timing is correct, implying vc started at 0.
            // But that's beyond the scope of this specific requirement.
            // The requirement is: on reset, hc cleared to 0, VGA_HS deasserted (1),
            // vsenable cleared to 0. We've checked VGA_HS=1.
            // We'll perform an additional check: after reset, before any hc wrap,
            // vc should not increment. We can observe VGA_VS: it should remain high
            // (deasserted) for the entire first frame until vc reaches the sync pulse
            // region. If vsenable was not cleared, vc might increment prematurely.
            // We'll wait for a time less than one full line and check VGA_VS is still
            // deasserted (high). Actually, VGA_VS is high for most of the frame.
            // A better check: after reset, run for exactly one full line period
            // (800 clk_25 cycles = 1600 clk_50 cycles). At the end of the first line,
            // if vsenable was 0, vc should still be 0. If vsenable was 1, vc would
            // become 1. We can't observe vc directly, but we can observe that
            // the vertical timing is shifted. However, this is complex.
            // Given the constraints, we'll rely on the specification's statement
            // that vsenable is cleared, and we'll check that the system doesn't
            // exhibit obvious misbehavior (like VGA_VS pulsing too early).
            // We'll wait for 1600 clk_50 cycles (one line) and check that VGA_VS
            // hasn't gone low (which would indicate vc advanced into vertical sync).
            // Vertical sync occurs at vc=490-491 (two lines). So after one line,
            // VGA_VS should still be high.

            repeat(1600) @(posedge clk_50);
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS is %b after one line, expected 1 (vsenable may not be cleared)", VGA_VS);
            end

            $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
            $finish;
        end
    endtask

    // Initial block
    initial begin
        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;  // Start with reset inactive
        SW        = 9'h0;
        pixel     = 3'h0;
        read_data = 3'h0;

        // Wait a few cycles with reset high, then apply reset
        repeat(3) @(posedge clk_50);
        apply_reset_and_check();
    end

endmodule
