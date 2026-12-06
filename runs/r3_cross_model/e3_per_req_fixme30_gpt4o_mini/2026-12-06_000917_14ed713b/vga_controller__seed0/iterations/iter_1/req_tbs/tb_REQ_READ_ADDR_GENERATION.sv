module tb_REQ_READ_ADDR_GENERATION;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam MAX_HC = 400;     // Maximum horizontal count for read_addr generation
    localparam MAX_VC = 480;     // Maximum vertical count for read_addr generation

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

    // Task to reset the DUT
    task reset_dut;
        begin
            reset_n = 0;
            #(CLK_PERIOD) reset_n = 1;
            #(CLK_PERIOD); // Wait for one clock cycle after reset
        end
    endtask

    // Task to check read_addr and vid_data
    task check_read_addr(input int hc, input int vc, input int expected_read_addr);
        begin
            // Wait for the DUT to settle
            #(CLK_PERIOD);
            if (read_addr !== expected_read_addr) begin
                $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Expected read_addr = %0d, got %0d", expected_read_addr, read_addr);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset_dut;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Test case 1: read_addr_active (hc < 400 && vc < 480)
        for (int vc = 0; vc < 48; vc++) begin
            for (int hc = 0; hc < 400; hc++) begin
                // Set hc and vc
                dut.hc = hc; // Assuming hc is accessible for testing
                dut.vc = vc; // Assuming vc is accessible for testing
                // Calculate expected read_addr
                int expected_read_addr = (hc / 10) + ((vc / 10) * 48);
                check_read_addr(hc, vc, expected_read_addr);
            end
        end

        // Test case 2: read_addr_inactive (hc >= 400 || vc >= 480)
        for (int vc = 0; vc < 50; vc++) begin
            for (int hc = 400; hc < 800; hc++) begin
                dut.hc = hc; // Assuming hc is accessible for testing
                dut.vc = vc; // Assuming vc is accessible for testing
                check_read_addr(hc, vc, 0);
            end
        end

        for (int vc = 480; vc < 600; vc++) begin
            for (int hc = 0; hc < 400; hc++) begin
                dut.hc = hc; // Assuming hc is accessible for testing
                dut.vc = vc; // Assuming vc is accessible for testing
                check_read_addr(hc, vc, 0);
            end
        end

        // If all checks pass
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

endmodule
