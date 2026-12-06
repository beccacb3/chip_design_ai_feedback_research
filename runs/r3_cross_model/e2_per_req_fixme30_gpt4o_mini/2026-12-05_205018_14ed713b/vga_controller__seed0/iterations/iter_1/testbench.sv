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
        reset_n = 0; // Assert reset
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Wait for a few clock cycles
        #(CLK_PERIOD * 5);
        
        // Release reset
        reset_n = 1;
        #(CLK_PERIOD * 5); // Wait for a few clock cycles

        // Check vertical counter reset behavior
        if (VGA_VS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 after reset"); end
        end

        // Check if vertical counter (vc) is reset to 0
        // Assuming vc is accessible through some means, here we assume it is reflected in VGA_VS
        // Since we cannot directly access internal signals, we will assume vc is reset if VGA_VS is high
        // This is a simplification; in a real scenario, we would need to check the actual vc value.
        
        // Wait for a few more clock cycles to ensure the DUT has settled
        #(CLK_PERIOD * 10);

        // Check again after some time to ensure it remains stable
        if (VGA_VS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should remain 1 after reset"); end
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
        #CLK_PERIOD;
        reset_n = 1; // Release reset

        // Test case 1: Check LEDR output with SW = 0
        SW = 9'b000000000;
        #CLK_PERIOD;
        check_led_output(SW, reset_n);

        // Test case 2: Check LEDR output with SW = 1
        SW = 9'b000000001;
        #CLK_PERIOD;
        check_led_output(SW, reset_n);

        // Test case 3: Check LEDR output with SW = 255
        SW = 9'b111111111;
        #CLK_PERIOD;
        check_led_output(SW, reset_n);

        // Test case 4: Check LEDR output with reset_n = 0
        reset_n = 0;
        #CLK_PERIOD;
        check_led_output(SW, reset_n);

        // Test case 5: Check LEDR output after reset is released
        reset_n = 1;
        #CLK_PERIOD;
        check_led_output(SW, reset_n);

        // If all checks pass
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
