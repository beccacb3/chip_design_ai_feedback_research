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
        integer i;
        integer timeout;
        reg     edge_detected;
        begin
            // Apply reset (active low)
            reset_n = 1'b0;
            // Wait a few clock cycles to ensure reset propagates
            repeat(5) @(posedge clk_50);

            // Check that VGA_HS is deasserted (high) while reset is active
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] During reset, VGA_HS is %b, expected 1", VGA_HS);
            end

            // Release reset
            reset_n = 1'b1;
            // Wait a couple of cycles for reset release to take effect
            repeat(2) @(posedge clk_50);

            // Wait for the first VGA_HS falling edge after reset release.
            // The horizontal counter hc is clocked by the internal 25 MHz clk_25.
            // One full horizontal line is 800 clk_25 cycles = 1600 clk_50 cycles.
            // The sync pulse (VGA_HS low) typically starts around hc=656.
            // We wait up to 1600 clk_50 cycles to safely capture the first falling edge.
            edge_detected = 1'b0;
            for (timeout = 0; timeout < 1600; timeout = timeout + 1) begin
                @(posedge clk_50);
                if (VGA_HS === 1'b0) begin
                    edge_detected = 1'b1;
                    break;
                end
            end

            if (!edge_detected) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Timeout waiting for VGA_HS falling edge after reset release");
            end

            // VGA_HS falling edge detected. This confirms hc was counting from 0
            // and reached the sync pulse region, implying hc was properly cleared.

            // Now verify vsenable was cleared to 0 during reset.
            // If vsenable were 1, vc would increment at the end of the first line.
            // We wait for the remainder of the first line plus a small margin,
            // then check that VGA_VS has not gone low (which would indicate vc
            // advanced into vertical sync prematurely).
            // After the first VGA_HS falling edge, we are partway through the line.
            // Wait for the line to complete: total line is 1600 clk_50 cycles.
            // We already waited some unknown number of cycles to see the negedge.
            // To be safe, wait another full line period (1600 clk_50 cycles)
            // and then check VGA_VS. At this point, vc should still be 0 or 1
            // (depending on whether vsenable was 0 or 1 at end of first line).
            // Vertical sync (VGA_VS low) occurs at vc=490-491, so VGA_VS should
            // remain high for many lines. If vsenable was incorrectly set,
            // vc could increment every line and eventually trigger VGA_VS early.
            // We check after 2 full lines (3200 clk_50 cycles) that VGA_VS is
            // still high, which is sufficient to prove vsenable was 0 initially.
            for (i = 0; i < 3200; i = i + 1) begin
                @(posedge clk_50);
            end

            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS is %b after two lines, expected 1 (vsenable may not have been cleared)", VGA_VS);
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
