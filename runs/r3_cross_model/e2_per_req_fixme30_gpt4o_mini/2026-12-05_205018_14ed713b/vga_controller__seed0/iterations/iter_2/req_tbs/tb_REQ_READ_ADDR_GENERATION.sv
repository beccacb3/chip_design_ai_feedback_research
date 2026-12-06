module tb_REQ_READ_ADDR_GENERATION;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam MAX_HC = 400;     // Max horizontal count for read_addr active
    localparam MAX_VC = 480;     // Max vertical count for read_addr active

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
        #(CLK_PERIOD);

        // Test read_addr generation active
        test_read_addr_active();

        // Test read_addr generation inactive
        test_read_addr_inactive();

        // End simulation
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        $finish;
    end

    // Task to test read_addr generation active
    task test_read_addr_active;
        logic [10:0] expected_read_addr; // Correct width for read_addr
        integer hc, vc;
        begin
            for (vc = 0; vc < MAX_VC; vc = vc + 1) begin
                for (hc = 0; hc < MAX_HC; hc = hc + 1) begin
                    // Simulate the horizontal and vertical counters
                    @(posedge clk_50);
                    // Set the expected read_addr
                    expected_read_addr = (hc / 10) + ((vc / 10) * 48);
                    // Set vid_data to 12'd10 (simulated by setting pixel)
                    pixel = 3'b010; // Example color data

                    // Check read_addr after the DUT has processed the inputs
                    @(posedge clk_50);
                    if (read_addr !== expected_read_addr) begin
                        $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Expected read_addr %0d, got %0d", expected_read_addr, read_addr);
                    end
                end
            end
        end
    endtask

    // Task to test read_addr generation inactive
    task test_read_addr_inactive;
        integer hc, vc;
        begin
            // Set hc and vc beyond the active area
            for (vc = MAX_VC; vc < 600; vc = vc + 1) begin
                for (hc = MAX_HC; hc < 800; hc = hc + 1) begin
                    // Simulate the horizontal and vertical counters
                    @(posedge clk_50);
                    // Check read_addr after the DUT has processed the inputs
                    @(posedge clk_50);
                    if (read_addr !== 11'b0) begin
                        $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Expected read_addr 0, got %0d", read_addr);
                    end
                    // Set vid_data to 12'b101010101010 (simulated by setting pixel)
                    pixel = 3'b101; // Example color data
                end
            end
        end
    endtask

endmodule
