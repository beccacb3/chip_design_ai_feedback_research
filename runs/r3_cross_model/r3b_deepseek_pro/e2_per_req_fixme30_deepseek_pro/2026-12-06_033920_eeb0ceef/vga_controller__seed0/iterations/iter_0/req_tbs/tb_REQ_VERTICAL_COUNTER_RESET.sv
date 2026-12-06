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

    // Test procedure
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 1;
        SW        = 9'b0;
        pixel     = 3'b0;
        read_data = 3'b0;

        // Apply reset and check initial state
        reset_n = 0;
        repeat(5) @(posedge clk_50);

        // Check that VGA_VS is deasserted (1) during reset
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) during reset. Got %b", VGA_VS);
        end

        // Release reset
        reset_n = 1;
        @(posedge clk_50);

        // After reset release, VGA_VS should still be 1 (vertical counter starts at 0,
        // and VGA_VS is deasserted for the visible area and front/back porches).
        // The vertical counter (vc) is not directly observable, but VGA_VS behavior
        // indirectly confirms vc is in the non-sync region (vc < 2 for 640x480@60Hz).
        // According to VGA 640x480@60Hz timing:
        //   Vertical sync pulse: vc = 0,1 (2 lines)
        //   VGA_VS is active low during sync pulse.
        // After reset, vc = 0, so VGA_VS should be 0 (active) for the first 2 lines.
        // Wait a few clock cycles to see if VGA_VS goes low (sync pulse starts at vc=0).
        // Actually, vc=0 means we are in vertical sync, so VGA_VS should be 0.
        // Let's verify that after reset, vc starts at 0 and VGA_VS goes low.
        // Wait for the horizontal counter to complete one full line to see VGA_VS state.
        // Horizontal total: 800 pixels @25 MHz. 800 * 40ns = 32us per line.
        // We'll wait enough time to see VGA_VS go low if vc=0.
        repeat(1000) @(posedge clk_50); // Wait for some horizontal lines

        // Now VGA_VS should be low because vc=0 (vertical sync active)
        if (VGA_VS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not active (0) when vc=0 after reset. Got %b", VGA_VS);
        end

        // Now apply reset again while vc is non-zero (we are in vertical sync, vc=0 or 1)
        // Wait until vc increments to a non-zero value (e.g., vc=2, visible area)
        // We need to wait until VGA_VS goes high (end of vertical sync) and then some more.
        // Wait for VGA_VS to become 1 (vc >= 2)
        wait(VGA_VS === 1'b1);
        // Now vc is at least 2. Apply reset.
        reset_n = 0;
        repeat(5) @(posedge clk_50);

        // Check VGA_VS is deasserted (1) during reset
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) during reset when vc was non-zero. Got %b", VGA_VS);
        end

        // Release reset
        reset_n = 1;
        @(posedge clk_50);

        // After reset, vc should be 0, so VGA_VS should go low (active) again.
        // Wait for horizontal line completion to see VGA_VS low.
        repeat(1000) @(posedge clk_50);
        if (VGA_VS !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not active (0) after reset release when vc was non-zero. Got %b", VGA_VS);
        end

        // All checks passed
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        $finish;
    end

endmodule
