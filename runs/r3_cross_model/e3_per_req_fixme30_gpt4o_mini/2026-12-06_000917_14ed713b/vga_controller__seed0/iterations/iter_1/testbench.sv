`timescale 1ns/1ps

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

        // Check vertical sync signal after reset
        if (VGA_VS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 after reset"); end
        end

        // Check if vertical counter (vc) is reset to 0
        // Assuming vc is indirectly observable through read_addr
        if (read_addr !== 11'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr should be 0 after reset"); end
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

    // Task to check LEDR output
    task check_led_output;
        input [8:0] expected_SW;
        input expected_reset_n;
        begin
            // Check LEDR[8:0] mirrors SW[8:0]
            if (LEDR[8:0] !== expected_SW) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR does not match SW"); end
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
        #CLK_PERIOD;
        reset_n = 1; // Release reset

        // Test case 1: Check LEDR after reset
        #CLK_PERIOD; // Wait for DUT to settle
        check_led_output(9'b000000000, 1'b1); // Expect LEDR to reflect reset state

        // Test case 2: Check LEDR with SW set
        SW = 9'b101010101; // Set some switches
        #CLK_PERIOD; // Wait for DUT to settle
        check_led_output(SW, 1'b1); // Expect LEDR to reflect SW state

        // Test case 3: Check LEDR with reset_n low
        reset_n = 0; // Assert reset
        #CLK_PERIOD; // Wait for DUT to settle
        check_led_output(9'b101010101, 1'b0); // Expect LEDR to reflect reset state

        // Test case 4: Release reset and check LEDR again
        reset_n = 1; // Release reset
        #CLK_PERIOD; // Wait for DUT to settle
        check_led_output(9'b101010101, 1'b1); // Expect LEDR to reflect SW state

        // Test case 5: Check LEDR with all switches off
        SW = 9'b000000000; // Set all switches off
        #CLK_PERIOD; // Wait for DUT to settle
        check_led_output(SW, 1'b1); // Expect LEDR to reflect SW state

        // End of tests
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
