`timescale 1ns/1ps

// ===== Requirement Group: REQ_HORIZONTAL_SYNC_TIMING =====
module tb_REQ_HORIZONTAL_SYNC_TIMING;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;
    localparam H_FRONT_PORCH = 16;
    localparam H_SYNC_PULSE = 96;
    localparam H_BACK_PORCH = 48;
    localparam H_TOTAL = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1; // Release reset after one clock cycle
        #(CLK_PERIOD * 10); // Wait for some time to stabilize

        // Check horizontal sync timing
        check_horizontal_sync_timing();

        // End simulation
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check horizontal sync timing
    task check_horizontal_sync_timing;
        integer hc;
        begin
            for (hc = 0; hc < H_TOTAL; hc++) begin
                // Wait for the next clock cycle
                #(CLK_PERIOD);

                // Check VGA_HS signal
                if (hc < H_VISIBLE || (hc >= (H_VISIBLE + H_FRONT_PORCH) && hc < (H_TOTAL - H_BACK_PORCH))) begin
                    if (VGA_HS !== 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during visible region and front porch."); end
                    end
                end else if (hc >= (H_VISIBLE + H_FRONT_PORCH) && hc < (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE)) begin
                    if (VGA_HS !== 0) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low during sync pulse."); end
                    end
                end else if (hc >= (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE) && hc < H_TOTAL) begin
                    if (VGA_HS !== 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during back porch."); end
                    end
                end

                // Check line end condition
                if (hc == H_TOTAL - 1) begin
                    if (VGA_HS !== 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at the last back porch count."); end
                    end
                end

                // Check reset of horizontal counter and vsenable assertion
                if (hc == H_TOTAL - 1) begin
                    #(CLK_PERIOD); // Wait for the next clock cycle
                    if (VGA_HS !== 1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high after resetting horizontal counter."); end
                    end
                end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_VERTICAL_COUNTER_RESET =====
module tb_REQ_VERTICAL_COUNTER_RESET;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .SW(SW),
        .pixel(pixel),
        .read_data(read_data),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 1;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        @(posedge clk_50);
        reset_n = 0; // Assert reset
        @(posedge clk_50);
        reset_n = 1; // Deassert reset

        // Wait for a few clock cycles to allow DUT to stabilize
        repeat (5) @(posedge clk_50);

        // Check vertical sync signal and internal counter
        if (VGA_VS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 after reset."); end
        end

        // Check if the vertical counter (vc) is reset to 0
        // Assuming vc is an internal signal in the DUT, we cannot directly check it.
        // Instead, we can infer it from the behavior of VGA_VS.
        // If VGA_VS is high, it indicates that the vertical counter is not in the visible area.
        // We will check the VGA_VS signal after a few cycles to ensure it behaves correctly.
        
        // Wait for a few more clock cycles
        repeat (10) @(posedge clk_50);

        // Check VGA_VS again
        if (VGA_VS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should remain 1 after reset."); end
        end

        // If all checks pass
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period

    // DUT Signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Task to check LEDR output
    task check_led_output;
        input [8:0] expected_SW;
        input expected_reset_n;
        begin
            // Check LEDR[8:0] mirrors SW[8:0]
            if (LEDR[8:0] !== expected_SW) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[8:0] does not match SW[8:0]"); end
            end
            
            // Check LEDR[9] reflects reset_n
            if (LEDR[9] !== expected_reset_n) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] does not match reset_n"); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'b000000000;
        pixel = 3'b000;
        read_data = 3'b000;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1; // Release reset
        #(CLK_PERIOD);

        // Test case 1: Check LEDR with SW = 0
        SW = 9'b000000000;
        #(CLK_PERIOD);
        check_led_output(SW, reset_n);

        // Test case 2: Check LEDR with SW = 1
        SW = 9'b000000001;
        #(CLK_PERIOD);
        check_led_output(SW, reset_n);

        // Test case 3: Check LEDR with SW = 255
        SW = 9'b111111111;
        #(CLK_PERIOD);
        check_led_output(SW, reset_n);

        // Test case 4: Check LEDR with reset_n = 0
        reset_n = 0;
        #(CLK_PERIOD);
        check_led_output(SW, reset_n);

        // Test case 5: Check LEDR with reset_n = 1
        reset_n = 1;
        #(CLK_PERIOD);
        check_led_output(SW, reset_n);

        // All tests passed
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_HORIZONTAL_SYNC_TIMING u_REQ_HORIZONTAL_SYNC_TIMING();
    tb_REQ_VERTICAL_COUNTER_RESET u_REQ_VERTICAL_COUNTER_RESET();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_HORIZONTAL_SYNC_TIMING.__req_done && u_REQ_VERTICAL_COUNTER_RESET.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
