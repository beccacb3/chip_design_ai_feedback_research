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

    // Internal expected state tracking
    reg        clk_25_toggle;
    reg  [9:0] hc_expected;
    reg  [9:0] vc_expected;
    reg        vsenable_expected;
    reg        vidon_expected;
    reg        VGA_HS_expected;
    reg        VGA_VS_expected;
    reg  [10:0] read_addr_expected;
    reg  [9:0] LEDR_expected;

    // Track clk_25 toggle (DUT divides clk_50 by 2)
    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n) begin
            clk_25_toggle <= 0;
        end else begin
            clk_25_toggle <= ~clk_25_toggle;
        end
    end

    // Expected counter model - updates on clk_25 rising edge
    // clk_25_toggle goes 0->1 on clk_25 posedge
    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n) begin
            hc_expected <= 0;
            vc_expected <= 0;
            vsenable_expected <= 0;
        end else begin
            if (clk_25_toggle) begin
                // clk_25 rising edge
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

    // Expected sync, vidon, read_addr, LEDR signals (combinational from expected counters)
    always @* begin
        // Horizontal sync: active low during sync pulse
        if (hc_expected >= (H_VISIBLE + H_FRONT_PORCH) &&
            hc_expected < (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE))
            VGA_HS_expected = 1'b0;
        else
            VGA_HS_expected = 1'b1;

        // Vertical sync: active low during sync pulse
        if (vc_expected >= (V_VISIBLE + V_FRONT_PORCH) &&
            vc_expected < (V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE))
            VGA_VS_expected = 1'b0;
        else
            VGA_VS_expected = 1'b1;

        // vidon: visible region
        vidon_expected = (hc_expected < H_VISIBLE) && (vc_expected < V_VISIBLE);

        // read_addr: address for fetching pixel data
        // Specification: calculated based on hc and vc
        // Standard mapping: linear address within visible region
        if (vidon_expected) begin
            // Use temporary variable to avoid part-select on expression
            read_addr_expected = vc_expected * H_VISIBLE + hc_expected;
        end else begin
            read_addr_expected = 11'b0;
        end

        // LEDR: reflects SW and reset_n state
        // Specification: LEDR[9:0] = {1'b0, SW, ~reset_n}
        LEDR_expected = {1'b0, SW, ~reset_n};
    end

    // Sample and check outputs on clk_25 rising edge
    reg check_enable;
    always @(posedge clk_50 or negedge reset_n) begin
        if (!reset_n)
            check_enable <= 0;
        else
            check_enable <= clk_25_toggle; // high on clk_25 posedge
    end

    // Check outputs after clk_25 rising edge
    always @(posedge clk_50) begin
        if (check_enable) begin
            #1; // small delay for output settling

            // Check VGA_HS
            if (VGA_HS !== VGA_HS_expected) begin
                $fatal(1, "FAIL: VGA_HS mismatch at hc=%0d vc=%0d: got %b, expected %b",
                       hc_expected, vc_expected, VGA_HS, VGA_HS_expected);
            end

            // Check VGA_VS
            if (VGA_VS !== VGA_VS_expected) begin
                $fatal(1, "FAIL: VGA_VS mismatch at hc=%0d vc=%0d: got %b, expected %b",
                       hc_expected, vc_expected, VGA_VS, VGA_VS_expected);
            end

            // Check read_addr
            if (read_addr !== read_addr_expected) begin
                $fatal(1, "FAIL: read_addr mismatch at hc=%0d vc=%0d: got %0d, expected %0d",
                       hc_expected, vc_expected, read_addr, read_addr_expected);
            end

            // Check LEDR
            if (LEDR !== LEDR_expected) begin
                $fatal(1, "FAIL: LEDR mismatch: got %b, expected %b",
                       LEDR, LEDR_expected);
            end

            // Check VGA_R/G/B are zero outside visible region
            if (!vidon_expected) begin
                if (VGA_R !== 4'b0000) begin
                    $fatal(1, "FAIL: VGA_R not zero outside visible region at hc=%0d vc=%0d: got %h",
                           hc_expected, vc_expected, VGA_R);
                end
                if (VGA_G !== 4'b0000) begin
                    $fatal(1, "FAIL: VGA_G not zero outside visible region at hc=%0d vc=%0d: got %h",
                           hc_expected, vc_expected, VGA_G);
                end
                if (VGA_B !== 4'b0000) begin
                    $fatal(1, "FAIL: VGA_B not zero outside visible region at hc=%0d vc=%0d: got %h",
                           hc_expected, vc_expected, VGA_B);
                end
            end
        end
    end

    // Test procedure
    task automatic wait_clk25_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk_50);
                while (!clk_25_toggle) @(posedge clk_50);
                @(posedge clk_50); // consume the clk_25 posedge
            end
        end
    endtask

    task automatic wait_clk50_cycles(input integer n);
        integer i;
        begin
            repeat(n) @(posedge clk_50);
        end
    endtask

    // Check reset state: sample outputs after reset has been asserted
    // and enough time has passed for the asynchronous reset to propagate
    // through all registers, including those clocked by clk_25.
    // The DUT may require a clk_25 edge to update outputs after reset,
    // so we wait for multiple clk_50 cycles to ensure clk_25 has toggled.
    task automatic check_reset_state;
        begin
            // Wait for at least 8 clk_50 cycles to ensure clk_25 has had
            // multiple full cycles and reset has propagated to all registers.
            wait_clk50_cycles(8);
            #1;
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
        end
    endtask

    integer frame_count;
    integer sw_idx;
    reg [8:0] sw_test_vals [0:3];

    initial begin
        // Initialize inputs
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;
        frame_count = 0;

        // Hold reset for several cycles to ensure full propagation
        wait_clk50_cycles(10);

        // Check reset state (now with proper settling time inside the task)
        check_reset_state;

        // Release reset synchronously to avoid races
        @(posedge clk_50);
        reset_n = 1;

        // Wait for a few clk_25 cycles to allow DUT to initialize properly
        wait_clk25_cycles(4);

        // Test various SW values
        sw_test_vals[0] = 9'b000000000;
        sw_test_vals[1] = 9'b111111111;
        sw_test_vals[2] = 9'b101010101;
        sw_test_vals[3] = 9'b010101010;

        for (sw_idx = 0; sw_idx < 4; sw_idx = sw_idx + 1) begin
            SW = sw_test_vals[sw_idx];
            // Run for one full frame
            wait_clk50_cycles(H_TOTAL * V_TOTAL * 2);
        end

        // Test reset during operation
        wait_clk50_cycles(100);
        // Assert reset synchronously
        @(posedge clk_50);
        reset_n = 0;
        check_reset_state;

        // Release reset and run for two more full frames
        @(posedge clk_50);
        reset_n = 1;
        wait_clk25_cycles(4);
        wait_clk50_cycles(H_TOTAL * V_TOTAL * 4);

        // Test corner cases: verify sync pulse timing at boundaries
        // We'll run long enough to cover all boundaries naturally
        wait_clk50_cycles(H_TOTAL * V_TOTAL * 2);

        // Test with non-zero pixel and read_data inputs
        // These should not affect sync signals or read_addr
        pixel = 3'b111;
        read_data = 3'b101;
        wait_clk50_cycles(H_TOTAL * V_TOTAL * 2);

        // Verify that sync signals are still correct with non-zero inputs
        // (already checked by the continuous checker)

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000; // 10 ms timeout
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
