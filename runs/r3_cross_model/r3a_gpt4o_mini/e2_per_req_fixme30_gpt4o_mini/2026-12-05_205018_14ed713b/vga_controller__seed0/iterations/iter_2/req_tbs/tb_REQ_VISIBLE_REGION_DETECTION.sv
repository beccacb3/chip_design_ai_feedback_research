module tb_REQ_VISIBLE_REGION_DETECTION;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;
    localparam V_VISIBLE = 480;
    localparam H_TOTAL = 800; // Total horizontal pixels including sync
    localparam V_TOTAL = 525;  // Total vertical lines including sync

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
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1;
        #(CLK_PERIOD * 10); // Wait for some time after reset

        // Test visible region
        test_visible_region();

        // Test non-visible region
        test_non_visible_region();

        // End simulation
        $display("PASS: [REQ_VISIBLE_REGION_DETECTION]");
        $finish;
    end

    // Task to test visible region
    task test_visible_region;
        integer hc, vc;
        begin
            // Simulate for a complete frame
            for (vc = 0; vc < V_TOTAL; vc++) begin
                for (hc = 0; hc < H_TOTAL; hc++) begin
                    // Wait for the clock to settle
                    #(CLK_PERIOD);
                    // Check if vidon is asserted in visible region
                    if (vc < V_VISIBLE && hc < H_VISIBLE) begin
                        if (!dut.vidon) begin
                            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be asserted in visible region (hc: %0d, vc: %0d)", hc, vc);
                        end
                    end else begin
                        // Check if vidon is deasserted in non-visible region
                        if (dut.vidon) begin
                            $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be deasserted in non-visible region (hc: %0d, vc: %0d)", hc, vc);
                        end
                    end
                end
            end
        end
    endtask

    // Task to test non-visible region
    task test_non_visible_region;
        integer hc, vc;
        begin
            // Test horizontal sync area
            for (vc = 0; vc < V_VISIBLE; vc++) begin
                for (hc = H_VISIBLE; hc < H_TOTAL; hc++) begin
                    // Wait for the clock to settle
                    #(CLK_PERIOD);
                    // Check if vidon is deasserted
                    if (dut.vidon) begin
                        $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be deasserted in non-visible region (hc: %0d, vc: %0d)", hc, vc);
                    end
                end
            end

            // Test vertical sync area
            for (vc = V_VISIBLE; vc < V_TOTAL; vc++) begin
                for (hc = 0; hc < H_VISIBLE; hc++) begin
                    // Wait for the clock to settle
                    #(CLK_PERIOD);
                    // Check if vidon is deasserted
                    if (dut.vidon) begin
                        $fatal(1, "FAIL: [REQ_VISIBLE_REGION_DETECTION] vidon should be deasserted in non-visible region (hc: %0d, vc: %0d)", hc, vc);
                    end
                end
            end
        end
    endtask

endmodule
