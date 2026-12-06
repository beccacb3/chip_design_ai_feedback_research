module tb_REQ_HORIZONTAL_COUNTER_RESET;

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

    // Reset and check procedure
    initial begin
        // Initialize signals
        reset_n = 1;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        reset_n = 0; // Assert reset
        #(CLK_PERIOD); // Wait for one clock cycle
        reset_n = 1; // Deassert reset
        #(CLK_PERIOD * 3); // Wait for three clock cycles for stabilization

        // Check horizontal counter reset
        if (dut.hc !== 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Horizontal counter (hc) not reset to 0");
        end

        // Check VGA_HS signal
        if (VGA_HS !== 1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted (expected 1)");
        end

        // Check vsenable signal
        if (dut.vsenable !== 0) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] vsenable not cleared (expected 0)");
        end

        // If all checks pass
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        $finish;
    end

endmodule
