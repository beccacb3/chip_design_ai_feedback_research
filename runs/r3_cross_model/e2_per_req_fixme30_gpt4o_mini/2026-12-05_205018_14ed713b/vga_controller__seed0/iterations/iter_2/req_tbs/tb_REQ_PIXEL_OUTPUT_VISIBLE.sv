module tb_REQ_PIXEL_OUTPUT_VISIBLE;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;  // Horizontal visible area
    localparam V_VISIBLE = 480;   // Vertical visible area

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
        #5 reset_n = 1; // Release reset after 5 time units
        #5;

        // Simulate the visible area output
        for (int vc = 0; vc < V_VISIBLE; vc++) begin
            for (int hc = 0; hc < H_VISIBLE; hc++) begin
                // Set pixel and read_data based on hc and vc
                pixel = (hc % 8); // Example pattern based on horizontal position
                read_data = (vc % 8); // Example pattern based on vertical position

                // Wait for the next clock cycle to sample outputs
                #CLK_PERIOD;

                // Check if we are in the visible area
                if (hc < H_VISIBLE && vc < V_VISIBLE) begin
                    // Calculate expected RGB values from pixel and read_data
                    logic [11:0] vid_data = {pixel, read_data}; // Combine pixel and read_data
                    logic [3:0] expected_R = vid_data[11:8];
                    logic [3:0] expected_G = vid_data[7:4];
                    logic [3:0] expected_B = vid_data[3:0];

                    // Check RGB outputs
                    if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
                        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs do not match expected values at hc=%0d, vc=%0d", hc, vc);
                    end
                end
            end
        end

        // End of test
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

endmodule
