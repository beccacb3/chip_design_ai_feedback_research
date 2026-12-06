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

    // Task to apply reset and check vertical counter reset behavior
    task automatic check_reset_vertical_counter();
        integer i;
        begin
            // Initialize inputs
            clk_50    = 0;
            reset_n   = 1;
            SW        = 9'h0;
            pixel     = 3'h0;
            read_data = 3'h0;

            // Apply reset
            @(negedge clk_50);
            reset_n = 0;
            // Hold reset for several clock cycles
            repeat(5) @(negedge clk_50);

            // Check VGA_VS is deasserted (high) during reset
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) during reset, got %b", VGA_VS);
            end

            // Release reset
            reset_n = 1;
            @(negedge clk_50);

            // After reset release, the vertical counter should be 0.
            // The VGA_VS should remain deasserted (1) because vc=0 is not in the VSYNC pulse region.
            // According to VGA 640x480@60Hz timing:
            //   Vertical sync pulse occurs when vc >= 490 and vc < 492 (2 lines).
            //   So at vc=0, VGA_VS should be 1.
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) after reset release (vc=0), got %b", VGA_VS);
            end

            // Additional check: let the vertical counter advance a few lines
            // and ensure VGA_VS behaves correctly (not stuck).
            // Wait for a few horizontal lines to pass.
            // Each line takes 800 pixel clocks (at 25 MHz, which is clk_50/2).
            // We'll wait enough 50 MHz cycles to cover several lines.
            repeat(2000) @(negedge clk_50);

            // VGA_VS should still be 1 because we haven't reached the vsync region yet.
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS unexpectedly asserted after reset release, got %b", VGA_VS);
            end

            $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
            $finish;
        end
    endtask

    // Run the test
    initial begin
        check_reset_vertical_counter();
    end

endmodule
