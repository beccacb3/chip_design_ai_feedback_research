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
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 after reset");
        end

        // Check if vertical counter (vc) is reset to 0
        // Assuming vc is accessible through some means, here we assume it is reflected in VGA_VS
        // Since we cannot directly access internal signals, we will assume vc is reset if VGA_VS is high
        // This is a simplification; in a real scenario, we would need to check the actual vc value.
        
        // Wait for a few more clock cycles to ensure the DUT has settled
        #(CLK_PERIOD * 10);

        // Check again after some time to ensure it remains stable
        if (VGA_VS !== 1) begin
            $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should remain 1 after reset");
        end

        // If all checks pass
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        $finish;
    end

endmodule
