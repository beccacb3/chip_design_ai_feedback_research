module tb_REQ_VERTICAL_SYNC_TIMING;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam VISIBLE_HEIGHT = 480;
    localparam FRONT_PORCH_START = 480;
    localparam FRONT_PORCH_END = 491;
    localparam SYNC_PULSE_START = 491;
    localparam SYNC_PULSE_END = 493;
    localparam BACK_PORCH_START = 493;
    localparam BACK_PORCH_END = 524;
    localparam FRAME_END = 523;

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
        #CLK_PERIOD;
        reset_n = 1; // Release reset

        // Wait for a few clock cycles to allow the DUT to stabilize
        #(CLK_PERIOD * 10);

        // Check vertical sync timing
        check_vertical_sync_timing();

        // End simulation
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        $finish;
    end

    // Task to check vertical sync timing
    task check_vertical_sync_timing;
        integer vc;
        begin
            for (vc = 0; vc <= FRAME_END; vc++) begin
                @(posedge clk_50); // Wait for clock edge
                // Check VGA_VS based on vc value
                if (vc < VISIBLE_HEIGHT) begin
                    if (!VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during visible region (vc = %0d)", vc);
                    end
                end else if (vc >= FRONT_PORCH_START && vc < FRONT_PORCH_END) begin
                    if (!VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during front porch (vc = %0d)", vc);
                    end
                end else if (vc >= SYNC_PULSE_START && vc < SYNC_PULSE_END) begin
                    if (VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during sync pulse (vc = %0d)", vc);
                    end
                end else if (vc >= BACK_PORCH_START && vc < BACK_PORCH_END) begin
                    if (!VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during back porch (vc = %0d)", vc);
                    end
                end else if (vc == FRAME_END) begin
                    if (VGA_VS) begin
                        $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at frame end (vc = %0d)", vc);
                    end
                end
            end
        end
    endtask

endmodule
