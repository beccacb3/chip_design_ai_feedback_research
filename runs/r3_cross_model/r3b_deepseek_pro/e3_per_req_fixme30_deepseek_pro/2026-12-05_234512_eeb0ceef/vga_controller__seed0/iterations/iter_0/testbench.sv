`timescale 1ns/1ps

// ===== Requirement Group: REQ_VERTICAL_COUNTER_RESET =====
module tb_REQ_VERTICAL_COUNTER_RESET;
    reg __req_done = 1'b0;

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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) during reset, got %b", VGA_VS); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS not deasserted (1) after reset release (vc=0), got %b", VGA_VS); end
            end

            // Additional check: let the vertical counter advance a few lines
            // and ensure VGA_VS behaves correctly (not stuck).
            // Wait for a few horizontal lines to pass.
            // Each line takes 800 pixel clocks (at 25 MHz, which is clk_50/2).
            // We'll wait enough 50 MHz cycles to cover several lines.
            repeat(2000) @(negedge clk_50);

            // VGA_VS should still be 1 because we haven't reached the vsync region yet.
            if (VGA_VS !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS unexpectedly asserted after reset release, got %b", VGA_VS); end
            end

            $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
            begin __req_done = 1'b1; wait (!__req_done); end
        end
    endtask

    // Run the test
    initial begin
        check_reset_vertical_counter();
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;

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

    // Task to apply reset and wait for a few clock cycles
    task automatic apply_reset(input logic reset_value);
        reset_n = reset_value;
        // Wait a few clock edges to allow DUT to settle
        repeat(5) @(posedge clk_50);
    endtask

    // Task to check LEDR[8:0] against SW[8:0]
    task automatic check_led_sw_match();
        if (LEDR[8:0] !== SW[8:0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[8:0] (0x%h) does not match SW[8:0] (0x%h)",
                   LEDR[8:0], SW[8:0]); end
        end
    endtask

    // Task to check LEDR[9] against reset_n
    task automatic check_led_reset_match();
        if (LEDR[9] !== reset_n) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] (%b) does not match reset_n (%b)",
                   LEDR[9], reset_n); end
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize inputs
        clk_50    = 0;
        reset_n   = 1;
        SW        = 9'h000;
        pixel     = 3'b000;
        read_data = 3'b000;

        // Apply reset (active low)
        apply_reset(1'b0);

        // ------------------------------------------------------------
        // Test 1: Check LEDR after reset (reset_n = 0)
        // LEDR[9] should be 0, LEDR[8:0] should match SW[8:0]
        // ------------------------------------------------------------
        SW = 9'h0AA;
        @(posedge clk_50);
        #1; // small delay to avoid race
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 2: Release reset (reset_n = 1)
        // LEDR[9] should become 1, LEDR[8:0] should still match SW
        // ------------------------------------------------------------
        apply_reset(1'b1);
        SW = 9'h155;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 3: Change SW to all zeros
        // ------------------------------------------------------------
        SW = 9'h000;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 4: Change SW to all ones
        // ------------------------------------------------------------
        SW = 9'h1FF;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 5: Change SW to alternating pattern (0x155)
        // ------------------------------------------------------------
        SW = 9'h155;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 6: Assert reset again while SW is non-zero
        // LEDR[9] should go to 0, LEDR[8:0] should still match SW
        // ------------------------------------------------------------
        apply_reset(1'b0);
        SW = 9'h0AA;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 7: Release reset again
        // ------------------------------------------------------------
        apply_reset(1'b1);
        SW = 9'h0F0;
        @(posedge clk_50);
        #1;
        check_led_sw_match();
        check_led_reset_match();

        // ------------------------------------------------------------
        // Test 8: Random SW values with reset_n = 1
        // ------------------------------------------------------------
        for (int i = 0; i < 10; i++) begin
            SW = $urandom_range(0, 511);
            @(posedge clk_50);
            #1;
            check_led_sw_match();
            check_led_reset_match();
        end

        // ------------------------------------------------------------
        // Test 9: Random SW values with reset_n = 0
        // ------------------------------------------------------------
        apply_reset(1'b0);
        for (int i = 0; i < 10; i++) begin
            SW = $urandom_range(0, 511);
            @(posedge clk_50);
            #1;
            check_led_sw_match();
            check_led_reset_match();
        end

        // All tests passed
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_VERTICAL_COUNTER_RESET u_REQ_VERTICAL_COUNTER_RESET();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_VERTICAL_COUNTER_RESET.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
