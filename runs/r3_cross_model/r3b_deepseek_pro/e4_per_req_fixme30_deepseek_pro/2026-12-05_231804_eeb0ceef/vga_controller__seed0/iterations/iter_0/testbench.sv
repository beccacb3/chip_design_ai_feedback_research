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
    task automatic check_reset_behavior();
        integer i;
        begin
            // Initialize inputs
            SW        = 9'h0;
            pixel     = 3'h0;
            read_data = 3'h0;

            // Apply reset (active low)
            reset_n = 1'b0;
            // Wait a few clock cycles while reset is active
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // Check VGA_VS is deasserted (high) during reset
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS is not deasserted (1) during reset. Got %b", VGA_VS);
            end

            // Release reset
            reset_n = 1'b1;

            // Wait a few clock cycles for the DUT to start operating
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // Now apply reset again to check that vc is cleared and VGA_VS deasserts
            reset_n = 1'b0;
            // Wait a few clock cycles while reset is active
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // Check VGA_VS is deasserted (high) during reset
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS is not deasserted (1) during second reset. Got %b", VGA_VS);
            end

            // Release reset
            reset_n = 1'b1;

            // Wait a few clock cycles
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end

            // The vertical counter should have been cleared to 0 on reset.
            // We cannot directly observe vc, but we can infer it from VGA_VS behavior.
            // After reset, vc starts from 0, so VGA_VS should be high (deasserted)
            // for the entire vertical front porch, sync pulse, and back porch
            // before the first visible line. The exact timing depends on the VGA mode,
            // but immediately after reset, VGA_VS must be high.
            // We already checked VGA_VS during reset; after reset it should remain high
            // for a significant number of cycles (vertical sync is active low and occurs
            // only when vc is in the sync pulse range, which is far from 0).
            // We'll check that VGA_VS stays high for at least 1000 clock cycles
            // (which is less than the time to reach the next vertical sync pulse
            // in any standard VGA mode).
            for (i = 0; i < 1000; i = i + 1) begin
                @(posedge clk_50);
                if (VGA_VS !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS went low unexpectedly after reset at cycle %0d. vc may not have been cleared.", i);
                end
            end

            $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
            $finish;
        end
    endtask

    // Main initial block
    initial begin
        clk_50  = 1'b0;
        reset_n = 1'b1; // Start with reset inactive
        SW      = 9'h0;
        pixel   = 3'h0;
        read_data = 3'h0;

        // Wait a few clock cycles
        repeat(5) @(posedge clk_50);

        // Run the reset behavior check
        check_reset_behavior();
    end

endmodule
