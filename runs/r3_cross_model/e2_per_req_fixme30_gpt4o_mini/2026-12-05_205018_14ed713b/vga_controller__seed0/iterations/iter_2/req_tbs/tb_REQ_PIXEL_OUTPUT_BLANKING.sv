module tb_REQ_PIXEL_OUTPUT_BLANKING;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_SYNC_PULSE = 96; // Horizontal sync pulse width
    localparam H_BACK_PORCH = 48; // Horizontal back porch
    localparam H_VISIBLE = 640; // Horizontal visible area
    localparam H_FRONT_PORCH = 16; // Horizontal front porch
    localparam H_TOTAL = H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE + H_FRONT_PORCH; // Total horizontal period

    localparam V_SYNC_PULSE = 2; // Vertical sync pulse width
    localparam V_BACK_PORCH = 33; // Vertical back porch
    localparam V_VISIBLE = 480; // Vertical visible area
    localparam V_FRONT_PORCH = 10; // Vertical front porch
    localparam V_TOTAL = V_SYNC_PULSE + V_BACK_PORCH + V_VISIBLE + V_FRONT_PORCH; // Total vertical period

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
        #5 reset_n = 1;

        // Wait for a few clock cycles to stabilize
        #(H_TOTAL * V_TOTAL * CLK_PERIOD);

        // Check blanking period (horizontal and vertical)
        check_blanking_period();

        // Check visible outside pattern
        check_visible_outside_pattern();

        // End of test
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        $finish;
    end

    // Task to check blanking period
    task check_blanking_period;
        integer h, v;
        begin
            for (v = 0; v < V_TOTAL; v++) begin
                for (h = 0; h < H_TOTAL; h++) begin
                    // Wait for the next clock cycle
                    @(posedge clk_50);
                    
                    // Check if we are in the blanking period
                    if (h < H_SYNC_PULSE + H_BACK_PORCH || h >= (H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE)) begin
                        // During horizontal blanking, RGB should be 0
                        if (VGA_R !== 4'b0000 || VGA_G !== 4'b0000 || VGA_B !== 4'b0000) begin
                            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB output not zero during horizontal blanking");
                        end
                    end
                end
            end
        end
    endtask

    // Task to check visible outside pattern
    task check_visible_outside_pattern;
        integer h, v;
        begin
            for (v = 0; v < V_TOTAL; v++) begin
                for (h = 0; h < H_TOTAL; h++) begin
                    // Wait for the next clock cycle
                    @(posedge clk_50);
                    
                    // Check if we are in the visible area
                    if (v < V_SYNC_PULSE + V_BACK_PORCH || v >= (V_SYNC_PULSE + V_BACK_PORCH + V_VISIBLE)) begin
                        // During vertical blanking, RGB should be 0
                        if (VGA_R !== 4'b0000 || VGA_G !== 4'b0000 || VGA_B !== 4'b0000) begin
                            $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB output not zero during vertical blanking");
                        end
                    end
                end
            end
        end
    endtask

endmodule
