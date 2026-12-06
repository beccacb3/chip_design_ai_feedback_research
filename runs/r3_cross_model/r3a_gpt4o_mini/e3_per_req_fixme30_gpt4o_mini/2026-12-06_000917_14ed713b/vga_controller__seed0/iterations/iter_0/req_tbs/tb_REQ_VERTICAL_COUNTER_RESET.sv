module tb_REQ_VERTICAL_COUNTER_RESET;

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

        // Check vertical counter reset behavior
        if (VGA_VS !== 1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 after reset");
        end

        // Check if vertical counter (vc) is reset to 0
        // Assuming vc is indirectly observable through VGA_VS and read_addr
        if (read_addr !== 11'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr should be 0 after reset");
        end

        // Check if LEDR reflects the reset state
        if (LEDR !== 10'b0) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] LEDR should be 0 after reset");
        end

        // If all checks pass
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        $finish;
    end

endmodule
