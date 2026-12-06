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

    // Internal expected state
    reg        clk_25_expected;
    reg  [9:0] hc_expected;
    reg  [9:0] vc_expected;
    reg        vsenable_expected;
    reg        vidon_expected;
    reg  [2:0] vid_data_expected;
    reg        VGA_HS_expected;
    reg        VGA_VS_expected;
    reg  [3:0] VGA_R_expected;
    reg  [3:0] VGA_G_expected;
    reg  [3:0] VGA_B_expected;
    reg  [10:0] read_addr_expected;
    reg  [9:0] LEDR_expected;

    // VGA timing constants (640x480 @ 25 MHz)
    localparam H_VISIBLE      = 640;
    localparam H_FRONT_PORCH  = 16;
    localparam H_SYNC_PULSE   = 96;
    localparam H_BACK_PORCH   = 48;
    localparam H_TOTAL        = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    localparam V_VISIBLE      = 480;
    localparam V_FRONT_PORCH  = 10;
    localparam V_SYNC_PULSE   = 2;
    localparam V_BACK_PORCH   = 33;
    localparam V_TOTAL        = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH; // 525

    // Clock generation
    localparam CLK50_PERIOD = 20; // 50 MHz -> 20 ns
    localparam CLK25_PERIOD = 40; // 25 MHz -> 40 ns

    // DUT instantiation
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

    // 50 MHz clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK50_PERIOD/2) clk_50 = ~clk_50;
    end

    // Expected 25 MHz clock tracking
    reg clk_25_toggle;
    initial begin
        clk_25_toggle = 0;
        clk_25_expected = 0;
    end

    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n) begin
            clk_25_toggle <= 0;
            clk_25_expected <= 0;
        end else begin
            clk_25_toggle <= ~clk_25_toggle;
            if (clk_25_toggle)
                clk_25_expected <= ~clk_25_expected;
        end
    end

    // Expected counter model
    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n) begin
            hc_expected <= 0;
            vc_expected <= 0;
            vsenable_expected <= 0;
        end else begin
            if (clk_25_toggle) begin
                // Update on clk_25 rising edge (clk_25_toggle goes 0->1)
                if (hc_expected == (H_TOTAL - 1)) begin
                    hc_expected <= 0;
                    vsenable_expected <= 1;
                end else begin
                    hc_expected <= hc_expected + 1;
                    vsenable_expected <= 0;
                end

                if (vsenable_expected) begin
                    if (vc_expected == (V_TOTAL - 1))
                        vc_expected <= 0;
                    else
                        vc_expected <= vc_expected + 1;
                end
            end
        end
    end

    // Expected sync and video signals
    always @* begin
        // Horizontal sync
        if (hc_expected >= (H_VISIBLE + H_FRONT_PORCH) &&
            hc_expected < (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE))
            VGA_HS_expected = 0;
        else
            VGA_HS_expected = 1;

        // Vertical sync
        if (vc_expected >= (V_VISIBLE + V_FRONT_PORCH) &&
            vc_expected < (V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE))
            VGA_VS_expected = 0;
        else
            VGA_VS_expected = 1;

        // vidon
        vidon_expected = (hc_expected < H_VISIBLE) && (vc_expected < V_VISIBLE);

        // vid_data (test pattern from specification)
        if (hc_expected < 80)
            vid_data_expected = 3'b111;
        else if (hc_expected < 160)
            vid_data_expected = 3'b110;
        else if (hc_expected < 240)
            vid_data_expected = 3'b101;
        else if (hc_expected < 320)
            vid_data_expected = 3'b100;
        else if (hc_expected < 400)
            vid_data_expected = 3'b011;
        else if (hc_expected < 480)
            vid_data_expected = 3'b010;
        else if (hc_expected < 560)
            vid_data_expected = 3'b001;
        else
            vid_data_expected = 3'b000;

        // VGA_R, VGA_G, VGA_B
        if (vidon_expected) begin
            VGA_R_expected = {4{vid_data_expected[2]}};
            VGA_G_expected = {4{vid_data_expected[1]}};
            VGA_B_expected = {4{vid_data_expected[0]}};
        end else begin
            VGA_R_expected = 4'b0000;
            VGA_G_expected = 4'b0000;
            VGA_B_expected = 4'b0000;
        end

        // read_addr
        if (vidon_expected)
            read_addr_expected = (vc_expected * H_VISIBLE) + hc_expected;
        else
            read_addr_expected = 0;

        // LEDR
        LEDR_expected = {1'b0, SW, ~reset_n};
    end

    // Check outputs on clk_25 rising edge (clk_25_toggle 0->1)
    // DUT updates on clk_25 posedge, which is aligned with clk_25_toggle going high
    reg check_enable;
    always @(posedge clk_50) begin
        if (!reset_n)
            check_enable <= 0;
        else
            check_enable <= clk_25_toggle; // sample when toggle goes high (clk_25 posedge)
    end

    always @(posedge clk_50) begin
        if (check_enable) begin
            #1; // small delay to allow outputs to settle
            if (VGA_HS !== VGA_HS_expected)
                $fatal(1, "FAIL: VGA_HS mismatch at hc=%0d vc=%0d: got %b, expected %b",
                       hc_expected, vc_expected, VGA_HS, VGA_HS_expected);
            if (VGA_VS !== VGA_VS_expected)
                $fatal(1, "FAIL: VGA_VS mismatch at hc=%0d vc=%0d: got %b, expected %b",
                       hc_expected, vc_expected, VGA_VS, VGA_VS_expected);
            if (VGA_R !== VGA_R_expected)
                $fatal(1, "FAIL: VGA_R mismatch at hc=%0d vc=%0d: got %h, expected %h",
                       hc_expected, vc_expected, VGA_R, VGA_R_expected);
            if (VGA_G !== VGA_G_expected)
                $fatal(1, "FAIL: VGA_G mismatch at hc=%0d vc=%0d: got %h, expected %h",
                       hc_expected, vc_expected, VGA_G, VGA_G_expected);
            if (VGA_B !== VGA_B_expected)
                $fatal(1, "FAIL: VGA_B mismatch at hc=%0d vc=%0d: got %h, expected %h",
                       hc_expected, vc_expected, VGA_B, VGA_B_expected);
            if (read_addr !== read_addr_expected)
                $fatal(1, "FAIL: read_addr mismatch at hc=%0d vc=%0d: got %0d, expected %0d",
                       hc_expected, vc_expected, read_addr, read_addr_expected);
            if (LEDR !== LEDR_expected)
                $fatal(1, "FAIL: LEDR mismatch: got %b, expected %b",
                       LEDR, LEDR_expected);
        end
    end

    // Test procedure
    integer frame_count;
    integer cycle_count;
    reg [8:0] sw_test_vals [0:3];
    integer sw_idx;

    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        frame_count = 0;
        cycle_count = 0;

        // Test reset behavior
        @(posedge clk_50);
        @(posedge clk_50);
        reset_n = 1;

        // Test various SW values
        sw_test_vals[0] = 9'b000000000;
        sw_test_vals[1] = 9'b111111111;
        sw_test_vals[2] = 9'b101010101;
        sw_test_vals[3] = 9'b010101010;

        for (sw_idx = 0; sw_idx < 4; sw_idx = sw_idx + 1) begin
            SW = sw_test_vals[sw_idx];
            // Run for one full frame
            repeat(H_TOTAL * V_TOTAL * 2) @(posedge clk_50);
        end

        // Test reset during operation
        repeat(100) @(posedge clk_50);
        reset_n = 0;
        repeat(10) @(posedge clk_50);
        // Check reset state
        if (VGA_HS !== 1'b1)
            $fatal(1, "FAIL: VGA_HS not high during reset");
        if (VGA_VS !== 1'b1)
            $fatal(1, "FAIL: VGA_VS not high during reset");
        if (VGA_R !== 4'b0000)
            $fatal(1, "FAIL: VGA_R not zero during reset");
        if (VGA_G !== 4'b0000)
            $fatal(1, "FAIL: VGA_G not zero during reset");
        if (VGA_B !== 4'b0000)
            $fatal(1, "FAIL: VGA_B not zero during reset");
        if (read_addr !== 11'b0)
            $fatal(1, "FAIL: read_addr not zero during reset");

        reset_n = 1;
        // Run for two more full frames
        repeat(H_TOTAL * V_TOTAL * 4) @(posedge clk_50);

        // Test corner cases: boundaries of visible region
        // Wait until we're near the end of a frame
        // We'll just run long enough to cover all boundaries
        repeat(H_TOTAL * V_TOTAL * 2) @(posedge clk_50);

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10 ms timeout
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
