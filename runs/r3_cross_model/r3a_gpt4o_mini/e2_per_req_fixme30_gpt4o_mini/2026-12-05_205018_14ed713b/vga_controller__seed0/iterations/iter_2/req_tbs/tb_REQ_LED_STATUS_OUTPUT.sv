module tb_REQ_LED_STATUS_OUTPUT;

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
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[8:0] does not match SW[8:0]");
            end
            
            // Check LEDR[9] reflects reset_n
            if (LEDR[9] !== expected_reset_n) begin
                $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] does not match reset_n");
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
        $finish;
    end

endmodule
