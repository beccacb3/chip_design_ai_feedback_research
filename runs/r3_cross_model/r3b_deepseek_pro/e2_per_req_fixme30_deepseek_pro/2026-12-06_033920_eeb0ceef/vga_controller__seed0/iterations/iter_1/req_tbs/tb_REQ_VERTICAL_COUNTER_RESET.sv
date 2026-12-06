module tb_REQ_VERTICAL_COUNTER_RESET;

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

    // Clock generation: 50 MHz, period = 20 ns
    always #10 clk_50 = ~clk_50;

    // Task to apply reset and verify VGA_VS is deasserted
    task automatic check_reset_deasserts_vs();
        begin
            // Apply reset
            reset_n = 1'b0;
            // Wait a few clock cycles for reset to propagate
            repeat(5) @(posedge clk_50);

            // Check: VGA_VS must be deasserted (1) during reset
            // Per spec: "On reset (reset_n low), the vertical counter (vc)
            // is cleared to 0 and VGA_VS is deasserted (set to 1)."
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) during reset. Got %b", VGA_VS);
            end

            // Release reset
            reset_n = 1'b1;
            @(posedge clk_50);

            // After reset release, vc=0, so VGA_VS should remain deasserted (1)
            // because vertical sync pulse occurs at vc=490-491, not at vc=0.
            // Wait a few clock cycles to allow any potential glitches to settle
            repeat(10) @(posedge clk_50);

            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) after reset release (vc=0). Got %b", VGA_VS);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize inputs
        clk_50    = 1'b0;
        reset_n   = 1'b1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Wait for initial clock edges to stabilize
        repeat(2) @(posedge clk_50);

        // --- Test 1: Reset from unknown/initial state ---
        // Apply reset and verify VGA_VS is deasserted
        check_reset_deasserts_vs();

        // --- Test 2: Let the DUT run until VGA_VS becomes active (low),
        //     then apply reset and verify VGA_VS returns to deasserted ---
        // Wait for VGA_VS to go low (vertical sync pulse, vc=490-491)
        // This confirms the DUT is operating and vc is non-zero
        wait(VGA_VS === 1'b0);

        // Now apply reset while vc is in the sync region (non-zero)
        check_reset_deasserts_vs();

        // --- Test 3: Let the DUT run until VGA_VS is deasserted again,
        //     then apply reset and verify VGA_VS remains deasserted ---
        // Wait for VGA_VS to go high (end of sync pulse, vc=492+)
        wait(VGA_VS === 1'b1);

        // Wait a bit more to ensure we are well into the visible area
        repeat(100) @(posedge clk_50);

        // Apply reset while vc is in the visible area (non-zero)
        check_reset_deasserts_vs();

        // All checks passed
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        $finish;
    end

endmodule
