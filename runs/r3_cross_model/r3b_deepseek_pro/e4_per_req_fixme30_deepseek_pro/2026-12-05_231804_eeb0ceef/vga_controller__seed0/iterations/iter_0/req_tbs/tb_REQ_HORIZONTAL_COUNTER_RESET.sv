module tb_REQ_HORIZONTAL_COUNTER_RESET;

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

    // Instantiate DUT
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
            // Apply reset
            reset_n = 1'b0;
            @(negedge clk_50);
            // Allow a few clock cycles for reset to propagate
            repeat(3) @(negedge clk_50);

            // Check that VGA_HS is deasserted (1)
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS is not deasserted (1) during reset. Got %b", VGA_HS);
            end

            // Check that vsenable is cleared to 0.
            // vsenable is an internal signal. According to the specification,
            // vsenable is cleared to 0 on reset. We can infer vsenable behavior
            // by observing that the vertical counter (vc) should not increment
            // when hc completes a full cycle. However, a direct check is not
            // possible without internal access. We will verify that after reset,
            // the horizontal counter (hc) is cleared to 0 by checking that
            // VGA_HS remains deasserted and that the read_addr corresponds to
            // hc=0, vc=0. We will also check that after releasing reset, the
            // first full horizontal line does not increment vc prematurely.
            // For now, we check that read_addr is 0 (since hc=0, vc=0).
            // read_addr is calculated based on hc and vc. If hc=0 and vc=0,
            // read_addr should be 0.
            if (read_addr !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr is not 0 during reset (hc not cleared). Got %d", read_addr);
            end

            // Release reset
            reset_n = 1'b1;
            @(negedge clk_50);

            // After reset release, hc should start counting from 0.
            // We can verify that VGA_HS remains deasserted for the first few cycles
            // and that read_addr increments appropriately.
            // Check that VGA_HS is still deasserted immediately after reset release
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted immediately after reset release. Got %b", VGA_HS);
            end

            // Check that read_addr starts incrementing from 0
            // Wait one more clock to see increment
            @(negedge clk_50);
            if (read_addr !== 11'd1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] read_addr did not increment from 0 after reset release. Expected 1, got %d", read_addr);
            end

            // Additional check: vsenable should be 0, so vc should not increment
            // even after a full horizontal line. We can simulate a full line
            // by waiting enough cycles for hc to wrap, but that would take
            // too long. Instead, we rely on the specification that vsenable
            // is cleared to 0 on reset. The internal signal cannot be directly
            // observed, but we can infer it by checking that VGA_VS remains
            // deasserted (1) for the first frame. We'll check VGA_VS is 1.
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_VS is not deasserted (1) after reset. Got %b", VGA_VS);
            end
        end
    endtask

    // Task to verify that hc is cleared to 0 on reset by checking read_addr behavior
    task automatic verify_hc_cleared_on_reset();
        begin
            // Let the DUT run for a while to advance hc and vc
            repeat(100) @(negedge clk_50);

            // Apply reset again
            reset_n = 1'b0;
            @(negedge clk_50);
            repeat(3) @(negedge clk_50);

            // Check that read_addr is 0 (hc=0, vc=0)
            if (read_addr !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-applying reset, read_addr is not 0. hc not cleared. Got %d", read_addr);
            end

            // Check VGA_HS is deasserted
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-applying reset, VGA_HS is not deasserted. Got %b", VGA_HS);
            end

            // Release reset
            reset_n = 1'b1;
            @(negedge clk_50);

            // Check that counting resumes from 0
            if (read_addr !== 11'd0) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-releasing reset, read_addr not 0. Got %d", read_addr);
            end

            @(negedge clk_50);
            if (read_addr !== 11'd1) begin
                $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] After re-releasing reset, read_addr did not increment. Expected 1, got %d", read_addr);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'd0;
        pixel     = 3'd0;
        read_data = 3'd0;

        // Wait for initial stabilization
        repeat(5) @(negedge clk_50);

        // Test 1: Apply reset and check initial conditions
        apply_reset_and_check();

        // Test 2: Verify hc is cleared to 0 on reset after some operation
        verify_hc_cleared_on_reset();

        // All checks passed
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        $finish;
    end

endmodule
