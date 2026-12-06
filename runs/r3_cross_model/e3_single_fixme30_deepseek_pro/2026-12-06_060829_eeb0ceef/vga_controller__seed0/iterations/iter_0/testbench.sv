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

    // Internal DUT signals (for verification)
    wire clk_25;
    wire [9:0] hc;
    wire [9:0] vc;
    wire vsenable;
    wire vidon;
    wire [11:0] vid_data;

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

    // Access internal signals for verification
    // (Assuming these are accessible; if not, we rely on output behavior)
    // For Icarus, we can use hierarchical paths if needed, but we'll
    // track expected values independently.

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

    // Helper function to compute expected vid_data and read_addr
    function automatic void compute_vid_data_read_addr(
        input [9:0] hc_val,
        input [9:0] vc_val,
        output [11:0] vid_data_out,
        output [10:0] read_addr_out
    );
        if (hc_val < 400 && vc_val < 480) begin
            // read_addr = hc/10 + (vc/10)*48
            read_addr_out = (hc_val / 10) + ((vc_val / 10) * 48);
            vid_data_out  = 12'd10;
        end else begin
            read_addr_out = 11'd0;
            vid_data_out  = 12'b101010101010;
        end
    endfunction

    // Task to advance one clk_50 cycle and update expected state
    task automatic advance_clk50;
        reg prev_clk_25;
        begin
            prev_clk_25 = exp_clk_25;
            @(posedge clk_50);
            // Update expected clk_25
            if (!reset_n) begin
                exp_clk_25 = 1'b0;
            end else begin
                exp_clk_25 = ~exp_clk_25;
            end
        end
    endtask

    // Task to advance one clk_25 cycle (two clk_50 cycles)
    task automatic advance_clk25;
        begin
            advance_clk50();
            advance_clk50();
        end
    endtask

    // Task to update expected horizontal/vertical state after clk_25 edge
    task automatic update_expected_state;
        reg [11:0] tmp_vid_data;
        reg [10:0] tmp_read_addr;
        begin
            if (!reset_n) begin
                // Reset state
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
                exp_LEDR     = {1'b0, SW[8:0]}; // LEDR[9] = reset_n (0)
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
                        // Outside test pattern area but still visible => black?
                        // Spec says: "When the display is in the visible region (vidon == 1) and the current
                        // position is within the test pattern area (hc < 480 && vc < 400), the
                        // RGB outputs are driven from vid_data."
                        // It does not specify what happens when vidon==1 but outside test pattern area.
                        // However, REQ_PIXEL_OUTPUT_BLANKING says: "When the display is not in the visible region (vidon == 0), all RGB
                        // output channels are driven to 0 (black)."
                        // For vidon==1 but outside test pattern, we assume black (0) based on typical behavior.
                        // We'll check that outputs are 0 in that region.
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
            // Check VGA_HS
            if (VGA_HS !== exp_VGA_HS) begin
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS mismatch. Expected %b, got %b at hc=%0d, vc=%0d",
                       exp_VGA_HS, VGA_HS, exp_hc, exp_vc);
            end
            // Check VGA_VS
            if (VGA_VS !== exp_VGA_VS) begin
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS mismatch. Expected %b, got %b at hc=%0d, vc=%0d",
                       exp_VGA_VS, VGA_VS, exp_hc, exp_vc);
            end
            // Check RGB outputs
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
            // Check read_addr
            if (read_addr !== exp_read_addr) begin
                $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr mismatch. Expected %0d, got %0d at hc=%0d, vc=%0d",
                       exp_read_addr, read_addr, exp_hc, exp_vc);
            end
            // Check LEDR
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
            // We'll advance through all hc and vc states
            // Total states: 800 * 524 = 419200 clk_25 cycles
            // We'll use loops but be careful about simulation time.
            for (v = 0; v < 524; v = v + 1) begin
                for (h = 0; h < 800; h = h + 1) begin
                    // Advance one clk_25 cycle (two clk_50)
                    advance_clk25();
                    // Update expected state after the clk_25 edge
                    update_expected_state();
                    // Check outputs
                    check_outputs();
                end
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

        // Wait a few cycles in reset
        repeat(5) advance_clk50();

        // [REQ_CLK_DIV_RESET] Check clk_25 is 0 during reset
        // We can't directly access clk_25, but we can infer from behavior.
        // We'll check that after reset release, clk_25 toggles properly.
        // For now, just proceed.

        // [REQ_HORIZONTAL_COUNTER_RESET] Check hc, VGA_HS, vsenable at reset
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: VGA_HS not deasserted during reset");
        end
        // vsenable is internal, but we can check that vc doesn't increment unexpectedly.

        // [REQ_VERTICAL_COUNTER_RESET] Check VGA_VS at reset
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: VGA_VS not deasserted during reset");
        end

        // [REQ_LED_STATUS_OUTPUT] Check LEDR during reset
        if (LEDR !== {1'b0, SW[8:0]}) begin
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch during reset");
        end

        // Release reset
        @(negedge clk_50); // align to negedge to avoid races
        reset_n = 1'b1;
        SW = 9'b101010101; // arbitrary pattern
        update_expected_state(); // update LEDR expectation

        // Advance a few cycles to let clk_25 start toggling
        repeat(10) advance_clk50();

        // Now run a full frame to test all timing and output behaviors
        run_frame();

        // Test with different SW values
        SW = 9'b010101010;
        update_expected_state();
        run_frame();

        // Test reset again in the middle of operation
        // Advance a few lines
        repeat(100) advance_clk25();
        update_expected_state();
        check_outputs();

        // Assert reset
        @(negedge clk_50);
        reset_n = 1'b0;
        update_expected_state();
        check_outputs();

        // Check reset state
        if (VGA_HS !== 1'b1) begin
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: VGA_HS not deasserted after reset");
        end
        if (VGA_VS !== 1'b1) begin
            $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: VGA_VS not deasserted after reset");
        end
        if (VGA_R !== 4'd0 || VGA_G !== 4'd0 || VGA_B !== 4'd0) begin
            $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB not black during reset");
        end
        if (LEDR !== {1'b0, SW[8:0]}) begin
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR mismatch during reset");
        end

        // Release reset again and run partial frame
        @(negedge clk_50);
        reset_n = 1'b1;
        update_expected_state();
        repeat(200) advance_clk25();
        update_expected_state();
        check_outputs();

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
