`timescale 1ns / 1ps

module tb_vga_controller;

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

    // Clock generation: 50 MHz => 20 ns period
    always #10 clk_50 = ~clk_50;

    // Expected state tracking
    reg        exp_clk_25;
    reg [9:0]  exp_hc;
    reg [9:0]  exp_vc;
    reg        exp_vsenable;
    reg        exp_VGA_HS;
    reg        exp_VGA_VS;
    reg        exp_vidon;
    reg [11:0] exp_vid_data;
    reg [10:0] exp_read_addr;
    reg [3:0]  exp_VGA_R;
    reg [3:0]  exp_VGA_G;
    reg [3:0]  exp_VGA_B;
    reg [9:0]  exp_LEDR;

    // Task to compute expected vid_data and read_addr
    task automatic compute_vid_data_read_addr(
        input  [9:0]  hc_val,
        input  [9:0]  vc_val,
        output [11:0] vid_data_out,
        output [10:0] read_addr_out
    );
        reg [10:0] hc_div10;
        reg [10:0] vc_div10;
        reg [10:0] vc_div10_mul48;
        begin
            if (hc_val < 400 && vc_val < 480) begin
                hc_div10 = hc_val / 10;
                vc_div10 = vc_val / 10;
                vc_div10_mul48 = vc_div10 * 48;
                read_addr_out = hc_div10 + vc_div10_mul48;
                vid_data_out  = 12'd10;
            end else begin
                read_addr_out = 11'd0;
                vid_data_out  = 12'b101010101010;
            end
        end
    endtask

    // Task to advance one clk_50 cycle and update expected clk_25
    task automatic advance_clk50;
        begin
            @(posedge clk_50);
            if (!reset_n) begin
                exp_clk_25 = 1'b0;
            end else begin
                exp_clk_25 = ~exp_clk_25;
            end
        end
    endtask

    // Task to advance one clk_25 cycle (two clk_50 cycles) and allow settling
    task automatic advance_clk25;
        begin
            advance_clk50();
            advance_clk50();
            // Small delay to allow DUT outputs to settle after clk_25 edge
            #1;
        end
    endtask

    // Task to update expected horizontal/vertical state after clk_25 edge
    task automatic update_expected_state;
        reg [11:0] tmp_vid_data;
        reg [10:0] tmp_read_addr;
        begin
            if (!reset_n) begin
                // Reset state: counters and syncs reset, clk_25 cleared
                exp_hc       = 10'd0;
                exp_vc       = 10'd0;
                exp_vsenable = 1'b0;
                exp_VGA_HS   = 1'b1;
                exp_VGA_VS   = 1'b1;
                exp_vidon    = 1'b0;
                exp_vid_data = 12'd0;
                exp_read_addr = 11'd0;
                // RGB outputs are registered on clk_25. During reset, clk_25 is
                // held at 0, so the RGB registers retain their previous values
                // until the first clk_25 edge after reset release. We do not
                // update exp_VGA_R/G/B here; they are handled separately.
                exp_LEDR     = {1'b0, SW[8:0]};
            end else begin
                // Update horizontal counter
                if (exp_hc == 10'd799) begin
                    exp_hc = 10'd0;
                    exp_vsenable = 1'b1;
                end else begin
                    exp_hc = exp_hc + 10'd1;
                    exp_vsenable = 1'b0;
                end

                // Update vertical counter
                if (exp_vsenable) begin
                    if (exp_vc == 10'd523) begin
                        exp_vc = 10'd0;
                    end else begin
                        exp_vc = exp_vc + 10'd1;
                    end
                end

                // Update VGA_HS
                if (exp_hc >= 656 && exp_hc < 752) begin
                    exp_VGA_HS = 1'b0;
                end else begin
                    exp_VGA_HS = 1'b1;
                end

                // Update VGA_VS
                if (exp_vc >= 491 && exp_vc < 493) begin
                    exp_VGA_VS = 1'b0;
                end else begin
                    exp_VGA_VS = 1'b1;
                end

                // Update vidon
                if (exp_hc < 640 && exp_vc < 480) begin
                    exp_vidon = 1'b1;
                end else begin
                    exp_vidon = 1'b0;
                end

                // Update vid_data and read_addr
                compute_vid_data_read_addr(exp_hc, exp_vc, tmp_vid_data, tmp_read_addr);
                exp_vid_data  = tmp_vid_data;
                exp_read_addr = tmp_read_addr;

                // Update RGB outputs
                if (exp_vidon) begin
                    if (exp_hc < 480 && exp_vc < 400) begin
                        exp_VGA_R = exp_vid_data[11:8];
                        exp_VGA_G = exp_vid_data[7:4];
                        exp_VGA_B = exp_vid_data[3:0];
                    end else begin
                        exp_VGA_R = 4'd0;
                        exp_VGA_G = 4'd0;
                        exp_VGA_B = 4'd0;
                    end
                end else begin
                    exp_VGA_R = 4'd0;
                    exp_VGA_G = 4'd0;
                    exp_VGA_B = 4'd0;
                end

                // Update LEDR
                exp_LEDR = {reset_n, SW[8:0]};
            end
        end
    endtask

    // Task to check all outputs against expected values
    task automatic check_outputs;
        begin
            if (VGA_HS !== exp_VGA_HS) begin
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS mismatch. Expected %b, got %b at hc=%0d, vc=%0d",
                       exp_VGA_HS, VGA_HS, exp_hc, exp_vc);
            end
            if (VGA_VS !== exp_VGA_VS) begin
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS mismatch. Expected %b, got %b at hc=%0d, vc=%0d",
                       exp_VGA_VS, VGA_VS, exp_hc, exp_vc);
            end
            if (VGA_R !== exp_VGA_R) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE/BLANKING] FAIL: VGA_R mismatch. Expected %h, got %h at hc=%0d, vc=%0d, vidon=%b",
                       exp_VGA_R, VGA_R, exp_hc, exp_vc, exp_vidon);
            end
            if (VGA_G !== exp_VGA_G) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE/BLANKING] FAIL: VGA_G mismatch. Expected %h, got %h at hc=%0d, vc=%0d, vidon=%b",
                       exp_VGA_G, VGA_G, exp_hc, exp_vc, exp_vidon);
            end
            if (VGA_B !== exp_VGA_B) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE/BLANKING] FAIL: VGA_B mismatch. Expected %h, got %h at hc=%0d, vc=%0d, vidon=%b",
                       exp_VGA_B, VGA_B, exp_hc, exp_vc, exp_vidon);
            end
            if (read_addr !== exp_read_addr) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr mismatch. Expected %0d, got %0d at hc=%0d, vc=%0d",
                       exp_read_addr, read_addr, exp_hc, exp_vc);
            end
            if (LEDR !== exp_LEDR) begin
                $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch. Expected %b, got %b",
                       exp_LEDR, LEDR);
            end
        end
    endtask

    // Task to run a complete frame and check all outputs
    task automatic run_frame;
        integer h, v;
        begin
            for (v = 0; v < 524; v = v + 1) begin
                for (h = 0; h < 800; h = h + 1) begin
                    advance_clk25();
                    update_expected_state();
                    check_outputs();
                end
            end
        end
    endtask

    // Task to wait for DUT to settle after reset assertion
    task automatic wait_for_reset_settle;
        integer i;
        begin
            // Allow several clk_50 cycles for reset to propagate through
            // the DUT's clock divider and output registers
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk_50);
            end
            #1;
        end
    endtask

    // Task to check reset state of non-registered outputs
    task automatic check_reset_state;
        begin
            // [REQ_HORIZONTAL_COUNTER_RESET] Check VGA_HS at reset
            if (VGA_HS !== 1'b1) begin
                $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: VGA_HS not deasserted during reset");
            end

            // [REQ_VERTICAL_COUNTER_RESET] Check VGA_VS at reset
            if (VGA_VS !== 1'b1) begin
                $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: VGA_VS not deasserted during reset");
            end

            // [REQ_LED_STATUS_OUTPUT] Check LEDR during reset
            if (LEDR !== {1'b0, SW[8:0]}) begin
                $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch during reset");
            end
        end
    endtask

    // Task to check RGB outputs are black after reset release and first clk_25
    task automatic check_rgb_black_after_reset;
        begin
            // After reset release, advance one clk_25 cycle to allow RGB
            // registers to update on the first clk_25 edge
            advance_clk25();
            update_expected_state();

            // Now RGB should be black (vidon=0 after reset)
            if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
                $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not black after reset release. R=%h G=%h B=%h",
                       VGA_R, VGA_G, VGA_B);
            end
        end
    endtask

    // Initial block
    initial begin
        // Initialize signals
        clk_50   = 1'b0;
        reset_n  = 1'b0;
        SW       = 9'd0;
        pixel    = 3'd0;
        read_data = 3'd0;

        // Initialize expected state
        exp_clk_25   = 1'b0;
        exp_hc       = 10'd0;
        exp_vc       = 10'd0;
        exp_vsenable = 1'b0;
        exp_VGA_HS   = 1'b1;
        exp_VGA_VS   = 1'b1;
        exp_vidon    = 1'b0;
        exp_vid_data = 12'd0;
        exp_read_addr = 11'd0;
        exp_VGA_R    = 4'd0;
        exp_VGA_G    = 4'd0;
        exp_VGA_B    = 4'd0;
        exp_LEDR     = 10'd0;

        // Wait for reset to fully propagate through DUT
        wait_for_reset_settle();

        // Check non-registered outputs during reset
        check_reset_state();

        // Release reset on negedge to avoid race
        @(negedge clk_50);
        reset_n = 1'b1;
        SW = 9'b101010101;
        #1;
        update_expected_state();

        // Check RGB outputs become black after first clk_25 edge post-reset
        check_rgb_black_after_reset();

        // Run a full frame to test all timing and output behaviors
        run_frame();

        // Test with different SW values
        SW = 9'b010101010;
        #1;
        update_expected_state();
        run_frame();

        // Test reset again in the middle of operation
        repeat(100) begin
            advance_clk25();
            update_expected_state();
            check_outputs();
        end

        // Assert reset on negedge
        @(negedge clk_50);
        reset_n = 1'b0;
        #1;
        update_expected_state();

        // Wait for reset to propagate
        wait_for_reset_settle();

        // Check reset state of non-registered outputs
        check_reset_state();

        // Release reset again
        @(negedge clk_50);
        reset_n = 1'b1;
        #1;
        update_expected_state();

        // Check RGB outputs become black after first clk_25 edge post-reset
        check_rgb_black_after_reset();

        // Run more cycles to verify continued operation
        repeat(200) begin
            advance_clk25();
            update_expected_state();
            check_outputs();
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
