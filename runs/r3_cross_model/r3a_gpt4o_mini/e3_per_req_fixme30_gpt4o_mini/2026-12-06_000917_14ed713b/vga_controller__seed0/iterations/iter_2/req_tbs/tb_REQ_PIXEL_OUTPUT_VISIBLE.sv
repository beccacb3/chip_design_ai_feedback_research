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

    // Reset and stimulus generation
    initial begin
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1;
        #(CLK_PERIOD * 10); // Wait for some time after reset

        // Test pattern area
        test_pattern_area();
        
        // End simulation
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        $finish;
    end

    // Task to generate test pattern area
    task test_pattern_area;
        integer hc, vc;
        reg [3:0] expected_R, expected_G, expected_B;

        // Loop through visible area
        for (vc = 0; vc < V_VISIBLE; vc++) begin
            for (hc = 0; hc < H_VISIBLE; hc++) begin
                // Simulate the pixel data based on position
                expected_R = hc[3:0]; // Example pattern for Red
                expected_G = vc[3:0]; // Example pattern for Green
                expected_B = (hc + vc)[3:0]; // Example pattern for Blue
                
                // Drive the pixel input
                pixel = expected_R[2:0]; // Simulate reading the color
                read_data = {expected_R[2:0], expected_G[2:0], expected_B[2:0]}[2:0]; // Simulate reading the same color
                
                // Wait for the next clock cycle
                #(CLK_PERIOD);
                
                // Check if the output is as expected only when in visible region
                if (hc < 480 && vc < 400) begin
                    if (VGA_R !== expected_R || VGA_G !== expected_G || VGA_B !== expected_B) begin
                        $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs do not match expected values at hc=%0d, vc=%0d", hc, vc);
                    end
                end
            end
        end
    endtask

endmodule
